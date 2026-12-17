# =============================================================================
# Bluesky MCP server: the catalog of tools
# =============================================================================
# The tools are in src/catalog/, one file for each area of Bluesky. This file
# holds the instructions of the server and build_bluesky_server(...), which
# collects the tools of every file.
# =============================================================================

# the instructions that the server sends to the host, which can pass them to its language model -
const SERVER_INSTRUCTIONS = """
Tools for Bluesky, a social network whose posts, accounts, and follows are public. The server reads Bluesky. It
changes nothing, and it leaves out the methods that read the account's private settings and lists.
Posts: search_posts searches the posts of Bluesky, and needs the signed-in account of the server. get_author_feed
reads the posts of one account, get_post_thread the thread around a post, get_posts up to 25 posts, and
get_quotes the posts that quote a post. Name an account by its handle, e.g., bsky.app, or its DID, and a post by
the uri column of a post row, an at:// address.
Search: the q text of search_posts follows the Lucene query syntax that Bluesky recommends, e.g., words and
"quoted phrases". A search returns most of the posts that match, not all: in checks on 2026-12-15, a search
returned about 95% of the posts counted by hitsTotal, Bluesky's estimate of the number of posts that match. since
and until take a date, e.g., 2026-12-08, or a UTC time, e.g., 2026-12-08T14:00:00Z. Bluesky compares them with
sortAt, its time for sorting a post, which can differ from indexedAt, so check the indexedAt of each post against
the time window. domain finds the posts that link to a site, such as a news site, e.g., reuters.com.
Columns: a post row holds the address and the title of a shared link in link_uri and link_title. indexedAt is the
time Bluesky received a post, the time to compare with market data. record_createdAt is the time the author's app
put in the post, which the app can set to any time. The columns argument picks the columns of the rows, e.g.,
["uri", "embed"].
Accounts: get_profile reads one profile, with the counts of followers, follows, and posts. search_accounts,
get_followers, and get_follows list accounts. Trends: get_trends and get_trending_topics read what is trending.
Every read endpoint of the Bluesky SDK can be called: list_endpoints finds an endpoint, describe_endpoint lists its
arguments, and read_endpoint calls it.
A long result comes in blocks. When a result says truncated = true, call the tool again with first_row set to its
next_first_row. Bluesky returns a list in pages: next_cursor is the cursor of the next page, which the cursor
argument takes. download_data saves up to 100 pages of a list to a CSV file and returns the path of the file.
Bluesky limits how often one computer calls it. A request that Bluesky refuses (HTTP 429) returns an error that
says to call the tool again in a few minutes.""";

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    build_bluesky_server(configuration::Dict{String,Any}) -> MyMCPServerModel

Build the Bluesky server: its identity, its instructions, and its tools. The function reads the endpoints of the
SDK with `endpoint_registry()`, stores them in the configuration under the key `"endpoints"`, and lets each file
in `src/catalog/` add the tools of its area.

### Arguments
- `configuration::Dict{String,Any}`: the configuration from `server_configuration(...)`.

### Returns
- `MyMCPServerModel`: the server, ready for `serve(...)`.
"""
function build_bluesky_server(configuration::Dict{String,Any})::MyMCPServerModel

    # the endpoints of the SDK, which the tools look up by name -
    endpoints = endpoint_registry();
    configuration["endpoints"] = endpoints;

    # collect the tools of each area -
    tools = Array{MyMCPToolModel,1}();
    _add_posts_tools!(tools, endpoints);
    _add_accounts_tools!(tools, endpoints);
    _add_trends_tools!(tools, endpoints);
    _add_general_tools!(tools, endpoints);

    # build the server -
    server = build(MyMCPServerModel, (name = "bluesky", version = "0.1.0", instructions = SERVER_INSTRUCTIONS,
        tools = tools, configuration = configuration));
    return server;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
