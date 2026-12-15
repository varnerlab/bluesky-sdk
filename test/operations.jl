# =============================================================================
# BlueskySDK | every endpoint model, checked by reflection and against Bluesky's definitions
# =============================================================================
# The tests of the other files check each endpoint one by one. The tests of
# this file find every endpoint model that the package exports, and check that
# each model has what an endpoint needs: a docstring, a build method, the facts
# the package keeps about each model, one field for each parameter of its
# method's definition in test/lexicons/, and, for a model that returns JSON, a
# fixture that the api method turns into a table with the columns of the
# model's handler.
# =============================================================================
using BlueskySDK
using DataFrames
import JSON

# Every endpoint model in the package, found by reflection, so that a newly
# written endpoint is checked without a change to this list -
const ENDPOINT_TYPES = begin
    types = Any[];
    for name ∈ names(BlueskySDK; all = false)
        value = getfield(BlueskySDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false &&
            value <: AbstractBlueskyEndpointModel)
            push!(types, value);
        end
    end
    types
end

# the largest fixture, in bytes: three posts of a feed, each reply with its root and parent posts in full -
const MAX_FIXTURE_BYTES = 40_000;

# the type of a field for each type of parameter in Bluesky's definitions -
const FIELD_TYPE_OF = Dict{String,Type}("string" => String, "integer" => Int64, "boolean" => Bool,
    "array" => Vector{String});

# the saved Bluesky answer of each endpoint model that returns JSON, a file of test/fixtures/ -
const FIXTURE_OF = Dict{Type,String}(

    # app.bsky.actor -
    MyBlueskyActorGetPreferencesEndpointModel => "app.bsky.actor.getPreferences.json",
    MyBlueskyActorGetProfileEndpointModel => "app.bsky.actor.getProfile.json",
    MyBlueskyActorGetProfilesEndpointModel => "app.bsky.actor.getProfiles.json",
    MyBlueskyActorGetSuggestionsEndpointModel => "app.bsky.actor.getSuggestions.json",
    MyBlueskyActorSearchActorsEndpointModel => "app.bsky.actor.searchActors.json",
    MyBlueskyActorSearchActorsTypeaheadEndpointModel => "app.bsky.actor.searchActorsTypeahead.json",

    # app.bsky.ageassurance -
    MyBlueskyAgeassuranceGetConfigEndpointModel => "app.bsky.ageassurance.getConfig.json",
    MyBlueskyAgeassuranceGetStateEndpointModel => "app.bsky.ageassurance.getState.json",

    # app.bsky.bookmark -
    MyBlueskyBookmarkGetBookmarksEndpointModel => "app.bsky.bookmark.getBookmarks.json",

    # app.bsky.draft -
    MyBlueskyDraftGetDraftsEndpointModel => "app.bsky.draft.getDrafts.json",

    # app.bsky.embed -
    MyBlueskyEmbedGetEmbedExternalViewEndpointModel => "app.bsky.embed.getEmbedExternalView.json",

    # app.bsky.feed -
    MyBlueskyFeedGetActorFeedsEndpointModel => "app.bsky.feed.getActorFeeds.json",
    MyBlueskyFeedGetActorLikesEndpointModel => "app.bsky.feed.getActorLikes.json",
    MyBlueskyFeedGetAuthorFeedEndpointModel => "app.bsky.feed.getAuthorFeed.json",
    MyBlueskyFeedGetFeedEndpointModel => "app.bsky.feed.getFeed.json",
    MyBlueskyFeedGetFeedGeneratorEndpointModel => "app.bsky.feed.getFeedGenerator.json",
    MyBlueskyFeedGetFeedGeneratorsEndpointModel => "app.bsky.feed.getFeedGenerators.json",
    MyBlueskyFeedGetLikesEndpointModel => "app.bsky.feed.getLikes.json",
    MyBlueskyFeedGetListFeedEndpointModel => "app.bsky.feed.getListFeed.json",
    MyBlueskyFeedGetPostThreadEndpointModel => "app.bsky.feed.getPostThread.json",
    MyBlueskyFeedGetPostVersionsEndpointModel => "app.bsky.feed.getPostVersions.json",
    MyBlueskyFeedGetPostsEndpointModel => "app.bsky.feed.getPosts.json",
    MyBlueskyFeedGetQuotesEndpointModel => "app.bsky.feed.getQuotes.json",
    MyBlueskyFeedGetRepostedByEndpointModel => "app.bsky.feed.getRepostedBy.json",
    MyBlueskyFeedGetSuggestedFeedsEndpointModel => "app.bsky.feed.getSuggestedFeeds.json",
    MyBlueskyFeedGetTimelineEndpointModel => "app.bsky.feed.getTimeline.json",
    MyBlueskyFeedSearchPostsEndpointModel => "app.bsky.feed.searchPosts.json",
    MyBlueskyFeedSearchPostsV2EndpointModel => "app.bsky.feed.searchPostsV2.json",

    # app.bsky.graph -
    MyBlueskyGraphGetActorStarterPacksEndpointModel => "app.bsky.graph.getActorStarterPacks.json",
    MyBlueskyGraphGetBlocksEndpointModel => "app.bsky.graph.getBlocks.json",
    MyBlueskyGraphGetFollowersEndpointModel => "app.bsky.graph.getFollowers.json",
    MyBlueskyGraphGetFollowsEndpointModel => "app.bsky.graph.getFollows.json",
    MyBlueskyGraphGetKnownFollowersEndpointModel => "app.bsky.graph.getKnownFollowers.json",
    MyBlueskyGraphGetListBlocksEndpointModel => "app.bsky.graph.getListBlocks.json",
    MyBlueskyGraphGetListEndpointModel => "app.bsky.graph.getList.json",
    MyBlueskyGraphGetListMutesEndpointModel => "app.bsky.graph.getListMutes.json",
    MyBlueskyGraphGetListsEndpointModel => "app.bsky.graph.getLists.json",
    MyBlueskyGraphGetListsWithMembershipEndpointModel => "app.bsky.graph.getListsWithMembership.json",
    MyBlueskyGraphGetMutesEndpointModel => "app.bsky.graph.getMutes.json",
    MyBlueskyGraphGetRelationshipsEndpointModel => "app.bsky.graph.getRelationships.json",
    MyBlueskyGraphGetStarterPackEndpointModel => "app.bsky.graph.getStarterPack.json",
    MyBlueskyGraphGetStarterPacksEndpointModel => "app.bsky.graph.getStarterPacks.json",
    MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel => "app.bsky.graph.getStarterPacksWithMembership.json",
    MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel => "app.bsky.graph.getSuggestedFollowsByActor.json",
    MyBlueskyGraphSearchStarterPacksEndpointModel => "app.bsky.graph.searchStarterPacks.json",
    MyBlueskyGraphSearchStarterPacksV2EndpointModel => "app.bsky.graph.searchStarterPacksV2.json",

    # app.bsky.labeler -
    MyBlueskyLabelerGetServicesEndpointModel => "app.bsky.labeler.getServices.json",

    # app.bsky.notification -
    MyBlueskyNotificationGetGroupedNotificationsEndpointModel => "app.bsky.notification.getGroupedNotifications.json",
    MyBlueskyNotificationGetPreferencesEndpointModel => "app.bsky.notification.getPreferences.json",
    MyBlueskyNotificationGetUnreadCountEndpointModel => "app.bsky.notification.getUnreadCount.json",
    MyBlueskyNotificationListActivitySubscriptionsEndpointModel => "app.bsky.notification.listActivitySubscriptions.json",
    MyBlueskyNotificationListNotificationsEndpointModel => "app.bsky.notification.listNotifications.json",

    # app.bsky.unspecced -
    MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel => "app.bsky.unspecced.getAgeAssuranceState.json",
    MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel => "app.bsky.unspecced.getAtmosphereRecordView.json",
    MyBlueskyUnspeccedGetConfigEndpointModel => "app.bsky.unspecced.getConfig.json",
    MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel => "app.bsky.unspecced.getOnboardingSuggestedStarterPacks.json",
    MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel => "app.bsky.unspecced.getPopularFeedGenerators.json",
    MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel => "app.bsky.unspecced.getPostThreadOtherV2.json",
    MyBlueskyUnspeccedGetPostThreadV2EndpointModel => "app.bsky.unspecced.getPostThreadV2.json",
    MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel => "app.bsky.unspecced.getSuggestedFeeds.json",
    MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel => "app.bsky.unspecced.getSuggestedOnboardingUsers.json",
    MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel => "app.bsky.unspecced.getSuggestedStarterPacks.json",
    MyBlueskyUnspeccedGetSuggestedUsersEndpointModel => "app.bsky.unspecced.getSuggestedUsers.json",
    MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel => "app.bsky.unspecced.getSuggestedUsersForDiscover.json",
    MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel => "app.bsky.unspecced.getSuggestedUsersForExplore.json",
    MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel => "app.bsky.unspecced.getSuggestedUsersForSeeMore.json",
    MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel => "app.bsky.unspecced.getTaggedSuggestions.json",
    MyBlueskyUnspeccedGetTrendingTopicsEndpointModel => "app.bsky.unspecced.getTrendingTopics.json",
    MyBlueskyUnspeccedGetTrendsEndpointModel => "app.bsky.unspecced.getTrends.json",

    # com.atproto.identity -
    MyBlueskyIdentityResolveHandleEndpointModel => "com.atproto.identity.resolveHandle.json",

    # com.atproto.label -
    MyBlueskyLabelQueryLabelsEndpointModel => "com.atproto.label.queryLabels.json",

    # com.atproto.repo -
    MyBlueskyRepoDescribeRepoEndpointModel => "com.atproto.repo.describeRepo.json",
    MyBlueskyRepoGetRecordEndpointModel => "com.atproto.repo.getRecord.json",
    MyBlueskyRepoListMissingBlobsEndpointModel => "com.atproto.repo.listMissingBlobs.json",
    MyBlueskyRepoListRecordsEndpointModel => "com.atproto.repo.listRecords.json",

    # com.atproto.server -
    MyBlueskyServerCheckAccountStatusEndpointModel => "com.atproto.server.checkAccountStatus.json",
    MyBlueskyServerDescribeServerEndpointModel => "com.atproto.server.describeServer.json",
    MyBlueskyServerGetSessionEndpointModel => "com.atproto.server.getSession.json",

    # com.atproto.sync -
    MyBlueskySyncGetHeadEndpointModel => "com.atproto.sync.getHead.json",
    MyBlueskySyncGetHostStatusEndpointModel => "com.atproto.sync.getHostStatus.json",
    MyBlueskySyncGetLatestCommitEndpointModel => "com.atproto.sync.getLatestCommit.json",
    MyBlueskySyncGetRepoStatusEndpointModel => "com.atproto.sync.getRepoStatus.json",
    MyBlueskySyncListBlobsEndpointModel => "com.atproto.sync.listBlobs.json",
    MyBlueskySyncListHostsEndpointModel => "com.atproto.sync.listHosts.json",
    MyBlueskySyncListReposByCollectionEndpointModel => "com.atproto.sync.listReposByCollection.json",
    MyBlueskySyncListReposEndpointModel => "com.atproto.sync.listRepos.json");

# the columns of the table of each handler whose columns do not depend on the model -
const COLUMNS_OF_HANDLER = Dict{Function,Vector{String}}(
    process_posts_response_dataframe => BLUESKY_POST_COLUMNS,
    process_feed_response_dataframe => BLUESKY_FEED_COLUMNS,
    process_actors_response_dataframe => BLUESKY_ACTOR_COLUMNS,
    process_thread_response_dataframe => BLUESKY_THREAD_COLUMNS,
    process_feed_generators_response_dataframe => BLUESKY_FEED_GENERATOR_COLUMNS,
    process_likes_response_dataframe => BLUESKY_LIKE_COLUMNS,
    process_lists_response_dataframe => BLUESKY_LIST_COLUMNS,
    process_notifications_response_dataframe => BLUESKY_NOTIFICATION_COLUMNS,
    process_notification_groups_response_dataframe => BLUESKY_NOTIFICATION_GROUP_COLUMNS,
    process_bookmarks_response_dataframe => BLUESKY_BOOKMARK_COLUMNS,
    process_drafts_response_dataframe => BLUESKY_DRAFT_COLUMNS,
    process_list_items_response_dataframe => BLUESKY_LIST_ITEM_COLUMNS,
    process_starter_packs_response_dataframe => BLUESKY_STARTER_PACK_COLUMNS,
    process_trends_response_dataframe => BLUESKY_TREND_COLUMNS,
    process_labelers_response_dataframe => BLUESKY_LABELER_COLUMNS,
    process_labels_response_dataframe => BLUESKY_LABEL_COLUMNS,
    process_records_response_dataframe => BLUESKY_RECORD_COLUMNS,
    process_repos_response_dataframe => BLUESKY_REPO_COLUMNS,
    process_hosts_response_dataframe => BLUESKY_HOST_COLUMNS);

# the two methods whose table adds the column listItem_uri, the entry of the account on each list -
const MEMBERSHIP_MODELS = [MyBlueskyGraphGetListsWithMembershipEndpointModel,
    MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel];

"""
    expected_name(method::String) -> String

The name of the endpoint model of `method` by the naming rule: `MyBluesky`,
the third part of the method's name and the fourth, each with a capital first
letter, and `EndpointModel`.
"""
function expected_name(method::String)::String

    parts = split(method, ".");

    return "MyBluesky$(uppercasefirst(String(parts[3])))$(uppercasefirst(String(parts[4])))EndpointModel";
end

"""
    expected_columns(model::Type) -> Vector{String}

The columns of the table that the default handler of `model` returns.
"""
function expected_columns(model::Type)::Vector{String}

    handler = BlueskySDK._default_handler(model);
    if (handler == process_object_response_dataframe || handler == process_list_response_dataframe)
        return BlueskySDK._columns(model);
    end
    if (in(model, MEMBERSHIP_MODELS) == true)
        return vcat(COLUMNS_OF_HANDLER[handler], ["listItem_uri"]);
    end

    return COLUMNS_OF_HANDLER[handler];
end

"""
    placeholder_model(model::Type) -> AbstractBlueskyEndpointModel

A model of the type `model` whose required fields hold a placeholder value of
their type and whose optional fields hold `nothing`. The test server answers
every request with the fixture of the method, so the values do not matter.
"""
function placeholder_model(model::Type)::AbstractBlueskyEndpointModel

    placeholder_of = Dict{Type,Any}(String => "placeholder", Int64 => 1, Bool => true,
        Vector{String} => ["placeholder"]);
    endpoint = model();
    for field ∈ fieldnames(model)
        kind = fieldtype(model, field);
        if (haskey(placeholder_of, kind) == true)
            setfield!(endpoint, field, placeholder_of[kind]);
        else
            setfield!(endpoint, field, nothing);
        end
    end

    return endpoint;
end

"""
    docstring_text(model::Type) -> String

The docstring of `model`, or an empty text when `model` has none. The text
comes from the docstrings that BlueskySDK keeps, because `Docs.doc` has no
methods on Julia 1.13 until the REPL standard library is loaded.
"""
function docstring_text(model::Type)::String

    binding = Docs.Binding(BlueskySDK, nameof(model));
    documented = Docs.meta(BlueskySDK);
    if (haskey(documented, binding) == false)
        return "";
    end
    text = "";
    for (signature, docstring) ∈ documented[binding].docs
        text = text * join(string.(docstring.text));
    end

    return text;
end

"""
    definition_of(model::Type) -> Union{Nothing,Dict{String,Any}}

The main definition of the method of `model`, from `test/lexicons/`, or
`nothing` when the file is missing.
"""
function definition_of(model::Type)::Union{Nothing,Dict{String,Any}}

    path = joinpath(@__DIR__, "lexicons", "$(BlueskySDK._method(model)).json");
    if (isfile(path) == false)
        return nothing;
    end

    return JSON.parse(read(path, String))["defs"]["main"];
end

@testset "every endpoint model has a docstring, its methods, and the fields of its definition" begin

    @test length(ENDPOINT_TYPES) >= 91
    @test length(unique(nameof.(ENDPOINT_TYPES))) == length(ENDPOINT_TYPES)

    @testset "$(model)" for model ∈ ENDPOINT_TYPES

        # the docstring -
        text = docstring_text(model);
        @test length(split(strip(text), '\n')) >= 3
        @test occursin("### Fields", text)
        @test occursin("### Constructors", text)

        # the methods of an endpoint, and the facts the package keeps about each model -
        @test hasmethod(build, Tuple{Type{model},NamedTuple})
        @test hasmethod(BlueskySDK._method, Tuple{Type{model}})
        @test hasmethod(BlueskySDK._host_kind, Tuple{Type{model}})
        @test hasmethod(BlueskySDK._default_handler, Tuple{Type{model}})
        @test in(BlueskySDK._host_kind(model), [:public, :account, :relay])

        # the name -
        method = BlueskySDK._method(model);
        @test string(nameof(model)) == expected_name(method)

        # the definition: a query, with one field for each parameter -
        definition = definition_of(model);
        @test isnothing(definition) == false
        if (isnothing(definition) == false)
            @test definition["type"] == "query"
            parameters = get(definition, "parameters", Dict{String,Any}());
            properties = get(parameters, "properties", Dict{String,Any}());
            required = get(parameters, "required", Any[]);
            @test Set(String.(collect(fieldnames(model)))) == Set(collect(keys(properties)))

            # a required parameter is typed directly, an optional one is Union{Nothing,T} -
            for (name, property) ∈ properties
                if (hasfield(model, Symbol(name)) == false)
                    continue;
                end
                kind = FIELD_TYPE_OF[property["type"]];
                if (in(name, required) == true)
                    @test fieldtype(model, Symbol(name)) == kind
                else
                    @test fieldtype(model, Symbol(name)) == Union{Nothing,kind}
                end
            end
        end
    end
end

@testset "every endpoint model that returns JSON has a fixture, and api turns it into the handler's table" begin

    json_models = Any[];
    for model ∈ ENDPOINT_TYPES
        if (isnothing(BlueskySDK._file_extension(model)) == true)
            push!(json_models, model);
        end
    end
    @test Set(keys(FIXTURE_OF)) == Set(json_models)

    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = test_client(base_url; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
        @testset "$(model)" for model ∈ json_models
            @test haskey(FIXTURE_OF, model)
            if (haskey(FIXTURE_OF, model) == true)
                path = joinpath(@__DIR__, "fixtures", FIXTURE_OF[model]);
                @test isfile(path)
                @test filesize(path) <= MAX_FIXTURE_BYTES
                @test FIXTURE_OF[model] == "$(BlueskySDK._method(model)).json"
            end
            table = api(client, placeholder_model(model));
            @test table isa DataFrame
            @test names(table) == expected_columns(model)
        end
    finally
        close(server);
    end
end

@testset "every endpoint model that returns a file has an extension, and no fixture" begin

    binary_models = Any[];
    for model ∈ ENDPOINT_TYPES
        if (isnothing(BlueskySDK._file_extension(model)) == false)
            push!(binary_models, model);
        end
    end
    @test length(binary_models) == 5
    for model ∈ binary_models
        @test in(BlueskySDK._file_extension(model), [".car", ".bin"])
        @test haskey(FIXTURE_OF, model) == false
    end
end

@testset "every export has a docstring" begin

    documented = Docs.meta(BlueskySDK);
    @testset "$(name)" for name ∈ names(BlueskySDK)
        @test haskey(documented, Docs.Binding(BlueskySDK, name))
    end
end

@testset "a nested object of a one-row answer becomes columns" begin
    notification_kinds = ["chat", "follow", "like", "likeViaRepost", "mention", "quote", "reply", "repost",
        "repostViaRepost", "starterpackJoined", "subscribedPost", "unverified", "verified"];
    cases = [
        (MyBlueskyServerDescribeServerEndpointModel, "com.atproto.server.describeServer.json",
            ["inviteCodeRequired", "phoneVerificationRequired", "blobUploadLimit", "availableUserDomains",
                "links_privacyPolicy", "links_termsOfService", "contact_email", "did"]),
        (MyBlueskyNotificationGetPreferencesEndpointModel, "app.bsky.notification.getPreferences.json",
            "preferences_" .* notification_kinds),
        (MyBlueskyEmbedGetEmbedExternalViewEndpointModel, "app.bsky.embed.getEmbedExternalView.json",
            ["view_external", "view_data", "data", "associatedRefs", "associatedRecords",
                "unverifiedAssociatedRefs", "unverifiedAssociatedRecords"]),
    ];
    for (model, file, columns) ∈ cases
        table = BlueskySDK._default_handler(model)(model, String(fixture(file)));
        @test names(table) == columns
    end
    server_table = process_object_response_dataframe(MyBlueskyServerDescribeServerEndpointModel,
        String(fixture("com.atproto.server.describeServer.json")));
    @test server_table.links_privacyPolicy[1] == "https://bsky.social/about/support/privacy-policy"
    @test ismissing(server_table.contact_email[1])
end

@testset "the DataFrames compat starts at 1.4, the first release with table metadata" begin
    project = BlueskySDK.TOML.parsefile(joinpath(dirname(@__DIR__), "Project.toml"));
    lowest = VersionNumber(strip(first(split(project["compat"]["DataFrames"], ","))));
    @test lowest >= v"1.4"
end
