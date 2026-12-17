# Feed

The Feed area reads posts: the posts of an account, the thread around a post, posts by their addresses, the earlier versions of an edited post, the posts that quote a post, the accounts that liked or reposted a post, custom feeds and the services that make them, the signed-in account's timeline, the search of posts, and the preview of a link. The search of posts, `app.bsky.feed.searchPosts` and `app.bsky.feed.searchPostsV2`, the timeline, and `app.bsky.feed.getActorLikes` need the credentials file. The example builds a search of two days; the call `url(...)` sends no request, so the example needs no account.

```@example feed
using BlueskySDK

model = build(MyBlueskyFeedSearchPostsEndpointModel, (q = "federal reserve", since = "2026-12-08", until = "2026-12-10", limit = 100));
url(BlueskyClient(), model)
```

## `app.bsky.embed.getEmbedExternalView`

```@docs
MyBlueskyEmbedGetEmbedExternalViewEndpointModel
build(::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getActorFeeds`

```@docs
MyBlueskyFeedGetActorFeedsEndpointModel
build(::Type{MyBlueskyFeedGetActorFeedsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getActorLikes`

```@docs
MyBlueskyFeedGetActorLikesEndpointModel
build(::Type{MyBlueskyFeedGetActorLikesEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getAuthorFeed`

```@docs
MyBlueskyFeedGetAuthorFeedEndpointModel
build(::Type{MyBlueskyFeedGetAuthorFeedEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getFeed`

```@docs
MyBlueskyFeedGetFeedEndpointModel
build(::Type{MyBlueskyFeedGetFeedEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getFeedGenerator`

```@docs
MyBlueskyFeedGetFeedGeneratorEndpointModel
build(::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getFeedGenerators`

```@docs
MyBlueskyFeedGetFeedGeneratorsEndpointModel
build(::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getLikes`

```@docs
MyBlueskyFeedGetLikesEndpointModel
build(::Type{MyBlueskyFeedGetLikesEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getListFeed`

```@docs
MyBlueskyFeedGetListFeedEndpointModel
build(::Type{MyBlueskyFeedGetListFeedEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getPostThread`

```@docs
MyBlueskyFeedGetPostThreadEndpointModel
build(::Type{MyBlueskyFeedGetPostThreadEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getPostVersions`

```@docs
MyBlueskyFeedGetPostVersionsEndpointModel
build(::Type{MyBlueskyFeedGetPostVersionsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getPosts`

```@docs
MyBlueskyFeedGetPostsEndpointModel
build(::Type{MyBlueskyFeedGetPostsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getQuotes`

```@docs
MyBlueskyFeedGetQuotesEndpointModel
build(::Type{MyBlueskyFeedGetQuotesEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getRepostedBy`

```@docs
MyBlueskyFeedGetRepostedByEndpointModel
build(::Type{MyBlueskyFeedGetRepostedByEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getSuggestedFeeds`

```@docs
MyBlueskyFeedGetSuggestedFeedsEndpointModel
build(::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.getTimeline`

```@docs
MyBlueskyFeedGetTimelineEndpointModel
build(::Type{MyBlueskyFeedGetTimelineEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.searchPosts`

```@docs
MyBlueskyFeedSearchPostsEndpointModel
build(::Type{MyBlueskyFeedSearchPostsEndpointModel}, ::NamedTuple)
```

## `app.bsky.feed.searchPostsV2`

```@docs
MyBlueskyFeedSearchPostsV2EndpointModel
build(::Type{MyBlueskyFeedSearchPostsV2EndpointModel}, ::NamedTuple)
```
