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

# === app.bsky.graph.getFollowers BELOW HERE ================================ #
_method(::Type{MyBlueskyGraphGetFollowersEndpointModel})::String = "app.bsky.graph.getFollowers";
_host_kind(::Type{MyBlueskyGraphGetFollowersEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetFollowersEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetFollowersEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetFollowersEndpointModel

Build the endpoint model for `app.bsky.graph.getFollowers` from `data`, and check every value.
This endpoint returns the accounts that follow an account, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetFollowersEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `sort::String` (optional): `"latest"` or `"top"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetFollowersEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetFollowersEndpointModel, (actor = "bsky.app", limit = 100));
```
"""
function build(model::Type{MyBlueskyGraphGetFollowersEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetFollowersEndpointModel

    name = "MyBlueskyGraphGetFollowersEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["latest", "top"], "sort", name);

    return endpoint;
end
# === app.bsky.graph.getFollowers ABOVE HERE ================================ #

# === app.bsky.graph.getFollows BELOW HERE ================================== #
_method(::Type{MyBlueskyGraphGetFollowsEndpointModel})::String = "app.bsky.graph.getFollows";
_host_kind(::Type{MyBlueskyGraphGetFollowsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetFollowsEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetFollowsEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetFollowsEndpointModel

Build the endpoint model for `app.bsky.graph.getFollows` from `data`, and check every value.
This endpoint returns the accounts that an account follows, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetFollowsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `sort::String` (optional): `"latest"` or `"top"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetFollowsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetFollowsEndpointModel, (actor = "bsky.app", limit = 100));
```
"""
function build(model::Type{MyBlueskyGraphGetFollowsEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetFollowsEndpointModel

    name = "MyBlueskyGraphGetFollowsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["latest", "top"], "sort", name);

    return endpoint;
end
# === app.bsky.graph.getFollows ABOVE HERE ================================== #

# === app.bsky.graph.getKnownFollowers BELOW HERE =========================== #
_method(::Type{MyBlueskyGraphGetKnownFollowersEndpointModel})::String = "app.bsky.graph.getKnownFollowers";
_host_kind(::Type{MyBlueskyGraphGetKnownFollowersEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetKnownFollowersEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetKnownFollowersEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetKnownFollowersEndpointModel

Build the endpoint model for `app.bsky.graph.getKnownFollowers` from `data`, and check every value.
This endpoint returns the accounts that follow an account and that the signed-in account follows, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetKnownFollowersEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetKnownFollowersEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetKnownFollowersEndpointModel, (actor = "bsky.app", limit = 50));
```
"""
function build(model::Type{MyBlueskyGraphGetKnownFollowersEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetKnownFollowersEndpointModel

    name = "MyBlueskyGraphGetKnownFollowersEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getKnownFollowers ABOVE HERE =========================== #

# === app.bsky.graph.getSuggestedFollowsByActor BELOW HERE ================== #
_method(::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel})::String = "app.bsky.graph.getSuggestedFollowsByActor";
_host_kind(::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel

Build the endpoint model for `app.bsky.graph.getSuggestedFollowsByActor` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests to someone who follows an account, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel

    name = "MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);

    return endpoint;
end
# === app.bsky.graph.getSuggestedFollowsByActor ABOVE HERE ================== #

# === app.bsky.graph.getLists BELOW HERE ==================================== #
_method(::Type{MyBlueskyGraphGetListsEndpointModel})::String = "app.bsky.graph.getLists";
_host_kind(::Type{MyBlueskyGraphGetListsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetListsEndpointModel})::Function = process_lists_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetListsEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetListsEndpointModel

Build the endpoint model for `app.bsky.graph.getLists` from `data`, and check every value.
This endpoint returns the lists that an account made, one row per list.

### Arguments
- `model::Type{MyBlueskyGraphGetListsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of lists to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `purposes::Vector{String}` (optional): `"modlist"`, `"curatelist"`, or both.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetListsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetListsEndpointModel, (actor = "bsky.app", purposes = ["curatelist"]));
```
"""
function build(model::Type{MyBlueskyGraphGetListsEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetListsEndpointModel

    name = "MyBlueskyGraphGetListsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.purposes = _assert_one_of(_optional_value(data, :purposes, Vector{String}, name), ["modlist", "curatelist"], "purposes", name);

    return endpoint;
end
# === app.bsky.graph.getLists ABOVE HERE ==================================== #

# === app.bsky.graph.getListsWithMembership BELOW HERE ====================== #
_method(::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel})::String = "app.bsky.graph.getListsWithMembership";
_host_kind(::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel})::Function = process_lists_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetListsWithMembershipEndpointModel

Build the endpoint model for `app.bsky.graph.getListsWithMembership` from `data`, and check every value.
This endpoint returns the lists that the signed-in account made, one row per list, with the column `listItem_uri`, the at:// address of the entry of `actor` on the list, or `missing` when `actor` is not on the list.

### Arguments
- `model::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of lists to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `purposes::Vector{String}` (optional): `"modlist"`, `"curatelist"`, or both.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetListsWithMembershipEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetListsWithMembershipEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetListsWithMembershipEndpointModel

    name = "MyBlueskyGraphGetListsWithMembershipEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.purposes = _assert_one_of(_optional_value(data, :purposes, Vector{String}, name), ["modlist", "curatelist"], "purposes", name);

    return endpoint;
end
# === app.bsky.graph.getListsWithMembership ABOVE HERE ====================== #

# === app.bsky.graph.getList BELOW HERE ===================================== #
_method(::Type{MyBlueskyGraphGetListEndpointModel})::String = "app.bsky.graph.getList";
_host_kind(::Type{MyBlueskyGraphGetListEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetListEndpointModel})::Function = process_list_items_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetListEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetListEndpointModel

Build the endpoint model for `app.bsky.graph.getList` from `data`, and check every value.
This endpoint returns the accounts on a list, one row per account.

### Arguments
- `model::Type{MyBlueskyGraphGetListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `list::String` (required): the at:// address of the list.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetListEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `list` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetListEndpointModel, (list = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.list/3l7imyrhlx22f", limit = 100));
```
"""
function build(model::Type{MyBlueskyGraphGetListEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetListEndpointModel

    name = "MyBlueskyGraphGetListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.list = _assert_text(_required_value(data, :list, String, name), "list", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getList ABOVE HERE ===================================== #

# === app.bsky.graph.getActorStarterPacks BELOW HERE ======================== #
_method(::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel})::String = "app.bsky.graph.getActorStarterPacks";
_host_kind(::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetActorStarterPacksEndpointModel

Build the endpoint model for `app.bsky.graph.getActorStarterPacks` from `data`, and check every value.
This endpoint returns the starter packs that an account made, one row per starter pack. A starter pack is a set of accounts and feeds that a new account can follow at once.

### Arguments
- `model::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetActorStarterPacksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetActorStarterPacksEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetActorStarterPacksEndpointModel

    name = "MyBlueskyGraphGetActorStarterPacksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getActorStarterPacks ABOVE HERE ======================== #

# === app.bsky.graph.getStarterPack BELOW HERE ============================== #
_method(::Type{MyBlueskyGraphGetStarterPackEndpointModel})::String = "app.bsky.graph.getStarterPack";
_host_kind(::Type{MyBlueskyGraphGetStarterPackEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetStarterPackEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetStarterPackEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetStarterPackEndpointModel

Build the endpoint model for `app.bsky.graph.getStarterPack` from `data`, and check every value.
This endpoint returns one starter pack, a set of accounts and feeds that a new account can follow at once, as one row.

### Arguments
- `model::Type{MyBlueskyGraphGetStarterPackEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `starterPack::String` (required): the at:// address of the starter pack.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetStarterPackEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `starterPack` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyGraphGetStarterPackEndpointModel, (starterPack = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.starterpack/3l7cddizhsm2d",));
```
"""
function build(model::Type{MyBlueskyGraphGetStarterPackEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetStarterPackEndpointModel

    name = "MyBlueskyGraphGetStarterPackEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.starterPack = _assert_text(_required_value(data, :starterPack, String, name), "starterPack", name);

    return endpoint;
end
# === app.bsky.graph.getStarterPack ABOVE HERE ============================== #

# === app.bsky.graph.getStarterPacks BELOW HERE ============================= #
_method(::Type{MyBlueskyGraphGetStarterPacksEndpointModel})::String = "app.bsky.graph.getStarterPacks";
_host_kind(::Type{MyBlueskyGraphGetStarterPacksEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetStarterPacksEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetStarterPacksEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetStarterPacksEndpointModel

Build the endpoint model for `app.bsky.graph.getStarterPacks` from `data`, and check every value.
This endpoint returns up to 25 starter packs, named by their at:// addresses, one row per starter pack.

### Arguments
- `model::Type{MyBlueskyGraphGetStarterPacksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uris::Vector{String}` (required): the at:// addresses of the starter packs, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetStarterPacksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uris` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetStarterPacksEndpointModel, (uris = ["at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.starterpack/3l7cddizhsm2d"],));
```
"""
function build(model::Type{MyBlueskyGraphGetStarterPacksEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetStarterPacksEndpointModel

    name = "MyBlueskyGraphGetStarterPacksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uris = _assert_items(_required_value(data, :uris, Vector{String}, name), 1, 25, "uris", name);

    return endpoint;
end
# === app.bsky.graph.getStarterPacks ABOVE HERE ============================= #

# === app.bsky.graph.getStarterPacksWithMembership BELOW HERE =============== #
_method(::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel})::String = "app.bsky.graph.getStarterPacksWithMembership";
_host_kind(::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel

Build the endpoint model for `app.bsky.graph.getStarterPacksWithMembership` from `data`, and check every value.
This endpoint returns the starter packs that the signed-in account made, one row per starter pack, with the column `listItem_uri`, the at:// address of the entry of `actor` in the starter pack, or `missing` when `actor` is not in it.

### Arguments
- `model::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel

    name = "MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.getStarterPacksWithMembership ABOVE HERE =============== #

# === app.bsky.graph.searchStarterPacks BELOW HERE ========================== #
_method(::Type{MyBlueskyGraphSearchStarterPacksEndpointModel})::String = "app.bsky.graph.searchStarterPacks";
_host_kind(::Type{MyBlueskyGraphSearchStarterPacksEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphSearchStarterPacksEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphSearchStarterPacksEndpointModel}, data::NamedTuple) -> MyBlueskyGraphSearchStarterPacksEndpointModel

Build the endpoint model for `app.bsky.graph.searchStarterPacks` from `data`, and check every value.
This endpoint returns the starter packs that match a search, one row per starter pack.

### Arguments
- `model::Type{MyBlueskyGraphSearchStarterPacksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `q::String` (required): the search text of the starter packs. Bluesky does not fix its syntax, and recommends the Lucene query syntax.
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphSearchStarterPacksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `q` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphSearchStarterPacksEndpointModel, (q = "economics", limit = 25));
```
"""
function build(model::Type{MyBlueskyGraphSearchStarterPacksEndpointModel}, data::NamedTuple)::MyBlueskyGraphSearchStarterPacksEndpointModel

    name = "MyBlueskyGraphSearchStarterPacksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.q = _assert_text(_required_value(data, :q, String, name), "q", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.searchStarterPacks ABOVE HERE ========================== #

# === app.bsky.graph.searchStarterPacksV2 BELOW HERE ======================== #
_method(::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel})::String = "app.bsky.graph.searchStarterPacksV2";
_host_kind(::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel}, data::NamedTuple) -> MyBlueskyGraphSearchStarterPacksV2EndpointModel

Build the endpoint model for `app.bsky.graph.searchStarterPacksV2` from `data`, and check every value.
This endpoint returns the starter packs that match a search, one row per starter pack, with the sample of members and feeds of each. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of starter packs that match.

### Arguments
- `model::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `q::String` (required): the search text of the starter packs. Bluesky does not fix its syntax, and recommends the Lucene query syntax.
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphSearchStarterPacksV2EndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `q` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphSearchStarterPacksV2EndpointModel, (q = "economics", limit = 25));
```
"""
function build(model::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel}, data::NamedTuple)::MyBlueskyGraphSearchStarterPacksV2EndpointModel

    name = "MyBlueskyGraphSearchStarterPacksV2EndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.q = _assert_text(_required_value(data, :q, String, name), "q", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.graph.searchStarterPacksV2 ABOVE HERE ======================== #

# === app.bsky.graph.getRelationships BELOW HERE ============================ #
_method(::Type{MyBlueskyGraphGetRelationshipsEndpointModel})::String = "app.bsky.graph.getRelationships";
_host_kind(::Type{MyBlueskyGraphGetRelationshipsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyGraphGetRelationshipsEndpointModel})::Function = process_list_response_dataframe;
_list_key(::Type{MyBlueskyGraphGetRelationshipsEndpointModel})::String = "relationships";
_columns(::Type{MyBlueskyGraphGetRelationshipsEndpointModel})::Vector{String} = ["did", "following", "followedBy", "blocking", "blockedBy", "blockingByList", "blockedByList", "actor", "notFound"];

"""
    build(model::Type{MyBlueskyGraphGetRelationshipsEndpointModel}, data::NamedTuple) -> MyBlueskyGraphGetRelationshipsEndpointModel

Build the endpoint model for `app.bsky.graph.getRelationships` from `data`, and check every value.
This endpoint returns whether one account follows, or blocks, each of other accounts, and the reverse, one row per other account. An account that Bluesky does not find is a row with `notFound` set to `true`.

### Arguments
- `model::Type{MyBlueskyGraphGetRelationshipsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `others::Vector{String}` (optional): the other accounts, up to `30`, each as a DID or a handle.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyGraphGetRelationshipsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyGraphGetRelationshipsEndpointModel, (actor = "bsky.app", others = ["did:plc:ewvi7nxzyoun6zhxrhs64oiz"]));
```
"""
function build(model::Type{MyBlueskyGraphGetRelationshipsEndpointModel}, data::NamedTuple)::MyBlueskyGraphGetRelationshipsEndpointModel

    name = "MyBlueskyGraphGetRelationshipsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.others = _assert_items(_optional_value(data, :others, Vector{String}, name), 0, 30, "others", name);

    return endpoint;
end
# === app.bsky.graph.getRelationships ABOVE HERE ============================ #

