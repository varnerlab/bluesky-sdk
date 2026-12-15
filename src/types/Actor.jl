# =============================================================================
# BlueskySDK | the models of the actor group
# =============================================================================
# One model for each read method of app.bsky.actor and app.bsky.ageassurance:
# profiles, account search, suggested accounts, and the age-assurance settings
# of Bluesky.
# =============================================================================

"""
    mutable struct MyBlueskyActorGetProfileEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.getProfile`,
`GET /xrpc/app.bsky.actor.getProfile` at the public AppView. This endpoint
returns the profile of one account, as one row.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.

### Constructors
- `MyBlueskyActorGetProfileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorGetProfileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorGetProfileEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    actor::String

    # methods -
    MyBlueskyActorGetProfileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyActorGetProfilesEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.getProfiles`,
`GET /xrpc/app.bsky.actor.getProfiles` at the public AppView. This endpoint
returns the profiles of up to 25 accounts, one row per account.

### Fields
- `actors::Vector{String}`: the accounts, between `1` and `25`, each as a handle or a DID, e.g. `["bsky.app", "atproto.com"]`.

### Constructors
- `MyBlueskyActorGetProfilesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorGetProfilesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorGetProfilesEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    actors::Vector{String}

    # methods -
    MyBlueskyActorGetProfilesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyActorGetSuggestionsEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.getSuggestions`,
`GET /xrpc/app.bsky.actor.getSuggestions` at the public AppView. This endpoint
returns accounts that Bluesky suggests following, one row per account. On 2026-12-15, the public AppView returned an empty list.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first suggestion. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyActorGetSuggestionsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorGetSuggestionsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorGetSuggestionsEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyActorGetSuggestionsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyActorSearchActorsEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.searchActors`,
`GET /xrpc/app.bsky.actor.searchActors` at the public AppView. This endpoint
returns the accounts whose handle, name, or description match a search, one row per account.

### Fields
- `term::Union{Nothing,String}`: the search text, under its old name. Bluesky marks `term` as replaced by `q`. Optional; `nothing` leaves it out of the request.
- `q::Union{Nothing,String}`: the search text to match against the handle, the name, and the description of each account, e.g. `"federal reserve"`. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the best match. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyActorSearchActorsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorSearchActorsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorSearchActorsEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    term::Union{Nothing,String}
    q::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyActorSearchActorsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyActorSearchActorsTypeaheadEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.searchActorsTypeahead`,
`GET /xrpc/app.bsky.actor.searchActorsTypeahead` at the public AppView. This endpoint
returns the accounts whose handle or name starts with a prefix, one row per account, the way an app completes a name as it is typed.

### Fields
- `term::Union{Nothing,String}`: the search text, under its old name. Bluesky marks `term` as replaced by `q`. Optional; `nothing` leaves it out of the request.
- `q::Union{Nothing,String}`: the search text that starts the handle or the name, e.g. `"bsky"`. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `10` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyActorSearchActorsTypeaheadEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorSearchActorsTypeaheadEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorSearchActorsTypeaheadEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    term::Union{Nothing,String}
    q::Union{Nothing,String}
    limit::Union{Nothing,Int64}

    # methods -
    MyBlueskyActorSearchActorsTypeaheadEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyAgeassuranceGetConfigEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.ageassurance.getConfig`,
`GET /xrpc/app.bsky.ageassurance.getConfig` at the public AppView. This endpoint
returns the age-assurance rules of Bluesky for each region, as one row.

### Fields
None: the method `app.bsky.ageassurance.getConfig` takes no parameters.

### Constructors
- `MyBlueskyAgeassuranceGetConfigEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyAgeassuranceGetConfigEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyAgeassuranceGetConfigEndpointModel <: AbstractBlueskyActorEndpointModel

    # methods -
    MyBlueskyAgeassuranceGetConfigEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyActorGetPreferencesEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.actor.getPreferences`,
`GET /xrpc/app.bsky.actor.getPreferences` at the account's host, with the token of the signed-in account. This endpoint
returns the settings of the signed-in account in the Bluesky app, e.g. its saved feeds and its interests, as one row with the column `preferences`, a list of settings.

### Fields
None: the method `app.bsky.actor.getPreferences` takes no parameters.

### Constructors
- `MyBlueskyActorGetPreferencesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyActorGetPreferencesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyActorGetPreferencesEndpointModel <: AbstractBlueskyActorEndpointModel

    # methods -
    MyBlueskyActorGetPreferencesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyAgeassuranceGetStateEndpointModel <: AbstractBlueskyActorEndpointModel

Endpoint model for the Bluesky method `app.bsky.ageassurance.getState`,
`GET /xrpc/app.bsky.ageassurance.getState` at the account's host, with the token of the signed-in account. This endpoint
returns the age-assurance state of the signed-in account in one region, as one row.

### Fields
- `countryCode::String`: the country, as a two-letter code, e.g. `"US"`.
- `regionCode::Union{Nothing,String}`: the region of the country, e.g. `"NY"`. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyAgeassuranceGetStateEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyAgeassuranceGetStateEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyAgeassuranceGetStateEndpointModel <: AbstractBlueskyActorEndpointModel

    # data -
    countryCode::String
    regionCode::Union{Nothing,String}

    # methods -
    MyBlueskyAgeassuranceGetStateEndpointModel() = new(); # empty, the build method sets the fields
end

