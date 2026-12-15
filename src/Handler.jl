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

# the columns of a table of posts that hold a time stamp -
const _BLUESKY_POST_TIME_COLUMNS = ["author_createdAt", "record_createdAt", "indexedAt", "editedAt"];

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

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
