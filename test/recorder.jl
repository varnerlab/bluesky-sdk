# Tests for the Bluesky recorder. They use made-up messages and a pretend feed,
# so they do not connect to Bluesky.
#   julia --project=. test/runtests.jl
using Test, Dates, JSON

# the old recorder lives in its own module until Task 7 of plan 2 deletes it, so
# that its module name cannot clash with the BlueskyRecorder type of the package -
module OldRecorder
include(joinpath(@__DIR__, "..", "src", "BlueskyRecorder.jl"))
end
const R = OldRecorder.BlueskyRecorder

const OLD_FILTERS = R.Filters([("nfl", " nfl "), ("federal reserve", " federal reserve ")], "testversion1")
const FILTERS = BlueskyFilters([("nfl", " nfl "), ("federal reserve", " federal reserve ")], "testversion1", UInt8[])
const NOON = DateTime(2026, 11, 30, 12, 0, 0)

# Build a made-up feed event.
function event(seq; operation = "create", rkey = "post1", rev = "rev$seq",
               text = "NFL tonight", extra = Dict())
    payload = Dict{String,Any}(
        "\$type" => R.COMMIT_TYPE, "seq" => seq, "operation" => operation,
        "did" => "did:plc:test", "collection" => R.POST_COLLECTION,
        "rkey" => rkey, "rev" => rev,
        "time" => "2026-11-30T12:00:00.000000Z",
        "witnessedAt" => "2026-11-30T12:00:00.000000Z")
    if operation != "delete"
        payload["cid"] = "cid$seq"
        payload["record"] = merge(Dict("text" => text, "createdAt" => "2026-11-30T11:59:59Z"), extra)
    end
    return payload
end
message(args...; kwargs...) =
    JSON.json(Dict("\$type" => "message", "payload" => event(args...; kwargs...)))

saved_entries(dir) = isdir(joinpath(dir, "matched")) ?
    [JSON.parse(line) for path in readdir(joinpath(dir, "matched"); join = true)
     for line in eachline(path)] : []

@testset "matching" begin
    found(record) = BlueskySDK._find_matches(record, FILTERS)
    @test found(Dict("text" => "The #NFL!")).keywords == ["nfl"]
    @test found(Dict("text" => "Federal-Reserve meets")).keywords == ["federal reserve"]
    @test isempty(found(Dict("text" => "inflation report")).keywords)
    @test found(Dict("text" => "x", "tags" => ["NFL"])).places == ["tags"]
    card = Dict("external" => Dict("title" => "NFL news", "description" => "d"))
    @test found(Dict("text" => "x", "embed" => card)).places == ["link_title"]
    @test found(Dict("text" => "x", "embed" => Dict("media" => card))).places == ["link_title"]
    @test isempty(found(nothing).keywords)
    @test isempty(found(Dict("text" => 5, "embed" => "odd")).keywords)

    # a tag facet is searched like a tag (Codex 19) -
    facet = Dict("features" => [Dict("\$type" => "app.bsky.richtext.facet#tag", "tag" => "nfl")])
    tagged = found(Dict("text" => "Football", "facets" => [facet]))
    @test tagged.keywords == ["nfl"]
    @test tagged.places == ["tags"]

    # an accent written as a separate mark is the same letter (Codex 20) -
    accents = BlueskyFilters([("café", " café "), ("cafe", " cafe ")], "testversion2", UInt8[])
    @test BlueskySDK._find_matches(Dict("text" => "cafe\u0301 au lait"), accents).keywords == ["café"]
    @test BlueskySDK._find_matches(Dict("text" => "Cafe au lait"), accents).keywords == ["cafe"]

    # fields of unexpected types match nothing and do not throw (Review Focus 5) -
    odd_records = [
        Dict("text" => "x", "facets" => "x"),
        Dict("text" => "x", "facets" => [Dict("features" => "y")]),
        Dict("text" => "x", "facets" => [Dict("features" => [Dict("tag" => "nfl")])]),
        Dict("text" => "x", "facets" => [Dict("features" => [Dict("\$type" => "app.bsky.richtext.facet#tag", "tag" => 5)])]),
        Dict("text" => "x", "tags" => [5, nothing]),
    ]
    for record in odd_records
        @test isempty(found(record).keywords)
    end
end

@testset "filter file" begin
    path = joinpath(mktempdir(), "filters.toml")
    write(path, "keywords = [\"NFL\", \"  \"]\n")
    filters = BlueskySDK._load_filters(path)
    @test filters.keywords == [("NFL", " nfl ")]
    @test length(filters.version) == 12

    # the version is the hash of the file's bytes, as the old recorder made it (Codex 14) -
    @test filters.source == read(path)
    @test filters.version == bytes2hex(BlueskySDK.SHA.sha256(filters.source))[1:12]
    @test filters.version == R.load_filters(path).version

    write(path, "keywords = []\n")
    @test_throws BlueskyRecorderHalt BlueskySDK._load_filters(path)
    @test_throws BlueskyRecorderHalt BlueskySDK._load_filters(joinpath(dirname(path), "missing.toml"))
    write(path, "keywords = [")
    @test_throws BlueskyRecorderHalt BlueskySDK._load_filters(path)

    # a key of the wrong type, or a key the recorder does not know (Codex 13) -
    for (content, key) in [("keywords = \"nfl\"\n", "keywords"), ("keywords = [\"nfl\", 5]\n", "keywords"),
                           ("keywords = [\"nfl\"]\nthemes = [\"x\"]\n", "themes")]
        write(path, content)
        halt = try
            BlueskySDK._load_filters(path)
            nothing
        catch caught
            caught
        end
        @test halt isa BlueskyRecorderHalt
        @test occursin(key, halt.reason)
        @test occursin(path, halt.reason)
    end
end

@testset "what gets saved" begin
    dir = mktempdir()
    saved = BlueskySDK._open_saved_posts(dir)
    handle(event) = BlueskySDK._process_event!(saved, dir, FILTERS, event, NOON)

    @test handle(jetstream_event(1)) == :saved
    @test handle(jetstream_event(1)) == :duplicate
    @test handle(jetstream_event(2; rkey = "other", text = "lunch")) == :not_matched
    # An edit that no longer matches is still recorded for a saved post.
    @test handle(jetstream_event(3; operation = "update", text = "never mind")) == :saved
    @test handle(jetstream_event(4; operation = "delete")) == :saved
    # A delete or edit of a post we never saved.
    @test handle(jetstream_event(5; operation = "delete", rkey = "unknown")) == :not_matched
    # An edit that makes an unsaved post match.
    @test handle(jetstream_event(6; operation = "update", rkey = "late")) == :saved

    entries = saved_entries(dir)
    @test [e["operation"] for e in entries] == ["create", "update", "delete", "update"]
    @test entries[1]["received_at"] == "2026-11-30T12:00:00.000Z"
    @test entries[1]["created_at"] == "2026-11-30T11:59:59Z"
    @test entries[1]["filter_version"] == "testversion1"
    @test entries[1]["event"]["record"]["text"] == "NFL tonight"
    @test entries[3]["created_at"] === nothing
    @test isfile(joinpath(dir, "matched", "posts-2026-11-30.jsonl"))
    @test collect(keys(entries[1])) ⊆ ["received_at", "feed_time", "witnessed_at", "created_at", "operation", "uri",
        "change_id", "seq", "filter_version", "matched_keywords", "matched_in", "event"]
    line = readlines(joinpath(dir, "matched", "posts-2026-11-30.jsonl"))[1]
    @test first(findfirst("\"received_at\"", line)) < first(findfirst("\"feed_time\"", line)) <
        first(findfirst("\"seq\"", line)) < first(findfirst("\"event\"", line))

    # After a restart, the saved files are read again.
    again = BlueskySDK._open_saved_posts(dir)
    @test BlueskySDK._process_event!(again, dir, FILTERS, jetstream_event(1), NOON) == :duplicate
    @test BlueskySDK._process_event!(again, dir, FILTERS, jetstream_event(7; operation = "delete", rkey = "late"), NOON) == :saved

    # A commit of another collection is not a post.
    other = jetstream_event(8; rkey = "like1")
    other["collection"] = "app.bsky.feed.like"
    @test handle(other) == :unrecognized
end

@testset "a replay keeps only changes from the first saved position on" begin
    # a create that matched nothing, replayed after a restart, stays unsaved (Codex 8) -
    dir = mktempdir()
    saved = BlueskySDK._open_saved_posts(dir)
    @test BlueskySDK._process_event!(saved, dir, FILTERS, jetstream_event(11; rkey = "p8", text = "lunch"), NOON) == :not_matched
    @test BlueskySDK._process_event!(saved, dir, FILTERS, jetstream_event(12; rkey = "p8", operation = "update"), NOON) == :saved
    again = BlueskySDK._open_saved_posts(dir)
    @test BlueskySDK._process_event!(again, dir, FILTERS, jetstream_event(11; rkey = "p8", text = "lunch"), NOON) == :not_matched
    @test [entry["seq"] for entry in saved_entries(dir)] == [12]
end

@testset "an edit and a deletion of a recovered post" begin
    dir = mktempdir()
    mkpath(joinpath(dir, "backfill"))
    write(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"),
        JSON.json(Dict("source" => "search", "uri" => "at://did:plc:test/app.bsky.feed.post/found", "cid" => "c1")) * "\n")
    saved = BlueskySDK._open_saved_posts(dir)
    edit = jetstream_event(20; rkey = "found", operation = "update", text = "lunch")
    @test BlueskySDK._process_event!(saved, dir, FILTERS, edit, NOON) == :saved
    @test BlueskySDK._process_event!(saved, dir, FILTERS, jetstream_event(21; rkey = "found", operation = "delete"), NOON) == :saved
    entries = saved_entries(dir)
    @test [entry["operation"] for entry in entries] == ["update", "delete"]
    @test all(entry -> isempty(entry["matched_keywords"]) && isempty(entry["matched_in"]), entries)
end

@testset "a line of the gap filler that is still being written" begin
    # the address is taken only once its line is complete, and only once (Review Focus 2) -
    dir = mktempdir()
    mkpath(joinpath(dir, "backfill"))
    path = joinpath(dir, "backfill", "posts-2026-12-07.jsonl")
    line = JSON.json(Dict("source" => "search", "uri" => "at://did:plc:test/app.bsky.feed.post/half", "cid" => "c1"))
    write(path, line[1:20])
    saved = BlueskySDK._open_saved_posts(dir)
    @test BlueskySDK._read_backfill!(saved, dir) == 0
    @test haskey(saved.first_seq, "at://did:plc:test/app.bsky.feed.post/half") == false
    open(io -> write(io, line[21:end] * "\n"), path, "a")
    @test BlueskySDK._read_backfill!(saved, dir) == 1
    @test saved.first_seq["at://did:plc:test/app.bsky.feed.post/half"] == 0
    @test BlueskySDK._read_backfill!(saved, dir) == 0
end

@testset "messages we do not understand" begin
    store = R.open_store(mktempdir(), OLD_FILTERS)
    for text in ["not json", "[1, 2]", "{\"\$type\": \"error\", \"error\": \"TooOld\"}",
                 message(1; operation = "mystery")]
        result = R.handle_message!(store, text, NOON)
        @test result[1] == :unrecognized
        @test result[2] === nothing
        @test result[5] === nothing
    end
    @test occursin("error=TooOld",
                   R.handle_message!(store, "{\"error\": \"TooOld\"}", NOON)[4])
end

@testset "half-written line" begin
    dir = mktempdir()
    mkpath(joinpath(dir, "matched"))
    path = joinpath(dir, "matched", "posts-2026-11-30.jsonl")
    write(path, "{\"uri\": \"at://half")
    saved = BlueskySDK._open_saved_posts(dir)
    @test saved.damaged_lines == 1
    @test BlueskySDK._process_event!(saved, dir, FILTERS, jetstream_event(1), NOON) == :saved
    lines = readlines(path)
    @test length(lines) == 2
    @test JSON.parse(lines[2])["seq"] == 1
end

@testset "saved position" begin
    dir = mktempdir()
    @test BlueskySDK._load_position(dir) === nothing
    BlueskySDK._save_position!(dir, 123)
    @test BlueskySDK._load_position(dir) == 123
    write(BlueskySDK._position_path(dir), "oops")
    @test_throws BlueskyRecorderHalt BlueskySDK._load_position(dir)

    # a position must be a whole number of 0 or more (Codex 3) -
    for text in ["true\n", "-5\n", "12x\n"]
        write(BlueskySDK._position_path(dir), text)
        halt = try
            BlueskySDK._load_position(dir)
            nothing
        catch caught
            caught
        end
        @test halt isa BlueskyRecorderHalt
        @test occursin(joinpath("state", "position.txt"), halt.reason)
    end

    # a directory where the position belongs is left alone (Codex 5) -
    blocked = mktempdir()
    mkpath(joinpath(blocked, "state", "position.txt"))
    write(joinpath(blocked, "state", "position.txt", "keep.txt"), "keep")
    @test_throws BlueskyRecorderHalt BlueskySDK._save_position!(blocked, 5)
    @test_throws BlueskyRecorderHalt BlueskySDK._load_position(blocked)
    @test read(joinpath(blocked, "state", "position.txt", "keep.txt"), String) == "keep"

    # a replacement leaves no temporary file, and a failed one keeps the old position (Codex 5) -
    fresh = mktempdir()
    BlueskySDK._save_position!(fresh, 77)
    BlueskySDK._save_position!(fresh, 78)
    @test read(BlueskySDK._position_path(fresh), String) == "78\n"
    @test readdir(joinpath(fresh, "state")) == ["position.txt"]
    if (Sys.iswindows() == false)
        chmod(joinpath(fresh, "state"), 0o555)
        try
            @test_throws Exception BlueskySDK._save_position!(fresh, 79)
        finally
            chmod(joinpath(fresh, "state"), 0o755)
        end
        @test read(BlueskySDK._position_path(fresh), String) == "78\n"
    end
end

@testset "a short write keeps the old file" begin
    # the write count is checked before the rename (Codex 14) -
    if (Sys.iswindows() == false)
        dir = mktempdir()
        path = joinpath(dir, "archive.toml")
        write(path, "old")
        code = "using BlueskySDK; println(\"loaded\"); flush(stdout); " *
            "try; BlueskySDK._write_atomic(ARGS[1], zeros(UInt8, 200_000)); println(\"wrote\"); " *
            "catch e; println(\"failed\"); end"
        command = `bash -c "trap '' XFSZ; ulimit -f 64 && exec \"\$@\"" bash $(package_julia()) -e $(code) $(path)`
        output = read(ignorestatus(command), String)
        @test occursin("loaded", output)
        @test read(path, String) == "old"
    end

    # the filter archive is written from the filter file's bytes -
    dir = mktempdir()
    filters = BlueskyFilters([("nfl", " nfl ")], "abcdef123456", Vector{UInt8}("keywords = [\"nfl\"]\n"))
    BlueskySDK._save_filters_copy!(dir, filters)
    archive = joinpath(dir, "filters", "abcdef123456.toml")
    @test read(archive) == filters.source
    write(archive, "damaged")
    BlueskySDK._save_filters_copy!(dir, filters)
    @test read(archive) == filters.source
    blocked = mktempdir()
    mkpath(joinpath(blocked, "filters", "abcdef123456.toml"))
    @test_throws BlueskyRecorderHalt BlueskySDK._save_filters_copy!(blocked, filters)
end

@testset "the pending start and the messages not understood" begin
    # the position of the first event, kept until the first checkpoint (Codex 6) -
    dir = mktempdir()
    @test BlueskySDK._load_pending_start(dir) === nothing
    BlueskySDK._save_pending_start!(dir, 10)
    @test BlueskySDK._load_pending_start(dir) == 10
    @test read(joinpath(dir, "state", "pending_start.txt"), String) == "10\n"
    BlueskySDK._clear_pending_start!(dir)
    @test BlueskySDK._load_pending_start(dir) === nothing

    # a message not understood is kept as received (Codex 2) -
    BlueskySDK._save_unrecognized!(dir, "{\"odd\": 1}", "the payload has an unknown type", NOON)
    lines = readlines(joinpath(dir, "unrecognized", "messages-2026-11-30.jsonl"))
    @test length(lines) == 1
    entry = JSON.parse(lines[1])
    @test entry["message"] == "{\"odd\": 1}"
    @test entry["note"] == "the payload has an unknown type"
    @test entry["received_at"] == "2026-11-30T12:00:00.000Z"
    @test first(findfirst("\"received_at\"", lines[1])) < first(findfirst("\"note\"", lines[1])) <
        first(findfirst("\"message\"", lines[1]))
end

@testset "disk space" begin
    dir = mktempdir()
    @test R.free_bytes(dir) > 0
    settings = (data_dir = dir, warn_free_gb = 10.0, stop_free_gb = 2.0)
    @test R.check_space(settings, _ -> 50e9) === nothing
    R.check_space(settings, _ -> 5e9)
    @test occursin("Disk space is low", read(joinpath(dir, "logs", "recorder.log"), String))
    @test_throws R.HaltRecorder R.check_space(settings, _ -> 1e9)
end

# A pretend feed. Each connection sends its list of messages and then drops.
struct EndOfTest <: Exception end
function run_pretend(dir, connections; free_space = _ -> 100e9)
    path = joinpath(mktempdir(), "filters.toml")
    write(path, "keywords = [\"nfl\"]\n")
    settings = (data_dir = dir, warn_free_gb = 10.0, stop_free_gb = 2.0)
    urls = String[]
    waits = Int[]
    function connect(on_message, url)
        push!(urls, url)
        item = connections[length(urls)]
        item isa AbstractString && error(item)
        for text in item
            on_message(text) || return
        end
        error("pretend connection lost")
    end
    function pause(seconds)
        push!(waits, seconds)
        length(urls) == length(connections) && throw(EndOfTest())
    end
    try
        R.run_recorder(path, settings; connect = connect, pause = pause,
                       clock = () -> NOON, free_space = free_space)
    catch e
        e isa EndOfTest || rethrow()
    end
    return urls, waits
end
log_text(dir) = read(joinpath(dir, "logs", "recorder.log"), String)

@testset "reconnect and resume" begin
    dir = mktempdir()
    first_part = [message(10), message(11; rkey = "b", text = "lunch")]
    second_part = [message(11; rkey = "b", text = "lunch"), message(12; rkey = "c")]
    urls, waits = run_pretend(dir, [first_part, second_part, String[], String[]])
    @test !occursin("cursor=", urls[1])
    @test endswith(urls[2], "cursor=11")
    @test endswith(urls[3], "cursor=12")
    # Waits grow while nothing arrives, and start over after a good message.
    @test waits == [1, 1, 2, 4]
    @test [e["seq"] for e in saved_entries(dir)] == [10, 12]
    @test R.load_position(dir) == 12
    @test !occursin("Possible gap", log_text(dir))
    @test occursin("pretend connection lost", log_text(dir))
    # The last heartbeat was written just before the final wait.
    beat = JSON.parse(read(R.heartbeat_path(dir), String))
    @test beat["state"] == "reconnecting"
    @test beat["position"] == 12
    @test beat["counters"]["received"] == 4
    @test beat["counters"]["saved"] == 2
    @test beat["counters"]["not_matched"] == 2
    @test beat["counters"]["seen_create"] == 4
    @test beat["counters"]["connections"] == 4
    @test beat["counters"]["gaps"] == 0
    @test beat["free_gb"] == 100.0
    @test beat["last_event_unix"] > 0
end

const REFUSED = "websocket closed with status 1002: websocket handshake failed: status 400"

@testset "feed refuses an old position" begin
    dir = mktempdir()
    R.save_position(dir, 77)
    urls, waits = run_pretend(dir, Any[REFUSED, REFUSED, REFUSED, [message(900)]])
    @test all(endswith.(urls[1:3], "cursor=77"))
    @test !occursin("cursor=", urls[4])
    # No pause after giving up: the fresh start is tried at once.
    @test waits == [1, 2, 1]
    @test occursin("refused to resume from position 77", log_text(dir))
    @test isfile(R.position_path(dir) * ".rejected")
    @test strip(read(R.position_path(dir) * ".rejected", String)) == "77"
    @test R.load_position(dir) == 900
    @test [e["seq"] for e in saved_entries(dir)] == [900]
    @test JSON.parse(read(R.heartbeat_path(dir), String))["counters"]["gaps"] == 1
end

@testset "a dropped network keeps the position" begin
    dir = mktempdir()
    R.save_position(dir, 77)
    urls, waits = run_pretend(dir, Any["network is unreachable", "network is unreachable",
                                       "network is unreachable", "network is unreachable",
                                       "network is unreachable"])
    @test all(endswith.(urls, "cursor=77"))
    @test R.load_position(dir) == 77
    @test !isfile(R.position_path(dir) * ".rejected")
    @test JSON.parse(read(R.heartbeat_path(dir), String))["counters"]["gaps"] == 0
end

@testset "gap is logged" begin
    dir = mktempdir()
    run_pretend(dir, [[message(10)], [message(500; rkey = "z")]])
    @test occursin("Possible gap: asked to resume at 10", log_text(dir))
    @test JSON.parse(read(R.heartbeat_path(dir), String))["counters"]["gaps"] == 1
end

@testset "stops when saving fails" begin
    dir = mktempdir()
    # A plain file where the folder should be makes saving fail.
    write(joinpath(dir, "matched"), "in the way")
    R.save_position(dir, 5)
    @test_throws Exception run_pretend(dir, [[message(10)]])
    # The position must not move past the post that was not saved.
    @test R.load_position(dir) == 5
    @test occursin("Stopping", log_text(dir))
end

@testset "stops when the disk is nearly full" begin
    dir = mktempdir()
    @test_throws R.HaltRecorder run_pretend(dir, [[message(10)]]; free_space = _ -> 1e9)
    @test isempty(saved_entries(dir))
end

@testset "heartbeat file" begin
    dir = mktempdir()
    R.write_heartbeat!(dir, Dict{String,Any}("state" => "connected"))
    beat = JSON.parse(read(R.heartbeat_path(dir), String))
    @test beat["state"] == "connected"
    @test beat["pid"] == getpid()
    @test abs(beat["unix"] - time()) < 60
    @test !isfile(R.heartbeat_path(dir) * ".part")
end

@testset "only one copy at a time" begin
    # the lock is held by the operating system, so a second claim fails at once (Codex 1) -
    dir = mktempdir()
    holder = hold_lock(dir)
    try
        halt = try
            BlueskySDK._claim_lock!(dir)
            nothing
        catch caught
            caught
        end
        @test halt isa BlueskyRecorderHalt
        @test halt.retry == true
        @test occursin(string(getpid(holder)), halt.reason)

        # the gap filler has its own lock -
        other = BlueskySDK._claim_lock!(dir; name = "backfill")
        BlueskySDK._release_lock!(other)
    finally
        kill(holder)
        wait(holder)
    end

    # a lock whose process ended is free -
    lock = BlueskySDK._claim_lock!(dir)
    @test isfile(joinpath(dir, "state", "recorder.pid"))
    BlueskySDK._release_lock!(lock)
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false

    # the lock file of the old recorder, naming a process that ended, does not stop a claim -
    write(joinpath(dir, "state", "recorder.pid"), "99999999\n")
    lock = BlueskySDK._claim_lock!(dir)
    BlueskySDK._release_lock!(lock)
end

@testset "ending a run" begin
    dir = mktempdir()
    state() = JSON.parse(read(R.heartbeat_path(dir), String))["state"]
    @test R.end_run!(dir, InterruptException()) == 0
    @test state() == "stopped"
    @test R.end_run!(dir, R.HaltRecorder("Disk is full.")) == 0
    @test state() == "halted"
    @test occursin("Disk is full.", JSON.parse(read(R.heartbeat_path(dir), String))["reason"])
    @test R.end_run!(dir, ErrorException("boom")) == 1
    @test state() == "crashed"
    @test occursin("boom", read(joinpath(dir, "logs", "recorder.log"), String))
    @test R.end_run!(nothing, R.HaltRecorder("No folder known.")) == 0
end

@testset "main" begin
    root = mktempdir()
    mkpath(joinpath(root, "config"))
    write(joinpath(root, "config", "filters.toml"), "keywords = [\"nfl\"]\n")
    write(joinpath(root, "config", "settings.toml"),
          "data_dir = \"out\"\nwarn_free_gb = 0\nstop_free_gb = 0\n")
    data = joinpath(root, "out")

    # A run of zero seconds starts, finds nothing to do and finishes.
    @test R.main(root, ["0"]) == 0
    @test JSON.parse(read(R.heartbeat_path(data), String))["state"] == "finished"
    @test !isfile(R.pid_path(data))

    # A filter file with no keywords halts: exit code 0, so no restart loop.
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n")
    @test R.main(root, ["0"]) == 0
    @test JSON.parse(read(R.heartbeat_path(data), String))["state"] == "halted"
    @test !isfile(R.pid_path(data))

    # An argument that is not a number is a crash: exit code 1.
    @test R.main(root, ["soon"]) == 1

    # A lock file naming a process that is not the recorder is stale, so this run proceeds.
    write(joinpath(root, "config", "filters.toml"), "keywords = [\"nfl\"]\n")
    write(R.pid_path(data), "99999999\n")
    @test R.main(root, ["0"]) == 0
    @test JSON.parse(read(R.heartbeat_path(data), String))["state"] == "finished"
    @test !isfile(R.pid_path(data))
end

# The watchdog is a script, so load it as a module of its own.
module WatchdogForTests
    include(joinpath(@__DIR__, "..", "bin", "watchdog.jl"))
end

@testset "watchdog" begin
    W = WatchdogForTests
    dir = mktempdir()
    now_unix = 1_000_000.0
    beat(fields...) = begin
        R.write_atomic(R.heartbeat_path(dir), JSON.json(Dict{String,Any}(fields...)) * "\n")
        W.check(dir; now_unix = now_unix)
    end

    @test !W.check(dir; now_unix = now_unix)[1]     # no heartbeat file yet

    @test beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1)[1]
    @test !beat("state" => "connected", "unix" => now_unix - 500, "last_event_unix" => now_unix - 500)[1]
    @test !beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 900)[1]
    @test beat("state" => "reconnecting", "unix" => now_unix - 30)[1]
    # Stuck reconnecting: the feed has been silent too long
    @test !beat("state" => "reconnecting", "unix" => now_unix - 30, "last_event_unix" => now_unix - 900)[1]
    @test !beat("state" => "connecting", "unix" => now_unix - 30, "uptime_seconds" => 1000.0)[1]
    @test beat("state" => "connecting", "unix" => now_unix - 30, "uptime_seconds" => 20.0)[1]
    @test beat("state" => "reconnecting", "unix" => now_unix - 30, "last_event_unix" => now_unix - 60)[1]
    @test beat("state" => "stopped", "unix" => now_unix - 99999)[1]
    @test beat("state" => "finished", "unix" => now_unix - 99999)[1]
    @test !beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")[1]
    @test !beat("state" => "crashed", "unix" => now_unix - 5)[1]

    healthy, lines = beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")
    @test any(line -> occursin("Disk is full.", line), lines)

    # Warnings from the log are shown.
    R.append_line(joinpath(dir, "logs", "recorder.log"), "2026-12-07T10:00:00.000Z WARN Possible gap: test")
    _, lines = beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1)
    @test any(line -> occursin("Possible gap: test", line), lines)
end
