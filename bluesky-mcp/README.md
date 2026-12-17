# The Bluesky Server
This folder holds a [Model Context Protocol (MCP)](https://modelcontextprotocol.io) server that connects an AI assistant, either the [Claude Code command-line tool](https://code.claude.com/docs/en/overview) or the [Codex command-line tool](https://developers.openai.com/codex/cli), to [Bluesky](https://bsky.app), a social network whose posts, accounts, and follows are public. With the server connected, you ask the assistant in plain English to search posts, to read the posts and the threads of an account, to look up accounts and their followers, and to read what is trending. The server calls Bluesky through the BlueskySDK package of this repository. The server reads Bluesky and changes nothing: it never posts, likes, follows, or deletes.

___

## Setup
1. __Install the packages.__ Open a terminal in the repository folder, the folder that holds this `bluesky-mcp` folder, and run `julia --project=. -e 'using Pkg; Pkg.instantiate()'` once, so that the server starts without a download.
2. __Fill in the credentials file.__ Of the 70 endpoints that the server offers, 19 need a signed-in Bluesky account, among them the search that the `search_posts` tool calls. Copy `config/credentials-template.toml` to `config/credentials.toml`, and fill in the handle and the app password of the account, as the comments of the template say. Git ignores `config/credentials.toml`. Without the file the server still starts: the tools that need sign-in answer with an error that says to fill in the file, and the other tools work.
3. __Install an assistant.__ Install the Claude Code or the Codex command-line tool. Claude Code needs a Claude plan or a Claude Console account. Codex needs a ChatGPT plan or an OpenAI API key.

Open a terminal in the repository folder, and start your assistant:

* __Claude Code:__ Run `claude`. Claude Code finds the `bluesky` server in the repository's `.mcp.json` file and asks whether to use it. Choose __Use this MCP server__, and type `/mcp` to check that the server is connected.
* __Codex:__ Run `codex`. If Codex asks whether to trust the repository folder, answer yes, so that Codex reads the repository's `.codex/config.toml` file. Type `/mcp` to check that the server is connected.

Then ask the assistant a question, e.g., "Which posts that link to reuters.com mention the Federal Reserve between 2026-12-08 and 2026-12-10, and when did Bluesky receive each one?"

The server reads `config/credentials.toml` when it starts. To use another credentials file, set the environment variable `BLUESKY_MCP_CREDENTIALS` to the path of that file before you start the assistant, e.g., `BLUESKY_MCP_CREDENTIALS=~/bluesky/credentials.toml claude`.

___

## The Tools
The server offers 15 tools.

| Area | Tools | What they do |
|---|---|---|
| Posts | `search_posts`, `get_author_feed`, `get_post_thread`, `get_posts`, `get_quotes` | Search posts, and read the posts of an account, the thread around a post, posts by their addresses, and the posts that quote a post. |
| Accounts | `get_profile`, `search_accounts`, `get_followers`, `get_follows` | Read the profile of an account, search accounts, and list the followers and the follows of an account. |
| Trends | `get_trends`, `get_trending_topics` | Read the current trends and the trending topics of Bluesky. |
| Download | `download_data` | Saves up to 100 pages of the list of any endpoint to a CSV file. |
| Every endpoint | `list_endpoints`, `describe_endpoint`, `read_endpoint` | Find, describe, and call any of the 70 endpoints that the server offers. |

### Search
The `search_posts` tool takes every field of Bluesky's search. The search text `q` follows the Lucene query syntax that Bluesky recommends, e.g., words and "quoted phrases". A search returns most of the posts that match, not all of them: in checks on 2026-12-15, a search returned about 95% of the posts that Bluesky counted. The `since` and `until` arguments set a time window, each a date, e.g., `2026-12-08`, or a time in UTC, e.g., `2026-12-08T14:00:00Z`. Bluesky compares the window with `sortAt`, its time for sorting a post, which can differ from `indexedAt`, the time Bluesky received the post, and the server tells the assistant to check the `indexedAt` of each post against the window. The `domain` argument keeps the posts that link to a site, e.g., `reuters.com`, and the `url` argument keeps the posts that link to one address. The `author`, `mentions`, `lang`, and `tag` arguments narrow the search further. The `metadata` of the result holds `hitsTotal`, Bluesky's estimate of the number of posts that match.

### Columns
A row of a post with every column runs to several thousand characters, so the post tools return 13 columns:

* the address of the post, `uri`, an `at://` address that names the post in `get_posts`, `get_post_thread`, and `get_quotes`;
* the author's handle and display name;
* the text of the post, `record_text`;
* the address and the title of a link that the post shares, `link_uri` and `link_title`, e.g., a news article and its headline;
* the time that the author's app put in the post, `record_createdAt`, which the app can set to any time;
* the languages of the post;
* the counts of replies, reposts, likes, and quotes, at the time of the call;
* the time Bluesky received the post, `indexedAt`, the time to compare with other data, e.g., market data.

The `get_author_feed` tool adds the post that a reply answers and why the item is in the feed, e.g., a repost. The `get_post_thread` tool adds the depth of each post in the thread and the post that each post answers. The `search_accounts`, `get_followers`, and `get_follows` tools return the DID, the handle, the display name, the description, and the time each account was made; a row of a list of accounts holds no counts, which the `get_profile` tool reads. The `get_profile` tool, the two trend tools, and the `read_endpoint` tool return every column. Every tool that reads an endpoint takes a `columns` argument, a list of the columns to return, e.g., `["uri", "embed"]`.

### Every endpoint
The tools named for a task cover the common jobs. The other endpoints, e.g., the likes and the reposts of a post, the lists and the starter packs of an account, and the records of an account's repository, are reached in three steps: the `list_endpoints` tool finds an endpoint by its area or by a word, the `describe_endpoint` tool lists its arguments, and the `read_endpoint` tool calls it. The server reads the list of endpoints from the BlueskySDK package when it starts, so an endpoint that is added to the package is offered by the server with no change to the server.

The package has 91 endpoints, and the server offers 70 of them. The server leaves out the 5 endpoints that return a file, e.g., a whole repository, which the package's `download(...)` function saves. The server also leaves out the 16 endpoints that read the private settings and lists of the signed-in account: its preferences, its age check, its notifications, its bookmarks, its drafts, its mutes and blocks, its session, and the state of the account. An assistant that asks for one of the 16 gets an error that says there is no endpoint of that name.

### Long results and pages
Bluesky returns a list in pages, e.g., at most 100 posts in one page of a search. The result of a tool holds `next_cursor`, the cursor of the next page, and the assistant reads the next page by calling the tool again with the `cursor` argument set to that value.

A long page comes back in blocks of at most 300 rows, and fewer when the rows are long. A result that has more rows says so, and the assistant calls the tool again with the `first_row` argument for the next block. The server keeps the tables of its last 8 calls for 15 minutes, so the next block of a page asks Bluesky for nothing.

To save many pages at once, ask the assistant to download them. The `download_data` tool reads up to 100 pages, set by its `max_pages` argument, and saves every row, with every column, to a CSV file in `bluesky-mcp/downloads/`. A list or an object in the file, e.g., the labels of an account, is its JSON text. The tool shows the assistant the path of the file, the first 5 rows, with each value cut to 200 characters, and the cursor of the page after the last page read. To save the files in another folder, set the environment variable `BLUESKY_MCP_DOWNLOADS` to that folder before you start the assistant, e.g., `BLUESKY_MCP_DOWNLOADS=~/bluesky-downloads claude`. Git ignores the `bluesky-mcp/downloads/` folder.

___

## The Request Limits of Bluesky
Bluesky limits how many requests one computer sends, e.g., 3000 requests in 5 minutes to the host where the account signs in. The server waits 0.1 seconds between two requests to Bluesky's public host, and 0.2 seconds between two requests to the account's host. When Bluesky refuses a request (HTTP 429), the server waits until the time that Bluesky's answer names and tries the request again, unless that time is more than 5 minutes away. A request that Bluesky still refuses, or that would wait more than 5 minutes, returns the error "Bluesky is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes."

___

## Tests
The tests of the server are in `test/mcp.jl`, and they run with the tests of the package: `julia --project=. -e 'using Pkg; Pkg.test()'`. Every test runs offline, against a server on your computer in place of Bluesky, and no test of the server reads `config/credentials.toml`.
