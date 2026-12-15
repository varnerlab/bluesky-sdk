module BlueskySDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import JSON # parse the JSON text that Bluesky returns, and write the body of a sign-in
    import TOML # read the credentials file
    import Base64: base64decode # read the expiry of a token
    import Dates: DateTime, unix2datetime # the time stamps of the records, and the expiry of a session
    import Dates: Hour, Minute # the offset from UTC of a time stamp
    import DataFrames: DataFrame, metadata, metadata! # tables for the answers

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
    include("Handler.jl")    # the functions that turn an answer into a table
    include("Network.jl")    # the paced HTTP calls, with retries, and api(...)

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client, the session, and the error -
    export BlueskyClient, BlueskySession, BlueskyError, load_client

    # the verbs. build makes a model, url gives its address, api reads it -
    export build, url, api

    # the handlers, and the columns of their tables -
    export process_posts_response_dataframe, process_feed_response_dataframe
    export process_actors_response_dataframe, process_thread_response_dataframe
    export process_feed_generators_response_dataframe, process_likes_response_dataframe
    export process_object_response_dataframe, process_lists_response_dataframe
    export process_notifications_response_dataframe, process_notification_groups_response_dataframe
    export process_bookmarks_response_dataframe, process_drafts_response_dataframe
    export process_list_items_response_dataframe, process_starter_packs_response_dataframe
    export process_trends_response_dataframe, process_labelers_response_dataframe, process_list_response_dataframe
    export BLUESKY_POST_COLUMNS, BLUESKY_FEED_COLUMNS, BLUESKY_ACTOR_COLUMNS, BLUESKY_THREAD_COLUMNS
    export BLUESKY_FEED_GENERATOR_COLUMNS, BLUESKY_LIKE_COLUMNS, BLUESKY_LIST_COLUMNS
    export BLUESKY_NOTIFICATION_COLUMNS, BLUESKY_NOTIFICATION_GROUP_COLUMNS, BLUESKY_BOOKMARK_COLUMNS
    export BLUESKY_DRAFT_COLUMNS, BLUESKY_LIST_ITEM_COLUMNS, BLUESKY_STARTER_PACK_COLUMNS, BLUESKY_TREND_COLUMNS
    export BLUESKY_LABELER_COLUMNS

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
    export MyBlueskyLabelerGetServicesEndpointModel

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
