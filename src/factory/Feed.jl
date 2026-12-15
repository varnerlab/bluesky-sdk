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
