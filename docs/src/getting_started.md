# Getting started

This guide builds a search of posts, reads a saved answer of that search, and then sends the search to Bluesky.

## Start Julia

From the repository folder, install the packages and start Julia 1.10 or later with the package loaded.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate()'
julia --project=. --startup-file=no -i -e 'using BlueskySDK'
```

## Build the request

A client holds the addresses of Bluesky's hosts and the settings of the requests. The model of `app.bsky.feed.searchPosts` takes the search text `q` and, among other fields, the times `since` and `until` and the number of posts on a page, `limit`. The call `url(...)` returns the address of the request without sending it.

```@example search
using BlueskySDK

client = BlueskyClient()
search = build(MyBlueskyFeedSearchPostsEndpointModel, (q = "federal reserve", since = "2026-12-08T00:00:00Z", until = "2026-12-10T00:00:00Z", limit = 100))
url(client, search)
```

Bluesky compares `since` and `until` with `sortAt`, the time that Bluesky sorts each post by, not with `indexedAt`, the time Bluesky received the post. To keep only the posts of a time window, check `indexedAt` in the table.

## Read a saved answer

The repository holds a saved answer of the search, with five made-up posts. The response handler of the model takes the text of the answer and returns the rows and columns that a live call returns. The table of a saved answer has no metadata; the section "Send the request" gives the metadata that a live call adds.

```@example search
path = joinpath(pkgdir(BlueskySDK), "test", "fixtures", "app.bsky.feed.searchPosts.json")
posts = process_posts_response_dataframe(MyBlueskyFeedSearchPostsEndpointModel, read(path, String))
posts[:, [:author_handle, :record_text, :indexedAt, :likeCount]]
```

Each row is a post. The column `indexedAt` holds the time Bluesky received the post, in UTC, and `likeCount` holds the number of likes when the answer was saved.

## Send the request

The search of posts needs a signed-in account. Copy `config/credentials-template.toml` to `config/credentials.toml`, and fill in the account's handle and an app password, as the README says. The call `load_client(...)` reads the file.

```julia
signed_in = load_client("config/credentials.toml")
posts = api(signed_in, search)
```

An answer holds one page of posts. The metadata of the table holds `next_cursor`, the cursor of the next page, which is `nothing` when no page follows. The metadata also holds `hitsTotal`, Bluesky's estimate of the number of posts that match, when Bluesky sends that estimate. After `using DataFrames`, the call `metadata(posts, "next_cursor")` returns the cursor, and the call `metadata(posts, "hitsTotal", nothing)` returns `nothing` when Bluesky sent no estimate. The call `api(signed_in, search; max_pages = 4)` follows the cursor for up to 4 pages and returns one table. A search returns most of the posts that match, but not all: in the checks of 2026-12-15, a search returned about 95% of the posts that `hitsTotal` counted.
