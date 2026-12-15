module BlueskySDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import Dates: unix2datetime # print the expiry of a session as a time

    # load my codes -
    include("Types.jl")      # the hosts, the client, the session, the error, and the hierarchy
    include("Factory.jl")    # the keyword constructor of the client, and the shared build helpers

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client, the session, and the error -
    export BlueskyClient, BlueskySession, BlueskyError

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
