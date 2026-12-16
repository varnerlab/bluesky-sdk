"""
    BlueskySDK

A Julia package for the read methods of Bluesky, https://bsky.app: the posts,
feeds, accounts, follows, lists, starter packs, trends, and labels that the
public AppView serves without sign-in; the methods that need a signed-in
account, such as the search of posts and the timeline; and the records and
repositories of the AT Protocol (`com.atproto`), at the account's host, at the
server that hosts an account, and at the relay.

Each Bluesky method has one model, a type whose name starts with `MyBluesky`
and ends with `EndpointModel`. The [`build`](@ref) method makes a model from a
`NamedTuple` and checks every value. The [`api`](@ref) method sends the request
of a model to Bluesky and returns the answer as a `DataFrame`. The
[`url`](@ref) method returns the address that the `api` method requests, and
the `download` method saves the file of a method that returns a file, such as a
whole repository.

### Example
```julia
using BlueskySDK

client = BlueskyClient();
model = build(MyBlueskyFeedGetAuthorFeedEndpointModel, (actor = "bsky.app", limit = 100));
posts = api(client, model);
```
"""
module BlueskySDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import JSON # parse the JSON text that Bluesky returns, and write the body of a sign-in
    import TOML # read the credentials file
    import Base64: base64decode # read the expiry of a token
    import Dates: DateTime, unix2datetime, datetime2unix # the time stamps of the records, and the expiry of a session
    import Dates: Hour, Minute # the offset from UTC of a time stamp
    import Dates: now, UTC, format, @dateformat_str # the recorder: the times in its files
    import FileWatching: Pidfile # the lock of the recorder's data folder
    import DataFrames: DataFrame, metadata, metadata! # tables for the answers
    import SHA # the hash that keeps a long file name of download(...) apart from another

    # load my codes -
    include("Types.jl")      # the hosts, the client, the session, the error, the hierarchy, and the models
    include("Utility.jl")    # the time parser, and the flattening of nested JSON
    include("Factory.jl")    # the keyword constructor of the client, the shared build helpers, and url(...)
    include("factory/Actor.jl")
    include("factory/Feed.jl")
    include("factory/Notification.jl")
    include("factory/Unspecced.jl")
    include("factory/Account.jl")
    include("factory/Graph.jl")
    include("factory/Label.jl")
    include("factory/Identity.jl")
    include("factory/Repo.jl")
    include("factory/Sync.jl")
    include("Handler.jl")    # the functions that turn an answer into a table
    include("Network.jl")    # the paced HTTP calls, with retries, api(...), download(...), and resolve_pds(...)
    include("Streaming.jl")  # the live feed: BlueskyStream, its callbacks, start!, and stop!
    include("Filter.jl")     # the recorder's keywords, and the matching of one post
    include("Storage.jl")    # the recorder's files, written safely, and the lock of its data folder
    include("Watchdog.jl")   # the recorder's heartbeat
    include("Recorder.jl")   # the recorder: BlueskyRecorder, connect_recorder, record!, and stop!
    include("Backfill.jl")   # the gap filler: backfill! and backfill_gaps!

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client, the session, and the error -
    export BlueskyClient, BlueskySession, BlueskyError, load_client

    # the verbs. build makes a model, url gives its address, api reads it. The
    # verb download(...) extends Base.download, so it needs no export -
    export build, url, api, resolve_pds

    # the live feed -
    export BlueskyStream, connect_stream, start!, stop!, isrunning
    export on_commit, on_identity, on_account, on_info, on_unrecognized, on_gap, on_connect, on_disconnect

    # the recorder and the gap filler -
    export BlueskyFilters, BlueskyRecorderHalt, BlueskyRecorderSettings, BlueskyRecorder
    export connect_recorder, record!, check_recorder, backfill!, backfill_gaps!

    # the handlers, and the columns of their tables -
    export process_posts_response_dataframe, process_feed_response_dataframe
    export process_actors_response_dataframe, process_thread_response_dataframe
    export process_feed_generators_response_dataframe, process_likes_response_dataframe
    export process_object_response_dataframe, process_lists_response_dataframe
    export process_notifications_response_dataframe, process_notification_groups_response_dataframe
    export process_bookmarks_response_dataframe, process_drafts_response_dataframe
    export process_list_items_response_dataframe, process_starter_packs_response_dataframe
    export process_trends_response_dataframe, process_labelers_response_dataframe, process_list_response_dataframe
    export process_labels_response_dataframe, process_records_response_dataframe
    export process_repos_response_dataframe, process_hosts_response_dataframe
    export BLUESKY_POST_COLUMNS, BLUESKY_FEED_COLUMNS, BLUESKY_ACTOR_COLUMNS, BLUESKY_THREAD_COLUMNS
    export BLUESKY_FEED_GENERATOR_COLUMNS, BLUESKY_LIKE_COLUMNS, BLUESKY_LIST_COLUMNS
    export BLUESKY_NOTIFICATION_COLUMNS, BLUESKY_NOTIFICATION_GROUP_COLUMNS, BLUESKY_BOOKMARK_COLUMNS
    export BLUESKY_DRAFT_COLUMNS, BLUESKY_LIST_ITEM_COLUMNS, BLUESKY_STARTER_PACK_COLUMNS, BLUESKY_TREND_COLUMNS
    export BLUESKY_LABELER_COLUMNS, BLUESKY_LABEL_COLUMNS, BLUESKY_RECORD_COLUMNS, BLUESKY_REPO_COLUMNS
    export BLUESKY_HOST_COLUMNS

    # the models of the actor group -
    export MyBlueskyActorGetProfileEndpointModel, MyBlueskyActorGetProfilesEndpointModel
    export MyBlueskyActorGetSuggestionsEndpointModel, MyBlueskyActorSearchActorsEndpointModel
    export MyBlueskyActorSearchActorsTypeaheadEndpointModel, MyBlueskyAgeassuranceGetConfigEndpointModel
    export MyBlueskyActorGetPreferencesEndpointModel, MyBlueskyAgeassuranceGetStateEndpointModel

    # the models of the feed group -
    export MyBlueskyFeedGetAuthorFeedEndpointModel, MyBlueskyFeedGetRepostedByEndpointModel
    export MyBlueskyFeedGetFeedEndpointModel, MyBlueskyFeedGetListFeedEndpointModel
    export MyBlueskyFeedGetPostsEndpointModel, MyBlueskyFeedGetQuotesEndpointModel
    export MyBlueskyFeedGetPostVersionsEndpointModel, MyBlueskyFeedGetPostThreadEndpointModel
    export MyBlueskyFeedGetActorFeedsEndpointModel, MyBlueskyFeedGetFeedGeneratorEndpointModel
    export MyBlueskyFeedGetFeedGeneratorsEndpointModel, MyBlueskyFeedGetSuggestedFeedsEndpointModel
    export MyBlueskyFeedGetLikesEndpointModel, MyBlueskyEmbedGetEmbedExternalViewEndpointModel
    export MyBlueskyFeedSearchPostsEndpointModel, MyBlueskyFeedSearchPostsV2EndpointModel
    export MyBlueskyFeedGetTimelineEndpointModel, MyBlueskyFeedGetActorLikesEndpointModel

    # the models of the notification group -
    export MyBlueskyNotificationGetPreferencesEndpointModel, MyBlueskyNotificationGetUnreadCountEndpointModel
    export MyBlueskyNotificationListActivitySubscriptionsEndpointModel
    export MyBlueskyNotificationListNotificationsEndpointModel
    export MyBlueskyNotificationGetGroupedNotificationsEndpointModel

    # the models of the unspecced group -
    export MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel
    export MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel, MyBlueskyUnspeccedGetSuggestedUsersEndpointModel
    export MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel
    export MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel
    export MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel
    export MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel
    export MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel, MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel
    export MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel, MyBlueskyUnspeccedGetPostThreadV2EndpointModel
    export MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel, MyBlueskyUnspeccedGetTrendsEndpointModel
    export MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel
    export MyBlueskyUnspeccedGetConfigEndpointModel, MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel

    # the models of the account group -
    export MyBlueskyServerCheckAccountStatusEndpointModel, MyBlueskyServerDescribeServerEndpointModel
    export MyBlueskyServerGetSessionEndpointModel, MyBlueskyBookmarkGetBookmarksEndpointModel
    export MyBlueskyDraftGetDraftsEndpointModel

    # the models of the graph group -
    export MyBlueskyGraphGetBlocksEndpointModel, MyBlueskyGraphGetMutesEndpointModel
    export MyBlueskyGraphGetListBlocksEndpointModel, MyBlueskyGraphGetListMutesEndpointModel
    export MyBlueskyGraphGetFollowersEndpointModel, MyBlueskyGraphGetFollowsEndpointModel
    export MyBlueskyGraphGetKnownFollowersEndpointModel, MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel
    export MyBlueskyGraphGetListsEndpointModel, MyBlueskyGraphGetListsWithMembershipEndpointModel
    export MyBlueskyGraphGetListEndpointModel, MyBlueskyGraphGetActorStarterPacksEndpointModel
    export MyBlueskyGraphGetStarterPackEndpointModel, MyBlueskyGraphGetStarterPacksEndpointModel
    export MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, MyBlueskyGraphSearchStarterPacksEndpointModel
    export MyBlueskyGraphSearchStarterPacksV2EndpointModel, MyBlueskyGraphGetRelationshipsEndpointModel

    # the models of the label group -
    export MyBlueskyLabelerGetServicesEndpointModel, MyBlueskyLabelQueryLabelsEndpointModel

    # the models of the identity, repo, and sync groups -
    export MyBlueskyIdentityResolveHandleEndpointModel
    export MyBlueskyRepoGetRecordEndpointModel, MyBlueskyRepoDescribeRepoEndpointModel
    export MyBlueskyRepoListRecordsEndpointModel, MyBlueskyRepoListMissingBlobsEndpointModel
    export MyBlueskySyncGetHeadEndpointModel, MyBlueskySyncGetLatestCommitEndpointModel
    export MyBlueskySyncGetRepoStatusEndpointModel, MyBlueskySyncListBlobsEndpointModel
    export MyBlueskySyncListReposEndpointModel, MyBlueskySyncGetBlobEndpointModel
    export MyBlueskySyncGetBlocksEndpointModel, MyBlueskySyncGetCheckoutEndpointModel
    export MyBlueskySyncGetRecordEndpointModel, MyBlueskySyncGetRepoEndpointModel
    export MyBlueskySyncListHostsEndpointModel, MyBlueskySyncGetHostStatusEndpointModel
    export MyBlueskySyncListReposByCollectionEndpointModel

    # the hosts -
    export BLUESKY_PUBLIC_BASE_URL, BLUESKY_ACCOUNT_BASE_URL, BLUESKY_RELAY_BASE_URL
    export BLUESKY_PLC_BASE_URL, BLUESKY_JETSTREAM_URL

    # the abstract hierarchy -
    export AbstractBlueskyEndpointModel
    export AbstractBlueskyActorEndpointModel, AbstractBlueskyFeedEndpointModel
    export AbstractBlueskyGraphEndpointModel, AbstractBlueskyNotificationEndpointModel
    export AbstractBlueskyAccountEndpointModel, AbstractBlueskyUnspeccedEndpointModel
    export AbstractBlueskyLabelEndpointModel, AbstractBlueskyIdentityEndpointModel
    export AbstractBlueskyRepoEndpointModel, AbstractBlueskySyncEndpointModel
end
