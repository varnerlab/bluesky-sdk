# =============================================================================
# BlueskySDK | the tests of the actor models
# =============================================================================
using BlueskySDK
using DataFrames

@testset "the public actor models" begin
    cases = [
        EndpointCase(MyBlueskyActorGetProfileEndpointModel, (actor = "user1.test",), BLUESKY_ACTOR_COLUMNS, 1),
        EndpointCase(MyBlueskyActorGetProfilesEndpointModel, (actors = ["user1.test", "user2.test"],), BLUESKY_ACTOR_COLUMNS, 2),
        EndpointCase(MyBlueskyActorGetSuggestionsEndpointModel, (limit = 3,), BLUESKY_ACTOR_COLUMNS, 0),
        EndpointCase(MyBlueskyActorSearchActorsEndpointModel, (q = "federal reserve", limit = 3), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyActorSearchActorsTypeaheadEndpointModel, (q = "bsky", limit = 3), BLUESKY_ACTOR_COLUMNS, 3),
        EndpointCase(MyBlueskyAgeassuranceGetConfigEndpointModel, NamedTuple(),
            BlueskySDK._columns(MyBlueskyAgeassuranceGetConfigEndpointModel), 1),
    ];
    server, base_url = start_server(xrpc_responder());
    try
        client = test_client(base_url);
        for case ∈ cases
            check_endpoint(case, client, base_url);
        end
    finally
        close(server);
    end
end

@testset "a profile is one row" begin
    server, base_url = start_server(xrpc_responder());
    try
        table = api(test_client(base_url), build(MyBlueskyActorGetProfileEndpointModel, (actor = "user1.test",)));
        @test table.handle[1] == "user1.test"
        @test eltype(table.createdAt) == Union{Missing,DateTime}
        @test table.followersCount[1] isa Integer
    finally
        close(server);
    end
end

@testset "the actor checks" begin
    @test_throws ArgumentError build(MyBlueskyActorGetProfilesEndpointModel, (actors = String[],))
    too_many = ["user$(n).test" for n ∈ 1:26];
    @test_throws ArgumentError build(MyBlueskyActorGetProfilesEndpointModel, (actors = too_many,))
    @test_throws ArgumentError build(MyBlueskyActorGetProfilesEndpointModel, (actors = "user1.test",))
    @test_throws ArgumentError build(MyBlueskyActorSearchActorsEndpointModel, (q = "inflation", limit = 101))
end

@testset "an empty list of accounts" begin
    table = process_actors_response_dataframe(MyBlueskyActorSearchActorsEndpointModel, "{\"actors\": []}");
    @test nrow(table) == 0
    @test names(table) == BLUESKY_ACTOR_COLUMNS
end
