# =============================================================================
# BlueskySDK | the tests of the models that need sign-in
# =============================================================================
using BlueskySDK
using DataFrames
import HTTP
import JSON

"""
    signed_in_test_client(base_url::String) -> BlueskyClient

A test client with a handle and an app password, which signs in at the fake
sign-in routes of `fake_session_routes()`.
"""
signed_in_test_client(base_url::String) = test_client(base_url; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");

@testset "the models that need sign-in" begin
    cases = [
        EndpointCase(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", since = "2026-12-08T14:00:00Z",
            until = "2026-12-08T15:00:00Z", limit = 5), BLUESKY_POST_COLUMNS, 5),
        EndpointCase(MyBlueskyFeedSearchPostsV2EndpointModel, (query = "inflation", limit = 5), BLUESKY_POST_COLUMNS, 5),
        EndpointCase(MyBlueskyFeedGetTimelineEndpointModel, (limit = 3,), BLUESKY_FEED_COLUMNS, 3),
        EndpointCase(MyBlueskyFeedGetActorLikesEndpointModel, (actor = "account.test", limit = 3), BLUESKY_FEED_COLUMNS, 0),
        EndpointCase(MyBlueskyActorGetPreferencesEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyActorGetPreferencesEndpointModel), 1),
        EndpointCase(MyBlueskyNotificationGetPreferencesEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyNotificationGetPreferencesEndpointModel), 1),
        EndpointCase(MyBlueskyNotificationGetUnreadCountEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyNotificationGetUnreadCountEndpointModel), 1),
        EndpointCase(MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel), 1),
        EndpointCase(MyBlueskyAgeassuranceGetStateEndpointModel, (countryCode = "US",),
            BlueskySDK._columns(MyBlueskyAgeassuranceGetStateEndpointModel), 1),
        EndpointCase(MyBlueskyServerCheckAccountStatusEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyServerCheckAccountStatusEndpointModel), 1),
        EndpointCase(MyBlueskyServerDescribeServerEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyServerDescribeServerEndpointModel), 1),
        EndpointCase(MyBlueskyServerGetSessionEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyServerGetSessionEndpointModel), 1),
        EndpointCase(MyBlueskyGraphGetBlocksEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 0),
        EndpointCase(MyBlueskyGraphGetMutesEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 0),
        EndpointCase(MyBlueskyNotificationListActivitySubscriptionsEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 0),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedUsersEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetListBlocksEndpointModel, (limit = 3,), BLUESKY_LIST_COLUMNS, 0),
        EndpointCase(MyBlueskyGraphGetListMutesEndpointModel, (limit = 3,), BLUESKY_LIST_COLUMNS, 0),
        EndpointCase(MyBlueskyNotificationListNotificationsEndpointModel, (limit = 3,), BLUESKY_NOTIFICATION_COLUMNS, 2),
        EndpointCase(MyBlueskyNotificationGetGroupedNotificationsEndpointModel, (limit = 3,),
            BLUESKY_NOTIFICATION_GROUP_COLUMNS, 2),
        EndpointCase(MyBlueskyBookmarkGetBookmarksEndpointModel, (limit = 3,), BLUESKY_BOOKMARK_COLUMNS, 0),
        EndpointCase(MyBlueskyDraftGetDraftsEndpointModel, (limit = 3,), BLUESKY_DRAFT_COLUMNS, 0),
    ];
    @test length(cases) == 23
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_test_client(base_url);
        for case ∈ cases
            @test BlueskySDK._host_kind(case.model) == :account
            check_endpoint(case, client, base_url);
        end
        @test client.sign_ins == 1
    finally
        close(server);
    end
end

@testset "a signed-in model sends the token" begin
    seen = Pair{String,String}[];
    inner = xrpc_responder(routes = fake_session_routes());
    function recording(request::HTTP.Request)::HTTP.Response
        push!(seen, xrpc_method(request) => HTTP.header(request, "Authorization"));
        return inner(request);
    end
    server, base_url = start_server(recording);
    try
        client = signed_in_test_client(base_url);
        api(client, build(MyBlueskyFeedGetTimelineEndpointModel, (limit = 3,)));
        api(client, build(MyBlueskyServerGetSessionEndpointModel, NamedTuple()));
        api(client, build(MyBlueskyActorGetProfileEndpointModel, (actor = "user1.test",)));
        authorizations = Dict(seen);
        @test startswith(authorizations["app.bsky.feed.getTimeline"], "Bearer eyJ")
        @test startswith(authorizations["com.atproto.server.getSession"], "Bearer eyJ")
        @test authorizations["app.bsky.actor.getProfile"] == ""
    finally
        close(server);
    end
end

@testset "search keeps hitsTotal" begin
    expected = JSON.parse(String(fixture("app.bsky.feed.searchPosts.json")))["hitsTotal"];
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_test_client(base_url);
        table = api(client, build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation",)));
        @test metadata(table, "hitsTotal") == expected
    finally
        close(server);
    end
end

@testset "search times" begin
    @test build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", since = "2026-12-08")).since == "2026-12-08"
    @test build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", until = "2026-12-08T14:00:00Z")).until == "2026-12-08T14:00:00Z"
    failure = thrown(() -> build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", since = "last week")));
    @test failure isa ArgumentError
    @test occursin("since", failure.msg)
    failure = thrown(() -> build(MyBlueskyFeedSearchPostsV2EndpointModel, (query = "inflation", until = "2026-13-40")));
    @test failure isa ArgumentError
    @test occursin("until", failure.msg)
end

@testset "the search checks" begin
    failure = thrown(() -> build(MyBlueskyFeedSearchPostsV2EndpointModel, (limit = 5,)));
    @test failure isa ArgumentError
    @test occursin("query", failure.msg)
    @test build(MyBlueskyFeedSearchPostsV2EndpointModel, (hashtags = ["inflation"],)).hashtags == ["inflation"]
    failure = thrown(() -> build(MyBlueskyFeedSearchPostsV2EndpointModel,
        (query = "inflation", excludeReplies = true, repliesOnly = true)));
    @test failure isa ArgumentError
    @test occursin("repliesOnly", failure.msg)
    @test_throws ArgumentError build(MyBlueskyFeedSearchPostsV2EndpointModel, (query = "inflation", sort = "oldest"))
    @test_throws ArgumentError build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", limit = 101))
    @test_throws ArgumentError build(MyBlueskyUnspeccedGetSuggestedUsersEndpointModel, (limit = 51,))
end

@testset "a notification is one row" begin
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_test_client(base_url);
        table = api(client, build(MyBlueskyNotificationListNotificationsEndpointModel, (limit = 3,)));
        @test table.reason == ["follow", "follow"]
        @test table.author_handle == ["user1.test", "user2.test"]
        @test eltype(table.indexedAt) == Union{Missing,DateTime}
        @test table.record[1]["subject"] == "did:plc:account"
        groups = api(client, build(MyBlueskyNotificationGetGroupedNotificationsEndpointModel, (limit = 3,)));
        @test groups.kind == ["followGroup", "followGroup"]
        @test groups.count == [1, 5]
    finally
        close(server);
    end
end

@testset "a bookmark and a draft are rows" begin
    bookmarks = """{"bookmarks": [
        {"subject": {"uri": "at://did:plc:user1/app.bsky.feed.post/3abc", "cid": "bafyone"},
         "createdAt": "2026-12-15T10:00:00.000Z",
         "item": {"\$type": "app.bsky.feed.defs#postView", "uri": "at://did:plc:user1/app.bsky.feed.post/3abc",
                  "cid": "bafyone", "author": {"did": "did:plc:user1", "handle": "user1.test"},
                  "record": {"text": "hello", "createdAt": "2026-12-14T10:00:00.000Z"}, "indexedAt": "2026-12-14T10:00:01.000Z"}},
        {"subject": {"uri": "at://did:plc:user2/app.bsky.feed.post/3def", "cid": "bafytwo"},
         "item": {"\$type": "app.bsky.feed.defs#notFoundPost", "uri": "at://did:plc:user2/app.bsky.feed.post/3def", "notFound": true}}]}""";
    table = process_bookmarks_response_dataframe(MyBlueskyBookmarkGetBookmarksEndpointModel, bookmarks);
    @test names(table) == BLUESKY_BOOKMARK_COLUMNS
    @test table.type == ["post", "notFound"]
    @test table.subject_uri == ["at://did:plc:user1/app.bsky.feed.post/3abc", "at://did:plc:user2/app.bsky.feed.post/3def"]
    @test table.uri[2] == "at://did:plc:user2/app.bsky.feed.post/3def"
    @test isequal(table.record_text, ["hello", missing])
    @test table.createdAt[1] == DateTime(2026, 12, 15, 10, 0, 0)

    drafts = """{"drafts": [{"id": "3abc", "createdAt": "2026-12-15T10:00:00.000Z", "updatedAt": "2026-12-15T11:00:00.000Z",
        "draft": {"posts": [{"text": "a draft"}], "langs": ["en"]}}], "cursor": ""}""";
    table = process_drafts_response_dataframe(MyBlueskyDraftGetDraftsEndpointModel, drafts);
    @test names(table) == BLUESKY_DRAFT_COLUMNS
    @test table.id == ["3abc"]
    @test table.draft_langs[1] == ["en"]
    @test length(table.draft_posts[1]) == 1
    @test table.updatedAt[1] == DateTime(2026, 12, 15, 11, 0, 0)
end

@testset "an empty list of notifications, groups, lists, bookmarks, and drafts" begin
    checks = [
        (process_notifications_response_dataframe, MyBlueskyNotificationListNotificationsEndpointModel,
            """{"notifications": []}""", BLUESKY_NOTIFICATION_COLUMNS),
        (process_notification_groups_response_dataframe, MyBlueskyNotificationGetGroupedNotificationsEndpointModel,
            """{"groups": []}""", BLUESKY_NOTIFICATION_GROUP_COLUMNS),
        (process_lists_response_dataframe, MyBlueskyGraphGetListBlocksEndpointModel, """{"lists": []}""", BLUESKY_LIST_COLUMNS),
        (process_bookmarks_response_dataframe, MyBlueskyBookmarkGetBookmarksEndpointModel,
            """{"bookmarks": []}""", BLUESKY_BOOKMARK_COLUMNS),
        (process_drafts_response_dataframe, MyBlueskyDraftGetDraftsEndpointModel, """{"drafts": []}""", BLUESKY_DRAFT_COLUMNS),
    ];
    for (handler, model, body, columns) ∈ checks
        table = handler(model, body);
        @test nrow(table) == 0
        @test names(table) == columns
    end
end

@testset "an empty cursor ends the pages" begin
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_test_client(base_url);
        table = api(client, build(MyBlueskyDraftGetDraftsEndpointModel, (limit = 3,)); max_pages = 3);
        @test nrow(table) == 0
        @test isnothing(metadata(table, "next_cursor"))
    finally
        close(server);
    end
end
