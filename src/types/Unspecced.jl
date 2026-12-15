# =============================================================================
# BlueskySDK | the models of the unspecced group
# =============================================================================
# One model for each read method of app.bsky.unspecced, the methods whose
# definitions Bluesky marks as unspecified and free to change: suggested
# accounts, starter packs, and feeds, trends, the second version of threads,
# the settings of the Bluesky app, and the age-assurance state.
# =============================================================================

"""
    mutable struct MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getAgeAssuranceState`,
`GET /xrpc/app.bsky.unspecced.getAgeAssuranceState` at the account's host, with the token of the signed-in account. This endpoint
returns the age-assurance state of the signed-in account, as one row. Bluesky's newer method is `app.bsky.ageassurance.getState`.

### Fields
None: the method `app.bsky.unspecced.getAgeAssuranceState` takes no parameters.

### Constructors
- `MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # methods -
    MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedOnboardingUsers`,
`GET /xrpc/app.bsky.unspecced.getSuggestedOnboardingUsers` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts that Bluesky suggests to a new account, one row per account.

### Fields
- `category::Union{Nothing,String}`: the category of the accounts, a name that Bluesky's definition does not list. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `50`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    category::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedUsersEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedUsers`,
`GET /xrpc/app.bsky.unspecced.getSuggestedUsers` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts that Bluesky suggests following, one row per account.

### Fields
- `category::Union{Nothing,String}`: the category of the accounts, a name that Bluesky's definition does not list. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `50`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedUsersEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedUsersEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedUsersEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    category::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedUsersEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedUsersForDiscover`,
`GET /xrpc/app.bsky.unspecced.getSuggestedUsersForDiscover` at the public AppView. This endpoint
returns the accounts that Bluesky suggests on the Discover page of its app, one row per account.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `50`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedUsersForExplore`,
`GET /xrpc/app.bsky.unspecced.getSuggestedUsersForExplore` at the public AppView. This endpoint
returns the accounts that Bluesky suggests on the Explore page of its app, one row per account.

### Fields
- `category::Union{Nothing,String}`: the category of the accounts, a name that Bluesky's definition does not list. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `50`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    category::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedUsersForSeeMore`,
`GET /xrpc/app.bsky.unspecced.getSuggestedUsersForSeeMore` at the public AppView. This endpoint
returns the accounts that Bluesky suggests on the See More page of its app, one row per account.

### Fields
- `category::Union{Nothing,String}`: the category of the accounts, a name that Bluesky's definition does not list. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `50`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    category::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getOnboardingSuggestedStarterPacks`,
`GET /xrpc/app.bsky.unspecced.getOnboardingSuggestedStarterPacks` at the public AppView. This endpoint
returns the starter packs that Bluesky suggests to a new account, one row per starter pack.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `25`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedStarterPacks`,
`GET /xrpc/app.bsky.unspecced.getSuggestedStarterPacks` at the public AppView. This endpoint
returns the starter packs that Bluesky suggests, one row per starter pack.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `25`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getPopularFeedGenerators`,
`GET /xrpc/app.bsky.unspecced.getPopularFeedGenerators` at the public AppView. This endpoint
returns the most popular feed generators, the custom feeds of Bluesky, one row per feed generator.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of feed generators to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the most popular feed generator. Optional; `nothing` leaves it out of the request.
- `query::Union{Nothing,String}`: a search text that the feed generators must match, e.g. `"news"`. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    query::Union{Nothing,String}

    # methods -
    MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getSuggestedFeeds`,
`GET /xrpc/app.bsky.unspecced.getSuggestedFeeds` at the public AppView. This endpoint
returns the feed generators that Bluesky suggests, one row per feed generator.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of feed generators to return, between `1` and `25`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetPostThreadV2EndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getPostThreadV2`,
`GET /xrpc/app.bsky.unspecced.getPostThreadV2` at the public AppView. This endpoint
returns the thread around a post, in the order the Bluesky app shows it, one row per post, with its depth in the thread. Bluesky marks this method as under development, and says that it will change without notice.

### Fields
- `anchor::String`: the at:// address of the post the thread is built around, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.
- `above::Union{Nothing,Bool}`: `true`, which Bluesky uses when it is left out, returns the posts that the anchor answers; `false` leaves them out. Optional; `nothing` leaves it out of the request.
- `below::Union{Nothing,Int64}`: how many levels of replies to return, between `0` and `20`. Bluesky returns `6` when it is left out. Optional; `nothing` leaves it out of the request.
- `branchingFactor::Union{Nothing,Int64}`: the largest number of replies to return at each level, between `0` and `100`, except for the direct replies to the anchor, which are all returned. Bluesky uses `10` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the replies: `"newest"`, `"oldest"`, which Bluesky uses when it is left out, or `"top"`, Bluesky's ranking. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetPostThreadV2EndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetPostThreadV2EndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    anchor::String
    above::Union{Nothing,Bool}
    below::Union{Nothing,Int64}
    branchingFactor::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyBlueskyUnspeccedGetPostThreadV2EndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getPostThreadOtherV2`,
`GET /xrpc/app.bsky.unspecced.getPostThreadOtherV2` at the public AppView. This endpoint
returns the replies to a post that the thread of `app.bsky.unspecced.getPostThreadV2` leaves out, e.g. the replies that the author of the thread hid, one row per reply. Bluesky marks this method as under development, and says that it will change without notice.

### Fields
- `anchor::String`: the at:// address of the post the thread is built around, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.

### Constructors
- `MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    anchor::String

    # methods -
    MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetTrendsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getTrends`,
`GET /xrpc/app.bsky.unspecced.getTrends` at the public AppView. This endpoint
returns the current trends on Bluesky, one row per trend, with the number of posts, the time the trend started, and the accounts that post about it.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of trends to return, between `1` and `25`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetTrendsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetTrendsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetTrendsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetTrendsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetTrendingTopicsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getTrendingTopics`,
`GET /xrpc/app.bsky.unspecced.getTrendingTopics` at the public AppView. This endpoint
returns the trending topics of Bluesky, one row per topic. The column `group` holds `"topics"` for a trending topic and `"suggested"` for a topic that Bluesky suggests.

### Fields
- `viewer::Union{Nothing,String}`: the DID of the account that asks. Bluesky uses the accounts that it follows to rank the topics. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of topics to return, between `1` and `25`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetTrendingTopicsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetTrendingTopicsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    viewer::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyUnspeccedGetTrendingTopicsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getTaggedSuggestions`,
`GET /xrpc/app.bsky.unspecced.getTaggedSuggestions` at the public AppView. This endpoint
returns the accounts and the feeds that Bluesky suggests for each category, e.g. `"art"` or `"books"`, one row per suggestion.

### Fields
None: the method `app.bsky.unspecced.getTaggedSuggestions` takes no parameters.

### Constructors
- `MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # methods -
    MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetConfigEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getConfig`,
`GET /xrpc/app.bsky.unspecced.getConfig` at the public AppView. This endpoint
returns settings of the Bluesky app, as one row: `checkEmailConfirmed`, and `liveNow`, the accounts that may show that they are streaming live, with the domains of their streams.

### Fields
None: the method `app.bsky.unspecced.getConfig` takes no parameters.

### Constructors
- `MyBlueskyUnspeccedGetConfigEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetConfigEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetConfigEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # methods -
    MyBlueskyUnspeccedGetConfigEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getAtmosphereRecordView`,
`GET /xrpc/app.bsky.unspecced.getAtmosphereRecordView` at the account's host, with the token of the signed-in account. This endpoint
returns the view of one record of an app built on the AT Protocol other than Bluesky, as one row. A record that has no such view gives a row of missing values.

### Fields
- `uri::String`: the at:// address of the record, with the DID of its account, its collection, and its key.
- `cid::Union{Nothing,String}`: the CID, the content hash, of one version of the record. Bluesky returns the latest version when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

    # data -
    uri::String
    cid::Union{Nothing,String}

    # methods -
    MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel() = new(); # empty, the build method sets the fields
end

