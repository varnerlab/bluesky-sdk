# =============================================================================
# BlueskySDK | the models of the graph group
# =============================================================================
# One model for each read method of app.bsky.graph: the accounts and the lists that the signed-in account blocks or mutes. Each method needs
# sign-in.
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

