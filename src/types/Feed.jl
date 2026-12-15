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

"""
    mutable struct MyBlueskyFeedGetRepostedByEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getRepostedBy`,
`GET /xrpc/app.bsky.feed.getRepostedBy` at the public AppView. This endpoint
returns the accounts that reposted a post, one row per account.

### Fields
- `uri::String`: the at:// address of the post, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.
- `cid::Union{Nothing,String}`: the CID, the content hash, of one version of the post. With a CID, Bluesky returns only the reposts of that version. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest repost. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetRepostedByEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetRepostedByEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetRepostedByEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uri::String
    cid::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetRepostedByEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getFeed`,
`GET /xrpc/app.bsky.feed.getFeed` at the public AppView. This endpoint
returns the posts of a feed generator, a custom feed such as Bluesky's Discover feed, one row per item.

### Fields
- `feed::String`: the at:// address of the feed generator, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot"`, Bluesky's Discover feed.
- `limit::Union{Nothing,Int64}`: the largest number of items to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first item. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetFeedEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetFeedEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    feed::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetFeedEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetListFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getListFeed`,
`GET /xrpc/app.bsky.feed.getListFeed` at the public AppView. This endpoint
returns the recent posts and reposts of the accounts on a list, newest first, one row per item.

### Fields
- `list::String`: the at:// address of the list, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.list/3l7imyrhlx22f"`.
- `limit::Union{Nothing,Int64}`: the largest number of items to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest item. Optional; `nothing` leaves it out of the request.
- `since::Union{Nothing,String}`: a cursor from the `"startCursor"` metadata of an earlier table. With `since`, Bluesky returns only the items newer than that cursor, newest first. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetListFeedEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetListFeedEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetListFeedEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    list::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    since::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetListFeedEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetPostsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getPosts`,
`GET /xrpc/app.bsky.feed.getPosts` at the public AppView. This endpoint
returns up to 25 posts, named by their at:// addresses, one row per post. A post that was deleted, or that Bluesky does not show, has no row, so the table can have fewer rows than `uris` has addresses.

### Fields
- `uris::Vector{String}`: the at:// addresses of the posts, between `1` and `25`.

### Constructors
- `MyBlueskyFeedGetPostsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetPostsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetPostsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uris::Vector{String}

    # methods -
    MyBlueskyFeedGetPostsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetQuotesEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getQuotes`,
`GET /xrpc/app.bsky.feed.getQuotes` at the public AppView. This endpoint
returns the posts that quote a post, one row per quoting post.

### Fields
- `uri::String`: the at:// address of the quoted post, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.
- `cid::Union{Nothing,String}`: the CID, the content hash, of one version of the post. With a CID, Bluesky returns only the quotes of that version. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of posts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first quote. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the quotes: `"latest"`, newest first, which Bluesky uses when it is left out, or `"top"`, most liked first. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetQuotesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetQuotesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetQuotesEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uri::String
    cid::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    sort::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetQuotesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetPostVersionsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getPostVersions`,
`GET /xrpc/app.bsky.feed.getPostVersions` at the public AppView. This endpoint
returns the versions of a post that Bluesky accepted as edits, one row per version.

### Fields
- `uri::String`: the at:// address of the post, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.

### Constructors
- `MyBlueskyFeedGetPostVersionsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetPostVersionsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetPostVersionsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uri::String

    # methods -
    MyBlueskyFeedGetPostVersionsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetPostThreadEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getPostThread`,
`GET /xrpc/app.bsky.feed.getPostThread` at the public AppView. This endpoint
returns the thread around a post: the posts it answers, the post, and the replies, one row per post, with its depth in the thread.

### Fields
- `uri::String`: the at:// address of the post, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.
- `depth::Union{Nothing,Int64}`: how many levels of replies to return, between `0` and `1000`. Bluesky returns `6` when it is left out. Optional; `nothing` leaves it out of the request.
- `parentHeight::Union{Nothing,Int64}`: how many levels of parent posts to return, between `0` and `1000`. Bluesky returns `80` when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetPostThreadEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetPostThreadEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetPostThreadEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uri::String
    depth::Union{Nothing,Int64}
    parentHeight::Union{Nothing,Int64}

    # methods -
    MyBlueskyFeedGetPostThreadEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetActorFeedsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getActorFeeds`,
`GET /xrpc/app.bsky.feed.getActorFeeds` at the public AppView. This endpoint
returns the feed generators, the custom feeds, that one account made, one row per feed generator.

### Fields
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.
- `limit::Union{Nothing,Int64}`: the largest number of feed generators to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first feed generator. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetActorFeedsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetActorFeedsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetActorFeedsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetActorFeedsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetFeedGeneratorEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getFeedGenerator`,
`GET /xrpc/app.bsky.feed.getFeedGenerator` at the public AppView. This endpoint
returns one feed generator, as one row. The table's metadata holds `"isOnline"` and `"isValid"`, whether the feed generator answers and whether its answers are valid.

### Fields
- `feed::String`: the at:// address of the feed generator, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot"`, Bluesky's Discover feed.

### Constructors
- `MyBlueskyFeedGetFeedGeneratorEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetFeedGeneratorEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetFeedGeneratorEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    feed::String

    # methods -
    MyBlueskyFeedGetFeedGeneratorEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetFeedGeneratorsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getFeedGenerators`,
`GET /xrpc/app.bsky.feed.getFeedGenerators` at the public AppView. This endpoint
returns several feed generators, named by their at:// addresses, one row per feed generator.

### Fields
- `feeds::Vector{String}`: the at:// addresses of the feed generators, at least `1`.

### Constructors
- `MyBlueskyFeedGetFeedGeneratorsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetFeedGeneratorsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetFeedGeneratorsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    feeds::Vector{String}

    # methods -
    MyBlueskyFeedGetFeedGeneratorsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetSuggestedFeedsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getSuggestedFeeds`,
`GET /xrpc/app.bsky.feed.getSuggestedFeeds` at the public AppView. This endpoint
returns the feed generators that Bluesky suggests, one row per feed generator.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of feed generators to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first suggestion. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetSuggestedFeedsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetSuggestedFeedsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetSuggestedFeedsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetSuggestedFeedsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetLikesEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getLikes`,
`GET /xrpc/app.bsky.feed.getLikes` at the public AppView. This endpoint
returns the likes of a post, one row per like, with the account that liked the post.

### Fields
- `uri::String`: the at:// address of the liked post, e.g. `"at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"`.
- `cid::Union{Nothing,String}`: the CID, the content hash, of one version of the post. With a CID, Bluesky returns only the likes of that version. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of likes to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest like. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetLikesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetLikesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetLikesEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    uri::String
    cid::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetLikesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyEmbedGetEmbedExternalViewEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.embed.getEmbedExternalView`,
`GET /xrpc/app.bsky.embed.getEmbedExternalView` at the public AppView. This endpoint
returns the preview of a web page that carries a Bluesky record, the view an app shows for a link, as one row. A page without a record gives a row of missing values.

### Fields
- `url::String`: the web address of the page, as pasted into a post, e.g. `"https://docs.bsky.app/blog"`.
- `canonicalUri::Union{Nothing,String}`: the at:// address of the record found on the page. When given, Bluesky uses this address and ignores `uris`. Optional; `nothing` leaves it out of the request.
- `uris::Union{Nothing,Vector{String}}`: up to `4` at:// addresses of records on the page, the older way to name the record. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyEmbedGetEmbedExternalViewEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyEmbedGetEmbedExternalViewEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyEmbedGetEmbedExternalViewEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    url::String
    canonicalUri::Union{Nothing,String}
    uris::Union{Nothing,Vector{String}}

    # methods -
    MyBlueskyEmbedGetEmbedExternalViewEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedSearchPostsEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.searchPosts`,
`GET /xrpc/app.bsky.feed.searchPosts` at the account's host, with the token of the signed-in account. This endpoint
returns the posts that match a search, one row per post. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of posts that match.

### Fields
- `q::String`: the search text of the posts. Bluesky does not fix its syntax, and recommends the Lucene query syntax, e.g. `"inflation"`.
- `sort::Union{Nothing,String}`: the order of the posts: `"latest"`, newest first, which Bluesky uses when it is left out, or `"top"`, Bluesky's ranking. Optional; `nothing` leaves it out of the request.
- `since::Union{Nothing,String}`: the earliest time of a post, included: a date, e.g. `"2026-12-08"`, or a time in UTC, e.g. `"2026-12-08T14:00:00Z"`. Bluesky compares this time with the time it sorts the post by, which can differ from the time the post says it was made. Optional; `nothing` leaves it out of the request.
- `until::Union{Nothing,String}`: the time before which a post must come, not included, as a date or a time, in the form of `since`. Optional; `nothing` leaves it out of the request.
- `mentions::Union{Nothing,String}`: an account that the posts mention, as a handle or a DID. Optional; `nothing` leaves it out of the request.
- `author::Union{Nothing,String}`: the account that wrote the posts, as a handle or a DID. Optional; `nothing` leaves it out of the request.
- `lang::Union{Nothing,String}`: the language of the posts, as a language code, e.g. `"en"`. Optional; `nothing` leaves it out of the request.
- `domain::Union{Nothing,String}`: a domain that the posts link to, e.g. `"federalreserve.gov"`. Optional; `nothing` leaves it out of the request.
- `url::Union{Nothing,String}`: a web address that the posts link to. Optional; `nothing` leaves it out of the request.
- `tag::Union{Nothing,Vector{String}}`: the hashtags that each post carries, all of them, without the `#`, e.g. `["inflation"]`. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of posts to return, between `1` and `100`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first result. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedSearchPostsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedSearchPostsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedSearchPostsEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    q::String
    sort::Union{Nothing,String}
    since::Union{Nothing,String}
    until::Union{Nothing,String}
    mentions::Union{Nothing,String}
    author::Union{Nothing,String}
    lang::Union{Nothing,String}
    domain::Union{Nothing,String}
    url::Union{Nothing,String}
    tag::Union{Nothing,Vector{String}}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedSearchPostsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedSearchPostsV2EndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.searchPostsV2`,
`GET /xrpc/app.bsky.feed.searchPostsV2` at the account's host, with the token of the signed-in account. This endpoint
returns the posts that match a search text or filters, one row per post. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of posts that match. The search needs `query` or at least one filter.

### Fields
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first result. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of posts to return, between `1` and `100`. Bluesky returns `25` when it is left out. Optional; `nothing` leaves it out of the request.
- `query::Union{Nothing,String}`: the search text of the posts, e.g. `"inflation"`. The search needs `query` or at least one filter. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the posts: `"recent"`, newest first, or `"top"`, Bluesky's ranking. Optional; `nothing` leaves it out of the request.
- `authors::Union{Nothing,Vector{String}}`: accounts, as handles or DIDs; a post must be by one of them. Optional; `nothing` leaves it out of the request.
- `mentions::Union{Nothing,Vector{String}}`: accounts, as handles or DIDs; a post must mention one of them. Optional; `nothing` leaves it out of the request.
- `domains::Union{Nothing,Vector{String}}`: domains; a post must link to one of them. Optional; `nothing` leaves it out of the request.
- `urls::Union{Nothing,Vector{String}}`: web addresses; a post must link to one of them. Optional; `nothing` leaves it out of the request.
- `embeddedAtUris::Union{Nothing,Vector{String}}`: at:// addresses of records; a post must embed one of them, e.g. quote one of the posts. Optional; `nothing` leaves it out of the request.
- `hashtags::Union{Nothing,Vector{String}}`: hashtags, without the `#`; a post must carry one of them. Optional; `nothing` leaves it out of the request.
- `topics::Union{Nothing,Vector{String}}`: topics; a post must declare one of them as its topic. Optional; `nothing` leaves it out of the request.
- `excludeAuthors::Union{Nothing,Vector{String}}`: accounts, as handles or DIDs, whose posts are left out. Optional; `nothing` leaves it out of the request.
- `excludeMentions::Union{Nothing,Vector{String}}`: accounts, as handles or DIDs; a post that mentions one of them is left out. Optional; `nothing` leaves it out of the request.
- `excludeDomains::Union{Nothing,Vector{String}}`: domains; a post that links to one of them is left out. Optional; `nothing` leaves it out of the request.
- `excludeUrls::Union{Nothing,Vector{String}}`: web addresses; a post that links to one of them is left out. Optional; `nothing` leaves it out of the request.
- `excludeEmbeddedAtUris::Union{Nothing,Vector{String}}`: at:// addresses of records; a post that embeds one of them is left out. Optional; `nothing` leaves it out of the request.
- `excludeHashtags::Union{Nothing,Vector{String}}`: hashtags, without the `#`; a post that carries one of them is left out. Optional; `nothing` leaves it out of the request.
- `since::Union{Nothing,String}`: the earliest time that Bluesky saw a post, included: a date, e.g. `"2026-12-08"`, or a time in UTC, e.g. `"2026-12-08T14:00:00Z"`. Optional; `nothing` leaves it out of the request.
- `until::Union{Nothing,String}`: the time before which Bluesky saw a post, not included, as a date or a time, in the form of `since`. Bluesky uses the present time when it is left out. Optional; `nothing` leaves it out of the request.
- `allTime::Union{Nothing,Bool}`: `true` searches every post that Bluesky keeps, in place of only the recent posts. Optional; `nothing` leaves it out of the request.
- `languages::Union{Nothing,Vector{String}}`: language codes, e.g. `["en"]`; a post must be in one of them. Optional; `nothing` leaves it out of the request.
- `excludeLanguages::Union{Nothing,Vector{String}}`: language codes; a post in one of them is left out. Optional; `nothing` leaves it out of the request.
- `hasMedia::Union{Nothing,Bool}`: `true` keeps only the posts with a picture or a video. Optional; `nothing` leaves it out of the request.
- `hasVideo::Union{Nothing,Bool}`: `true` keeps only the posts with a video. Optional; `nothing` leaves it out of the request.
- `replyParentUri::Union{Nothing,String}`: the at:// address of a post; only the direct replies to that post are kept. Optional; `nothing` leaves it out of the request.
- `threadRootUri::Union{Nothing,String}`: the at:// address of the first post of a thread; only the posts of that thread are kept. Optional; `nothing` leaves it out of the request.
- `excludeReplies::Union{Nothing,Bool}`: `true` leaves out the replies. Bluesky refuses `excludeReplies` and `repliesOnly` together. Optional; `nothing` leaves it out of the request.
- `repliesOnly::Union{Nothing,Bool}`: `true` keeps only the replies. Bluesky refuses `excludeReplies` and `repliesOnly` together. Optional; `nothing` leaves it out of the request.
- `following::Union{Nothing,Bool}`: `true` keeps only the posts of the accounts that the signed-in account follows. Optional; `nothing` leaves it out of the request.
- `queryLanguage::Union{Nothing,String}`: the language of `query`, for the languages whose words Bluesky must split apart: `"ja"`, `"zh"`, `"ko"`, `"th"`, or `"ar"`. Bluesky detects the language when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedSearchPostsV2EndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedSearchPostsV2EndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedSearchPostsV2EndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    cursor::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    query::Union{Nothing,String}
    sort::Union{Nothing,String}
    authors::Union{Nothing,Vector{String}}
    mentions::Union{Nothing,Vector{String}}
    domains::Union{Nothing,Vector{String}}
    urls::Union{Nothing,Vector{String}}
    embeddedAtUris::Union{Nothing,Vector{String}}
    hashtags::Union{Nothing,Vector{String}}
    topics::Union{Nothing,Vector{String}}
    excludeAuthors::Union{Nothing,Vector{String}}
    excludeMentions::Union{Nothing,Vector{String}}
    excludeDomains::Union{Nothing,Vector{String}}
    excludeUrls::Union{Nothing,Vector{String}}
    excludeEmbeddedAtUris::Union{Nothing,Vector{String}}
    excludeHashtags::Union{Nothing,Vector{String}}
    since::Union{Nothing,String}
    until::Union{Nothing,String}
    allTime::Union{Nothing,Bool}
    languages::Union{Nothing,Vector{String}}
    excludeLanguages::Union{Nothing,Vector{String}}
    hasMedia::Union{Nothing,Bool}
    hasVideo::Union{Nothing,Bool}
    replyParentUri::Union{Nothing,String}
    threadRootUri::Union{Nothing,String}
    excludeReplies::Union{Nothing,Bool}
    repliesOnly::Union{Nothing,Bool}
    following::Union{Nothing,Bool}
    queryLanguage::Union{Nothing,String}

    # methods -
    MyBlueskyFeedSearchPostsV2EndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetTimelineEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getTimeline`,
`GET /xrpc/app.bsky.feed.getTimeline` at the account's host, with the token of the signed-in account. This endpoint
returns the home timeline of the signed-in account, the recent posts and reposts of the accounts it follows, newest first, one row per item.

### Fields
- `algorithm::Union{Nothing,String}`: the name of a variant of the timeline. Bluesky's definition leaves the names to the server. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of items to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest item. Optional; `nothing` leaves it out of the request.
- `since::Union{Nothing,String}`: a cursor from the `"startCursor"` metadata of an earlier table. With `since`, Bluesky returns only the items newer than that cursor, newest first. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetTimelineEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetTimelineEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetTimelineEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    algorithm::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    since::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetTimelineEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyFeedGetActorLikesEndpointModel <: AbstractBlueskyFeedEndpointModel

Endpoint model for the Bluesky method `app.bsky.feed.getActorLikes`,
`GET /xrpc/app.bsky.feed.getActorLikes` at the account's host, with the token of the signed-in account. This endpoint
returns the posts that the signed-in account liked, newest first, one row per post. Bluesky's definition requires `actor` to be the signed-in account.

### Fields
- `actor::String`: the signed-in account, as its handle or its DID. Bluesky's definition requires the signed-in account.
- `limit::Union{Nothing,Int64}`: the largest number of posts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest like. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyFeedGetActorLikesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyFeedGetActorLikesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyFeedGetActorLikesEndpointModel <: AbstractBlueskyFeedEndpointModel

    # data -
    actor::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyFeedGetActorLikesEndpointModel() = new(); # empty, the build method sets the fields
end

