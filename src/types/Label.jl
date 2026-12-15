# =============================================================================
# BlueskySDK | the models of the label group
# =============================================================================
# One model for each read method of app.bsky.labeler: the labelers, the
# moderation services that put labels on posts and accounts; and one model
# for com.atproto.label.queryLabels, the labels themselves.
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


"""
    mutable struct MyBlueskyLabelQueryLabelsEndpointModel <: AbstractBlueskyLabelEndpointModel

Endpoint model for the Bluesky method `com.atproto.label.queryLabels`,
`GET /xrpc/com.atproto.label.queryLabels` at the public AppView. This endpoint
returns the labels that labelers, the moderation services, put on accounts and records, one row per label.

On 2026-12-15, the public AppView refused a request without `sources` ("source dids are required") and a pattern with `*` ("wildcards not supported").

### Fields
- `uriPatterns::Vector{String}`: the DIDs and at:// addresses whose labels to return, at least `1`. Bluesky's definition allows a prefix that ends in `*`, which the public AppView refused on 2026-12-15.
- `sources::Union{Nothing,Vector{String}}`: the DIDs of the labelers whose labels to return, e.g. `["did:plc:ar7c4by46qjdydhdevvrndac"]`, Bluesky's own moderation service. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of labels to return, between `1` and `250`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first label. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyLabelQueryLabelsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyLabelQueryLabelsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyLabelQueryLabelsEndpointModel <: AbstractBlueskyLabelEndpointModel

    # data -
    uriPatterns::Vector{String}
    sources::Union{Nothing,Vector{String}}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyLabelQueryLabelsEndpointModel() = new(); # empty, the build method sets the fields
end

