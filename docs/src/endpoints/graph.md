# Graph

The Graph area reads the connections between accounts: followers and follows, lists, starter packs, the relationships between two accounts, and suggested follows. The methods that read the signed-in account's blocks, mutes, known followers, and memberships need the credentials file.

```@example graph
using BlueskySDK

model = build(MyBlueskyGraphGetFollowersEndpointModel, (actor = "bsky.app", limit = 50));
url(BlueskyClient(), model)
```

## `app.bsky.graph.getActorStarterPacks`

```@docs
MyBlueskyGraphGetActorStarterPacksEndpointModel
build(::Type{MyBlueskyGraphGetActorStarterPacksEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getBlocks`

```@docs
MyBlueskyGraphGetBlocksEndpointModel
build(::Type{MyBlueskyGraphGetBlocksEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getFollowers`

```@docs
MyBlueskyGraphGetFollowersEndpointModel
build(::Type{MyBlueskyGraphGetFollowersEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getFollows`

```@docs
MyBlueskyGraphGetFollowsEndpointModel
build(::Type{MyBlueskyGraphGetFollowsEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getKnownFollowers`

```@docs
MyBlueskyGraphGetKnownFollowersEndpointModel
build(::Type{MyBlueskyGraphGetKnownFollowersEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getList`

```@docs
MyBlueskyGraphGetListEndpointModel
build(::Type{MyBlueskyGraphGetListEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getListBlocks`

```@docs
MyBlueskyGraphGetListBlocksEndpointModel
build(::Type{MyBlueskyGraphGetListBlocksEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getListMutes`

```@docs
MyBlueskyGraphGetListMutesEndpointModel
build(::Type{MyBlueskyGraphGetListMutesEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getLists`

```@docs
MyBlueskyGraphGetListsEndpointModel
build(::Type{MyBlueskyGraphGetListsEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getListsWithMembership`

```@docs
MyBlueskyGraphGetListsWithMembershipEndpointModel
build(::Type{MyBlueskyGraphGetListsWithMembershipEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getMutes`

```@docs
MyBlueskyGraphGetMutesEndpointModel
build(::Type{MyBlueskyGraphGetMutesEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getRelationships`

```@docs
MyBlueskyGraphGetRelationshipsEndpointModel
build(::Type{MyBlueskyGraphGetRelationshipsEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getStarterPack`

```@docs
MyBlueskyGraphGetStarterPackEndpointModel
build(::Type{MyBlueskyGraphGetStarterPackEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getStarterPacks`

```@docs
MyBlueskyGraphGetStarterPacksEndpointModel
build(::Type{MyBlueskyGraphGetStarterPacksEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getStarterPacksWithMembership`

```@docs
MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel
build(::Type{MyBlueskyGraphGetStarterPacksWithMembershipEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.getSuggestedFollowsByActor`

```@docs
MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel
build(::Type{MyBlueskyGraphGetSuggestedFollowsByActorEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.searchStarterPacks`

```@docs
MyBlueskyGraphSearchStarterPacksEndpointModel
build(::Type{MyBlueskyGraphSearchStarterPacksEndpointModel}, ::NamedTuple)
```

## `app.bsky.graph.searchStarterPacksV2`

```@docs
MyBlueskyGraphSearchStarterPacksV2EndpointModel
build(::Type{MyBlueskyGraphSearchStarterPacksV2EndpointModel}, ::NamedTuple)
```
