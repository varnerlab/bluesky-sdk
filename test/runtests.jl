# Tests for the Bluesky recorder. They use made-up messages and a pretend feed,
# so they do not connect to Bluesky.
#   julia --project=. test/runtests.jl
using Test, Dates, JSON

include(joinpath(@__DIR__, "..", "src", "BlueskyRecorder.jl"))
const R = BlueskyRecorder

const FILTERS = R.Filters([("nfl", " nfl "), ("federal reserve", " federal reserve ")], "testversion1")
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
    found(record) = R.find_matches(record, FILTERS)
    @test found(Dict("text" => "The #NFL!")).keywords == ["nfl"]
    @test found(Dict("text" => "Federal-Reserve meets")).keywords == ["federal reserve"]
    @test isempty(found(Dict("text" => "inflation report")).keywords)
    @test found(Dict("text" => "x", "tags" => ["NFL"])).places == ["tags"]
    card = Dict("external" => Dict("title" => "NFL news", "description" => "d"))
    @test found(Dict("text" => "x", "embed" => card)).places == ["link_title"]
    @test found(Dict("text" => "x", "embed" => Dict("media" => card))).places == ["link_title"]
    @test isempty(found(nothing).keywords)
    @test isempty(found(Dict("text" => 5, "embed" => "odd")).keywords)
end

@testset "filter file" begin
    path = joinpath(mktempdir(), "filters.toml")
    write(path, "keywords = [\"NFL\", \"  \"]\n")
    filters = R.load_filters(path)
    @test filters.keywords == [("NFL", " nfl ")]
    @test length(filters.version) == 12
    write(path, "keywords = []\n")
    @test_throws ErrorException R.load_filters(path)
end

@testset "what gets saved" begin
    dir = mktempdir()
    store = R.open_store(dir, FILTERS)
    handle(text) = R.handle_message!(store, text, NOON)[1]

    @test handle(message(1)) == :saved
    @test handle(message(1)) == :duplicate
    @test handle(message(2; rkey = "other", text = "lunch")) == :not_matched
    # An edit that no longer matches is still recorded for a saved post.
    @test handle(message(3; operation = "update", text = "never mind")) == :saved
    @test handle(message(4; operation = "delete")) == :saved
    # A delete or edit of a post we never saved.
    @test handle(message(5; operation = "delete", rkey = "unknown")) == :not_matched
    # An edit that makes an unsaved post match.
    @test handle(message(6; operation = "update", rkey = "late")) == :saved

    entries = saved_entries(dir)
    @test [e["operation"] for e in entries] == ["create", "update", "delete", "update"]
    @test entries[1]["received_at"] == "2026-11-30T12:00:00.000Z"
    @test entries[1]["created_at"] == "2026-11-30T11:59:59Z"
    @test entries[1]["filter_version"] == "testversion1"
    @test entries[1]["event"]["record"]["text"] == "NFL tonight"
    @test entries[3]["created_at"] === nothing
    @test isfile(joinpath(dir, "matched", "posts-2026-11-30.jsonl"))

    # After a restart, the saved files are read again.
    again = R.open_store(dir, FILTERS)
    @test R.handle_message!(again, message(1), NOON)[1] == :duplicate
    @test R.handle_message!(again, message(7; operation = "delete", rkey = "late"), NOON)[1] == :saved
end

@testset "messages we do not understand" begin
    store = R.open_store(mktempdir(), FILTERS)
    for text in ["not json", "[1, 2]", "{\"\$type\": \"error\", \"error\": \"TooOld\"}",
                 message(1; operation = "mystery")]
        status, seq, _, _ = R.handle_message!(store, text, NOON)
        @test status == :unrecognized
        @test seq === nothing
    end
    @test occursin("error=TooOld",
                   R.handle_message!(store, "{\"error\": \"TooOld\"}", NOON)[4])
end

@testset "half-written line" begin
    dir = mktempdir()
    mkpath(joinpath(dir, "matched"))
    path = joinpath(dir, "matched", "posts-2026-11-30.jsonl")
    write(path, "{\"uri\": \"at://half")
    store = R.open_store(dir, FILTERS)
    @test store.damaged_lines == 1
    @test R.handle_message!(store, message(1), NOON)[1] == :saved
    lines = readlines(path)
    @test length(lines) == 2
    @test JSON.parse(lines[2])["seq"] == 1
end

@testset "saved position" begin
    dir = mktempdir()
    @test R.load_position(dir) === nothing
    R.save_position(dir, 123)
    @test R.load_position(dir) == 123
    @test !occursin("cursor=", R.feed_url(nothing))
    @test endswith(R.feed_url(123), "&cursor=123")
    write(R.position_path(dir), "oops")
    @test_throws ErrorException R.load_position(dir)
end

@testset "disk space" begin
    dir = mktempdir()
    @test R.free_bytes(dir) > 0
    settings = (data_dir = dir, warn_free_gb = 10.0, stop_free_gb = 2.0)
    @test R.check_space(settings, _ -> 50e9) === nothing
    R.check_space(settings, _ -> 5e9)
    @test occursin("Disk space is low", read(joinpath(dir, "logs", "recorder.log"), String))
    @test_throws ErrorException R.check_space(settings, _ -> 1e9)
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
        for text in connections[length(urls)]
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
end

@testset "gap is logged" begin
    dir = mktempdir()
    run_pretend(dir, [[message(10)], [message(500; rkey = "z")]])
    @test occursin("Possible gap: asked to resume at 10", log_text(dir))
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
    @test_throws ErrorException run_pretend(dir, [[message(10)]]; free_space = _ -> 1e9)
    @test isempty(saved_entries(dir))
end
