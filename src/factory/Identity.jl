# =============================================================================
# BlueskySDK | the build methods of the identity group
# =============================================================================
# The build(...) method of com.atproto.identity.resolveHandle, and the facts the
# package keeps about the model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === com.atproto.identity.resolveHandle BELOW HERE ========================= #
_method(::Type{MyBlueskyIdentityResolveHandleEndpointModel})::String = "com.atproto.identity.resolveHandle";
_host_kind(::Type{MyBlueskyIdentityResolveHandleEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyIdentityResolveHandleEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyIdentityResolveHandleEndpointModel})::Vector{String} = ["did"];

"""
    build(model::Type{MyBlueskyIdentityResolveHandleEndpointModel}, data::NamedTuple) -> MyBlueskyIdentityResolveHandleEndpointModel

Build the endpoint model for `com.atproto.identity.resolveHandle` from `data`, and check every value.
This endpoint returns the DID of the account that a handle names, as one row.

### Arguments
- `model::Type{MyBlueskyIdentityResolveHandleEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `handle::String` (required): the handle, e.g. `"bsky.app"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyIdentityResolveHandleEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `handle` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyIdentityResolveHandleEndpointModel, (handle = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyIdentityResolveHandleEndpointModel}, data::NamedTuple)::MyBlueskyIdentityResolveHandleEndpointModel

    name = "MyBlueskyIdentityResolveHandleEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.handle = _assert_text(_required_value(data, :handle, String, name), "handle", name);

    return endpoint;
end
# === com.atproto.identity.resolveHandle ABOVE HERE ========================= #

