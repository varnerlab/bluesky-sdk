# =============================================================================
# Bluesky MCP server: the tools that read posts
# =============================================================================
# The handlers of the tools that search and read posts, followed by
# _add_posts_tools!(...), which lists each tool's name, description, input
# schema, and handler. Each tool reads one endpoint, and its arguments are the
# fields of that endpoint, first_row, and columns.
# =============================================================================

# the default columns of a table of posts. A row of every column runs to several thousand characters, so a post
# tool returns the address, the author, the text, the link card, the times, the languages, and the counts. The
# columns argument picks others, e.g., embed -
const POST_TOOL_COLUMNS = ["uri", "author_handle", "author_displayName", "record_text", "link_uri", "link_title",
    "record_createdAt", "record_langs", "replyCount", "repostCount", "likeCount", "quoteCount", "indexedAt"];

# what each post row holds, in the words of the tool descriptions -
const POST_ROW_TEXT = "the address of the post (uri), the author, the text, the address and the title of a " *
    "shared link (link_uri and link_title), the time the author's app put in the post (record_createdAt), the " *
    "languages, the counts of replies, reposts, likes, and quotes, and the time Bluesky received the post (indexedAt)";

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# search_posts: the posts that match a search, with the signed-in account -
function _search_posts(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "FeedSearchPosts", "posts"; default_columns = POST_TOOL_COLUMNS);
end

# get_author_feed: the posts and reposts of one account -
function _get_author_feed(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "FeedGetAuthorFeed", "posts";
        default_columns = vcat(POST_TOOL_COLUMNS, ["reply_parent_uri", "reason"]));
end

# get_post_thread: the thread around one post -
function _get_post_thread(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "FeedGetPostThread", "posts";
        default_columns = vcat(["depth", "parent_uri"], POST_TOOL_COLUMNS));
end

# get_posts: up to 25 posts, named by their addresses -
function _get_posts(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "FeedGetPosts", "posts"; default_columns = POST_TOOL_COLUMNS);
end

# get_quotes: the posts that quote one post -
function _get_quotes(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "FeedGetQuotes", "posts"; default_columns = POST_TOOL_COLUMNS);
end

# Add the post tools to the list of tools -
function _add_posts_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    push!(tools, _endpoint_tool(endpoints, "search_posts",
        "Search the posts of Bluesky. Returns one row per post that matches q: $(POST_ROW_TEXT). The q text " *
        "follows the Lucene query syntax that Bluesky recommends, e.g., inflation \"rate cut\". Narrow the " *
        "search with since and until (a date or a UTC time), domain (the posts that link to a site, e.g., " *
        "reuters.com), url (the posts that link to one address), author, mentions, lang, and tag. The sort " *
        "latest, the default, lists the newest posts first, and top lists Bluesky's ranking. A page holds at " *
        "most 100 posts (limit), and next_cursor is the cursor of the next page. The metadata holds hitsTotal, " *
        "Bluesky's estimate of the number of posts that match. This tool needs the signed-in account.",
        "FeedSearchPosts", _search_posts));

    push!(tools, _endpoint_tool(endpoints, "get_author_feed",
        "Read the posts and reposts of one account, newest first. Name the account by its handle or its DID " *
        "(actor). Returns one row per item: $(POST_ROW_TEXT), the post that a reply answers (reply_parent_uri), " *
        "and why the item is in the feed, e.g., a repost (reason). The filter argument picks the kinds of posts.",
        "FeedGetAuthorFeed", _get_author_feed));

    push!(tools, _endpoint_tool(endpoints, "get_post_thread",
        "Read the thread around one post, named by its at:// address, the uri column of a post row. Returns one " *
        "row per post: its depth in the thread (0 for the post, negative for the posts it answers, positive for " *
        "the replies), the post it answers (parent_uri), and $(POST_ROW_TEXT).",
        "FeedGetPostThread", _get_post_thread));

    push!(tools, _endpoint_tool(endpoints, "get_posts",
        "Read up to 25 posts, named by their at:// addresses (uris), e.g., to read the counts of a post now. " *
        "Returns one row per post: $(POST_ROW_TEXT). A deleted post has no row.",
        "FeedGetPosts", _get_posts));

    push!(tools, _endpoint_tool(endpoints, "get_quotes",
        "Read the posts that quote one post, named by its at:// address (uri). Returns one row per quoting " *
        "post: $(POST_ROW_TEXT).",
        "FeedGetQuotes", _get_quotes));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
