# =============================================================================
# BlueskySDK | the tests of the graph, unspecced, and labeler models
# =============================================================================
using BlueskySDK
using DataFrames
using Dates
import JSON

const A_LIST = "at://did:plc:user1/app.bsky.graph.list/3lvpci7dtp52t";
const A_PACK = "at://did:plc:user1/app.bsky.graph.starterpack/3abc";
const A_POST = "at://did:plc:user1/app.bsky.feed.post/3abc";

@testset "the graph, unspecced, and labeler models" begin
    with_member_lists = vcat(BLUESKY_LIST_COLUMNS, ["listItem_uri"]);
    with_member_packs = vcat(BLUESKY_STARTER_PACK_COLUMNS, ["listItem_uri"]);
    cases = [
        EndpointCase(MyBlueskyGraphGetFollowersEndpointModel, (actor = "user1.test", limit = 3, sort = "top"), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetFollowsEndpointModel, (actor = "user1.test", limit = 3), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetKnownFollowersEndpointModel, (actor = "user1.test", limit = 3), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel, (actor = "user1.test",), BLUESKY_ACTOR_COLUMNS, 5),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetListsEndpointModel, (actor = "user1.test", limit = 3, purposes = ["curatelist"]),
            BLUESKY_LIST_COLUMNS, 1),
        EndpointCase(MyBlueskyGraphGetListsWithMembershipEndpointModel, (actor = "user1.test", limit = 3), with_member_lists, 0),
        EndpointCase(MyBlueskyGraphGetListEndpointModel, (list = A_LIST, limit = 3), BLUESKY_LIST_ITEM_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetActorStarterPacksEndpointModel, (actor = "user1.test", limit = 3), BLUESKY_STARTER_PACK_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphGetStarterPackEndpointModel, (starterPack = A_PACK,), BLUESKY_STARTER_PACK_COLUMNS, 1),
        EndpointCase(MyBlueskyGraphGetStarterPacksEndpointModel, (uris = [A_PACK, A_PACK],), BLUESKY_STARTER_PACK_COLUMNS, 2),
        EndpointCase(MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, (actor = "user1.test", limit = 3), with_member_packs, 0),
        EndpointCase(MyBlueskyGraphSearchStarterPacksEndpointModel, (q = "economics", limit = 3), BLUESKY_STARTER_PACK_COLUMNS, 3),
        EndpointCase(MyBlueskyGraphSearchStarterPacksV2EndpointModel, (q = "economics", limit = 3), BLUESKY_STARTER_PACK_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel, (limit = 3,), BLUESKY_STARTER_PACK_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel, (limit = 3,), BLUESKY_STARTER_PACK_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel, (limit = 3,), BLUESKY_FEED_GENERATOR_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel, (limit = 3,), BLUESKY_FEED_GENERATOR_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, (anchor = A_POST, below = 1), BLUESKY_THREAD_COLUMNS, 6),
        EndpointCase(MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel, (anchor = A_POST,), BLUESKY_THREAD_COLUMNS, 0),
        EndpointCase(MyBlueskyUnspeccedGetTrendsEndpointModel, (limit = 3,), BLUESKY_TREND_COLUMNS, 3),
        EndpointCase(MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, (limit = 3,), BLUESKY_TREND_COLUMNS, 3),
        EndpointCase(MyBlueskyLabelerGetServicesEndpointModel, (dids = ["did:plc:user1"], detailed = true), BLUESKY_LABELER_COLUMNS, 1),
        EndpointCase(MyBlueskyGraphGetRelationshipsEndpointModel, (actor = "user1.test", others = ["did:plc:user2", "nobody.test"]),
            BlueskySDK._columns(MyBlueskyGraphGetRelationshipsEndpointModel), 2),
        EndpointCase(MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel), 5),
        EndpointCase(MyBlueskyUnspeccedGetConfigEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyUnspeccedGetConfigEndpointModel), 1),
        EndpointCase(MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel, (uri = A_POST,),
            BlueskySDK._columns(MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel), 1),
    ];
    @test length(cases) == 29
    signed_in = [MyBlueskyGraphGetKnownFollowersEndpointModel, MyBlueskyGraphGetListsWithMembershipEndpointModel,
        MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel];
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = test_client(base_url; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
        for case ∈ cases
            expected = :public;
            if (in(case.model, signed_in) == true)
                expected = :account;
            end
            @test BlueskySDK._host_kind(case.model) == expected
            check_endpoint(case, client, base_url);
        end
    finally
        close(server);
    end
end

@testset "a thread of the second version" begin
    server, base_url = start_server(xrpc_responder());
    try
        table = api(test_client(base_url), build(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, (anchor = A_POST, below = 1)));
        @test table.depth == [-4, -3, -2, -1, 0, 1]
        @test table.type == ["post", "post", "post", "noUnauthenticated", "post", "post"]
        @test ismissing(table.parent_uri[1])
        @test table.parent_uri[2] == table.uri[1]
        @test table.parent_uri[6] == table.uri[5]
        @test ismissing(table.uri[4]) == false
        @test ismissing(table.record_text[4])
        @test ismissing(table.record_text[5]) == false
    finally
        close(server);
    end
end

@testset "trends keep the name of their list" begin
    server, base_url = start_server(xrpc_responder());
    try
        client = test_client(base_url);
        @test api(client, build(MyBlueskyUnspeccedGetTrendsEndpointModel, (limit = 3,))).group == ["trends", "trends", "trends"]
        topics = api(client, build(MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, (limit = 3,)));
        @test topics.group == ["topics", "topics", "topics"]
        @test all(ismissing.(topics.postCount))
    finally
        close(server);
    end
    both = """{"topics": [{"topic": "a", "link": "/a"}], "suggested": [{"topic": "b", "link": "/b"}, {"topic": "c", "link": "/c"}]}""";
    table = process_trends_response_dataframe(MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, both);
    @test table.group == ["topics", "suggested", "suggested"]
    @test table.topic == ["a", "b", "c"]
end

@testset "relationships, and an account that is not found" begin
    server, base_url = start_server(xrpc_responder());
    try
        table = api(test_client(base_url), build(MyBlueskyGraphGetRelationshipsEndpointModel,
            (actor = "user1.test", others = ["did:plc:user2", "nobody.test"])));
        @test isequal(table.did, ["did:plc:user2", missing])
        @test startswith(table.following[1], "at://")
        @test isequal(table.notFound, [missing, true])
        @test isequal(table.actor, [missing, "no-such-account-xyz.bsky.social"])
    finally
        close(server);
    end
end

@testset "the members of a list" begin
    server, base_url = start_server(xrpc_responder());
    try
        table = api(test_client(base_url), build(MyBlueskyGraphGetListEndpointModel, (list = A_LIST, limit = 3)));
        @test all(occursin.(r"^user\d+\.test$", table.subject_handle))
        @test all(startswith.(table.uri, "at://"))
    finally
        close(server);
    end
end

@testset "membership adds the address of the list item" begin
    lists = """{"listsWithMembership": [
        {"list": {"uri": "at://did:plc:account/app.bsky.graph.list/1", "name": "one"},
         "listItem": {"uri": "at://did:plc:account/app.bsky.graph.listitem/9", "subject": {"did": "did:plc:user1"}}},
        {"list": {"uri": "at://did:plc:account/app.bsky.graph.list/2", "name": "two"}}]}""";
    table = process_lists_response_dataframe(MyBlueskyGraphGetListsWithMembershipEndpointModel, lists);
    @test names(table) == vcat(BLUESKY_LIST_COLUMNS, ["listItem_uri"])
    @test table.uri == ["at://did:plc:account/app.bsky.graph.list/1", "at://did:plc:account/app.bsky.graph.list/2"]
    @test isequal(table.listItem_uri, ["at://did:plc:account/app.bsky.graph.listitem/9", missing])

    packs = """{"starterPacksWithMembership": [
        {"starterPack": {"uri": "at://did:plc:account/app.bsky.graph.starterpack/1", "record": {"name": "one"}},
         "listItem": {"uri": "at://did:plc:account/app.bsky.graph.listitem/9"}}]}""";
    table = process_starter_packs_response_dataframe(MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, packs);
    @test names(table) == vcat(BLUESKY_STARTER_PACK_COLUMNS, ["listItem_uri"])
    @test table.record_name == ["one"]
    @test table.listItem_uri == ["at://did:plc:account/app.bsky.graph.listitem/9"]
end

@testset "a list of texts is one column" begin
    table = process_list_response_dataframe(MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel, """{"suggestions": ["a", "b"]}""");
    @test table.tag == ["a", "b"]
    @test all(ismissing.(table.subject))
end

@testset "the graph checks" begin
    @test_throws ArgumentError build(MyBlueskyGraphGetStarterPacksEndpointModel, (uris = fill(A_PACK, 26),))
    @test_throws ArgumentError build(MyBlueskyGraphGetListsEndpointModel, (actor = "user1.test", purposes = ["referencelist"]))
    @test_throws ArgumentError build(MyBlueskyGraphGetFollowersEndpointModel, (actor = "user1.test", sort = "oldest"))
    @test_throws ArgumentError build(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, (anchor = A_POST, below = 21))
    @test_throws ArgumentError build(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, (anchor = A_POST, sort = "random"))
    @test_throws ArgumentError build(MyBlueskyGraphGetRelationshipsEndpointModel, (actor = "user1.test", others = fill("a.test", 31)))
    @test_throws ArgumentError build(MyBlueskyLabelerGetServicesEndpointModel, (dids = String[],))
    @test_throws ArgumentError build(MyBlueskyUnspeccedGetTrendsEndpointModel, (limit = 26,))
end

@testset "an empty list of members, starter packs, trends, labelers, and relationships" begin
    checks = [
        (process_list_items_response_dataframe, MyBlueskyGraphGetListEndpointModel, """{"items": []}""", BLUESKY_LIST_ITEM_COLUMNS),
        (process_starter_packs_response_dataframe, MyBlueskyGraphSearchStarterPacksEndpointModel,
            """{"starterPacks": []}""", BLUESKY_STARTER_PACK_COLUMNS),
        (process_trends_response_dataframe, MyBlueskyUnspeccedGetTrendsEndpointModel, """{"trends": []}""", BLUESKY_TREND_COLUMNS),
        (process_labelers_response_dataframe, MyBlueskyLabelerGetServicesEndpointModel, """{"views": []}""", BLUESKY_LABELER_COLUMNS),
        (process_list_response_dataframe, MyBlueskyGraphGetRelationshipsEndpointModel, """{"relationships": []}""",
            BlueskySDK._columns(MyBlueskyGraphGetRelationshipsEndpointModel)),
    ];
    for (handler, model, body, columns) ∈ checks
        table = handler(model, body);
        @test nrow(table) == 0
        @test names(table) == columns
    end
end

@testset "a reply keeps the post it answers when the thread leaves that post out" begin
    thread = JSON.parse(String(fixture("app.bsky.unspecced.getPostThreadV2.json")));
    anchor_uri = "";
    for item ∈ thread["thread"]
        if (item["depth"] == 0)
            anchor_uri = item["uri"];
        end
    end
    replies = Any[];
    for item ∈ thread["thread"]
        if (item["depth"] >= 1)
            push!(replies, item);
        end
    end
    thread["thread"] = replies;
    table = process_thread_response_dataframe(MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel, JSON.json(thread));
    @test nrow(table) == 1
    @test isempty(anchor_uri) == false
    @test isequal(table.parent_uri[1], anchor_uri)
end
