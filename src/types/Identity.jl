# =============================================================================
# BlueskySDK | the models of the identity group
# =============================================================================
# One model for com.atproto.identity.resolveHandle, which resolves a handle
# to the DID of its account.
# =============================================================================

"""
    mutable struct MyBlueskyIdentityResolveHandleEndpointModel <: AbstractBlueskyIdentityEndpointModel

Endpoint model for the Bluesky method `com.atproto.identity.resolveHandle`,
`GET /xrpc/com.atproto.identity.resolveHandle` at the public AppView. This endpoint
returns the DID of the account that a handle names, as one row.

### Fields
- `handle::String`: the handle, e.g. `"bsky.app"`.

### Constructors
- `MyBlueskyIdentityResolveHandleEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyIdentityResolveHandleEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyIdentityResolveHandleEndpointModel <: AbstractBlueskyIdentityEndpointModel

    # data -
    handle::String

    # methods -
    MyBlueskyIdentityResolveHandleEndpointModel() = new(); # empty, the build method sets the fields
end

