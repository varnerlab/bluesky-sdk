# Label

The Label area reads labels, the tags that moderation services put on accounts and posts, and the declarations of those services.

```@example label
using BlueskySDK

model = build(MyBlueskyLabelQueryLabelsEndpointModel, (uriPatterns = ["at://did:plc:z72i7hdynmk6r22z27h6tvur/*"],));
url(BlueskyClient(), model)
```

## `app.bsky.labeler.getServices`

```@docs
MyBlueskyLabelerGetServicesEndpointModel
build(::Type{MyBlueskyLabelerGetServicesEndpointModel}, ::NamedTuple)
```

## `com.atproto.label.queryLabels`

```@docs
MyBlueskyLabelQueryLabelsEndpointModel
build(::Type{MyBlueskyLabelQueryLabelsEndpointModel}, ::NamedTuple)
```
