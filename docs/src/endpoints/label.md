# Label

The Label area reads labels, the tags that moderation services put on accounts and posts, and the declarations of those services. The public host needs `sources`, the DIDs of the moderation services, and refuses a pattern with `*`. The example asks for the labels that Bluesky's moderation service, `did:plc:ar7c4by46qjdydhdevvrndac`, put on the account `bsky.app`.

```@example label
using BlueskySDK

model = build(MyBlueskyLabelQueryLabelsEndpointModel, (uriPatterns = ["did:plc:z72i7hdynmk6r22z27h6tvur"], sources = ["did:plc:ar7c4by46qjdydhdevvrndac"]));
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
