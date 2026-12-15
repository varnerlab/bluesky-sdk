# =============================================================================
# BlueskySDK | the build methods of the graph group
# =============================================================================
# The build(...) method of each model of app.bsky.graph, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === app.bsky.graph.getBlocks BELOW HERE =================================== #
_method(::Type{MyBlueskyGraphGetBlocksEndpointModel})::String = "app.bsky.graph.getBlocks";
_host_kind(::Type{MyBlueskyGraphGetBlocksEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetBlocksEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetBlocksEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetBlocksEndpointModel

Build the endpoint model for `app.bsky.graph.getBlocks` from `data`, and check every value.
This endpoint returns the accounts that the signed-in account blocks, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetBlocksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetBlocksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetBlocksEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyGraphGetBlocksEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetBlocksEndpointModel

    name = "MyBlueskyGraphGetBlocksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getBlocks ABOVE HERE =================================== #

# === app.bsky.graph.getMutes BELOW HERE ==================================== #
_method(::Type{MyBlueskyGraphGetMutesEndpointModel})::String = "app.bsky.graph.getMutes";
_host_kind(::Type{MyBlueskyGraphGetMutesEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetMutesEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetMutesEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetMutesEndpointModel

Build the endpoint model for `app.bsky.graph.getMutes` from `data`, and check every value.
This endpoint returns the accounts that the signed-in account mutes, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetMutesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetMutesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetMutesEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyGraphGetMutesEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetMutesEndpointModel

    name = "MyBlueskyGraphGetMutesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getMutes ABOVE HERE ==================================== #

# === app.bsky.graph.getListBlocks BELOW HERE =============================== #
_method(::Type{MyBlueskyGraphGetListBlocksEndpointModel})::String = "app.bsky.graph.getListBlocks";
_host_kind(::Type{MyBlueskyGraphGetListBlocksEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetListBlocksEndpointModel})::Function = process_lists_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetListBlocksEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetListBlocksEndpointModel

Build the endpoint model for `app.bsky.graph.getListBlocks` from `data`, and check every value.
This endpoint returns the moderation lists that the signed-in account blocks, one row per list.

### Arguments
- `model::Type{MyBlueskyGraphGetListBlocksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of lists to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetListBlocksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetListBlocksEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyGraphGetListBlocksEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetListBlocksEndpointModel

    name = "MyBlueskyGraphGetListBlocksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getListBlocks ABOVE HERE =============================== #

# === app.bsky.graph.getListMutes BELOW HERE ================================ #
_method(::Type{MyBlueskyGraphGetListMutesEndpointModel})::String = "app.bsky.graph.getListMutes";
_host_kind(::Type{MyBlueskyGraphGetListMutesEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetListMutesEndpointModel})::Function = process_lists_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetListMutesEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetListMutesEndpointModel

Build the endpoint model for `app.bsky.graph.getListMutes` from `data`, and check every value.
This endpoint returns the moderation lists that the signed-in account mutes, one row per list.

### Arguments
- `model::Type{MyBlueskyGraphGetListMutesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of lists to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetListMutesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetListMutesEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyGraphGetListMutesEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetListMutesEndpointModel

    name = "MyBlueskyGraphGetListMutesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getListMutes ABOVE HERE ================================ #

