# =============================================================================
# BlueskySDK | the build methods of the feed group
# =============================================================================
# The build(...) method of each model of app.bsky.feed and app.bsky.embed, and
# the three facts the package keeps about each model: the name of its Bluesky
# method, the host it goes to, and the handler that turns its answer into a
# table.
# =============================================================================

# the values that filter takes on app.bsky.feed.getAuthorFeed -
const _BLUESKY_AUTHOR_FEED_FILTERS = ["posts_with_replies", "posts_and_replies_only", "posts_no_replies",
    "posts_with_media", "posts_and_author_threads", "posts_with_video"];

# === app.bsky.feed.getAuthorFeed BELOW HERE ================================= #
_method(::Type{MyBlueskyFeedGetAuthorFeedEndpointModel})::String = "app.bsky.feed.getAuthorFeed";
_host_kind(::Type{MyBlueskyFeedGetAuthorFeedEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetAuthorFeedEndpointModel})::Function = process_feed_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetAuthorFeedEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetAuthorFeedEndpointModel

Build the endpoint model for `app.bsky.feed.getAuthorFeed` from `data`, and check every value.
This endpoint returns the posts and reposts of one account, newest first.

### Arguments
- `model::Type{MyBlueskyFeedGetAuthorFeedEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of items to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `filter::String` (optional): `"posts_with_replies"`, `"posts_and_replies_only"`, `"posts_no_replies"`, `"posts_with_media"`, `"posts_and_author_threads"`, or `"posts_with_video"`.
    - `includePins::Bool` (optional): whether to put the account's pinned post first.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetAuthorFeedEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetAuthorFeedEndpointModel, (actor = "bsky.app", limit = 25));
```
"""
function build(model::Type{MyBlueskyFeedGetAuthorFeedEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetAuthorFeedEndpointModel

    name = "MyBlueskyFeedGetAuthorFeedEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.filter = _assert_one_of(_optional_value(data, :filter, String, name),
        _BLUESKY_AUTHOR_FEED_FILTERS, "filter", name);
    endpoint.includePins = _optional_value(data, :includePins, Bool, name);

    return endpoint;
end
# === app.bsky.feed.getAuthorFeed ABOVE HERE ================================= #

# === app.bsky.feed.getRepostedBy BELOW HERE ================================ #
_method(::Type{MyBlueskyFeedGetRepostedByEndpointModel})::String = "app.bsky.feed.getRepostedBy";
_host_kind(::Type{MyBlueskyFeedGetRepostedByEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetRepostedByEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetRepostedByEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetRepostedByEndpointModel

Build the endpoint model for `app.bsky.feed.getRepostedBy` from `data`, and check every value.
This endpoint returns the accounts that reposted a post, one row per account.

### Arguments
- `model::Type{MyBlueskyFeedGetRepostedByEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the post.
    - `cid::String` (optional): the CID of one version of the post, to return only the reposts of that version.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetRepostedByEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetRepostedByEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l", limit = 50));
```
"""
function build(model::Type{MyBlueskyFeedGetRepostedByEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetRepostedByEndpointModel

    name = "MyBlueskyFeedGetRepostedByEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);
    endpoint.cid = _optional_value(data, :cid, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getRepostedBy ABOVE HERE ================================ #

# === app.bsky.feed.getFeed BELOW HERE ====================================== #
_method(::Type{MyBlueskyFeedGetFeedEndpointModel})::String = "app.bsky.feed.getFeed";
_host_kind(::Type{MyBlueskyFeedGetFeedEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetFeedEndpointModel})::Function = process_feed_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetFeedEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetFeedEndpointModel

Build the endpoint model for `app.bsky.feed.getFeed` from `data`, and check every value.
This endpoint returns the posts of a feed generator, a custom feed such as Bluesky's Discover feed, one row per item.

### Arguments
- `model::Type{MyBlueskyFeedGetFeedEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `feed::String` (required): the at:// address of the feed generator.
    - `limit::Int64` (optional): the largest number of items to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetFeedEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `feed` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetFeedEndpointModel, (feed = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot", limit = 50));
```
"""
function build(model::Type{MyBlueskyFeedGetFeedEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetFeedEndpointModel

    name = "MyBlueskyFeedGetFeedEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.feed = _assert_text(_required_value(data, :feed, String, name), "feed", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getFeed ABOVE HERE ====================================== #

# === app.bsky.feed.getListFeed BELOW HERE ================================== #
_method(::Type{MyBlueskyFeedGetListFeedEndpointModel})::String = "app.bsky.feed.getListFeed";
_host_kind(::Type{MyBlueskyFeedGetListFeedEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetListFeedEndpointModel})::Function = process_feed_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetListFeedEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetListFeedEndpointModel

Build the endpoint model for `app.bsky.feed.getListFeed` from `data`, and check every value.
This endpoint returns the recent posts and reposts of the accounts on a list, newest first, one row per item.

### Arguments
- `model::Type{MyBlueskyFeedGetListFeedEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `list::String` (required): the at:// address of the list.
    - `limit::Int64` (optional): the largest number of items to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `since::String` (optional): a cursor from the `"startCursor"` metadata of an earlier table, to return only newer items.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetListFeedEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `list` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetListFeedEndpointModel, (list = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.graph.list/3l7imyrhlx22f", limit = 50));
```
"""
function build(model::Type{MyBlueskyFeedGetListFeedEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetListFeedEndpointModel

    name = "MyBlueskyFeedGetListFeedEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.list = _assert_text(_required_value(data, :list, String, name), "list", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.since = _optional_value(data, :since, String, name);

    return endpoint;
end
# === app.bsky.feed.getListFeed ABOVE HERE ================================== #

# === app.bsky.feed.getPosts BELOW HERE ===================================== #
_method(::Type{MyBlueskyFeedGetPostsEndpointModel})::String = "app.bsky.feed.getPosts";
_host_kind(::Type{MyBlueskyFeedGetPostsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetPostsEndpointModel})::Function = process_posts_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetPostsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetPostsEndpointModel

Build the endpoint model for `app.bsky.feed.getPosts` from `data`, and check every value.
This endpoint returns up to 25 posts, named by their at:// addresses, one row per post. A post that was deleted, or that Bluesky does not show, has no row, so the table can have fewer rows than `uris` has addresses.

### Arguments
- `model::Type{MyBlueskyFeedGetPostsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uris::Vector{String}` (required): the at:// addresses of the posts, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetPostsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uris` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetPostsEndpointModel, (uris = ["at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l"],));
```
"""
function build(model::Type{MyBlueskyFeedGetPostsEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetPostsEndpointModel

    name = "MyBlueskyFeedGetPostsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uris = _assert_items(_required_value(data, :uris, Vector{String}, name), 1, 25, "uris", name);

    return endpoint;
end
# === app.bsky.feed.getPosts ABOVE HERE ===================================== #

# === app.bsky.feed.getQuotes BELOW HERE ==================================== #
_method(::Type{MyBlueskyFeedGetQuotesEndpointModel})::String = "app.bsky.feed.getQuotes";
_host_kind(::Type{MyBlueskyFeedGetQuotesEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetQuotesEndpointModel})::Function = process_posts_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetQuotesEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetQuotesEndpointModel

Build the endpoint model for `app.bsky.feed.getQuotes` from `data`, and check every value.
This endpoint returns the posts that quote a post, one row per quoting post.

### Arguments
- `model::Type{MyBlueskyFeedGetQuotesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the quoted post.
    - `cid::String` (optional): the CID of one version of the post, to return only the quotes of that version.
    - `limit::Int64` (optional): the largest number of posts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `sort::String` (optional): `"latest"` or `"top"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetQuotesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetQuotesEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l", sort = "top"));
```
"""
function build(model::Type{MyBlueskyFeedGetQuotesEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetQuotesEndpointModel

    name = "MyBlueskyFeedGetQuotesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);
    endpoint.cid = _optional_value(data, :cid, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["latest", "top"], "sort", name);

    return endpoint;
end
# === app.bsky.feed.getQuotes ABOVE HERE ==================================== #

# === app.bsky.feed.getPostVersions BELOW HERE ============================== #
_method(::Type{MyBlueskyFeedGetPostVersionsEndpointModel})::String = "app.bsky.feed.getPostVersions";
_host_kind(::Type{MyBlueskyFeedGetPostVersionsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetPostVersionsEndpointModel})::Function = process_posts_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetPostVersionsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetPostVersionsEndpointModel

Build the endpoint model for `app.bsky.feed.getPostVersions` from `data`, and check every value.
This endpoint returns the versions of a post that Bluesky accepted as edits, one row per version.

### Arguments
- `model::Type{MyBlueskyFeedGetPostVersionsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the post.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetPostVersionsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyFeedGetPostVersionsEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l",));
```
"""
function build(model::Type{MyBlueskyFeedGetPostVersionsEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetPostVersionsEndpointModel

    name = "MyBlueskyFeedGetPostVersionsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);

    return endpoint;
end
# === app.bsky.feed.getPostVersions ABOVE HERE ============================== #

# === app.bsky.feed.getPostThread BELOW HERE ================================ #
_method(::Type{MyBlueskyFeedGetPostThreadEndpointModel})::String = "app.bsky.feed.getPostThread";
_host_kind(::Type{MyBlueskyFeedGetPostThreadEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetPostThreadEndpointModel})::Function = process_thread_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetPostThreadEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetPostThreadEndpointModel

Build the endpoint model for `app.bsky.feed.getPostThread` from `data`, and check every value.
This endpoint returns the thread around a post: the posts it answers, the post, and the replies, one row per post, with its depth in the thread.

### Arguments
- `model::Type{MyBlueskyFeedGetPostThreadEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the post.
    - `depth::Int64` (optional): how many levels of replies to return, between `0` and `1000`.
    - `parentHeight::Int64` (optional): how many levels of parent posts to return, between `0` and `1000`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetPostThreadEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetPostThreadEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l", depth = 2));
```
"""
function build(model::Type{MyBlueskyFeedGetPostThreadEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetPostThreadEndpointModel

    name = "MyBlueskyFeedGetPostThreadEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);
    endpoint.depth = _assert_between(_optional_value(data, :depth, Int64, name), 0, 1000, "depth", name);
    endpoint.parentHeight = _assert_between(_optional_value(data, :parentHeight, Int64, name), 0, 1000, "parentHeight", name);

    return endpoint;
end
# === app.bsky.feed.getPostThread ABOVE HERE ================================ #

# === app.bsky.feed.getActorFeeds BELOW HERE ================================ #
_method(::Type{MyBlueskyFeedGetActorFeedsEndpointModel})::String = "app.bsky.feed.getActorFeeds";
_host_kind(::Type{MyBlueskyFeedGetActorFeedsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetActorFeedsEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetActorFeedsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetActorFeedsEndpointModel

Build the endpoint model for `app.bsky.feed.getActorFeeds` from `data`, and check every value.
This endpoint returns the feed generators, the custom feeds, that one account made, one row per feed generator.

### Arguments
- `model::Type{MyBlueskyFeedGetActorFeedsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of feed generators to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetActorFeedsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetActorFeedsEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyFeedGetActorFeedsEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetActorFeedsEndpointModel

    name = "MyBlueskyFeedGetActorFeedsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getActorFeeds ABOVE HERE ================================ #

# === app.bsky.feed.getFeedGenerator BELOW HERE ============================= #
_method(::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel})::String = "app.bsky.feed.getFeedGenerator";
_host_kind(::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetFeedGeneratorEndpointModel

Build the endpoint model for `app.bsky.feed.getFeedGenerator` from `data`, and check every value.
This endpoint returns one feed generator, as one row. The table's metadata holds `"isOnline"` and `"isValid"`, whether the feed generator answers and whether its answers are valid.

### Arguments
- `model::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `feed::String` (required): the at:// address of the feed generator.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetFeedGeneratorEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `feed` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyFeedGetFeedGeneratorEndpointModel, (feed = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot",));
```
"""
function build(model::Type{MyBlueskyFeedGetFeedGeneratorEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetFeedGeneratorEndpointModel

    name = "MyBlueskyFeedGetFeedGeneratorEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.feed = _assert_text(_required_value(data, :feed, String, name), "feed", name);

    return endpoint;
end
# === app.bsky.feed.getFeedGenerator ABOVE HERE ============================= #

# === app.bsky.feed.getFeedGenerators BELOW HERE ============================ #
_method(::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel})::String = "app.bsky.feed.getFeedGenerators";
_host_kind(::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetFeedGeneratorsEndpointModel

Build the endpoint model for `app.bsky.feed.getFeedGenerators` from `data`, and check every value.
This endpoint returns several feed generators, named by their at:// addresses, one row per feed generator.

### Arguments
- `model::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `feeds::Vector{String}` (required): the at:// addresses of the feed generators.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetFeedGeneratorsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `feeds` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetFeedGeneratorsEndpointModel, (feeds = ["at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot"],));
```
"""
function build(model::Type{MyBlueskyFeedGetFeedGeneratorsEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetFeedGeneratorsEndpointModel

    name = "MyBlueskyFeedGetFeedGeneratorsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.feeds = _assert_items(_required_value(data, :feeds, Vector{String}, name), 1, typemax(Int64), "feeds", name);

    return endpoint;
end
# === app.bsky.feed.getFeedGenerators ABOVE HERE ============================ #

# === app.bsky.feed.getSuggestedFeeds BELOW HERE ============================ #
_method(::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel})::String = "app.bsky.feed.getSuggestedFeeds";
_host_kind(::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetSuggestedFeedsEndpointModel

Build the endpoint model for `app.bsky.feed.getSuggestedFeeds` from `data`, and check every value.
This endpoint returns the feed generators that Bluesky suggests, one row per feed generator.

### Arguments
- `model::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of feed generators to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetSuggestedFeedsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetSuggestedFeedsEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyFeedGetSuggestedFeedsEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetSuggestedFeedsEndpointModel

    name = "MyBlueskyFeedGetSuggestedFeedsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getSuggestedFeeds ABOVE HERE ============================ #

# === app.bsky.feed.getLikes BELOW HERE ===================================== #
_method(::Type{MyBlueskyFeedGetLikesEndpointModel})::String = "app.bsky.feed.getLikes";
_host_kind(::Type{MyBlueskyFeedGetLikesEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyFeedGetLikesEndpointModel})::Function = process_likes_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetLikesEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetLikesEndpointModel

Build the endpoint model for `app.bsky.feed.getLikes` from `data`, and check every value.
This endpoint returns the likes of a post, one row per like, with the account that liked the post.

### Arguments
- `model::Type{MyBlueskyFeedGetLikesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the liked post.
    - `cid::String` (optional): the CID of one version of the post, to return only the likes of that version.
    - `limit::Int64` (optional): the largest number of likes to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetLikesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetLikesEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l", limit = 50));
```
"""
function build(model::Type{MyBlueskyFeedGetLikesEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetLikesEndpointModel

    name = "MyBlueskyFeedGetLikesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);
    endpoint.cid = _optional_value(data, :cid, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getLikes ABOVE HERE ===================================== #

# === app.bsky.embed.getEmbedExternalView BELOW HERE ======================== #
_method(::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel})::String = "app.bsky.embed.getEmbedExternalView";
_host_kind(::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel})::Vector{String} = ["view_external", "view_data", "data", "associatedRefs", "associatedRecords", "unverifiedAssociatedRefs", "unverifiedAssociatedRecords"];

"""
    build(model::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel}, data::NamedTuple) -> MyBlueskyEmbedGetEmbedExternalViewEndpointModel

Build the endpoint model for `app.bsky.embed.getEmbedExternalView` from `data`, and check every value.
This endpoint returns the preview of a web page that carries a Bluesky record, the view an app shows for a link, as one row. A page without a record gives a row of missing values.

### Arguments
- `model::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `url::String` (required): the web address of the page.
    - `canonicalUri::String` (optional): the at:// address of the record found on the page.
    - `uris::Vector{String}` (optional): up to `4` at:// addresses of records on the page.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyEmbedGetEmbedExternalViewEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `url` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyEmbedGetEmbedExternalViewEndpointModel, (url = "https://docs.bsky.app/blog",));
```
"""
function build(model::Type{MyBlueskyEmbedGetEmbedExternalViewEndpointModel}, data::NamedTuple)::MyBlueskyEmbedGetEmbedExternalViewEndpointModel

    name = "MyBlueskyEmbedGetEmbedExternalViewEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.url = _assert_text(_required_value(data, :url, String, name), "url", name);
    endpoint.canonicalUri = _optional_value(data, :canonicalUri, String, name);
    endpoint.uris = _assert_items(_optional_value(data, :uris, Vector{String}, name), 0, 4, "uris", name);

    return endpoint;
end
# === app.bsky.embed.getEmbedExternalView ABOVE HERE ======================== #

# === app.bsky.feed.searchPosts BELOW HERE ================================== #
_method(::Type{MyBlueskyFeedSearchPostsEndpointModel})::String = "app.bsky.feed.searchPosts";
_host_kind(::Type{MyBlueskyFeedSearchPostsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyFeedSearchPostsEndpointModel})::Function = process_posts_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedSearchPostsEndpointModel}, data::NamedTuple) -> MyBlueskyFeedSearchPostsEndpointModel

Build the endpoint model for `app.bsky.feed.searchPosts` from `data`, and check every value.
This endpoint returns the posts that match a search, one row per post. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of posts that match.

### Arguments
- `model::Type{MyBlueskyFeedSearchPostsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `q::String` (required): the search text of the posts. Bluesky does not fix its syntax, and recommends the Lucene query syntax.
    - `sort::String` (optional): `"top"` or `"latest"`.
    - `since::String` (optional): the earliest time of a post, included, as a date or a time.
    - `until::String` (optional): the time before which a post must come, not included, as a date or a time.
    - `mentions::String` (optional): an account that the posts mention.
    - `author::String` (optional): the account that wrote the posts.
    - `lang::String` (optional): the language of the posts, as a language code.
    - `domain::String` (optional): a domain that the posts link to.
    - `url::String` (optional): a web address that the posts link to.
    - `tag::Vector{String}` (optional): the hashtags that each post carries, all of them, without the `#`.
    - `limit::Int64` (optional): the largest number of posts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedSearchPostsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `q` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, or when `since` or `until` is not a date, such as `"2026-12-08"`, or a time, such as `"2026-12-08T14:00:00Z"`.

### Example
```julia
model = build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", since = "2026-12-08", until = "2026-12-09", limit = 25));
```
"""
function build(model::Type{MyBlueskyFeedSearchPostsEndpointModel}, data::NamedTuple)::MyBlueskyFeedSearchPostsEndpointModel

    name = "MyBlueskyFeedSearchPostsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.q = _assert_text(_required_value(data, :q, String, name), "q", name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["top", "latest"], "sort", name);
    endpoint.since = _assert_time(_optional_value(data, :since, String, name), "since", name);
    endpoint.until = _assert_time(_optional_value(data, :until, String, name), "until", name);
    endpoint.mentions = _optional_value(data, :mentions, String, name);
    endpoint.author = _optional_value(data, :author, String, name);
    endpoint.lang = _optional_value(data, :lang, String, name);
    endpoint.domain = _optional_value(data, :domain, String, name);
    endpoint.url = _optional_value(data, :url, String, name);
    endpoint.tag = _optional_value(data, :tag, Vector{String}, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.searchPosts ABOVE HERE ================================== #

# the parameters of app.bsky.feed.searchPostsV2 that narrow the search, any one of which can stand in for a query -
const _BLUESKY_SEARCH_FILTERS = [:authors, :mentions, :domains, :urls, :embeddedAtUris, :hashtags, :topics,
    :excludeAuthors, :excludeMentions, :excludeDomains, :excludeUrls, :excludeEmbeddedAtUris, :excludeHashtags,
    :since, :until, :languages, :excludeLanguages, :hasMedia, :hasVideo, :replyParentUri, :threadRootUri,
    :excludeReplies, :repliesOnly, :following];

# === app.bsky.feed.searchPostsV2 BELOW HERE ================================ #
_method(::Type{MyBlueskyFeedSearchPostsV2EndpointModel})::String = "app.bsky.feed.searchPostsV2";
_host_kind(::Type{MyBlueskyFeedSearchPostsV2EndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyFeedSearchPostsV2EndpointModel})::Function = process_posts_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedSearchPostsV2EndpointModel}, data::NamedTuple) -> MyBlueskyFeedSearchPostsV2EndpointModel

Build the endpoint model for `app.bsky.feed.searchPostsV2` from `data`, and check every value.
This endpoint returns the posts that match a search text or filters, one row per post. The table's metadata holds `"hitsTotal"`, Bluesky's estimate of the number of posts that match. The search needs `query` or at least one filter.

### Arguments
- `model::Type{MyBlueskyFeedSearchPostsV2EndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `cursor::String` (optional): the cursor of the page to start from.
    - `limit::Int64` (optional): the largest number of posts to return, between `1` and `100`.
    - `query::String` (optional): the search text of the posts.
    - `sort::String` (optional): `"recent"` or `"top"`.
    - `authors::Vector{String}` (optional): accounts; a post must be by one of them.
    - `mentions::Vector{String}` (optional): accounts; a post must mention one of them.
    - `domains::Vector{String}` (optional): domains; a post must link to one of them.
    - `urls::Vector{String}` (optional): web addresses; a post must link to one of them.
    - `embeddedAtUris::Vector{String}` (optional): at:// addresses of records; a post must embed one of them.
    - `hashtags::Vector{String}` (optional): hashtags, without the `#`; a post must carry one of them.
    - `topics::Vector{String}` (optional): topics; a post must declare one of them.
    - `excludeAuthors::Vector{String}` (optional): accounts whose posts are left out.
    - `excludeMentions::Vector{String}` (optional): accounts; a post that mentions one of them is left out.
    - `excludeDomains::Vector{String}` (optional): domains; a post that links to one of them is left out.
    - `excludeUrls::Vector{String}` (optional): web addresses; a post that links to one of them is left out.
    - `excludeEmbeddedAtUris::Vector{String}` (optional): at:// addresses; a post that embeds one of them is left out.
    - `excludeHashtags::Vector{String}` (optional): hashtags; a post that carries one of them is left out.
    - `since::String` (optional): the earliest time that Bluesky saw a post, included, as a date or a time.
    - `until::String` (optional): the time before which Bluesky saw a post, not included, as a date or a time.
    - `allTime::Bool` (optional): `true` searches every post, in place of only the recent posts.
    - `languages::Vector{String}` (optional): language codes; a post must be in one of them.
    - `excludeLanguages::Vector{String}` (optional): language codes; a post in one of them is left out.
    - `hasMedia::Bool` (optional): `true` keeps only the posts with a picture or a video.
    - `hasVideo::Bool` (optional): `true` keeps only the posts with a video.
    - `replyParentUri::String` (optional): the at:// address of a post, to keep only its direct replies.
    - `threadRootUri::String` (optional): the at:// address of the first post of a thread, to keep only that thread.
    - `excludeReplies::Bool` (optional): `true` leaves out the replies.
    - `repliesOnly::Bool` (optional): `true` keeps only the replies.
    - `following::Bool` (optional): `true` keeps only the posts of the accounts that the signed-in account follows.
    - `queryLanguage::String` (optional): `"ja"`, `"zh"`, `"ko"`, `"th"`, or `"ar"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedSearchPostsV2EndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, when a value is outside the range or the list given for its key, when `since` or `until` is not a date, such as `"2026-12-08"`, or a time, such as `"2026-12-08T14:00:00Z"`, when `data` has neither `query` nor a filter, or when `excludeReplies` and `repliesOnly` are both `true`.

### Example
```julia
model = build(MyBlueskyFeedSearchPostsV2EndpointModel, (query = "inflation", languages = ["en"], excludeReplies = true, limit = 25));
```
"""
function build(model::Type{MyBlueskyFeedSearchPostsV2EndpointModel}, data::NamedTuple)::MyBlueskyFeedSearchPostsV2EndpointModel

    name = "MyBlueskyFeedSearchPostsV2EndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.query = _optional_value(data, :query, String, name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["recent", "top"], "sort", name);
    endpoint.authors = _optional_value(data, :authors, Vector{String}, name);
    endpoint.mentions = _optional_value(data, :mentions, Vector{String}, name);
    endpoint.domains = _optional_value(data, :domains, Vector{String}, name);
    endpoint.urls = _optional_value(data, :urls, Vector{String}, name);
    endpoint.embeddedAtUris = _optional_value(data, :embeddedAtUris, Vector{String}, name);
    endpoint.hashtags = _optional_value(data, :hashtags, Vector{String}, name);
    endpoint.topics = _optional_value(data, :topics, Vector{String}, name);
    endpoint.excludeAuthors = _optional_value(data, :excludeAuthors, Vector{String}, name);
    endpoint.excludeMentions = _optional_value(data, :excludeMentions, Vector{String}, name);
    endpoint.excludeDomains = _optional_value(data, :excludeDomains, Vector{String}, name);
    endpoint.excludeUrls = _optional_value(data, :excludeUrls, Vector{String}, name);
    endpoint.excludeEmbeddedAtUris = _optional_value(data, :excludeEmbeddedAtUris, Vector{String}, name);
    endpoint.excludeHashtags = _optional_value(data, :excludeHashtags, Vector{String}, name);
    endpoint.since = _assert_time(_optional_value(data, :since, String, name), "since", name);
    endpoint.until = _assert_time(_optional_value(data, :until, String, name), "until", name);
    endpoint.allTime = _optional_value(data, :allTime, Bool, name);
    endpoint.languages = _optional_value(data, :languages, Vector{String}, name);
    endpoint.excludeLanguages = _optional_value(data, :excludeLanguages, Vector{String}, name);
    endpoint.hasMedia = _optional_value(data, :hasMedia, Bool, name);
    endpoint.hasVideo = _optional_value(data, :hasVideo, Bool, name);
    endpoint.replyParentUri = _optional_value(data, :replyParentUri, String, name);
    endpoint.threadRootUri = _optional_value(data, :threadRootUri, String, name);
    endpoint.excludeReplies = _optional_value(data, :excludeReplies, Bool, name);
    endpoint.repliesOnly = _optional_value(data, :repliesOnly, Bool, name);
    endpoint.following = _optional_value(data, :following, Bool, name);
    endpoint.queryLanguage = _assert_one_of(_optional_value(data, :queryLanguage, String, name), ["ja", "zh", "ko", "th", "ar"], "queryLanguage", name);

    # Bluesky needs a search text or at least one filter: a list with an item, a text, or true -
    has_query = (isnothing(endpoint.query) == false && isempty(strip(endpoint.query)) == false);
    has_filter = false;
    for field ∈ _BLUESKY_SEARCH_FILTERS
        value = getfield(endpoint, field);
        if (isa(value, Vector) == true)
            has_filter = has_filter || (isempty(value) == false);
        elseif (isa(value, Bool) == true)
            has_filter = has_filter || value;
        elseif (isnothing(value) == false)
            has_filter = true;
        end
    end
    if (has_query == false && has_filter == false)
        throw(ArgumentError("$(name) needs a query or at least one filter, such as authors or hashtags."));
    end

    # Bluesky refuses the two reply filters together -
    if (endpoint.excludeReplies == true && endpoint.repliesOnly == true)
        throw(ArgumentError("$(name) got excludeReplies = true and repliesOnly = true. Bluesky refuses the two together."));
    end

    return endpoint;
end
# === app.bsky.feed.searchPostsV2 ABOVE HERE ================================ #

# === app.bsky.feed.getTimeline BELOW HERE ================================== #
_method(::Type{MyBlueskyFeedGetTimelineEndpointModel})::String = "app.bsky.feed.getTimeline";
_host_kind(::Type{MyBlueskyFeedGetTimelineEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyFeedGetTimelineEndpointModel})::Function = process_feed_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetTimelineEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetTimelineEndpointModel

Build the endpoint model for `app.bsky.feed.getTimeline` from `data`, and check every value.
This endpoint returns the home timeline of the signed-in account, the recent posts and reposts of the accounts it follows, newest first, one row per item.

### Arguments
- `model::Type{MyBlueskyFeedGetTimelineEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `algorithm::String` (optional): the name of a variant of the timeline.
    - `limit::Int64` (optional): the largest number of items to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `since::String` (optional): a cursor from the `"startCursor"` metadata of an earlier table, to return only newer items.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetTimelineEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetTimelineEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyFeedGetTimelineEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetTimelineEndpointModel

    name = "MyBlueskyFeedGetTimelineEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.algorithm = _optional_value(data, :algorithm, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.since = _optional_value(data, :since, String, name);

    return endpoint;
end
# === app.bsky.feed.getTimeline ABOVE HERE ================================== #

# === app.bsky.feed.getActorLikes BELOW HERE ================================ #
_method(::Type{MyBlueskyFeedGetActorLikesEndpointModel})::String = "app.bsky.feed.getActorLikes";
_host_kind(::Type{MyBlueskyFeedGetActorLikesEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyFeedGetActorLikesEndpointModel})::Function = process_feed_response_dataframe;

"""
    build(model::Type{MyBlueskyFeedGetActorLikesEndpointModel}, data::NamedTuple) -> MyBlueskyFeedGetActorLikesEndpointModel

Build the endpoint model for `app.bsky.feed.getActorLikes` from `data`, and check every value.
This endpoint returns the posts that the signed-in account liked, newest first, one row per post. Bluesky's definition requires `actor` to be the signed-in account.

### Arguments
- `model::Type{MyBlueskyFeedGetActorLikesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.
    - `limit::Int64` (optional): the largest number of posts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyFeedGetActorLikesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyFeedGetActorLikesEndpointModel, (actor = "varnerlab.bsky.social", limit = 50));
```
"""
function build(model::Type{MyBlueskyFeedGetActorLikesEndpointModel}, data::NamedTuple)::MyBlueskyFeedGetActorLikesEndpointModel

    name = "MyBlueskyFeedGetActorLikesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.feed.getActorLikes ABOVE HERE ================================ #

