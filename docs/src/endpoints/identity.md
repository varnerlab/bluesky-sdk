# Identity

The Identity area turns a handle, e.g., `bsky.app`, into the account's DID, the identifier that stays the same when the account changes its handle.

```@example identity
using BlueskySDK

model = build(MyBlueskyIdentityResolveHandleEndpointModel, (handle = "bsky.app",));
url(BlueskyClient(), model)
```

## `com.atproto.identity.resolveHandle`

```@docs
MyBlueskyIdentityResolveHandleEndpointModel
build(::Type{MyBlueskyIdentityResolveHandleEndpointModel}, ::NamedTuple)
```
