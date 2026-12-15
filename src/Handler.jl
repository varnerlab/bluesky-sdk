# =============================================================================
# BlueskySDK | the handlers
# =============================================================================
# The functions that turn one page of a Bluesky answer into a table, one row
# per item. Each handler is called as handler(model_type, body), where body is
# the JSON text of the answer, and returns a DataFrame whose columns are
# listed in a constant next to the handler.
#
# The columns carry the field names of Bluesky's definitions. A nested object
# that most readers want, such as the author of a post, is flattened one
# level, with the name of the object and an underscore in front of each field,
# e.g. author_handle. Any deeper value stays as JSON.jl parsed it: a Dict, a
# Vector, or a number or text. A field that an item does not have is missing.
# A time stamp is a DateTime in UTC, or missing when the text is not a time.
# =============================================================================

# === THE COLUMNS BELOW HERE ================================================= #
# the fields of app.bsky.actor.defs#profileViewBasic, the author of a post -
const _BLUESKY_AUTHOR_FIELDS = ["did", "handle", "displayName", "avatar", "createdAt", "pronouns",
    "associated", "labels", "status", "verification", "viewer", "debug"];

# the fields of an app.bsky.feed.post record -
const _BLUESKY_RECORD_FIELDS = ["text", "createdAt", "langs", "tags", "facets", "embed", "reply",
    "labels", "entities", "topic"];

# the other fields of app.bsky.feed.defs#postView -
const _BLUESKY_POST_VIEW_FIELDS = ["embed", "replyCount", "repostCount", "likeCount", "quoteCount",
    "bookmarkCount", "viewCount", "indexedAt", "editedAt", "labels", "threadgate", "viewer", "debug"];

"""
    BLUESKY_POST_COLUMNS

The columns of a table of posts, in order: `uri` and `cid`, the 12 fields of
the author with the prefix `author_`, the 10 fields of the post record with
the prefix `record_` (e.g. `record_text`, `record_createdAt`), then the counts,
the times, and the other fields of the post as Bluesky shows it. The columns
`author_createdAt`, `record_createdAt`, `indexedAt`, and `editedAt` hold a
`DateTime` in UTC, or `missing`.
"""
const BLUESKY_POST_COLUMNS = vcat(["uri", "cid"], "author_" .* _BLUESKY_AUTHOR_FIELDS,
    "record_" .* _BLUESKY_RECORD_FIELDS, _BLUESKY_POST_VIEW_FIELDS);

"""
    BLUESKY_FEED_COLUMNS

The columns of a table of feed items: the columns of [`BLUESKY_POST_COLUMNS`](@ref),
then `reply_root_uri` and `reply_parent_uri` (the first post of the thread and
the post that this post answers, for a reply), `reason` (why the item is in
the feed, e.g. a repost, as a `Dict`), `feedContext`, `reqId`,
`opThreadPostCount`, and `opThreadPostIndex`.
"""
const BLUESKY_FEED_COLUMNS = vcat(BLUESKY_POST_COLUMNS, ["reply_root_uri", "reply_parent_uri", "reason",
    "feedContext", "reqId", "opThreadPostCount", "opThreadPostIndex"]);

# the fields of app.bsky.actor.defs#profileView, an account in a list -
const _BLUESKY_PROFILE_VIEW_FIELDS = ["did", "handle", "displayName", "pronouns", "description", "avatar",
    "associated", "indexedAt", "createdAt", "viewer", "labels", "verification", "status", "debug"];

"""
    BLUESKY_ACTOR_COLUMNS

The columns of a table of accounts: the 22 fields of a detailed profile,
`app.bsky.actor.defs#profileViewDetailed`, in this order: `did`, `handle`,
`displayName`, `description`, `pronouns`, `website`, `avatar`, `banner`,
`followersCount`, `followsCount`, `postsCount`, `createdAt`, `indexedAt`,
`associated`, `joinedViaStarterPack`, `labels`, `links`, `pinnedPost`,
`status`, `verification`, `viewer`, `debug`. A method that returns a shorter
view of each account, such as a search, gives `missing` in the fields that the
view lacks, e.g. the counts. The columns `createdAt` and `indexedAt` hold a
`DateTime` in UTC, or `missing`.
"""
const BLUESKY_ACTOR_COLUMNS = ["did", "handle", "displayName", "description", "pronouns", "website",
    "avatar", "banner", "followersCount", "followsCount", "postsCount", "createdAt", "indexedAt",
    "associated", "joinedViaStarterPack", "labels", "links", "pinnedPost", "status", "verification",
    "viewer", "debug"];

"""
    BLUESKY_THREAD_COLUMNS

The columns of a table of a thread: `depth` (`0` for the post asked for,
negative for the posts it answers, positive for the replies), `parent_uri`
(the post that this post answers, or `missing` at the top of the thread),
`type` (`"post"`, `"notFound"` for a deleted post, or `"blocked"` for a post
that Bluesky does not show), then the columns of [`BLUESKY_POST_COLUMNS`](@ref),
which are `missing` for a deleted or blocked post except `uri`.
"""
const BLUESKY_THREAD_COLUMNS = vcat(["depth", "parent_uri", "type"], BLUESKY_POST_COLUMNS);

"""
    BLUESKY_FEED_GENERATOR_COLUMNS

The columns of a table of feed generators, the custom feeds of Bluesky:
`uri`, `cid`, `did` (the service that runs the feed), the 14 fields of the
account that made the feed with the prefix `creator_`, then `displayName`,
`description`, `descriptionFacets`, `avatar`, `likeCount`,
`acceptsInteractions`, `labels`, `viewer`, `contentMode`, and `indexedAt`.
"""
const BLUESKY_FEED_GENERATOR_COLUMNS = vcat(["uri", "cid", "did"], "creator_" .* _BLUESKY_PROFILE_VIEW_FIELDS,
    ["displayName", "description", "descriptionFacets", "avatar", "likeCount", "acceptsInteractions",
    "labels", "viewer", "contentMode", "indexedAt"]);

"""
    BLUESKY_LIKE_COLUMNS

The columns of a table of likes: `indexedAt` and `createdAt`, the times
Bluesky saw the like and the like says it was made, then the 14 fields of the
account that liked the post, with the prefix `actor_`.
"""
const BLUESKY_LIKE_COLUMNS = vcat(["indexedAt", "createdAt"], "actor_" .* _BLUESKY_PROFILE_VIEW_FIELDS);

"""
    _time_columns(columns::Vector{String}) -> Vector{String}

The columns of a table that hold a time stamp: the columns whose name ends in
`At`, e.g. `createdAt`, `record_createdAt`, or `indexedAt`, which is how
Bluesky's definitions name a time.
"""
function _time_columns(columns::Vector{String})::Vector{String}

    times = String[];
    for column ∈ columns
        if (endswith(column, "At") == true)
            push!(times, column);
        end
    end

    return times;
end

# the columns of a table of posts that hold a time stamp -
const _BLUESKY_POST_TIME_COLUMNS = _time_columns(BLUESKY_POST_COLUMNS);

# === THE COLUMNS ABOVE HERE ================================================= #

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
"""
    _parse_object(body::String, model::Type) -> AbstractDict

The answer of Bluesky as a parsed JSON object.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function _parse_object(body::String, model::Type)::AbstractDict

    parsed = JSON.parse(body);
    if (isa(parsed, AbstractDict) == false)
        throw(ErrorException("$(nameof(model)): Bluesky answered with JSON that is not an object"));
    end

    return parsed;
end

"""
    _items(parsed::AbstractDict, keys::Vector{String}) -> Vector{Any}

The list of items in an answer: the value of the first of `keys` that the
answer has, or an empty list when the answer has none of them.
"""
function _items(parsed::AbstractDict, keys::Vector{String})::Vector{Any}

    for key ∈ keys
        value = get(parsed, key, nothing);
        if (isa(value, AbstractVector) == true)
            return collect(Any, value);
        end
    end

    return Any[];
end

"""
    _table(rows::Vector{Dict{String,Any}}, columns::Vector{String}, time_columns::Vector{String}) -> DataFrame

A table with one row for each of `rows` and the columns `columns`, in order.
A column of `time_columns` holds `_bluesky_time` of each value, as a
`Union{Missing,DateTime}` column. Any other column holds the values as given,
in a column of the narrowest type that holds them all.
"""
function _table(rows::Vector{Dict{String,Any}}, columns::Vector{String},
    time_columns::Vector{String})::DataFrame

    table = DataFrame();
    for column ∈ columns
        if (in(column, time_columns) == true)
            times = Vector{Union{Missing,DateTime}}();
            for row ∈ rows
                push!(times, _bluesky_time(get(row, column, missing)));
            end
            table[!, column] = times;
        else
            values = Any[];
            for row ∈ rows
                push!(values, get(row, column, missing));
            end
            table[!, column] = identity.(values);
        end
    end

    return table;
end

"""
    _post_row(post) -> Dict{String,Any}

The columns of [`BLUESKY_POST_COLUMNS`](@ref) for one `app.bsky.feed.defs#postView`.
An item that is not a JSON object gives `missing` in every column.
"""
function _post_row(post)::Dict{String,Any}

    row = Dict{String,Any}();
    if (isa(post, AbstractDict) == false)
        for column ∈ BLUESKY_POST_COLUMNS
            row[column] = missing;
        end
        return row;
    end

    # the address and the version of the post -
    row["uri"] = _value(post, "uri");
    row["cid"] = _value(post, "cid");

    # the author and the record, one level down -
    merge!(row, _flatten(_value(post, "author"), "author", _BLUESKY_AUTHOR_FIELDS));
    merge!(row, _flatten(_value(post, "record"), "record", _BLUESKY_RECORD_FIELDS));

    # the counts, the times, and the rest -
    for field ∈ _BLUESKY_POST_VIEW_FIELDS
        row[field] = _value(post, field);
    end

    return row;
end

"""
    _uri_of(reference) -> Any

The `uri` of a post in the `reply` of a feed item, or `missing`. The post may
be a post view, a post that was deleted (`notFoundPost`), or a post that is
blocked (`blockedPost`); each of these has a `uri`.
"""
function _uri_of(reference)

    if (isa(reference, AbstractDict) == false)
        return missing;
    end

    return _value(reference, "uri");
end

"""
    _object_row(object, columns::Vector{String}) -> Dict{String,Any}

The columns of one row from a parsed JSON object. A column `a_b` holds the
field `b` of the nested object `a`; any other column holds the field of the
same name. An object that is not a JSON object gives `missing` in every column.
"""
function _object_row(object, columns::Vector{String})::Dict{String,Any}

    row = Dict{String,Any}();
    for column ∈ columns
        row[column] = missing;
        if (isa(object, AbstractDict) == false)
            continue;
        end

        # a column a_b reads the field b of the nested object a -
        parts = split(column, "_"; limit = 2);
        if (length(parts) == 1)
            row[column] = _value(object, column);
        else
            nested = _value(object, String(parts[1]));
            if (isa(nested, AbstractDict) == true)
                row[column] = _value(nested, String(parts[2]));
            end
        end
    end

    return row;
end

"""
    _thread_uri(node) -> Any

The `uri` of an item of a thread: the `uri` of the post of a
`threadViewPost`, and the `uri` of a `notFoundPost` or a `blockedPost`.
"""
function _thread_uri(node)

    if (isa(node, AbstractDict) == false)
        return missing;
    end
    post = _value(node, "post");
    if (isa(post, AbstractDict) == true)
        return _value(post, "uri");
    end

    return _value(node, "uri");
end

"""
    _thread_row(node, depth::Int64, parent_uri) -> Dict{String,Any}

The row of one item of a thread: its depth, the address of the post it
answers, its type, and the post columns. The type is `"post"` for a
`threadViewPost`, `"notFound"` for a `notFoundPost`, `"blocked"` for a
`blockedPost`, and `"unknown"` for any other item. A deleted or blocked post
has only its `uri` among the post columns.
"""
function _thread_row(node, depth::Int64, parent_uri)::Dict{String,Any}

    # the type of the item, by its $type, or by its fields when it has no $type -
    kind = "unknown";
    if (isa(node, AbstractDict) == true)
        type_name = get(node, "\$type", "");
        if (endswith(type_name, "#threadViewPost") == true || haskey(node, "post") == true)
            kind = "post";
        elseif (endswith(type_name, "#notFoundPost") == true || haskey(node, "notFound") == true)
            kind = "notFound";
        elseif (endswith(type_name, "#blockedPost") == true || haskey(node, "blocked") == true)
            kind = "blocked";
        end
    end

    # the post columns: the whole post, or only the address -
    row = _post_row(missing);
    if (kind == "post")
        row = _post_row(_value(node, "post"));
    else
        row["uri"] = _thread_uri(node);
    end
    row["depth"] = depth;
    row["parent_uri"] = parent_uri;
    row["type"] = kind;

    return row;
end

"""
    _add_replies!(rows::Vector{Dict{String,Any}}, node, depth::Int64) -> Nothing

Add a row for each reply of a thread item, and for each reply of each reply,
depth first. The replies of `node` have the depth `depth + 1`.
"""
function _add_replies!(rows::Vector{Dict{String,Any}}, node, depth::Int64)::Nothing

    if (isa(node, AbstractDict) == false)
        return nothing;
    end
    replies = _value(node, "replies");
    if (isa(replies, AbstractVector) == false)
        return nothing;
    end

    for reply ∈ replies
        push!(rows, _thread_row(reply, depth + 1, _thread_uri(node)));
        _add_replies!(rows, reply, depth + 1);
    end

    return nothing;
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    process_posts_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds a list of posts into a table, one row per post. The
list is `posts` for e.g. `app.bsky.feed.getPosts` and `app.bsky.feed.searchPosts`,
and `versions` for `app.bsky.feed.getPostVersions`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per post, with the columns of [`BLUESKY_POST_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_posts_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for post ∈ _items(parsed, ["posts", "versions"])
        push!(rows, _post_row(post));
    end

    return _table(rows, BLUESKY_POST_COLUMNS, _BLUESKY_POST_TIME_COLUMNS);
end

"""
    process_feed_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds a feed, a list of `app.bsky.feed.defs#feedViewPost`
items, into a table, one row per item. A repost is a row of the post that was
reposted, with the repost in the `reason` column.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per item, with the columns of [`BLUESKY_FEED_COLUMNS`](@ref). An empty feed gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_feed_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for item ∈ _items(parsed, ["feed"])

        # an item that is not an object is a row of missing values -
        if (isa(item, AbstractDict) == false)
            push!(rows, _post_row(missing));
            continue;
        end

        # the post, then where the item sits in a thread and why it is in the feed -
        row = _post_row(_value(item, "post"));
        reply = _value(item, "reply");
        row["reply_root_uri"] = missing;
        row["reply_parent_uri"] = missing;
        if (isa(reply, AbstractDict) == true)
            row["reply_root_uri"] = _uri_of(_value(reply, "root"));
            row["reply_parent_uri"] = _uri_of(_value(reply, "parent"));
        end
        for field ∈ ["reason", "feedContext", "reqId", "opThreadPostCount", "opThreadPostIndex"]
            row[field] = _value(item, field);
        end
        push!(rows, row);
    end

    return _table(rows, BLUESKY_FEED_COLUMNS, _BLUESKY_POST_TIME_COLUMNS);
end

"""
    process_actors_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds accounts into a table, one row per account. The
accounts are the list of the answer, e.g. `actors` of a search, `profiles` of
`app.bsky.actor.getProfiles`, or `repostedBy` of `app.bsky.feed.getRepostedBy`,
or the answer itself for the one profile of `app.bsky.actor.getProfile`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per account, with the columns of [`BLUESKY_ACTOR_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_actors_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    accounts = _items(parsed, ["actors", "profiles", "repostedBy", "followers", "follows", "suggestions",
        "blocks", "mutes", "subscriptions"]);

    # one profile is the answer itself -
    if (isempty(accounts) == true && haskey(parsed, "did") == true)
        accounts = Any[parsed];
    end

    rows = Dict{String,Any}[];
    for account ∈ accounts
        push!(rows, _object_row(account, BLUESKY_ACTOR_COLUMNS));
    end

    return _table(rows, BLUESKY_ACTOR_COLUMNS, _time_columns(BLUESKY_ACTOR_COLUMNS));
end

"""
    process_thread_response_dataframe(model::Type, body::String) -> DataFrame

Turn the thread of `app.bsky.feed.getPostThread` into a table, one row per
item, from the top of the thread down. The post asked for has depth `0`. Each
post it answers has a depth one lower than the post below it, and each reply a
depth one higher than the post it answers; the replies follow their post,
depth first. A deleted or blocked post is a row with its `uri` and its type.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of the answer.

### Returns
- `DataFrame`: one row per item, with the columns of [`BLUESKY_THREAD_COLUMNS`](@ref).

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_thread_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    anchor = _value(parsed, "thread");
    rows = Dict{String,Any}[];
    if (isa(anchor, AbstractDict) == false)
        return _table(rows, BLUESKY_THREAD_COLUMNS, _time_columns(BLUESKY_THREAD_COLUMNS));
    end

    # the posts that the anchor answers, nearest first -
    ancestors = Any[];
    node = _value(anchor, "parent");
    while (isa(node, AbstractDict) == true)
        push!(ancestors, node);
        node = _value(node, "parent");
    end

    # the ancestors from the top of the thread down, each with the post it answers -
    for index ∈ length(ancestors):-1:1
        parent_uri = missing;
        if (index < length(ancestors))
            parent_uri = _thread_uri(ancestors[index + 1]);
        end
        push!(rows, _thread_row(ancestors[index], -index, parent_uri));
    end

    # the anchor, then its replies -
    anchor_parent = missing;
    if (isempty(ancestors) == false)
        anchor_parent = _thread_uri(ancestors[1]);
    end
    push!(rows, _thread_row(anchor, 0, anchor_parent));
    _add_replies!(rows, anchor, 0);

    return _table(rows, BLUESKY_THREAD_COLUMNS, _time_columns(BLUESKY_THREAD_COLUMNS));
end

"""
    process_feed_generators_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds feed generators into a table, one row per feed
generator: the list `feeds`, or the one feed generator `view` of
`app.bsky.feed.getFeedGenerator`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per feed generator, with the columns of [`BLUESKY_FEED_GENERATOR_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_feed_generators_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    generators = _items(parsed, ["feeds"]);

    # one feed generator is the view of the answer -
    view = _value(parsed, "view");
    if (isempty(generators) == true && isa(view, AbstractDict) == true)
        generators = Any[view];
    end

    rows = Dict{String,Any}[];
    for generator ∈ generators
        push!(rows, _object_row(generator, BLUESKY_FEED_GENERATOR_COLUMNS));
    end

    return _table(rows, BLUESKY_FEED_GENERATOR_COLUMNS, _time_columns(BLUESKY_FEED_GENERATOR_COLUMNS));
end

"""
    process_likes_response_dataframe(model::Type, body::String) -> DataFrame

Turn the likes of `app.bsky.feed.getLikes` into a table, one row per like.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per like, with the columns of [`BLUESKY_LIKE_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_likes_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for like ∈ _items(parsed, ["likes"])
        push!(rows, _object_row(like, BLUESKY_LIKE_COLUMNS));
    end

    return _table(rows, BLUESKY_LIKE_COLUMNS, _time_columns(BLUESKY_LIKE_COLUMNS));
end

"""
    process_object_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that is a single object into a table of one row. The columns
are those that the model's method lists, from `_columns(model)`: a column
`a_b` holds the field `b` of the object `a` of the answer, and any other
column holds the top-level field of the same name. A column whose name ends
in `At` holds a `DateTime` in UTC, or `missing`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of the answer.

### Returns
- `DataFrame`: one row, with the model's columns. A field that the answer lacks is `missing`.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_object_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    columns = _columns(model);
    rows = [_object_row(parsed, columns)];

    return _table(rows, columns, _time_columns(columns));
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
