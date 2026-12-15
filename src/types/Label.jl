# =============================================================================
# BlueskySDK | the models of the label group
# =============================================================================
# One model for each read method of app.bsky.labeler: the labelers, the
# moderation services that put labels on posts and accounts.
# =============================================================================

"""
    mutable struct MyBlueskyLabelerGetServicesEndpointModel <: AbstractBlueskyLabelEndpointModel

Endpoint model for the Bluesky method `app.bsky.labeler.getServices`,
`GET /xrpc/app.bsky.labeler.getServices` at the public AppView. This endpoint
returns the labelers, the moderation services that put labels on posts and accounts, named by their DIDs, one row per labeler.

### Fields
- `dids::Vector{String}`: the DIDs of the labelers, at least `1`, e.g. `["did:plc:ar7c4by46qjdydhdevvrndac"]`, Bluesky's own moderation service.
- `detailed::Union{Nothing,Bool}`: `true` adds the policies of each labeler, the labels it puts and what each means. Bluesky uses `false` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyLabelerGetServicesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyLabelerGetServicesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyLabelerGetServicesEndpointModel <: AbstractBlueskyLabelEndpointModel

    # data -
    dids::Vector{String}
    detailed::Union{Nothing,Bool}

    # methods -
    MyBlueskyLabelerGetServicesEndpointModel() = new(); # empty, the build method sets the fields
end

