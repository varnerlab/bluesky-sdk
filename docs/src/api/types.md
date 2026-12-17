# Types and column names

## Package

```@docs
BlueskySDK
```

## Endpoint types

Every endpoint model belongs to the abstract type of its area. A method that takes `AbstractBlueskyFeedEndpointModel`, for example, accepts any model of the [Feed page](../endpoints/feed.md).

```@docs
AbstractBlueskyEndpointModel
AbstractBlueskyAccountEndpointModel
AbstractBlueskyActorEndpointModel
AbstractBlueskyFeedEndpointModel
AbstractBlueskyGraphEndpointModel
AbstractBlueskyIdentityEndpointModel
AbstractBlueskyLabelEndpointModel
AbstractBlueskyNotificationEndpointModel
AbstractBlueskyRepoEndpointModel
AbstractBlueskySyncEndpointModel
AbstractBlueskyUnspeccedEndpointModel
```

## Column names

These constants give the columns of each kind of table, in order.

```@docs
BLUESKY_POST_COLUMNS
BLUESKY_FEED_COLUMNS
BLUESKY_THREAD_COLUMNS
BLUESKY_LIKE_COLUMNS
BLUESKY_FEED_GENERATOR_COLUMNS
BLUESKY_BOOKMARK_COLUMNS
BLUESKY_DRAFT_COLUMNS
BLUESKY_ACTOR_COLUMNS
BLUESKY_LIST_COLUMNS
BLUESKY_LIST_ITEM_COLUMNS
BLUESKY_STARTER_PACK_COLUMNS
BLUESKY_NOTIFICATION_COLUMNS
BLUESKY_NOTIFICATION_GROUP_COLUMNS
BLUESKY_LABEL_COLUMNS
BLUESKY_LABELER_COLUMNS
BLUESKY_TREND_COLUMNS
BLUESKY_RECORD_COLUMNS
BLUESKY_REPO_COLUMNS
BLUESKY_HOST_COLUMNS
```
