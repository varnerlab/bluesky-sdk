# =============================================================================
# BlueskySDK | the build methods of the label group
# =============================================================================
# The build(...) method of each model of app.bsky.labeler, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === app.bsky.labeler.getServices BELOW HERE =============================== #
_method(::Type{MyBlueskyLabelerGetServicesEndpointModel})::String = "app.bsky.labeler.getServices";
_host_kind(::Type{MyBlueskyLabelerGetServicesEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyLabelerGetServicesEndpointModel})::Function = process_labelers_response_dataframe;

"""
    build(model::Type{MyBlueskyLabelerGetServicesEndpointModel}, data::NamedTuple) -> MyBlueskyLabelerGetServicesEndpointModel

Build the endpoint model for `app.bsky.labeler.getServices` from `data`, and check every value.
This endpoint returns the labelers, the moderation services that put labels on posts and accounts, named by their DIDs, one row per labeler.

### Arguments
- `model::Type{MyBlueskyLabelerGetServicesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `dids::Vector{String}` (required): the DIDs of the labelers, at least `1`.
    - `detailed::Bool` (optional): `true` adds the policies of each labeler.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyLabelerGetServicesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `dids` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyLabelerGetServicesEndpointModel, (dids = ["did:plc:ar7c4by46qjdydhdevvrndac"], detailed = true));
```
"""
function build(model::Type{MyBlueskyLabelerGetServicesEndpointModel}, data::NamedTuple)::MyBlueskyLabelerGetServicesEndpointModel

    name = "MyBlueskyLabelerGetServicesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.dids = _assert_items(_required_value(data, :dids, Vector{String}, name), 1, typemax(Int64), "dids", name);
    endpoint.detailed = _optional_value(data, :detailed, Bool, name);

    return endpoint;
end
# === app.bsky.labeler.getServices ABOVE HERE =============================== #

