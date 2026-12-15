# =============================================================================
# BlueskySDK | the models of the graph group
# =============================================================================
# One model for each read method of app.bsky.graph: followers and follows,
# lists and their members, starter packs, the relationships between accounts,
# and the accounts and lists that the signed-in account blocks or mutes.
# =============================================================================

"""
    mutable struct MyBlueskyGraphGetBlocksEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getBlocks`,
`GET /xrpc/app.bsky.graph.getBlocks` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts that the signed-in account blocks, one row per account.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetBlocksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetBlocksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetBlocksEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetBlocksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetMutesEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getMutes`,
`GET /xrpc/app.bsky.graph.getMutes` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts that the signed-in account mutes, one row per account.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetMutesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetMutesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetMutesEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetMutesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetListBlocksEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getListBlocks`,
`GET /xrpc/app.bsky.graph.getListBlocks` at the account's host, with the token of the signed-in account. This endpoint
returns the moderation lists that the signed-in account blocks, one row per list.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of lists to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first list. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetListBlocksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetListBlocksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetListBlocksEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetListBlocksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetListMutesEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getListMutes`,
`GET /xrpc/app.bsky.graph.getListMutes` at the account's host, with the token of the signed-in account. This endpoint
returns the moderation lists that the signed-in account mutes, one row per list.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of lists to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first list. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetListMutesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetListMutesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetListMutesEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetListMutesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetFollowersEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getFollowers`,
`GET /xrpc/app.bsky.graph.getFollowers` at the public AppView. This endpoint
returns the accounts that follow an account, one row per account.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest follower. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the followers: `"latest"`, newest first, or `"top"`, Bluesky's ranking. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetFollowersEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetFollowersEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetFollowersEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    sort::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetFollowersEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetFollowsEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getFollows`,
`GET /xrpc/app.bsky.graph.getFollows` at the public AppView. This endpoint
returns the accounts that an account follows, one row per account.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest follow. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the follows: `"latest"`, newest first, or `"top"`, Bluesky's ranking. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetFollowsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetFollowsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetFollowsEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    sort::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetFollowsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetKnownFollowersEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getKnownFollowers`,
`GET /xrpc/app.bsky.graph.getKnownFollowers` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts that follow an account and that the signed-in account follows, one row per account.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetKnownFollowersEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetKnownFollowersEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetKnownFollowersEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetKnownFollowersEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getSuggestedFollowsByActor`,
`GET /xrpc/app.bsky.graph.getSuggestedFollowsByActor` at the public AppView. This endpoint
returns the accounts that Bluesky suggests to someone who follows an account, one row per account.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.

### Constructors
- `MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String

    # methods -
    MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetListsEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getLists`,
`GET /xrpc/app.bsky.graph.getLists` at the public AppView. This endpoint
returns the lists that an account made, one row per list.

### Fields
- `actor::String`: the account that made the lists, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of lists to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first list. Optional; `nothing` leaves it out of the request.
- `purposes::Union{Nothing,Vector{String}}`: the kinds of list to return: `"modlist"`, a moderation list, or `"curatelist"`, a list of accounts to read. Bluesky returns every kind when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetListsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetListsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetListsEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    purposes::Union{Nothing,Vector{String}}

    # methods -
    MyBlueskyGraphGetListsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetListsWithMembershipEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getListsWithMembership`,
`GET /xrpc/app.bsky.graph.getListsWithMembership` at the account's host, with the token of the signed-in account. This endpoint
returns the lists that the signed-in account made, one row per list, with the column `listItem_uri`, the at:// address of the entry of `actor` on the list, or `missing` when `actor` is not on the list.

### Fields
- `actor::String`: the account to look for on the lists, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of lists to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first list. Optional; `nothing` leaves it out of the request.
- `purposes::Union{Nothing,Vector{String}}`: the kinds of list to return: `"modlist"`, a moderation list, or `"curatelist"`, a list of accounts to read. Bluesky returns every kind when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetListsWithMembershipEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetListsWithMembershipEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetListsWithMembershipEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    purposes::Union{Nothing,Vector{String}}

    # methods -
    MyBlueskyGraphGetListsWithMembershipEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetListEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getList`,
`GET /xrpc/app.bsky.graph.getList` at the public AppView. This endpoint
returns the accounts on a list, one row per account.

### Fields
- `list::String`: the at:// address of the list, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.list/3l7imyrhlx22f"`.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetListEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    list::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetActorStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getActorStarterPacks`,
`GET /xrpc/app.bsky.graph.getActorStarterPacks` at the public AppView. This endpoint
returns the starter packs that an account made, one row per starter pack. A starter pack is a set of accounts and feeds that a new account can follow at once.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first starter pack. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetActorStarterPacksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetActorStarterPacksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetActorStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetActorStarterPacksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetStarterPackEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getStarterPack`,
`GET /xrpc/app.bsky.graph.getStarterPack` at the public AppView. This endpoint
returns one starter pack, a set of accounts and feeds that a new account can follow at once, as one row.

### Fields
- `starterPack::String`: the at:// address of the starter pack, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.starterpack/3l7cddizhsm2d"`.

### Constructors
- `MyBlueskyGraphGetStarterPackEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetStarterPackEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetStarterPackEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    starterPack::String

    # methods -
    MyBlueskyGraphGetStarterPackEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getStarterPacks`,
`GET /xrpc/app.bsky.graph.getStarterPacks` at the public AppView. This endpoint
returns up to 25 starter packs, named by their at:// addresses, one row per starter pack.

### Fields
- `uris::Vector{String}`: the at:// addresses of the starter packs, between `1` and `25`.

### Constructors
- `MyBlueskyGraphGetStarterPacksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetStarterPacksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    uris::Vector{String}

    # methods -
    MyBlueskyGraphGetStarterPacksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getStarterPacksWithMembership`,
`GET /xrpc/app.bsky.graph.getStarterPacksWithMembership` at the account's host, with the token of the signed-in account. This endpoint
returns the starter packs that the signed-in account made, one row per starter pack, with the column `listItem_uri`, the at:// address of the entry of `actor` in the starter pack, or `missing` when `actor` is not in it.

### Fields
- `actor::String`: the account to look for in the starter packs, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first starter pack. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphSearchStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.searchStarterPacks`,
`GET /xrpc/app.bsky.graph.searchStarterPacks` at the public AppView. This endpoint
returns the starter packs that match a search, one row per starter pack.

### Fields
- `q::String`: the search text of the starter packs. Bluesky does not fix its syntax, and recommends the Lucene query syntax, e.g. `"economics"`.
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `100`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the best match. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphSearchStarterPacksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphSearchStarterPacksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphSearchStarterPacksEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    q::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphSearchStarterPacksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphSearchStarterPacksV2EndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.searchStarterPacksV2`,
`GET /xrpc/app.bsky.graph.searchStarterPacksV2` at the public AppView. This endpoint
returns the starter packs that match a search, one row per starter pack, with the sample of members and feeds of each. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of starter packs that match.

### Fields
- `q::String`: the search text of the starter packs. Bluesky does not fix its syntax, and recommends the Lucene query syntax, e.g. `"economics"`.
- `limit::Union{Nothing,Int64}`: the largest number of starter packs to return, between `1` and `100`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the best match. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphSearchStarterPacksV2EndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphSearchStarterPacksV2EndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphSearchStarterPacksV2EndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    q::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyGraphSearchStarterPacksV2EndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyGraphGetRelationshipsEndpointModel <: AbstractBlueskyGraphEndpointModel

Endpoint model for the Bluesky method `app.bsky.graph.getRelationships`,
`GET /xrpc/app.bsky.graph.getRelationships` at the public AppView. This endpoint
returns whether one account follows, or blocks, each of other accounts, and the reverse, one row per other account. An account that Bluesky does not find is a row with `notFound` set to `true`.

### Fields
- `actor::String`: the account whose relationships to return, as a handle, e.g. `"bsky.app"`, or as a DID.
- `others::Union{Nothing,Vector{String}}`: the other accounts, up to `30`, each as a DID or a handle. Bluesky answered `notFound` for a handle on 2026-12-15, so give a DID. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyGraphGetRelationshipsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyGraphGetRelationshipsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyGraphGetRelationshipsEndpointModel <: AbstractBlueskyGraphEndpointModel

    # data -
    actor::String
    others::Union{Nothing,Vector{String}}

    # methods -
    MyBlueskyGraphGetRelationshipsEndpointModel() = new(); # empty, the build method sets the fields
end

