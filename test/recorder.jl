# Tests of the recorder. They use made-up messages and the fake Jetstream server
# of test/jetstream_server.jl, so they do not connect to Bluesky.
#   julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'
using Test, Dates, JSON

const FILTERS = BlueskyFilters([("nfl", " nfl "), ("federal reserve", " federal reserve ")], "testversion1", UInt8[])
const NOON = DateTime(2026, 11, 30, 12, 0, 0)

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
    @test filters.version == "e0619c862379"     # the version that the old recorder gave this file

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
    for text in ["not json", "[1, 2]", "{\"error\": \"TooOld\"}", jetstream_message(1; operation = "mystery")]
        found = BlueskySDK._read_message(text)
        @test found.kind == :unrecognized
        @test found.seq === nothing
        @test found.payload === nothing
        @test isempty(found.note) == false
    end
    found = BlueskySDK._read_message("{\"\$type\": \"error\", \"error\": \"TooOld\", \"message\": \"the cursor is too old\"}")
    @test found.kind == :error
    @test occursin("TooOld", found.note)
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
    recorder = connect_recorder(recorder_root())
    dir = recorder.settings.data_dir
    mkpath(dir)
    @test BlueskySDK._free_bytes(dir) > 0
    recorder.free_space = _ -> 50e9
    @test BlueskySDK._check_space!(recorder; warn = true) === nothing
    recorder.free_space = _ -> 5e9
    BlueskySDK._check_space!(recorder; warn = true)
    @test occursin("Disk space is low", read(joinpath(dir, "logs", "recorder.log"), String))
    recorder.free_space = _ -> 1e9
    @test_throws BlueskyRecorderHalt BlueskySDK._check_space!(recorder; warn = true)
end

log_text(dir) = read(joinpath(dir, "logs", "recorder.log"), String)

@testset "reconnect and resume" begin
    first_part = [jetstream_message(10), jetstream_message(11; rkey = "b", text = "lunch")]
    second_part = [jetstream_message(11; rkey = "b", text = "lunch"), jetstream_message(12; rkey = "c")]
    result = run_recorder(recorder_root(), Any[first_part, second_part, String[], String[]])
    dir = result.data_dir
    @test result.failure === nothing
    @test cursor_of(result.urls[1]) === nothing
    @test cursor_of(result.urls[2]) == 11
    @test cursor_of(result.urls[3]) == 12
    # Waits grow while nothing arrives, and start over after a good message.
    @test result.waits == [1, 1, 2, 4]
    @test [e["seq"] for e in saved_entries(dir)] == [10, 12]
    @test BlueskySDK._load_position(dir) == 12
    @test !occursin("Possible gap", log_text(dir))
    @test occursin("Connection problem", log_text(dir))
    beat = heartbeat(dir)
    @test beat["state"] == "stopped"
    @test beat["position"] == 12
    @test beat["counters"]["received"] == 4
    @test beat["counters"]["saved"] == 2
    @test beat["counters"]["not_matched"] == 2
    @test beat["counters"]["seen_create"] == 4
    @test beat["counters"]["connections"] == 5
    @test beat["counters"]["gaps"] == 0
    @test beat["free_gb"] == 100.0
    @test beat["last_event_unix"] > 0
    @test beat["last_advance_unix"] > 0
end

@testset "feed refuses an old position" begin
    root = recorder_root()
    dir = joinpath(root, "data")
    BlueskySDK._save_position!(dir, 77)
    write(joinpath(dir, "state", "last_collection.txt"), "2026-12-01T00:00:00.000Z\n")
    result = run_recorder(root, Any[400, 400, 400, [jetstream_message(900)]])
    @test all(url -> cursor_of(url) == 77, result.urls[1:3])
    @test cursor_of(result.urls[4]) === nothing
    # No pause after giving up: the fresh start is tried at once.
    @test result.waits == [1, 2, 1]
    @test occursin("refused to resume from position 77", log_text(dir))
    @test strip(read(BlueskySDK._position_path(dir) * ".rejected", String)) == "77"
    @test BlueskySDK._load_position(dir) == 900
    @test [e["seq"] for e in saved_entries(dir)] == [900]
    @test heartbeat(dir)["counters"]["gaps"] == 1

    # the gap is kept for the gap filler (Codex 4) -
    gaps = [JSON.parse(line) for line in readlines(joinpath(dir, "state", "gaps.jsonl"))]
    @test length(gaps) == 1
    @test gaps[1]["reason"] == "refused resume"
    @test gaps[1]["last_position"] == 77
    @test gaps[1]["next_position"] == 900
    @test gaps[1]["last_collection"] == "2026-12-01T00:00:00.000Z"
end

@testset "a dropped network keeps the position" begin
    root = recorder_root()
    dir = joinpath(root, "data")
    BlueskySDK._save_position!(dir, 77)
    result = run_recorder(root, Any[:drop, :drop, :drop, :drop, :drop])
    @test all(url -> cursor_of(url) == 77, result.urls)
    @test BlueskySDK._load_position(dir) == 77
    @test !isfile(BlueskySDK._position_path(dir) * ".rejected")
    @test heartbeat(dir)["counters"]["gaps"] == 0
end

@testset "gap is logged" begin
    result = run_recorder(recorder_root(), Any[[jetstream_message(10)], [jetstream_message(500; rkey = "z")]])
    @test occursin("Possible gap: asked to resume at 10", log_text(result.data_dir))
    @test heartbeat(result.data_dir)["counters"]["gaps"] == 1
end

@testset "stops when saving fails" begin
    root = recorder_root()
    dir = joinpath(root, "data")
    # A plain file where the folder should be makes saving fail.
    mkpath(dir)
    write(joinpath(dir, "matched"), "in the way")
    BlueskySDK._save_position!(dir, 5)
    result = run_recorder(root, Any[[jetstream_message(10)]])
    @test result.failure isa Exception
    # The position must not move past the post that was not saved.
    @test BlueskySDK._load_position(dir) == 5
    @test occursin("Crashed", log_text(dir))
    @test heartbeat(dir)["state"] == "crashed"
end

@testset "stops when the disk is nearly full" begin
    result = run_recorder(recorder_root(), Any[[jetstream_message(10)]]; free_space = _ -> 1e9)
    @test result.failure isa BlueskyRecorderHalt
    @test isempty(saved_entries(result.data_dir))
    @test heartbeat(result.data_dir)["state"] == "halted"
    # the space is checked before any other write (Codex 12) -
    @test isdir(joinpath(result.data_dir, "filters")) == false
end

@testset "heartbeat file" begin
    dir = mktempdir()
    BlueskySDK._write_heartbeat!(dir, Dict{String,Any}("state" => "connected"))
    beat = heartbeat(dir)
    @test beat["state"] == "connected"
    @test beat["pid"] == getpid()
    @test abs(beat["unix"] - time()) < 60
    @test !isfile(BlueskySDK._heartbeat_path(dir) * ".part")
end

@testset "a message the recorder does not understand is kept" begin
    # Codex 2 -
    plan = [jetstream_message(100), jetstream_message(101; operation = "mystery"), jetstream_message(102; rkey = "x")]
    result = run_recorder(recorder_root(), Any[plan])
    lines = readlines(joinpath(result.data_dir, "unrecognized", "messages-$(Dates.format(Dates.now(Dates.UTC), "yyyy-mm-dd")).jsonl"))
    @test length(lines) == 1
    @test JSON.parse(lines[1])["message"] == jetstream_message(101; operation = "mystery")
    @test BlueskySDK._load_position(result.data_dir) == 102
    @test heartbeat(result.data_dir)["counters"]["unrecognized"] == 1
end

@testset "a failed first save keeps where the run started" begin
    # Codex 6 -
    root = recorder_root()
    dir = joinpath(root, "data")
    mkpath(dir)
    write(joinpath(dir, "matched"), "in the way")
    result = run_recorder(root, Any[[jetstream_message(10)]])
    @test result.failure isa Exception
    @test BlueskySDK._load_pending_start(dir) == 10
    rm(joinpath(dir, "matched"))
    again = run_recorder(root, Any[[jetstream_message(10)]])
    @test again.failure === nothing
    @test cursor_of(again.urls[1]) == 10
    @test [e["seq"] for e in saved_entries(dir)] == [10]
    @test isfile(joinpath(dir, "state", "pending_start.txt")) == false
    @test BlueskySDK._load_position(dir) == 10
end

@testset "messages that are not events do not count as events" begin
    # Codex 11 -
    result = run_recorder(recorder_root(), Any[["not json", "also not json"]])
    beat = heartbeat(result.data_dir)
    @test beat["last_event_unix"] === nothing
    @test beat["last_advance_unix"] === nothing
    @test beat["counters"]["unrecognized"] == 2
end

@testset "the free space is checked between connections" begin
    # Codex 12 -
    ticks = Ref(0)
    space = function (path)
        if (ticks[] == 0)
            return 100e9
        end
        return 0.0
    end
    tick = function (recorder, seconds)
        ticks[] += 1
        yield()
    end
    result = run_recorder(recorder_root(), Any[:drop for _ in 1:20]; free_space = space,
        pause = tick, clock = () -> NOON + Dates.Second(ticks[]))
    @test result.failure isa BlueskyRecorderHalt
    @test ticks[] <= 10
    @test heartbeat(result.data_dir)["state"] == "halted"
end

@testset "the settings and the filters are checked" begin
    # Codex 13 -
    cases = [
        ("", ["nfl"], "data_dir"),
        (nothing, ["nfl"], "settings.toml"),
        ("data_dir = 5\nwarn_free_gb = 10\nstop_free_gb = 2\n", ["nfl"], "data_dir"),
        ("data_dir = \"data\"\nwarn_free_gb = \"ten\"\nstop_free_gb = 2\n", ["nfl"], "warn_free_gb"),
        ("data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = nan\n", ["nfl"], "stop_free_gb"),
        ("data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = 20\n", ["nfl"], "stop_free_gb"),
        ("data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_db = 2\n", ["nfl"], "stop_free_db"),
        ("data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = 2\n", "nfl", "keywords"),
    ]
    for (settings, keywords, key) in cases
        halt = try
            connect_recorder(recorder_root(; settings = settings, keywords = keywords))
            nothing
        catch caught
            caught
        end
        @test halt isa BlueskyRecorderHalt
        @test occursin(key, halt.reason)
    end
end

@testset "the last heartbeat is written before the lock is released" begin
    # Codex 15 -
    root = recorder_root()
    dir = joinpath(root, "data")
    mkpath(dir)
    write(joinpath(dir, "matched"), "in the way")
    seen = Ref{Any}(nothing)
    watcher = @async begin
        wait_until(() -> isfile(joinpath(dir, "state", "heartbeat.json")))
        while (true)
            try
                held = BlueskySDK._claim_lock!(dir)
                seen[] = heartbeat(dir)["state"]
                BlueskySDK._release_lock!(held)
                break
            catch caught
                if (isa(caught, BlueskyRecorderHalt) == false)
                    rethrow()
                end
                sleep(0.01)
            end
        end
    end
    result = run_recorder(root, Any[[jetstream_message(10)]])
    wait(watcher)
    @test result.failure isa Exception
    @test seen[] == "crashed"
end

@testset "the heartbeat starts with the run and stays fresh between connections" begin
    # Codex 16 -
    first_beat = Ref{Any}(nothing)
    space = function (path)
        if (isnothing(first_beat[]) == true)
            first_beat[] = heartbeat(path)
        end
        return 100e9
    end
    root = recorder_root()
    ages = Float64[]
    slow = function (stream, seconds)
        sleep(1.0)
        push!(ages, time() - heartbeat(joinpath(root, "data"))["unix"])
    end
    result = run_recorder(root, Any[[jetstream_message(10)]]; free_space = space, stream_pause = slow,
        heartbeat_seconds = 0.1)
    @test first_beat[]["state"] == "starting"
    @test first_beat[]["pid"] == getpid()
    @test length(ages) >= 1
    @test all(age -> age < 0.5, ages)
end

@testset "a settings file that cannot be used halts where the watchdog reads" begin
    # Codex 7 -
    root = recorder_root(; settings = nothing)
    BlueskySDK._write_heartbeat!(joinpath(root, "data"), Dict{String,Any}("state" => "finished"))
    @test_throws BlueskyRecorderHalt connect_recorder(root)
    @test heartbeat(joinpath(root, "data"))["state"] == "halted"
end

@testset "the exit function writes the stopped heartbeat" begin
    # Codex 9 -
    holder = Ref{Any}(nothing)
    fake = FakeJetstream(Any[])
    server, address = start_jetstream(fake)
    recorder = connect_recorder(recorder_root(); client = test_client("http://127.0.0.1:1"; jetstream_url = address))
    recorder.pause = _quick_pause
    task = @async quietly(() -> record!(recorder))
    @test wait_until(() -> recorder.state == "connected")
    BlueskySDK._stop_at_exit!(recorder)
    dir = recorder.settings.data_dir
    @test heartbeat(dir)["state"] == "stopped"
    @test occursin("Stopped: the Julia process is exiting.", log_text(dir))
    @test recorder.exiting == true
    # the run's task now waits for the process to exit; end its live feed and its heartbeat task -
    quietly(() -> stop!(recorder.stream))
    close(recorder.beat_timer)
    close(server)
end

@testset "an edit of a post that the gap filler saves while the recorder runs" begin
    root = recorder_root()
    dir = joinpath(root, "data")
    written = Ref(false)
    pause_and_fill = function (stream, seconds)
        if (written[] == false)
            written[] = true
            mkpath(joinpath(dir, "backfill"))
            write(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"),
                JSON.json(Dict("source" => "search", "uri" => "at://did:plc:test/app.bsky.feed.post/found", "cid" => "c1")) * "\n")
            sleep(0.3)
        end
    end
    plans = Any[[jetstream_message(10; rkey = "a")],
        [jetstream_message(10; rkey = "a"), jetstream_message(11; rkey = "found", operation = "update", text = "lunch")]]
    result = run_recorder(root, plans; stream_pause = pause_and_fill, backfill_seconds = 0.0)
    entries = saved_entries(dir)
    @test [entry["seq"] for entry in entries] == [10, 11]
    @test isempty(entries[2]["matched_keywords"])
end

@testset "stop! from another task" begin
    result = run_recorder(recorder_root(), Any[])
    @test result.failure === nothing
    @test heartbeat(result.data_dir)["state"] == "stopped"
end

@testset "a timed run ends on time during a wait between connections" begin
    # Codex 10 -
    started = time()
    result = run_recorder(recorder_root(), Any[:drop for _ in 1:20];
        stream_pause = BlueskySDK._wait_before_reconnect, duration_seconds = 1.5)
    @test time() - started < 2.5
    @test result.failure === nothing
    @test heartbeat(result.data_dir)["state"] == "finished"
end

@testset "a data folder that the old recorder wrote" begin
    # Review Focus 1 -
    root = recorder_root()
    dir = joinpath(root, "data")
    mkpath(joinpath(dir, "state"))
    mkpath(joinpath(dir, "matched"))
    write(joinpath(dir, "state", "position.txt"), "77\n")
    write(joinpath(dir, "state", "recorder.pid"), "99999999\n")
    old_line = JSON.json((received_at = "2026-11-30T12:00:00.000Z", feed_time = "2026-11-30T12:00:00.000000Z",
        witnessed_at = "2026-11-30T12:00:00.000000Z", created_at = "2026-11-30T11:59:59Z", operation = "create",
        uri = "at://did:plc:test/app.bsky.feed.post/post1", change_id = "at://did:plc:test/app.bsky.feed.post/post1|create|rev70",
        seq = 70, filter_version = "abc123abc123", matched_keywords = ["nfl"], matched_in = ["text"], event = jetstream_event(70)))
    write(joinpath(dir, "matched", "posts-2026-11-30.jsonl"), old_line * "\n")
    write(joinpath(dir, "state", "heartbeat.json"), JSON.json(Dict("state" => "connected", "unix" => time() - 900,
        "last_event_unix" => time() - 900, "pid" => 99999999)))
    result = run_recorder(root, Any[[jetstream_message(78; operation = "update", text = "lunch")]])
    @test result.failure === nothing
    @test cursor_of(result.urls[1]) == 77
    @test [entry["seq"] for entry in saved_entries(dir)] == [70, 78]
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
        kill(holder, Base.SIGKILL)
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
    # finished: a timed run reached its end -
    timed = run_recorder(recorder_root(), Any[:pings]; duration_seconds = 0.3)
    @test heartbeat(timed.data_dir)["state"] == "finished"
    @test occursin("Recorder finished.", log_text(timed.data_dir))

    # stopped: stop! was called -
    stopped = run_recorder(recorder_root(), Any[])
    @test heartbeat(stopped.data_dir)["state"] == "stopped"
    @test occursin("Stopped.", log_text(stopped.data_dir))

    # halted: the disk is nearly full -
    halted = run_recorder(recorder_root(), Any[]; free_space = _ -> 1e9)
    @test heartbeat(halted.data_dir)["state"] == "halted"
    @test occursin("Free some space", heartbeat(halted.data_dir)["reason"])
    @test occursin("Halted:", log_text(halted.data_dir))

    # crashed: a save failed -
    root = recorder_root()
    mkpath(joinpath(root, "data"))
    write(joinpath(root, "data", "matched"), "in the way")
    crashed = run_recorder(root, Any[[jetstream_message(10)]])
    @test heartbeat(crashed.data_dir)["state"] == "crashed"
    @test occursin("Crashed", heartbeat(crashed.data_dir)["reason"])
end

@testset "watchdog" begin
    dir = mktempdir()
    now_unix = 1_000_000.0
    write_beat(text) = BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir), text)
    beat(fields...) = begin
        write_beat(JSON.json(Dict{String,Any}(fields...)) * "\n")
        check_recorder(dir; now_unix = now_unix)
    end

    @test !check_recorder(dir; now_unix = now_unix)[1]     # no heartbeat file yet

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
    BlueskySDK._append_line(joinpath(dir, "logs", "recorder.log"), "2026-12-07T10:00:00.000Z WARN Possible gap: test")
    _, lines = beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1)
    @test any(line -> occursin("Possible gap: test", line), lines)

    # Codex 11: the position has not moved for 900 seconds, while messages still arrive -
    healthy, lines = beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1,
        "last_advance_unix" => now_unix - 900)
    @test healthy == false
    @test any(line -> occursin("position", line), lines)
    @test beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1,
        "last_advance_unix" => now_unix - 2)[1]
    # a run whose position never moved, for longer than the limit -
    @test !beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1,
        "last_advance_unix" => nothing, "uptime_seconds" => 1000.0)[1]

    # Codex 21: a heartbeat that the recorder never writes -
    healthy, lines = beat("state" => "bogus", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1)
    @test healthy == false
    @test any(line -> occursin("bogus", line), lines)
    healthy, lines = beat("state" => "connected", "unix" => "x", "last_event_unix" => now_unix - 1)
    @test healthy == false
    @test any(line -> occursin("unix", line), lines)
    write_beat("[1, 2, 3]\n")
    healthy, lines = check_recorder(dir; now_unix = now_unix)
    @test healthy == false
    @test any(line -> occursin("JSON object", line), lines)
    write_beat("{not json\n")
    @test check_recorder(dir; now_unix = now_unix)[1] == false

    # Review Focus 1: a heartbeat of the old recorder, with no last_advance_unix -
    @test !beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 900, "pid" => 99999999)[1]
    @test beat("state" => "connected", "unix" => now_unix - 5, "last_event_unix" => now_unix - 1, "pid" => 99999999)[1]
end

@testset "the health check reads only the end of the log" begin
    # Codex 24 -
    dir = mktempdir()
    mkpath(joinpath(dir, "logs"))
    path = joinpath(dir, "logs", "recorder.log")
    open(path, "w") do io
        println(io, "2026-12-07T10:00:00.000Z WARN Early warning")
        filler = "2026-12-07T10:00:01.000Z INFO " * "x"^90
        while (position(io) < 1_000_000)
            println(io, filler)
        end
        println(io, "2026-12-07T11:00:00.000Z WARN Late warning")
    end
    @test filesize(path) > 1_000_000
    found = BlueskySDK._recent_problems(dir)
    @test any(line -> occursin("Late warning", line), found)
    @test !any(line -> occursin("Early warning", line), found)
end

# the findings of the Codex review of 2026-12-16 (docs/superpowers/reviews/2026-12-16-codex-review-recorder.md) -

@testset "a deletion of a post that the gap filler saved since the last read" begin
    # finding 1 -
    dir = mktempdir()
    saved = BlueskySDK._open_saved_posts(dir)
    mkpath(joinpath(dir, "backfill"))
    write(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"),
        JSON.json(Dict("source" => "search", "uri" => "at://did:plc:test/app.bsky.feed.post/late", "cid" => "c1")) * "\n")
    deletion = jetstream_event(101; rkey = "late", operation = "delete")
    @test BlueskySDK._process_event!(saved, dir, FILTERS, deletion, NOON) == :saved
    @test [entry["operation"] for entry in saved_entries(dir)] == ["delete"]
end

@testset "a refused resume keeps the saved position until the gap is written" begin
    # finding 2: a folder in the way of state/gaps.jsonl makes the gap fail -
    root = recorder_root()
    dir = joinpath(root, "data")
    BlueskySDK._save_position!(dir, 77)
    mkpath(joinpath(dir, "state", "gaps.jsonl"))
    result = run_recorder(root, Any[400, 400, 400, [jetstream_message(900)]])
    @test result.failure isa Exception
    @test BlueskySDK._load_position(dir) == 77
    @test isfile(BlueskySDK._position_path(dir) * ".rejected") == false
end

@testset "a gap starts at the feed time of the last event before it" begin
    # finding 4 -
    early = jetstream_event(10)
    early["time"] = "2026-12-07T06:00:00.000000Z"
    late = jetstream_event(500; rkey = "z")
    late["time"] = "2026-12-07T07:00:00.000000Z"
    result = run_recorder(recorder_root(), Any[[jetstream_payload_message(early)], [jetstream_payload_message(late)]];
        clock = () -> DateTime(2026, 12, 7, 12))
    gaps = [JSON.parse(line) for line in readlines(joinpath(result.data_dir, "state", "gaps.jsonl"))]
    @test length(gaps) == 1
    @test gaps[1]["last_collection"] == "2026-12-07T06:00:00.000Z"
    # the saved position keeps the feed time of its event -
    @test strip(read(joinpath(result.data_dir, "state", "last_collection.txt"), String)) == "2026-12-07T07:00:00.000Z"
end

@testset "the first event keeps its retry point when the space check halts" begin
    # finding 9: the space check at the start passes, and the check at the first event halts -
    space_calls = Ref(0)
    free_space = function (_)
        space_calls[] += 1
        if (space_calls[] == 1)
            return 100e9
        end
        return 1e9
    end
    clock_calls = Ref(0)
    clock = function ()
        clock_calls[] += 1
        return DateTime(2026, 12, 7, 12) + Second(10 * clock_calls[])
    end
    result = run_recorder(recorder_root(), Any[[jetstream_message(10)]]; free_space = free_space,
        clock = clock, pause = (recorder, seconds) -> sleep(seconds))
    @test result.failure isa BlueskyRecorderHalt
    @test BlueskySDK._load_pending_start(result.data_dir) == 10
end

@testset "the exit function saves the position" begin
    # finding 11 -
    fake = FakeJetstream(Any[[jetstream_message(10), jetstream_message(11; rkey = "b")]])
    server, address = start_jetstream(fake)
    recorder = connect_recorder(recorder_root(); client = test_client("http://127.0.0.1:1"; jetstream_url = address))
    recorder.pause = _quick_pause
    recorder.save_seconds = 3600.0
    task = @async quietly(() -> record!(recorder))
    @test wait_until(() -> isnothing(recorder.stream) == false && recorder.stream.cursor == 11)
    BlueskySDK._stop_at_exit!(recorder)
    dir = recorder.settings.data_dir
    @test BlueskySDK._load_position(dir) == 11
    @test heartbeat(dir)["state"] == "stopped"
    quietly(() -> stop!(recorder.stream))
    close(recorder.beat_timer)
    close(server)
end

@testset "a log that cannot be read does not hide the heartbeat" begin
    # finding 14 -
    dir = mktempdir()
    now_unix = 1_000_000.0
    BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir),
        JSON.json(Dict("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")) * "\n")
    path = joinpath(dir, "logs", "recorder.log")
    BlueskySDK._append_line(path, "2026-12-07T10:00:00.000Z WARN Possible gap: test")
    chmod(path, 0o000)
    try
        healthy, lines = check_recorder(dir; now_unix = now_unix)
        @test healthy == false
        @test any(line -> occursin("Disk is full.", line), lines)
        @test any(line -> occursin("could not be read", line), lines)
    finally
        chmod(path, 0o644)
    end
end

@testset "a recorder that is still reading its saved posts is not quiet" begin
    # finding 16: no position yet, ten minutes after the start -
    dir = mktempdir()
    now_unix = 1_000_000.0
    BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir), JSON.json(Dict("state" => "starting",
        "unix" => now_unix - 5, "uptime_seconds" => 600.0, "last_advance_unix" => nothing)) * "\n")
    @test check_recorder(dir; now_unix = now_unix)[1] == true

    # the reading of a large folder lets the heartbeat task run -
    mkpath(joinpath(dir, "matched"))
    line = JSON.json(Dict("uri" => "at://did:plc:test/app.bsky.feed.post/x", "change_id" => "x|create|1", "seq" => 1)) * "\n"
    write(joinpath(dir, "matched", "posts-2026-12-07.jsonl"), repeat(line, 50_000))
    ticks = Ref(0)
    timer = Timer(t -> ticks[] += 1, 0.001; interval = 0.001)
    BlueskySDK._open_saved_posts(dir)
    close(timer)
    @test ticks[] > 0
end

@testset "a lock file from an earlier name of this computer does not keep a free folder" begin
    # finding 18 -
    dir = mktempdir()
    mkpath(joinpath(dir, "state"))
    write(joinpath(dir, "state", "recorder.pid"), "99999999 an-earlier-name-of-this-mac\n")
    lock = BlueskySDK._claim_lock!(dir)
    @test occursin(string(getpid()), read(joinpath(dir, "state", "recorder.pid"), String))
    BlueskySDK._release_lock!(lock)

    # the lock file of the old recorder, naming a running process, still keeps the folder -
    write(joinpath(dir, "state", "recorder.pid"), "$(getpid())\n")
    @test_throws BlueskyRecorderHalt BlueskySDK._claim_lock!(dir)
    rm(joinpath(dir, "state", "recorder.pid"))
end
