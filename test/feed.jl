# =============================================================================
# BlueskySDK | the tests of the feed models
# =============================================================================
using BlueskySDK
using DataFrames
using Dates
import HTTP
import JSON

const AUTHOR_FEED = MyBlueskyFeedGetAuthorFeedEndpointModel;

"""
    thrown(action::Function) -> Any

The exception that `action()` throws, or `nothing` when `action()` returns.
"""
function thrown(action::Function)
    try
        action();
    catch exception
        return exception;
    end
    return nothing;
end

@testset "build checks the data" begin
    model = build(AUTHOR_FEED, (actor = "bsky.app", limit = 3));
    @test model.actor == "bsky.app"
    @test model.limit == 3
    @test model.cursor === nothing
    @test model.filter === nothing
    @test model.includePins === nothing
    bad_data = [(actor = "bsky.app", limt = 3), (limit = 3,), (actor = "bsky.app", limit = 101),
        (actor = "bsky.app", limit = 0), (actor = "bsky.app", limit = "3"),
        (actor = "bsky.app", filter = "posts_with_everything")];
    bad_keys = ["limt", "actor", "limit", "limit", "limit", "filter"];
    for (data, key) ∈ zip(bad_data, bad_keys)
        failure = thrown(() -> build(AUTHOR_FEED, data));
        @test failure isa ArgumentError
        @test occursin("MyBlueskyFeedGetAuthorFeedEndpointModel", failure.msg)
        @test occursin(key, failure.msg)
    end
    failure = thrown(() -> build(AUTHOR_FEED, (actor = "bsky.app", filter = "posts_with_everything")));
    for value ∈ ["posts_with_replies", "posts_and_replies_only", "posts_no_replies", "posts_with_media",
        "posts_and_author_threads", "posts_with_video"]
        @test occursin(value, failure.msg)
    end
end

@testset "url" begin
    client = test_client("http://127.0.0.1:1");
    model = build(AUTHOR_FEED, (actor = "bsky.app", limit = 3, includePins = true));
    @test url(client, model) == "http://127.0.0.1:1/xrpc/app.bsky.feed.getAuthorFeed?actor=bsky.app&limit=3&includePins=true"
    @test startswith(url(client, model; host = "https://example.test"), "https://example.test/xrpc/app.bsky.feed.getAuthorFeed?")
    @test thrown(() -> url(client, AUTHOR_FEED())) isa ArgumentError
end

@testset "the query string" begin
    pairs = ["q" => "\"federal reserve\" café:x", "uris" => ["at://a", "at://b"], "since" => nothing];
    @test BlueskySDK._query_string(pairs) == "q=%22federal%20reserve%22%20caf%C3%A9%3Ax&uris=at%3A%2F%2Fa&uris=at%3A%2F%2Fb"
    @test BlueskySDK._query_string(Pair{String,Any}["a" => false, "b" => 7]) == "a=false&b=7"
end

@testset "one page" begin
    server, base_url = start_server(xrpc_responder());
    try
        first_page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.json")));
        table = api(test_client(base_url), build(AUTHOR_FEED, (actor = "user1.test", limit = 3)));
        @test nrow(table) == 3
        @test names(table) == BLUESKY_FEED_COLUMNS
        @test eltype(table.indexedAt) == Union{Missing,DateTime}
        @test eltype(table.record_createdAt) == Union{Missing,DateTime}
        @test metadata(table, "next_cursor") == first_page["cursor"]
        @test table.uri[1] == first_page["feed"][1]["post"]["uri"]
        @test table.author_handle[1] == first_page["feed"][1]["post"]["author"]["handle"]
        @test table.record_text[1] == first_page["feed"][1]["post"]["record"]["text"]
    finally
        close(server);
    end
end

@testset "two pages" begin
    server, base_url = start_server(xrpc_responder());
    try
        second_page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.page2.json")));
        model = build(AUTHOR_FEED, (actor = "user1.test", limit = 3));
        table = api(test_client(base_url), model; max_pages = 2);
        @test nrow(table) == 6
        @test metadata(table, "next_cursor") == second_page["cursor"]
    finally
        close(server);
    end

    # a second page without a cursor is the last page -
    function last_page(request::HTTP.Request)::HTTP.Response
        query = HTTP.queryparams(HTTP.URI(request.target));
        if (haskey(query, "cursor") == false)
            return HTTP.Response(200, fixture("app.bsky.feed.getAuthorFeed.json"));
        end
        page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.page2.json")));
        delete!(page, "cursor");
        return HTTP.Response(200, JSON.json(page));
    end
    routes = Dict{String,Function}("app.bsky.feed.getAuthorFeed" => last_page);
    server, base_url = start_server(xrpc_responder(routes = routes));
    try
        model = build(AUTHOR_FEED, (actor = "user1.test", limit = 3));
        table = api(test_client(base_url), model; max_pages = nothing);
        @test nrow(table) == 6
        @test metadata(table, "next_cursor") === nothing
    finally
        close(server);
    end
end

@testset "a repeated cursor" begin
    always_first(request::HTTP.Request) = HTTP.Response(200, fixture("app.bsky.feed.getAuthorFeed.json"));
    routes = Dict{String,Function}("app.bsky.feed.getAuthorFeed" => always_first);
    server, base_url = start_server(xrpc_responder(routes = routes));
    try
        model = build(AUTHOR_FEED, (actor = "user1.test", limit = 3));
        failure = thrown(() -> api(test_client(base_url), model; max_pages = nothing));
        @test failure isa ErrorException
        @test occursin("MyBlueskyFeedGetAuthorFeedEndpointModel", failure.msg)
        @test thrown(() -> api(test_client(base_url), model; max_pages = 0)) isa ArgumentError
    finally
        close(server);
    end
end

@testset "time stamps" begin
    @test BlueskySDK._bluesky_time("2026-12-08T14:59:20.346Z") == DateTime(2026, 12, 8, 14, 59, 20, 346)
    @test BlueskySDK._bluesky_time("2026-12-08T14:59:20.346812Z") == DateTime(2026, 12, 8, 14, 59, 20, 346)
    @test BlueskySDK._bluesky_time("2024-03-12T12:59:07Z") == DateTime(2024, 3, 12, 12, 59, 7)
    @test BlueskySDK._bluesky_time("2026-12-08T09:59:20-05:00") == DateTime(2026, 12, 8, 14, 59, 20)
    @test BlueskySDK._bluesky_time("2026-12-08T14:59:20.3+00:00") == DateTime(2026, 12, 8, 14, 59, 20, 300)
    @test BlueskySDK._bluesky_time("yesterday") === missing
    @test BlueskySDK._bluesky_time("") === missing
    @test BlueskySDK._bluesky_time(nothing) === missing
    @test BlueskySDK._bluesky_time("2026-13-08T14:59:20Z") === missing
    @test BlueskySDK._bluesky_time(42) === missing
end
