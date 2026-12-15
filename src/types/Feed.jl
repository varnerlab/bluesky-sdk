# =============================================================================
# BlueskySDK | the models of the feed group
# =============================================================================
# One model for each read method of app.bsky.feed and app.bsky.embed: an
# account's posts, threads, likes, reposts, quotes, feed generators, keyword
# search, and the preview of a link.
# =============================================================================

"""
    mutable struct MyBlueskyFeedGetAuthorFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getAuthorFeed`,
`GET /xrpc/app.bsky.feed.getAuthorFeed` at the public AppView. This endpoint
returns the posts and reposts of one account, newest first, one row per item.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of items to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Optional; `nothing` starts from the newest item.
- `filter::Union{Nothing,String}`: which items to return: `"posts_with_replies"` (the default), `"posts_and_replies_only"` (posts and replies, without reposts), `"posts_no_replies"`, `"posts_with_media"`, `"posts_and_author_threads"`, or `"posts_with_video"`. Optional; `nothing` leaves it out of the request.
- `includePins::Union{Nothing,Bool}`: whether to put the account's pinned post first. Bluesky leaves the pinned post out when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetAuthorFeedEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetAuthorFeedEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetAuthorFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    filter::Union{Nothing,String}
    includePins::Union{Nothing,Bool}

    # methods -
    MyBlueskyFeedGetAuthorFeedEndpointModel() = new(); # empty, the build method sets the fields
end
