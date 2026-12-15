# =============================================================================
# BlueskySDK | the models of the unspecced group
# =============================================================================
# One model for each read method of app.bsky.unspecced: the methods that Bluesky's definitions leave unspecified: the age-assurance state and the suggested accounts. Each method needs
# sign-in.
# =============================================================================

"""
    mutable struct MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel <: AbstractBlueskyUnspeccedEndpointModel

Endpoint model for the Bluesky method `app.bsky.unspecced.getAgeAssuranceState`,
`GET /xrpc/app.bsky.unspecced.getAgeAssuranceState` at the account's host, with the token of the signed-in account. This endpoint
returns the age-assurance state of the signed-in account, as one row. Bluesky's newer method is `app.bsky.ageassurance.getState`.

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

