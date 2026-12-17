# BlueskySDK.jl MCP Server Implementation Plan (plan 3 of 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An MCP server in `bluesky-mcp/` that lets an AI assistant search Bluesky posts, read accounts, threads, follow lists, and trends, and call any read endpoint of `BlueskySDK.jl`, with no tool that writes anything at Bluesky.

**Architecture:** The server is a module `BlueskyMCP`, which `bluesky-mcp/Include.jl` loads; the module is not a package. Its protocol code (the server loop, the tool and server models, the argument readers, the blocks of a long table, the kept tables, and the CSV writer) is copied from `gdelt-mcp/src/` in `/Users/jdv27/Desktop/julia_work/gdelt-api-sdk` (branch `feature/gdelt-sdk`, commit `f79ea0f`) and renamed. The tools call `BlueskySDK.api(...)` with one `BlueskyClient`, which the server builds once from `config/credentials.toml`, so that one session and one pacing clock hold across tool calls.

**Tech Stack:** Julia 1.10+, `BlueskySDK`, `JSON` 0.21, `DataFrames`, `Dates`. No new dependency.

**Spec:** `docs/superpowers/specs/2026-12-15-bluesky-sdk-design.md`, section "The MCP server".

## Global Constraints

- The server has no write tool. No tool result, tool error, or line on the standard error stream holds the app password or a token.
- Every tool call runs in the one server process and uses the one `BlueskyClient` of the server: one sign-in at the first call that needs it, and one pacing clock.
- The server reads the credentials file when it starts. Without a usable file, the server runs with `BlueskyClient()`; a call to an endpoint that needs sign-in returns a tool error that says to fill in the file, and the other tools work.
- The server reads the list of endpoints from the package when it starts, and offers every exported endpoint model except those of decision 4.
- A long table comes back in blocks of at most `300` rows and at most `50000` characters of JSON text, as in the GDELT server.
- The start command is `julia --startup-file=no --project=. bluesky-mcp/server.jl`.
- The code conventions of the design, section "Code conventions", hold for `bluesky-mcp/src/`. The GDELT server's style is kept where code is copied, with "GDELT" replaced by "Bluesky" in every banner, docstring, comment, and message.
- No test sends a request to Bluesky. The tests use `start_server`, `xrpc_responder`, `test_client`, and `fake_session_routes` of `test/server.jl`.
- The work is on a new branch `feature/bluesky-mcp` from `main`. Before each commit, `git diff --cached --name-only | grep -c 'credentials.toml$'` prints `0`. Nothing is pushed without the user's go-ahead.

## Review Focus

1. **No credentials file.** The tool `search_posts` returns the tool error of decision 2, the local server gets no request, the server keeps running, and `get_profile` still returns its row. (Task 2)
2. **No secret in a reply.** After a sign-in, no tool result and no tool error holds the app password, the access token, or the refresh token, and a refused sign-in (HTTP `401`) gives a tool error without the app password. (Task 2)
3. **The next page of a list.** A table that Bluesky cut at a page carries `next_cursor`; the same call with `cursor` set to that value returns the rows of the second page. (Task 2)
4. **A private method by name.** The endpoint names `GraphGetMutes` and `app.bsky.graph.getMutes` each give a tool error that says there is no such endpoint, and `list_endpoints` lists neither. (Task 2)
5. **An argument of the wrong kind.** `limit = 1000`, `uris = "at://x"` (text where a list goes), `first_row = 0`, an argument named `colour`, and the column `nope` each give a tool error that names the argument or the column. (Tasks 1, 2)

---

## File Structure

| File | Holds |
|---|---|
| `bluesky-mcp/server.jl` | The entry point: includes `Include.jl`, builds the client and the server, calls `serve` |
| `bluesky-mcp/Include.jl` | Activates the repository's environment and loads the module |
| `bluesky-mcp/src/BlueskyMCP.jl` | The module: imports, includes, exports |
| `bluesky-mcp/src/Types.jl`, `Factory.jl` | `MyMCPToolModel`, `MyMCPServerModel`, and their `build` methods (copied) |
| `bluesky-mcp/src/Server.jl` | `process_message`, `serve` (copied) |
| `bluesky-mcp/src/Tools.jl` | The argument readers, `_columns_argument`, the input schema, `_rows`, `_block` (copied) |
| `bluesky-mcp/src/Utility.jl` | `_new_file`, `_write_csv`, the kept tables, `_error_text` (copied); `downloads_path`, `credentials_path`, `server_client`, `server_configuration` |
| `bluesky-mcp/src/Endpoints.jl` | `endpoint_registry()`, `_find_endpoint`, `_endpoint_model`, `_endpoint_properties` |
| `bluesky-mcp/src/Calls.jl` | `_table`, `_read_table`, `_endpoint_read`, `_endpoint_tool` |
| `bluesky-mcp/src/catalog/Posts.jl`, `Accounts.jl`, `Trends.jl`, `General.jl` | The tools, one file per area of the design's table |
| `bluesky-mcp/src/Catalog.jl` | `SERVER_INSTRUCTIONS`, `build_bluesky_server` |
| `bluesky-mcp/README.md` | What the server does, how to register it, the tools |
| `.mcp.json`, `.codex/config.toml` | Registration for Claude Code and for Codex |
| `.gitignore` | Adds `bluesky-mcp/downloads/` |
| `test/mcp.jl`, `test/runtests.jl` | The tests, included after `backfill.jl` |

## Decisions

| # | Decision |
|---|---|
| 1 | `server_client(path::String)::Tuple{BlueskySDK.BlueskyClient,Union{Nothing,String}}` returns `(load_client(path), nothing)` when the file loads; `(BlueskyClient(), "the server found no file <path>")` when the file is missing; and `(BlueskyClient(), "the server could not read <path>: <message>")` when `load_client` throws. The messages of `load_client` never quote the file. `credentials_path(root)` returns the path that `BLUESKY_MCP_CREDENTIALS` names, or `<root>/../config/credentials.toml`; `downloads_path(root)` reads `BLUESKY_MCP_DOWNLOADS`, as in the GDELT server. |
| 2 | `server_configuration(client; downloads::String, sign_in_problem::Union{Nothing,String} = nothing)` returns a `Dict{String,Any}` with the keys `"client"`, `"downloads"`, `"tables"`, and `"sign_in_problem"`. Before any request, `_table` checks the model: when the model's host kind is `:account` and `sign_in_problem` is not `nothing`, `_table` throws an `ArgumentError`: "The endpoint <name> needs a signed-in Bluesky account, and <problem>. Copy config/credentials-template.toml to config/credentials.toml, fill in the handle and the app password of the account, and start the server again." |
| 3 | An entry of the registry holds `name` (the type name without `MyBluesky` and `EndpointModel`, e.g. `FeedSearchPosts`), `method` (`BlueskySDK._method(T)`), `area` (decision 5), `sign_in` (`BlueskySDK._host_kind(T) == :account`), `summary`, `fields`, and `type`. The summary is the first paragraph of the model's docstring from "This endpoint returns" on, starting "Returns". A field's description is its line in the docstring's Fields list, without " Optional; \`nothing\` leaves it out of the request.", and with "Optional; \`nothing\` " replaced by "A call that leaves it out ". A field is required when its type has no `Nothing`. `_find_endpoint` accepts the name, the model's type name, or the method name. Ruling: the server reads the private functions `_method`, `_host_kind`, and `_file_extension` of the package, because the server sits in the same repository and `test/mcp.jl` fails when one of them changes. |
| 4 | The registry leaves out the 5 models whose `_file_extension` is not `nothing` (`com.atproto.sync.getBlob`, `getBlocks`, `getCheckout`, `getRecord`, `getRepo`) and the 16 methods of `PRIVATE_METHODS`: `app.bsky.actor.getPreferences`, `app.bsky.ageassurance.getState`, `app.bsky.unspecced.getAgeAssuranceState`, `app.bsky.notification.getPreferences`, `getUnreadCount`, `listActivitySubscriptions`, `listNotifications`, `getGroupedNotifications`, `app.bsky.bookmark.getBookmarks`, `app.bsky.draft.getDrafts`, `app.bsky.graph.getMutes`, `getListMutes`, `getBlocks`, `getListBlocks`, `com.atproto.server.getSession`, and `checkAccountStatus`. The registry holds 70 endpoints, 19 of which need sign-in. The two age-assurance methods are Claude's call: they read the account's own age check, a private setting that the design's list does not name. |
| 5 | The areas, each with its abstract type: `actor`, `feed`, `graph`, `notification`, `account`, `unspecced`, `label`, `identity`, `repo`, `sync`. |
| 6 | The result of a table tool holds the block of `_block` and two more keys: `"next_cursor"`, the table's `"next_cursor"` metadata (text or `null`), and `"metadata"`, every other metadata key of the table, e.g. `hitsTotal`. When the block reaches the last row of the table and `next_cursor` is text, `"advice"` reads: "This block ends the page that Bluesky returned. For the next page, call the tool again with the same arguments and cursor = \"<next_cursor>\"." |
| 7 | Every table tool takes `columns`, an optional list of column names (`_columns_argument(arguments, table_columns; default)`, moved from `gdelt-mcp/src/catalog/Files.jl` to `Tools.jl`). The defaults: `POST_TOOL_COLUMNS = ["uri", "author_handle", "author_displayName", "record_text", "link_uri", "link_title", "record_createdAt", "record_langs", "replyCount", "repostCount", "likeCount", "quoteCount", "indexedAt"]` for `search_posts`, `get_posts`, and `get_quotes`; `POST_TOOL_COLUMNS` then `["reply_parent_uri", "reason"]` for `get_author_feed`; `["depth", "parent_uri"]` then `POST_TOOL_COLUMNS` for `get_post_thread`; `ACCOUNT_TOOL_COLUMNS = ["did", "handle", "displayName", "description", "createdAt"]` for `search_accounts`, `get_followers`, and `get_follows`, whose rows carry no counts; and every column for `get_profile`, the two trend tools, and `read_endpoint`. A post row of every column runs to several thousand characters. |
| 8 | The server keeps the tables of its last `8` calls for `900` seconds, keyed by `_table_key` (the address, the model type, each field, and the number of pages). The next block of a page asks Bluesky for nothing. |
| 9 | `download_data` takes `endpoint`, `arguments`, `file_name`, and `max_pages`, a whole number from `1` to `100` (default `1`), which it passes to `api`. The file is `<downloads>/<safe name>-<time>.csv`, never overwritten. The result holds `endpoint`, `path`, `rows`, `columns`, `first_rows` (5 rows, each value cut to 200 characters), and `next_cursor`. |
| 10 | `_error_text` of a `BlueskyError` with status `429` reads: "Bluesky is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes." Any other exception is its own message, as in the GDELT server. |
| 11 | The server is named `bluesky`, version `0.1.0`. `.mcp.json` passes `BLUESKY_MCP_DOWNLOADS` and `BLUESKY_MCP_CREDENTIALS`; `.codex/config.toml` copies the GDELT file with `tool_timeout_sec = 300`. |
| 12 | `_table` adds two columns to every table that has an `embed` column (the tables of posts, of feed items, and of a thread), through `_link_columns!(table::DataFrame)::DataFrame`: `link_uri` and `link_title`, the address and the title of the post's link card. The card is read by its shape, not its `$type`: `embed["external"]` when that is a `Dict`, else `embed["media"]["external"]` (a quote post with a link card); when `embed` holds no card, `record_embed` is read the same way. A post without a card gets `missing` in both. The server adds the columns, not the package, so `BLUESKY_POST_COLUMNS` keeps its 37 columns; the kept tables and the CSV files of `download_data` carry the two columns. The columns are there for news: a post that shares an article holds the article's address and headline in its card. |

## Tools

| Tool | Endpoint | Result key | Arguments beyond `first_row` and `columns` |
|---|---|---|---|
| `search_posts` | `FeedSearchPosts` (needs sign-in) | `posts` | the fields of the model |
| `get_author_feed` | `FeedGetAuthorFeed` | `posts` | the fields of the model |
| `get_post_thread` | `FeedGetPostThread` | `posts` | the fields of the model |
| `get_posts` | `FeedGetPosts` | `posts` | the fields of the model |
| `get_quotes` | `FeedGetQuotes` | `posts` | the fields of the model |
| `get_profile` | `ActorGetProfile` | `accounts` | the fields of the model |
| `search_accounts` | `ActorSearchActors` | `accounts` | the fields of the model |
| `get_followers`, `get_follows` | `GraphGetFollowers`, `GraphGetFollows` | `accounts` | the fields of the model |
| `get_trends`, `get_trending_topics` | `UnspeccedGetTrends`, `UnspeccedGetTrendingTopics` | `trends` | the fields of the model |
| `download_data` | any | none | decision 9 (no `first_row` or `columns`) |
| `list_endpoints` | none | `endpoints` | `area`, `contains` (no `columns`) |
| `describe_endpoint` | none | none | `endpoint` (no `first_row` or `columns`) |
| `read_endpoint` | any | `rows` | `endpoint`, `arguments` |

A field's JSON type: `String` is `"string"`, `Int64` is `"integer"`, `Bool` is `"boolean"`, and `Vector{String}` is `{"type": "array", "items": {"type": "string"}}`. The function `_field_value` turns a JSON list of text into a `Vector{String}`, and refuses any other value for a list field with "the `<name>` must be a list of text, e.g. [\"…\"]".

---

### Task 1: The protocol, with no tools

**Files:**
- Create: `bluesky-mcp/Include.jl`, `bluesky-mcp/src/BlueskyMCP.jl`, `Types.jl`, `Factory.jl`, `Server.jl`, `Tools.jl`, `Utility.jl`, `Catalog.jl`
- Test: `test/mcp.jl`, `test/runtests.jl`

**Interfaces:**
- Produces: `MyMCPToolModel`, `MyMCPServerModel`, `build(...)` for both, `process_message(server, line::String)::Union{Nothing,Dict{String,Any}}`, `serve(server; input, output)`, `server_configuration(client; downloads, sign_in_problem)`, `build_bluesky_server(configuration)::MyMCPServerModel` (with no tools yet), the argument readers of `Tools.jl`, `_columns_argument`, `_block(rows, key, first_row)`, `_block(table, key, first_row; columns)`, and the test helpers `mcp_server(client::BlueskyClient; sign_in_problem = nothing)` (a server on `client`, with a temporary downloads folder), `mcp_request`, and `mcp_call` in `test/mcp.jl`.

- [ ] **Step 1: Write the failing tests.** Copy the GDELT test sets "the server answers the handshake of both protocol versions" through "a table becomes rows that JSON can hold" (lines 138 to 298 of `test/mcp.jl` in the GDELT repository) and the helpers above them, renamed: the server name is `bluesky`. Add a test set for `_columns_argument`: without `columns` it returns the default; `["handle"]` returns `["handle"]`; `["nope"]` throws an `ArgumentError` whose message holds `nope` and lists the columns; `"handle"` (text, not a list) throws.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `bluesky-mcp/src/BlueskyMCP.jl` not found.
- [ ] **Step 3: Copy and rename the protocol files** from `gdelt-mcp/`. Leave out `Endpoints.jl`, `Calls.jl`, and the catalog, which Tasks 2 and 3 write.
- [ ] **Step 4: Run the suite.** Expected: PASS, every earlier test included.
- [ ] **Step 5: Commit** `Add the protocol of the Bluesky MCP server`.

### Task 2: The endpoints of the package, sign-in, and the four general tools

**Files:**
- Create: `bluesky-mcp/src/Endpoints.jl`, `Calls.jl`, `catalog/General.jl`
- Modify: `bluesky-mcp/src/Catalog.jl`, `Utility.jl`, `BlueskyMCP.jl`, `.gitignore`
- Test: `test/mcp.jl`

**Interfaces:**
- Consumes: Task 1.
- Produces: `endpoint_registry()::Dict{String,Dict{String,Any}}`, `PRIVATE_METHODS`, `_find_endpoint(configuration, name)`, `_endpoint_model(entry, arguments)`, `_endpoint_properties(entry)`, `_table(configuration, model; max_pages::Int64 = 1)::DataFrame`, `_link_columns!(table::DataFrame)::DataFrame` (decision 12), `_read_table(configuration, model, key::String, first_row::Int64, arguments::AbstractDict; default_columns::Union{Nothing,Vector{String}} = nothing)::Dict{String,Any}` (reads the table, picks the columns from `arguments["columns"]` or the default, and adds the keys of decision 6), `_endpoint_read(arguments, configuration, endpoint, key; default_columns = nothing)` (the fields of the model are the arguments other than `first_row` and `columns`), `_endpoint_tool(endpoints, name, description, endpoint, handler)`, `server_client(path)`, `credentials_path(root)`, and the tools `list_endpoints`, `describe_endpoint`, `read_endpoint`, `download_data`.

- [ ] **Step 1: Write the failing tests.** Unless a test says otherwise, the local server answers with `xrpc_responder(routes = fake_session_routes(counts = counts))`, and the server is `mcp_server(test_client(base_url; handle = "account.test", app_password = "fake-app-password"))`.
  - The registry has 70 entries, 19 with `sign_in = true`. Every entry has a method, a summary that starts with "Returns", and an area of decision 5. No entry's method is in `PRIVATE_METHODS` or is one of the 5 file methods. Every method of `PRIVATE_METHODS` is the method of an exported model, so that a misspelled name fails.
  - `describe_endpoint` of `FeedSearchPosts` gives `sign_in = true`, `q` required of type `"string"`, `limit` optional of type `"integer"`, and `tag` optional with `items` of type `"string"`. No description holds "Optional; \`nothing\`".
  - `list_endpoints` with `area = "graph"` lists `GraphGetFollowers` and not `GraphGetMutes`; with `contains = "searchPosts"` it lists `FeedSearchPosts` and `FeedSearchPostsV2`. The name `app.bsky.feed.searchPosts` and the name `MyBlueskyFeedSearchPostsEndpointModel` both find `FeedSearchPosts`.
  - `read_endpoint` of `ActorGetProfile` with `actor = "bsky.app"` returns 1 row with every column of `BLUESKY_ACTOR_COLUMNS`; with `columns = ["handle"]`, the row has the one column.
  - Review Focus 1: a server built with a client without credentials and `sign_in_problem = "the server found no file config/credentials.toml"`; `read_endpoint` of `FeedSearchPosts` with `q = "inflation"` returns `isError = true` with "needs a signed-in Bluesky account" and "config/credentials-template.toml" in its text, the local server counted no request, and `ActorGetProfile` on the same server returns its row.
  - Review Focus 2: two `read_endpoint` calls of `FeedSearchPosts` with different `q` sign in once (`counts.sign_ins == 1`); the JSON text of both responses holds neither `"fake-app-password"` nor the client's access token nor its refresh token. A server whose routes refuse the sign-in (`sign_in_status = 401`) gives a tool error without `"fake-app-password"`.
  - Review Focus 3: `read_endpoint` of `FeedGetAuthorFeed` with `actor = "bsky.app"` gives `next_cursor` equal to the `cursor` of `app.bsky.feed.getAuthorFeed.json`, and an advice that holds that cursor; the call with `cursor` set to it returns the first `uri` of `app.bsky.feed.getAuthorFeed.page2.json`.
  - Review Focus 4: `read_endpoint` with `endpoint = "GraphGetMutes"`, and with `endpoint = "app.bsky.graph.getMutes"`, each give a tool error that holds "there is no endpoint named".
  - Review Focus 5: `limit = 1000` gives an error that holds `limit`; `uris = "at://x"` for `FeedGetPosts` gives an error that holds `uris`; `first_row = 0`, the argument `colour`, and `columns = ["nope"]` each give an error that names them.
  - The link columns of decision 12: a route answers `app.bsky.feed.searchPosts` with a body built in the test, three posts: one whose `embed` is an `app.bsky.embed.external#view` card, one whose `embed` is an `app.bsky.embed.recordWithMedia#view` with a link card as its `media`, and one with no embed. `read_endpoint` of `FeedSearchPosts` with `columns = ["uri", "link_uri", "link_title"]` gives each card's address and title for the first two rows, and `null` for the third. A unit test of `_link_columns!` covers a card found only in `record_embed`, and a table without an `embed` column, which it leaves as it is.
  - A route that answers `app.bsky.actor.getProfile` with HTTP `429` gives the tool error of decision 10.
  - `read_endpoint` of `ActorGetProfile` twice, with `first_row = 1` both times: the local server counted one request.
  - `download_data` of `FeedGetAuthorFeed` with `max_pages = 2` and `file_name = "../../x"` writes one file inside the test's downloads folder, whose rows are the rows of both fixture pages; a second call writes a second file; `max_pages = 0` and `max_pages = 101` each give an error that names `max_pages`.
  - Copy the GDELT test sets on the kept tables ("two calls that differ in an argument …", "a table that was just read is not the next table to go", "a new file is made only where no file and no link is", "download_data returns a short look at a table whose values are lists"), renamed to Bluesky endpoints.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `endpoint_registry` not defined.
- [ ] **Step 3: Write `Endpoints.jl`, `Calls.jl`, `catalog/General.jl`, and the sign-in check, after the GDELT files and decisions 1 to 10.** Add `bluesky-mcp/downloads/` to `.gitignore`.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Add the endpoint tools and the sign-in of the Bluesky MCP server`.

### Task 3: The tools named for a task, and the instructions

**Files:**
- Create: `bluesky-mcp/src/catalog/Posts.jl`, `Accounts.jl`, `Trends.jl`
- Modify: `bluesky-mcp/src/Catalog.jl`, `BlueskyMCP.jl`
- Test: `test/mcp.jl`

**Interfaces:**
- Consumes: `_endpoint_tool`, `_endpoint_read`, `_link_columns!`.
- Produces: `POST_TOOL_COLUMNS` (in `catalog/Posts.jl`) and `ACCOUNT_TOOL_COLUMNS` (in `catalog/Accounts.jl`), the defaults of decision 7, and the 11 tools of the areas Posts, Accounts, and Trends.

- [ ] **Step 1: Write the failing tests.**
  - `tools/list` names exactly `describe_endpoint`, `download_data`, `get_author_feed`, `get_follows`, `get_followers`, `get_post_thread`, `get_posts`, `get_profile`, `get_quotes`, `get_trending_topics`, `get_trends`, `list_endpoints`, `read_endpoint`, `search_accounts`, and `search_posts`, each with a description and an object schema.
  - The schema of `search_posts` requires `["q"]` and that of `get_posts` requires `["uris"]`; each named tool's properties are the fields of its model, `first_row`, and `columns`.
  - Each of the 11 tools, called against the local server, returns rows under its result key with the default columns of decision 7; `search_posts` signs in, and its `metadata` holds the `hitsTotal` of `app.bsky.feed.searchPosts.json`.
  - The instructions name `search_posts`, `cursor`, `first_row`, `columns`, `download_data`, `domain`, `link_uri`, and `indexedAt`.
- [ ] **Step 2: Run the suite.** Expected: FAIL, 4 tools listed.
- [ ] **Step 3: Write the three catalog files and the instructions.** The instructions say what Bluesky is; that the server reads and changes nothing; that `search_posts` needs the signed-in account; that an account is named by its handle or its DID, and a post by the `uri` column of a post row; that the search text follows the Lucene query syntax that Bluesky recommends, e.g. words and "quoted phrases", and `since` and `until` take a date or a UTC time; that `domain` finds the posts that link to a site, such as a news site, and the columns `link_uri` and `link_title` hold the address and the title of a post's link; that `indexedAt` is the time Bluesky received a post, the time to compare with market data, while `record_createdAt` is the time the author's app put in the post; that a result comes in blocks (`first_row`) and Bluesky's lists come in pages (`cursor`); that `columns` picks the columns; that `download_data` saves up to 100 pages to a CSV file; and that the server leaves out the account's private settings and lists.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Add the post, account, and trend tools of the Bluesky MCP server`.

### Task 4: The entry point and the registration

**Files:**
- Create: `bluesky-mcp/server.jl`, `bluesky-mcp/README.md`, `.mcp.json`, `.codex/config.toml`
- Test: `test/mcp.jl`

**Interfaces:**
- Consumes: `server_client`, `credentials_path`, `downloads_path`, `server_configuration`, `build_bluesky_server`, `serve`.

- [ ] **Step 1: Write the failing tests.** A subprocess runs `bluesky-mcp/server.jl` with `BLUESKY_MCP_CREDENTIALS` set to a missing file in a temporary folder; the test writes `initialize` and `tools/list` to its standard input, reads two lines from its standard output, each of which parses as JSON, and the second names 15 tools; closing the input ends the process with exit code `0`; the standard error names the missing file. `.mcp.json` parses and names the start command, and `.codex/config.toml` parses and names the same command. `credentials_path` and `downloads_path` follow their environment variables.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `bluesky-mcp/server.jl` not found.
- [ ] **Step 3: Write the entry point, the two registration files, and the README.** The entry point writes one line to the standard error stream when `server_client` returns a problem: "bluesky-mcp: <problem>. The tools that need sign-in answer with an error." The README copies the shape of `gdelt-mcp/README.md`: setup (with the credentials file), the tools table, every endpoint, long results and pages, the private methods left out, the request limits, and the tests.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: By hand, against Bluesky:** start the server from the repository folder with `BLUESKY_MCP_DOWNLOADS` set to a folder in the scratchpad; send `tools/call` for `get_profile` with `actor = "bsky.app"` and for `search_posts` with `q = "inflation"` and `limit = 5`. Expected: one profile row, then 5 post rows with `next_cursor` set, after one sign-in.
- [ ] **Step 6: Commit** `Add the entry point and the registration of the Bluesky MCP server`.
