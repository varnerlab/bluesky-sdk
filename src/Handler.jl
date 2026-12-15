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
`type` (`"post"`, `"notFound"` for a deleted post, `"blocked"` for a post
that Bluesky does not show, or `"noUnauthenticated"` for a post whose author
shows it only to signed-in readers), then the columns of
[`BLUESKY_POST_COLUMNS`](@ref), which are `missing` for any type but `"post"`
except `uri`.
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
    BLUESKY_LIST_COLUMNS

The columns of a table of lists, `app.bsky.graph.defs#listView`: `uri`,
`cid`, the 14 fields of the account that made the list with the prefix
`creator_`, then `name`, `purpose` (e.g.
`"app.bsky.graph.defs#modlist"` for a moderation list), `description`,
`descriptionFacets`, `avatar`, `listItemCount`, `labels`, `viewer`, and
`indexedAt`.
"""
const BLUESKY_LIST_COLUMNS = vcat(["uri", "cid"], "creator_" .* _BLUESKY_PROFILE_VIEW_FIELDS,
    ["name", "purpose", "description", "descriptionFacets", "avatar", "listItemCount", "labels", "viewer",
    "indexedAt"]);

"""
    BLUESKY_NOTIFICATION_COLUMNS

The columns of a table of notifications: `uri` and `cid` of the record that
caused the notification, e.g. a like or a follow, the 14 fields of the
account that made the record with the prefix `author_`, then `reason` (e.g.
`"like"`, `"follow"`, or `"reply"`), `reasonSubject` (the at:// address of the
post that was liked, reposted, or quoted), `record` (the whole record),
`starterPack`, `isRead`, `indexedAt`, and `labels`.
"""
const BLUESKY_NOTIFICATION_COLUMNS = vcat(["uri", "cid"], "author_" .* _BLUESKY_PROFILE_VIEW_FIELDS,
    ["reason", "reasonSubject", "record", "starterPack", "isRead", "indexedAt", "labels"]);

"""
    BLUESKY_NOTIFICATION_GROUP_COLUMNS

The columns of a table of groups of notifications: `id`, `isRead`,
`indexedAt`, `count` (the number of notifications in the group), `kind` (e.g.
`"likeGroup"`, `"followGroup"`, or `"replyNotification"`), then the fields of
the kind with the prefix `kind_`: `post`, `parent`, `viaRepost`, `actor`,
`starterPack`, `generator`, and `items`. A kind has only some of these fields;
the others are `missing`.
"""
const BLUESKY_NOTIFICATION_GROUP_COLUMNS = ["id", "isRead", "indexedAt", "count", "kind", "kind_post",
    "kind_parent", "kind_viaRepost", "kind_actor", "kind_starterPack", "kind_generator", "kind_items"];

"""
    BLUESKY_BOOKMARK_COLUMNS

The columns of a table of saved posts: `subject_uri` and `subject_cid`, the
address and the content hash of the saved post, `createdAt`, the time the post
was saved, `type` (`"post"`, `"notFound"` for a deleted post, or `"blocked"`
for a post that Bluesky does not show), then the columns of
[`BLUESKY_POST_COLUMNS`](@ref), which are `missing` for a deleted or blocked
post except `uri`.
"""
const BLUESKY_BOOKMARK_COLUMNS = vcat(["subject_uri", "subject_cid", "createdAt", "type"], BLUESKY_POST_COLUMNS);

"""
    BLUESKY_DRAFT_COLUMNS

The columns of a table of drafts: `id`, then the fields of the draft with the
prefix `draft_`: `deviceId`, `deviceName`, `posts` (the posts of the draft, a
thread when there are several), `langs`, `postgateEmbeddingRules`, and
`threadgateAllow`; then `createdAt` and `updatedAt`.
"""
const BLUESKY_DRAFT_COLUMNS = ["id", "draft_deviceId", "draft_deviceName", "draft_posts", "draft_langs",
    "draft_postgateEmbeddingRules", "draft_threadgateAllow", "createdAt", "updatedAt"];

"""
    BLUESKY_LIST_ITEM_COLUMNS

The columns of a table of the members of a list: `uri`, the at:// address of
the member's entry on the list, the 14 fields of the member's account with the
prefix `subject_`, and `subjectOptedOut`.
"""
const BLUESKY_LIST_ITEM_COLUMNS = vcat(["uri"], "subject_" .* _BLUESKY_PROFILE_VIEW_FIELDS, ["subjectOptedOut"]);

# the fields of the record of a starter pack, app.bsky.graph.starterpack -
const _BLUESKY_STARTER_PACK_RECORD_FIELDS = ["name", "description", "descriptionFacets", "list", "feeds", "createdAt"];

"""
    BLUESKY_STARTER_PACK_COLUMNS

The columns of a table of starter packs, the sets of accounts and feeds that
a new account can follow at once: `uri`, `cid`, the 6 fields of the starter
pack's record with the prefix `record_` (`name`, `description`,
`descriptionFacets`, `list`, `feeds`, `createdAt`), the 12 fields of the
account that made it with the prefix `creator_`, then `list`,
`listItemsSample`, `feeds`, `listItemCount`, `joinedWeekCount`,
`joinedAllTimeCount`, `labels`, and `indexedAt`. A method that returns the
shorter view of a starter pack gives `missing` in `list`, `listItemsSample`,
and `feeds`.
"""
const BLUESKY_STARTER_PACK_COLUMNS = vcat(["uri", "cid"], "record_" .* _BLUESKY_STARTER_PACK_RECORD_FIELDS,
    "creator_" .* _BLUESKY_AUTHOR_FIELDS, ["list", "listItemsSample", "feeds", "listItemCount", "joinedWeekCount",
    "joinedAllTimeCount", "labels", "indexedAt"]);

"""
    BLUESKY_TREND_COLUMNS

The columns of a table of trends: `group`, the name of the list of the answer
that the row comes from (`"trends"`, `"topics"`, or `"suggested"`), then
`topic`, `displayName`, `description`, `link`, `startedAt`, `postCount`,
`status`, `category`, and `actors`. A trending topic has only `topic`,
`displayName`, `description`, and `link`; the other columns are `missing`.
"""
const BLUESKY_TREND_COLUMNS = ["group", "topic", "displayName", "description", "link", "startedAt", "postCount",
    "status", "category", "actors"];

"""
    BLUESKY_LABELER_COLUMNS

The columns of a table of labelers, the moderation services that put labels
on posts and accounts: `uri`, `cid`, the 14 fields of the labeler's account
with the prefix `creator_`, then `policies` (the labels it puts and what each
means), `likeCount`, `viewer`, `indexedAt`, `labels`, `reasonTypes`,
`subjectTypes`, and `subjectCollections`. Without `detailed = true`, the last
four columns but `labels` and the column `policies` are `missing`.
"""
const BLUESKY_LABELER_COLUMNS = vcat(["uri", "cid"], "creator_" .* _BLUESKY_PROFILE_VIEW_FIELDS,
    ["policies", "likeCount", "viewer", "indexedAt", "labels", "reasonTypes", "subjectTypes", "subjectCollections"]);

"""
    BLUESKY_LABEL_COLUMNS

The columns of a table of labels, in the order of Bluesky's definition of a
label: `ver`, the version of the label format; `src`, the DID of the labeler
that put the label; `uri`, the DID or at:// address that the label marks;
`cid`, the version of the record that the label marks; `val`, the label, e.g.
`"porn"`; `neg`, `true` when the label takes back an earlier label; `cts`, the
time the label was made; `exp`, the time the label expires; and `sig`, the
labeler's signature. The columns `cts` and `exp` hold a `DateTime` in UTC.
"""
const BLUESKY_LABEL_COLUMNS = ["ver", "src", "uri", "cid", "val", "neg", "cts", "exp", "sig"];

"""
    BLUESKY_RECORD_COLUMNS

The columns of a table of records of a repository: `uri`, the at:// address
of the record; `cid`, the CID of its version; and `value`, the record as
Bluesky returned it, kept as a nested `Dict` because its fields depend on its
type, which `value["\$type"]` names, e.g. `"app.bsky.feed.post"`.
"""
const BLUESKY_RECORD_COLUMNS = ["uri", "cid", "value"];

"""
    BLUESKY_REPO_COLUMNS

The columns of a table of repositories: `did`, the DID of the account;
`head`, the CID of the latest commit; `rev`, the revision of the latest
commit; `active`, whether the account is active; and `status`, the reason
when it is not, e.g. `"deactivated"`. The table of
`com.atproto.sync.listReposByCollection` fills only `did`.
"""
const BLUESKY_REPO_COLUMNS = ["did", "head", "rev", "active", "status"];

"""
    BLUESKY_HOST_COLUMNS

The columns of a table of the servers that the relay collects updates from:
`hostname`, the name of the server; `seq`, the sequence number of a recent
update in the server's stream of updates; `accountCount`, the number of
accounts on the server; and `status`, e.g. `"active"`.
"""
const BLUESKY_HOST_COLUMNS = ["hostname", "seq", "accountCount", "status"];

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
    _item_kind(node) -> String

The kind of an item that can stand for a post: `"post"` for a
`threadViewPost`, a `postView`, or a `threadItemPost`; `"notFound"` for a
`notFoundPost` or a `threadItemNotFound`; `"blocked"` for a `blockedPost` or a
`threadItemBlocked`; `"noUnauthenticated"` for a `threadItemNoUnauthenticated`,
a post whose author shows it only to signed-in readers; and `"unknown"` for
any other item. The kind
comes from the item's `\$type`, or from its fields when it has no `\$type`.
"""
function _item_kind(node)::String

    if (isa(node, AbstractDict) == false)
        return "unknown";
    end

    type_name = get(node, "\$type", "");
    if (endswith(type_name, "#threadViewPost") == true || endswith(type_name, "#postView") == true ||
        haskey(node, "post") == true)
        return "post";
    elseif (endswith(type_name, "#notFoundPost") == true || endswith(type_name, "#threadItemNotFound") == true ||
        haskey(node, "notFound") == true)
        return "notFound";
    elseif (endswith(type_name, "#blockedPost") == true || endswith(type_name, "#threadItemBlocked") == true ||
        haskey(node, "blocked") == true)
        return "blocked";
    elseif (endswith(type_name, "#threadItemNoUnauthenticated") == true)
        return "noUnauthenticated";
    end

    return "unknown";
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

    kind = _item_kind(node);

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

"""
    _member_row(item, key::String, columns::Vector{String}) -> Dict{String,Any}

The row of one item of `listsWithMembership` or `starterPacksWithMembership`:
the columns of the item's `list` or `starterPack`, named by `key`, and
`listItem_uri`, the at:// address of the entry of the account on it, or
`missing` when the item has no entry.
"""
function _member_row(item, key::String, columns::Vector{String})::Dict{String,Any}

    inner = missing;
    if (isa(item, AbstractDict) == true)
        inner = _value(item, key);
    end
    row = _object_row(inner, columns);
    row["listItem_uri"] = _object_row(item, ["listItem_uri"])["listItem_uri"];

    return row;
end

"""
    _reply_parent_uri(node) -> Union{Missing,String}

The at:// address of the post that the post of a thread item answers, from
the `reply.parent.uri` of the post's record, or `missing` when the item has no
post or the record answers no post.
"""
function _reply_parent_uri(node)::Union{Missing,String}

    value = node;
    for key ∈ ["post", "record", "reply", "parent", "uri"]
        if (isa(value, AbstractDict) == false)
            return missing;
        end
        value = _value(value, key);
    end
    if (isa(value, AbstractString) == false)
        return missing;
    end

    return String(value);
end

"""
    _thread_v2_rows(items::AbstractVector) -> Vector{Dict{String,Any}}

The rows of a thread of `app.bsky.unspecced.getPostThreadV2` or
`getPostThreadOtherV2`, a list of items in the order the Bluesky app shows
them, each with its `depth`. The post that an item answers is the post that
its record names in `reply.parent`; for an item without that reference, such
as a blocked post, it is the nearest item above it whose depth is one lower.
The record matters for `getPostThreadOtherV2`, which leaves out the post that
its replies answer.
"""
function _thread_v2_rows(items::AbstractVector)::Vector{Dict{String,Any}}

    rows = Dict{String,Any}[];
    latest_at_depth = Dict{Int64,Any}();
    for item ∈ items
        if (isa(item, AbstractDict) == false)
            continue;
        end

        # the item, at its depth, below the post its record answers, or the nearest item one level up -
        depth = Int64(_value(item, "depth"));
        uri = _value(item, "uri");
        node = _value(item, "value");
        parent_uri = _reply_parent_uri(node);
        if (ismissing(parent_uri) == true)
            parent_uri = get(latest_at_depth, depth - 1, missing);
        end
        row = _thread_row(node, depth, parent_uri);

        # an item that is not a post keeps its address in the item, not in its value -
        if (ismissing(row["uri"]) == true)
            row["uri"] = uri;
        end
        push!(rows, row);
        latest_at_depth[depth] = uri;
    end

    return rows;
end

"""
    _items_table(parsed::AbstractDict, key::String, columns::Vector{String}, time_columns::Vector{String}) -> DataFrame

A table with one row for each item of the list `key` of an answer, with the
columns `columns`. A column `a_b` holds the field `b` of the object `a` of the
item.
"""
function _items_table(parsed::AbstractDict, key::String, columns::Vector{String},
    time_columns::Vector{String})::DataFrame

    rows = Dict{String,Any}[];
    for item ∈ _items(parsed, [key])
        push!(rows, _object_row(item, columns));
    end

    return _table(rows, columns, time_columns);
end

"""
    _binary_handler(model::Type, body::String)

The default handler of a model whose method returns a file, e.g.
`com.atproto.sync.getRepo`. The handler refuses the answer, because a file is
not a table; [`api`](@ref) refuses such a model before it sends the request.

### Throws
- `ArgumentError`: always, with a message that names [`download`](@ref).
"""
function _binary_handler(model::Type, body::String)
    throw(_binary_error(model));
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

Turn the thread of `app.bsky.feed.getPostThread`, or of
`app.bsky.unspecced.getPostThreadV2`, into a table, one row per item, from the
top of the thread down. The post asked for has depth `0`. Each
post it answers has a depth one lower than the post below it, and each reply a
depth one higher than the post it answers; the replies follow their post,
depth first. A deleted or blocked post is a row with its `uri` and its type.
The second version of a thread gives each item's depth, and keeps the order of
its items.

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

    # the second version: a list of items, each with its depth -
    if (isa(anchor, AbstractVector) == true)
        rows = _thread_v2_rows(anchor);
        return _table(rows, BLUESKY_THREAD_COLUMNS, _time_columns(BLUESKY_THREAD_COLUMNS));
    end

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

"""
    process_lists_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds lists of accounts, the list `lists`, into a table,
one row per list. For `listsWithMembership`, the answer of
`app.bsky.graph.getListsWithMembership`, each row is the item's list, and the
table adds the column `listItem_uri`, the at:// address of the entry of the
account on the list, or `missing` when the account is not on it.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per list, with the columns of [`BLUESKY_LIST_COLUMNS`](@ref), and `listItem_uri` for `listsWithMembership`. An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_lists_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];

    # each item holds a list and the entry of the account on it -
    if (haskey(parsed, "listsWithMembership") == true)
        columns = vcat(BLUESKY_LIST_COLUMNS, ["listItem_uri"]);
        for item ∈ _items(parsed, ["listsWithMembership"])
            push!(rows, _member_row(item, "list", BLUESKY_LIST_COLUMNS));
        end
        return _table(rows, columns, _time_columns(columns));
    end

    for list ∈ _items(parsed, ["lists"])
        push!(rows, _object_row(list, BLUESKY_LIST_COLUMNS));
    end

    return _table(rows, BLUESKY_LIST_COLUMNS, _time_columns(BLUESKY_LIST_COLUMNS));
end

"""
    process_notifications_response_dataframe(model::Type, body::String) -> DataFrame

Turn the notifications of `app.bsky.notification.listNotifications` into a
table, one row per notification.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per notification, with the columns of [`BLUESKY_NOTIFICATION_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_notifications_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for notification ∈ _items(parsed, ["notifications"])
        push!(rows, _object_row(notification, BLUESKY_NOTIFICATION_COLUMNS));
    end

    return _table(rows, BLUESKY_NOTIFICATION_COLUMNS, _time_columns(BLUESKY_NOTIFICATION_COLUMNS));
end

"""
    process_notification_groups_response_dataframe(model::Type, body::String) -> DataFrame

Turn the groups of `app.bsky.notification.getGroupedNotifications` into a
table, one row per group. The column `kind` holds the name of the group's
kind, e.g. `"followGroup"`, without the name of the method before it.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per group, with the columns of [`BLUESKY_NOTIFICATION_GROUP_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_notification_groups_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for group ∈ _items(parsed, ["groups"])
        row = _object_row(group, BLUESKY_NOTIFICATION_GROUP_COLUMNS);

        # the kind is the part of its $type after the #, e.g. followGroup -
        row["kind"] = missing;
        kind = _value(group, "kind");
        if (isa(kind, AbstractDict) == true && isa(get(kind, "\$type", nothing), AbstractString) == true)
            row["kind"] = String(last(split(kind["\$type"], '#')));
        end
        push!(rows, row);
    end

    return _table(rows, BLUESKY_NOTIFICATION_GROUP_COLUMNS, _time_columns(BLUESKY_NOTIFICATION_GROUP_COLUMNS));
end

"""
    process_bookmarks_response_dataframe(model::Type, body::String) -> DataFrame

Turn the saved posts of `app.bsky.bookmark.getBookmarks` into a table, one
row per saved post. A saved post that was deleted, or that Bluesky does not
show, is a row with its address and its type.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per saved post, with the columns of [`BLUESKY_BOOKMARK_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_bookmarks_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for bookmark ∈ _items(parsed, ["bookmarks"])

        # the post columns: the whole post, or only the address -
        item = _value(bookmark, "item");
        kind = _item_kind(item);
        row = _post_row(missing);
        if (kind == "post")
            row = _post_row(item);
        elseif (isa(item, AbstractDict) == true)
            row["uri"] = _value(item, "uri");
        end

        # the saved post's address, and the time it was saved -
        saved = _object_row(bookmark, ["subject_uri", "subject_cid", "createdAt"]);
        merge!(row, saved);
        row["type"] = kind;
        push!(rows, row);
    end

    return _table(rows, BLUESKY_BOOKMARK_COLUMNS, _time_columns(BLUESKY_BOOKMARK_COLUMNS));
end

"""
    process_drafts_response_dataframe(model::Type, body::String) -> DataFrame

Turn the drafts of `app.bsky.draft.getDrafts` into a table, one row per draft.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per draft, with the columns of [`BLUESKY_DRAFT_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_drafts_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for draft ∈ _items(parsed, ["drafts"])
        push!(rows, _object_row(draft, BLUESKY_DRAFT_COLUMNS));
    end

    return _table(rows, BLUESKY_DRAFT_COLUMNS, _time_columns(BLUESKY_DRAFT_COLUMNS));
end

"""
    process_list_items_response_dataframe(model::Type, body::String) -> DataFrame

Turn the members of a list, the list `items` of `app.bsky.graph.getList`, into
a table, one row per member.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per member, with the columns of [`BLUESKY_LIST_ITEM_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_list_items_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for item ∈ _items(parsed, ["items"])
        push!(rows, _object_row(item, BLUESKY_LIST_ITEM_COLUMNS));
    end

    return _table(rows, BLUESKY_LIST_ITEM_COLUMNS, _time_columns(BLUESKY_LIST_ITEM_COLUMNS));
end

"""
    process_starter_packs_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds starter packs into a table, one row per starter
pack: the list `starterPacks`, or the one starter pack `starterPack` of
`app.bsky.graph.getStarterPack`. For `starterPacksWithMembership`, the answer
of `app.bsky.graph.getStarterPacksWithMembership`, each row is the item's
starter pack, and the table adds the column `listItem_uri`, the at:// address
of the entry of the account in the starter pack, or `missing` when the
account is not in it.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per starter pack, with the columns of [`BLUESKY_STARTER_PACK_COLUMNS`](@ref), and `listItem_uri` for `starterPacksWithMembership`. An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_starter_packs_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];

    # each item holds a starter pack and the entry of the account in it -
    if (haskey(parsed, "starterPacksWithMembership") == true)
        columns = vcat(BLUESKY_STARTER_PACK_COLUMNS, ["listItem_uri"]);
        for item ∈ _items(parsed, ["starterPacksWithMembership"])
            push!(rows, _member_row(item, "starterPack", BLUESKY_STARTER_PACK_COLUMNS));
        end
        return _table(rows, columns, _time_columns(columns));
    end

    # a list of starter packs, or the one starter pack of the answer -
    packs = _items(parsed, ["starterPacks"]);
    one_pack = _value(parsed, "starterPack");
    if (isempty(packs) == true && isa(one_pack, AbstractDict) == true)
        packs = Any[one_pack];
    end
    for pack ∈ packs
        push!(rows, _object_row(pack, BLUESKY_STARTER_PACK_COLUMNS));
    end

    return _table(rows, BLUESKY_STARTER_PACK_COLUMNS, _time_columns(BLUESKY_STARTER_PACK_COLUMNS));
end

"""
    process_trends_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds trends into a table, one row per trend: the list
`trends` of `app.bsky.unspecced.getTrends`, or the lists `topics` and
`suggested` of `app.bsky.unspecced.getTrendingTopics`, in that order. The
column `group` holds the name of the list that each row comes from.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of the answer.

### Returns
- `DataFrame`: one row per trend, with the columns of [`BLUESKY_TREND_COLUMNS`](@ref). Empty lists give zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_trends_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for group ∈ ["trends", "topics", "suggested"]
        for trend ∈ _items(parsed, [group])
            row = _object_row(trend, BLUESKY_TREND_COLUMNS);
            row["group"] = group;
            push!(rows, row);
        end
    end

    return _table(rows, BLUESKY_TREND_COLUMNS, _time_columns(BLUESKY_TREND_COLUMNS));
end

"""
    process_labelers_response_dataframe(model::Type, body::String) -> DataFrame

Turn the labelers of `app.bsky.labeler.getServices`, the list `views`, into a
table, one row per labeler.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of the answer.

### Returns
- `DataFrame`: one row per labeler, with the columns of [`BLUESKY_LABELER_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_labelers_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    rows = Dict{String,Any}[];
    for labeler ∈ _items(parsed, ["views"])
        push!(rows, _object_row(labeler, BLUESKY_LABELER_COLUMNS));
    end

    return _table(rows, BLUESKY_LABELER_COLUMNS, _time_columns(BLUESKY_LABELER_COLUMNS));
end

"""
    process_list_response_dataframe(model::Type, body::String) -> DataFrame

Turn the list of an answer into a table, one row per item. The list is the one
that the model's method names, from `_list_key(model)`, e.g. `relationships`
of `app.bsky.graph.getRelationships`; the columns are those of
`_columns(model)`. A column `a_b` holds the field `b` of the object `a` of the
item. An item that is a text fills the first column, and leaves the others
`missing`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per item, with the model's columns. An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_list_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);
    columns = _columns(model);
    rows = Dict{String,Any}[];
    for item ∈ _items(parsed, [_list_key(model)])
        row = _object_row(item, columns);
        if (isa(item, AbstractString) == true)
            row[columns[1]] = String(item);
        end
        push!(rows, row);
    end

    return _table(rows, columns, _time_columns(columns));
end

"""
    process_labels_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of `com.atproto.label.queryLabels`, the list `labels`, into a
table, one row per label.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per label, with the columns of [`BLUESKY_LABEL_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_labels_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);

    return _items_table(parsed, "labels", BLUESKY_LABEL_COLUMNS, ["cts", "exp"]);
end

"""
    process_records_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that holds records of a repository into a table, one row per
record: the list `records` of `com.atproto.repo.listRecords`, or the one
record of `com.atproto.repo.getRecord`.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per record, with the columns of [`BLUESKY_RECORD_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_records_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);

    # the answer of getRecord is the record itself -
    if (haskey(parsed, "records") == false)
        return _table([_object_row(parsed, BLUESKY_RECORD_COLUMNS)], BLUESKY_RECORD_COLUMNS, String[]);
    end

    return _items_table(parsed, "records", BLUESKY_RECORD_COLUMNS, String[]);
end

"""
    process_repos_response_dataframe(model::Type, body::String) -> DataFrame

Turn an answer that lists repositories, the list `repos` of
`com.atproto.sync.listRepos` or `com.atproto.sync.listReposByCollection`, into
a table, one row per repository.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per repository, with the columns of [`BLUESKY_REPO_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_repos_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);

    return _items_table(parsed, "repos", BLUESKY_REPO_COLUMNS, String[]);
end

"""
    process_hosts_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of `com.atproto.sync.listHosts`, the list `hosts`, into a
table, one row per server that the relay collects updates from.

### Arguments
- `model::Type`: the type of the model whose answer this is.
- `body::String`: the JSON text of one page of the answer.

### Returns
- `DataFrame`: one row per server, with the columns of [`BLUESKY_HOST_COLUMNS`](@ref). An empty list gives zero rows with the same columns.

### Throws
- `ErrorException`: when the answer is not a JSON object.
"""
function process_hosts_response_dataframe(model::Type, body::String)::DataFrame

    parsed = _parse_object(body, model);

    return _items_table(parsed, "hosts", BLUESKY_HOST_COLUMNS, String[]);
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
