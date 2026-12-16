# Tests of the gap filler. Bluesky's search is a route of the local server of
# test/server.jl, which answers with made-up post views, so no test connects to
# Bluesky.
using Test, Dates, HTTP, JSON

# the script runs its command only when Julia was started with the script; the
# tests load the file into this module inside a test set -
module BackfillScript end

# the 13 fields of a line of backfill/, in their order -
const BACKFILL_FIELDS = ["source", "searched_at", "query", "window_start", "window_stop", "uri", "cid",
    "created_at", "indexed_at", "filter_version", "matched_keywords", "matched_in", "post"]

"""
    search_client(base_url::String) -> BlueskyClient

A test client with an account, which signs in at the fake session routes.
"""
search_client(base_url::String) = test_client(base_url; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop")

"""
    post_view(rkey; text = "NFL tonight", cid = "cid-\$(rkey)", indexed_at = "2026-12-07T06:30:00.000Z", record = nothing) -> Dict{String,Any}

A made-up post view, as `app.bsky.feed.searchPosts` returns it, of the post
`rkey` by `did:plc:test`. The record holds `text`, unless `record` is given.
"""
function post_view(rkey; text = "NFL tonight", cid = "cid-$(rkey)", indexed_at = "2026-12-07T06:30:00.000Z",
    record = nothing)::Dict{String,Any}

    if (isnothing(record) == true)
        record = Dict{String,Any}("\$type" => "app.bsky.feed.post", "text" => text, "createdAt" => "2026-12-07T06:29:59.000Z")
    end

    return Dict{String,Any}("uri" => "at://did:plc:test/app.bsky.feed.post/$(rkey)", "cid" => cid,
        "author" => Dict{String,Any}("did" => "did:plc:test", "handle" => "someone.test"),
        "record" => record, "indexedAt" => indexed_at, "likeCount" => 0)
end

"""
    search_server(answer::Function) -> NamedTuple

Start the local server with the session routes and a route of
`app.bsky.feed.searchPosts` that calls `answer(query)` with the parameters of
each request, and answers with the status and the body that `answer` returns.

### Returns
- `NamedTuple` with `server`, `client`, and `requests`, the parameters of each search.
"""
function search_server(answer::Function)::NamedTuple

    requests = Dict{String,String}[]
    routes = fake_session_routes()
    routes["app.bsky.feed.searchPosts"] = function (request)
        query = HTTP.queryparams(HTTP.URI(request.target))
        push!(requests, query)
        status, body = answer(query)
        return HTTP.Response(status, ["Content-Type" => "application/json"], body)
    end
    server, base_url = start_server(xrpc_responder(routes = routes))

    return (server = server, client = search_client(base_url), requests = requests)
end

"""
    search_page(posts; hits = length(posts), cursor = nothing) -> Tuple{Int,String}

The answer of the search route: status `200` and one page of `posts`.
"""
function search_page(posts; hits = length(posts), cursor = nothing)::Tuple{Int,String}

    body = Dict{String,Any}("posts" => posts, "hitsTotal" => hits)
    if (isnothing(cursor) == false)
        body["cursor"] = cursor
    end

    return (200, JSON.json(body))
end

"""
    filler(; keywords = ["nfl"]) -> BlueskyRecorder

A recorder of a new root folder with `keywords`, whose disk always has room.
"""
function filler(; keywords = ["nfl"])::BlueskyRecorder

    recorder = connect_recorder(recorder_root(; keywords = keywords))
    recorder.free_space = _ -> 100e9

    return recorder
end

"""
    jsonl(path::String) -> Vector{Any}

The parsed lines of the file `path`, or an empty list when there is no file.
"""
function jsonl(path::String)::Vector{Any}

    if (isfile(path) == false)
        return Any[]
    end

    return [JSON.parse(line) for line in readlines(path) if isempty(strip(line)) == false]
end

"""
    output_of(action::Function) -> Tuple{Any,String}

Call `action` and return its result with what it printed.
"""
function output_of(action::Function)::Tuple{Any,String}

    path = tempname()
    result = nothing
    open(path, "w") do io
        redirect_stdout(io) do
            result = action()
        end
    end

    return (result, read(path, String))
end

const WINDOW_START = DateTime(2026, 12, 7, 6)
const WINDOW_STOP = DateTime(2026, 12, 7, 7)

@testset "the windows and the query" begin
    windows = BlueskySDK._hour_windows(DateTime(2026, 12, 7, 6, 20), DateTime(2026, 12, 7, 8, 5))
    @test windows == [(DateTime(2026, 12, 7, 6), DateTime(2026, 12, 7, 7)),
        (DateTime(2026, 12, 7, 7), DateTime(2026, 12, 7, 8)), (DateTime(2026, 12, 7, 8), DateTime(2026, 12, 7, 9))]
    @test BlueskySDK._hour_windows(WINDOW_START, WINDOW_STOP) == [(WINDOW_START, WINDOW_STOP)]
    @test BlueskySDK._search_query("nfl") == "nfl"
    @test BlueskySDK._search_query("federal reserve") == "\"federal reserve\""

    # a stop that is not after the start, and a stop in the future -
    recorder = filler()
    @test_throws ArgumentError backfill!(recorder, search_client("http://127.0.0.1:1"); start = WINDOW_STOP, stop = WINDOW_START)
    @test_throws ArgumentError backfill!(recorder, search_client("http://127.0.0.1:1");
        start = WINDOW_START, stop = now(UTC) + Hour(2))
end

@testset "search results go through the recorder's matching, and the two skips" begin
    recorder = filler()
    dir = recorder.settings.data_dir

    # C has a create line in matched/; D is in backfill/ with the same cid -
    mkpath(joinpath(dir, "matched"))
    write(joinpath(dir, "matched", "posts-2026-12-07.jsonl"),
        JSON.json(Dict("operation" => "create", "uri" => "at://did:plc:test/app.bsky.feed.post/C", "seq" => 5)) * "\n")
    matched_before = read(joinpath(dir, "matched", "posts-2026-12-07.jsonl"))
    mkpath(joinpath(dir, "backfill"))
    write(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"),
        JSON.json(Dict("source" => "search", "uri" => "at://did:plc:test/app.bsky.feed.post/D", "cid" => "cid-D")) * "\n")

    posts = [post_view("A"), post_view("B"; text = "NFLX earnings"), post_view("C"), post_view("D"),
        post_view("D"; cid = "cid-D2")]
    fake = search_server(query -> search_page(posts))
    lines = try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))[1]
    finally
        close(fake.server)
    end

    # only A and the new version of D are saved -
    saved = jsonl(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"))[2:end]
    @test [(line["uri"], line["cid"]) for line in saved] ==
        [("at://did:plc:test/app.bsky.feed.post/A", "cid-A"), ("at://did:plc:test/app.bsky.feed.post/D", "cid-D2")]
    text = readlines(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"))[2]
    @test length(JSON.parse(text)) == 13
    @test findall(key -> occursin("\"$(key)\":", text), BACKFILL_FIELDS) == collect(1:13)
    @test issorted([findfirst("\"$(key)\":", text)[1] for key in BACKFILL_FIELDS])
    @test all(line -> line["source"] == "search" && line["query"] == "nfl", saved)
    @test saved[1]["matched_keywords"] == ["nfl"]
    @test saved[1]["matched_in"] == ["text"]
    @test saved[1]["window_start"] == "2026-12-07T06:00:00.000Z"
    @test saved[1]["window_stop"] == "2026-12-07T07:00:00.000Z"
    @test saved[1]["indexed_at"] == "2026-12-07T06:30:00.000Z"
    @test saved[1]["created_at"] == "2026-12-07T06:29:59.000Z"
    @test saved[1]["filter_version"] == recorder.filters.version
    @test saved[1]["post"]["likeCount"] == 0

    # the request -
    @test length(fake.requests) == 1
    request = fake.requests[1]
    @test request["q"] == "nfl"
    @test request["sort"] == "latest"
    @test request["since"] == "2026-12-07T06:00:00.000Z"
    @test request["until"] == "2026-12-07T07:00:00.000Z"
    @test request["limit"] == "100"

    # the window's line -
    windows = jsonl(joinpath(dir, "state", "backfill.jsonl"))
    @test length(windows) == 1
    @test lines == windows
    @test windows[1]["window_start"] == "2026-12-07T06:00:00.000Z"
    @test windows[1]["filter_version"] == recorder.filters.version
    search = windows[1]["searches"][1]
    @test search["keyword"] == "nfl"
    @test search["query"] == "nfl"
    @test search["pages"] == 1
    @test search["posts"] == 5
    @test search["saved"] == 2
    @test search["hitsTotal"] == 5
    @test search["capped"] == false

    # the gap filler only reads matched/ -
    @test read(joinpath(dir, "matched", "posts-2026-12-07.jsonl")) == matched_before
end

@testset "the page cap" begin
    recorder = filler()
    count = Ref(0)
    answer = function (_)
        count[] += 1
        return search_page([post_view("P$(count[])")]; hits = 1234, cursor = "page-$(count[])")
    end
    fake = search_server(answer)
    lines = try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP, max_pages = 2))[1]
    finally
        close(fake.server)
    end
    @test length(fake.requests) == 2
    @test fake.requests[2]["cursor"] == "page-1"
    search = lines[1]["searches"][1]
    @test search["pages"] == 2
    @test search["capped"] == true
    @test search["hitsTotal"] == 1234
end

@testset "the separate lock" begin
    recorder = filler()
    dir = recorder.settings.data_dir
    fake = search_server(query -> search_page([post_view("A")]))
    try
        # the recorder's lock does not stop the gap filler -
        held = BlueskySDK._claim_lock!(dir)
        try
            lines = output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))[1]
            @test length(lines) == 1
        finally
            BlueskySDK._release_lock!(held)
        end

        # a second gap filler stops -
        holder = hold_lock(dir; name = "backfill")
        try
            halt = try
                backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP)
                nothing
            catch caught
                caught
            end
            @test halt isa BlueskyRecorderHalt
            @test halt.retry == true
        finally
            kill(holder, Base.SIGKILL)
            wait(holder)
        end
    finally
        close(fake.server)
    end
end

@testset "each gap is filled once" begin
    recorder = filler()
    dir = recorder.settings.data_dir
    BlueskySDK._note_gap!(dir, Dict{String,Any}("recorded_at" => "2026-12-07T07:10:05.000Z", "reason" => "possible gap",
        "last_position" => 10, "last_collection" => "2026-12-07T06:20:00.000Z", "next_position" => 500,
        "next_feed_time" => "2026-12-07T07:10:00.123456Z"))
    BlueskySDK._note_gap!(dir, Dict{String,Any}("recorded_at" => "2026-12-05T10:00:05.000Z", "reason" => "refused resume",
        "last_position" => 3, "last_collection" => nothing, "next_position" => 900,
        "next_feed_time" => "2026-12-05T10:00:00.000000Z"))
    fake = search_server(query -> search_page([post_view("A")]))
    try
        lines, text = output_of(() -> backfill_gaps!(recorder, fake.client))
        @test [request["since"] for request in fake.requests] == ["2026-12-07T06:00:00.000Z", "2026-12-07T07:00:00.000Z"]
        @test length(lines) == 2
        @test occursin("2026-12-05T10:00:05.000Z", text)
        @test occursin("julia --project=. --startup-file=no scripts/backfill.jl", text)

        # a second call searches nothing -
        lines, text = output_of(() -> backfill_gaps!(recorder, fake.client))
        @test isempty(lines)
        @test length(fake.requests) == 2
    finally
        close(fake.server)
    end
end

@testset "a run that stops partway keeps what it saved" begin
    # Review Focus 3 -
    recorder = filler(; keywords = ["nfl", "federal reserve"])
    dir = recorder.settings.data_dir
    failing = Ref(true)
    answer = function (query)
        if (query["q"] == "nfl")
            return search_page([post_view("A")])
        end
        if (failing[] == true)
            return (500, JSON.json(Dict("error" => "InternalServerError", "message" => "Internal Server Error")))
        end
        return search_page([post_view("F"; text = "The Federal Reserve met today")])
    end
    fake = search_server(answer)
    try
        failure = try
            quietly(() -> output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP)))
            nothing
        catch caught
            caught
        end
        @test failure isa BlueskyError
        @test [line["uri"] for line in jsonl(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"))] ==
            ["at://did:plc:test/app.bsky.feed.post/A"]
        @test isempty(jsonl(joinpath(dir, "state", "backfill.jsonl")))

        # the next run saves only the new post, and records the window -
        failing[] = false
        lines = output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))[1]
        @test [line["uri"] for line in jsonl(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"))] ==
            ["at://did:plc:test/app.bsky.feed.post/A", "at://did:plc:test/app.bsky.feed.post/F"]
        @test length(jsonl(joinpath(dir, "state", "backfill.jsonl"))) == 1
        @test [search["saved"] for search in lines[1]["searches"]] == [0, 1]
    finally
        close(fake.server)
    end
end

@testset "search results with unusual posts" begin
    # Review Focus 4 -
    recorder = filler()
    dir = recorder.settings.data_dir
    no_text = Dict{String,Any}("\$type" => "app.bsky.feed.post", "createdAt" => "2026-12-07T06:29:59.000Z")
    number_text = Dict{String,Any}("\$type" => "app.bsky.feed.post", "text" => 5, "createdAt" => "2026-12-07T06:29:59.000Z")
    image_only = Dict{String,Any}("\$type" => "app.bsky.feed.post", "text" => "", "createdAt" => "2026-12-07T06:29:59.000Z",
        "embed" => Dict{String,Any}("\$type" => "app.bsky.embed.images",
            "images" => [Dict{String,Any}("alt" => "nfl", "image" => Dict{String,Any}())]))
    posts = [post_view("N1"; record = no_text), post_view("N2"; record = number_text), post_view("N3"; record = image_only),
        post_view("N4"; text = "nfl", indexed_at = "2026-12-06T22:30:00-08:00")]
    fake = search_server(query -> search_page(posts))
    try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))
    finally
        close(fake.server)
    end
    @test [line["uri"] for line in jsonl(joinpath(dir, "backfill", "posts-2026-12-07.jsonl"))] ==
        ["at://did:plc:test/app.bsky.feed.post/N4"]
    @test isfile(joinpath(dir, "backfill", "posts-2026-12-06.jsonl")) == false
end

@testset "the script's arguments" begin
    Base.include(BackfillScript, joinpath(@__DIR__, "..", "scripts", "backfill.jl"))
    root = recorder_root()
    client = search_client("http://127.0.0.1:1")
    for arguments in [["2026-12-07T06:00:00Z"], ["2026-12-07T06:00:00", "2026-12-07T07:00:00Z"], ["--all"]]
        code, text = output_of(() -> Base.invokelatest(BackfillScript.main, root, arguments; client = client))
        @test code == 2
        @test occursin("julia --project=. --startup-file=no scripts/backfill.jl", text)
    end
end

# the findings of the Codex review of 2026-12-16 (docs/superpowers/reviews/2026-12-16-codex-review-recorder.md) -

"""
    gap_line(last_collection, next_feed_time) -> Dict{String,Any}

A gap of `state/gaps.jsonl` from `last_collection` to `next_feed_time`.
"""
gap_line(last_collection, next_feed_time) = Dict{String,Any}("recorded_at" => next_feed_time,
    "reason" => "possible gap", "last_position" => 10, "last_collection" => last_collection,
    "next_position" => 500, "next_feed_time" => next_feed_time)

@testset "an hour that has not ended is searched but not recorded as filled" begin
    # finding 5 -
    recorder = filler()
    dir = recorder.settings.data_dir
    recorder.clock = () -> DateTime(2026, 12, 7, 6, 20)
    BlueskySDK._note_gap!(dir, gap_line("2026-12-07T05:30:00.000Z", "2026-12-07T06:15:00.000000Z"))
    fake = search_server(query -> search_page([post_view("A")]))
    try
        lines = output_of(() -> backfill_gaps!(recorder, fake.client))[1]
        @test [line["window_start"] for line in lines] == ["2026-12-07T05:00:00.000Z"]
        @test length(fake.requests) == 2

        # once the hour has ended, a later gap inside the hour is searched -
        recorder.clock = () -> DateTime(2026, 12, 7, 7, 30)
        BlueskySDK._note_gap!(dir, gap_line("2026-12-07T06:45:00.000Z", "2026-12-07T06:50:00.000000Z"))
        lines = output_of(() -> backfill_gaps!(recorder, fake.client))[1]
        @test [line["window_start"] for line in lines] == ["2026-12-07T06:00:00.000Z"]
        @test length(fake.requests) == 3
    finally
        close(fake.server)
    end
end

@testset "a post that the live feed saves during a search is not saved again" begin
    # finding 6: the recorder saves the post while the search runs -
    recorder = filler()
    dir = recorder.settings.data_dir
    uri = "at://did:plc:test/app.bsky.feed.post/L"
    answer = function (query)
        BlueskySDK._append_line(joinpath(dir, "matched", "posts-2026-12-07.jsonl"), JSON.json(Dict("uri" => uri,
            "operation" => "create", "change_id" => "$(uri)|create|r1", "seq" => 5)))
        return search_page([post_view("L")])
    end
    fake = search_server(answer)
    try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))
        @test isempty(jsonl(joinpath(dir, "backfill", "posts-2026-12-07.jsonl")))
    finally
        close(fake.server)
    end
end

@testset "a line that a crash left without its line break is not saved twice" begin
    # finding 7 -
    recorder = filler()
    dir = recorder.settings.data_dir
    fake = search_server(query -> search_page([post_view("A")]))
    try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))
        path = joinpath(dir, "backfill", "posts-2026-12-07.jsonl")
        write(path, chopsuffix(read(path, String), "\n"))
        rm(joinpath(dir, "state", "backfill.jsonl"))
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))
        @test length(jsonl(path)) == 1
        @test endswith(read(path, String), "\n")
    finally
        close(fake.server)
    end
end

@testset "a search answer without posts, and a cursor that comes back, end the run" begin
    # finding 8 -
    recorder = filler()
    dir = recorder.settings.data_dir
    run_of(fake) = try
        output_of(() -> backfill!(recorder, fake.client; start = WINDOW_START, stop = WINDOW_STOP))
        nothing
    catch caught
        caught
    end

    fake = search_server(query -> (200, JSON.json(Dict("error" => "Oops"))))
    try
        @test run_of(fake) isa ErrorException
        @test isempty(jsonl(joinpath(dir, "state", "backfill.jsonl")))
    finally
        close(fake.server)
    end

    # the cursors A, then B, then A again -
    next_cursor = Dict("" => "A", "A" => "B", "B" => "A")
    answer = query -> search_page([post_view("P" * get(query, "cursor", ""))]; cursor = next_cursor[get(query, "cursor", "")])
    fake = search_server(answer)
    try
        failure = run_of(fake)
        @test failure isa ErrorException
        @test occursin("cursor", failure.msg)
        @test length(fake.requests) == 3
        @test isempty(jsonl(joinpath(dir, "state", "backfill.jsonl")))
    finally
        close(fake.server)
    end
end

@testset "the gap filler reads the saved files only when an hour needs a search" begin
    # finding 17: a file that cannot be read shows whether matched/ was read -
    recorder = filler()
    dir = recorder.settings.data_dir
    path = joinpath(dir, "matched", "posts-2026-12-07.jsonl")
    BlueskySDK._append_line(path, "{}")
    chmod(path, 0o000)
    try
        lines = output_of(() -> backfill_gaps!(recorder, search_client("http://127.0.0.1:1")))[1]
        @test isempty(lines)
    finally
        chmod(path, 0o644)
    end
end
