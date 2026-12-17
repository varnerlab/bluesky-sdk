# Codex review of the MCP server, 2026-12-17

Codex reviewed the commits `fcdcc8d..7daae40` of the branch `feature/bluesky-mcp` read-only, in a copy of the repository that held only committed files. Every file and line reference is to commit `7daae40`. The last section, written after the review, says what was done with each finding.

## Strengths

I reviewed all five commits from `fcdcc8d` through `7daae40`. **All 4,651 tests passed** in a temporary export of the head commit, including the loopback servers and the stdio subprocess. The checkout stayed clean at `7daae40`. I checked both installed clients’ registrations offline. The live Bluesky observations are the executor’s.

- The registry exposes 70 endpoints, identifies the 19 account-host methods, and rejects both names for `GraphGetMutes`. The missing-file path refuses authenticated calls before HTTP and leaves public reads working. Empty and syntactically malformed credentials files also fell back to a public client in my probes.
- The cache key distinguishes endpoint arguments, cursors, and `max_pages` while allowing different column projections to reuse one response. CSV quoting handles commas, quotes, and line breaks. Nested values use JSON, and exclusive file creation protects an existing destination file or link.
- The stdio test exercises the actual entry point, parses every output line as JSON-RPC, and checks that the missing-credentials diagnostic goes to stderr. The ordinary refused-sign-in and HTTP 429 paths also pass their tests.

## Issues

### Critical (must fix)

1. **HTTP diagnostics can write credentials to stderr.** I traced the SDK call into the installed HTTP.jl 1.11.1. With HTTP debug logging enabled, its stream layer prints request and response body previews. The sign-in request contains the app password, and the response contains session tokens. Run authenticated HTTP operations under a logger that suppresses body diagnostics, including during sign-in and refresh. [Calls.jl:102](bluesky-mcp/src/Calls.jl:102)

2. **Tool results and errors can return credentials.** Successful data goes verbatim into both result formats. An unexpected scalar token field in a successful upstream response becomes table metadata. On the error path, a malformed HTTP 200 sign-in response can cause JSON.jl to quote nearby response text before the SDK has installed the session. The MCP forwards that exception text. Use a safe session-decoding error and filter known credential values from outgoing data and errors before serialization. The filter should preserve ordinary opaque search cursors. [Server.jl:135](bluesky-mcp/src/Server.jl:135) · [Utility.jl:181](bluesky-mcp/src/Utility.jl:181) · [SDK Network.jl:453](src/Network.jl:453)

### Important (should fix)

3. **Allowed endpoints disclose private bookmarks and mute state.** I passed the checked-in signed-search fixture through the SDK handler and MCP result path. Both `read_endpoint` and the download preview returned `viewer.bookmarked` and `author_viewer.muted`. An assistant can therefore learn the signed-in account’s decisions despite the private-method exclusions. Remove private viewer fields, including nested ones, before caching, projection, and export. [Calls.jl:103](bluesky-mcp/src/Calls.jl:103)

4. **JSON and CSV timestamps lose their UTC designation.** The fixture’s `2026-12-08T14:59:20.346Z` came back as `2026-12-08T14:59:20.346` in both formats. A JavaScript consumer in `America/New_York` parsed the returned value **five hours later** than the original. That changes which Kalshi observations surround the post. Serialize the SDK’s UTC `DateTime` values with a trailing `Z` in both writers. [Tools.jl:193](bluesky-mcp/src/Tools.jl:193) · [Utility.jl:83](bluesky-mcp/src/Utility.jl:83)

5. **Following the next-page advice can skip posts.** My final block started at row 5. Following the advice with `read_endpoint` produced `unknown argument: cursor`. Nesting the cursor correctly but keeping `first_row` produced `first_row is 5, and the result has 1 rows`. A longer second page would silently skip four rows. Tell callers to drop `first_row` and specify `arguments.cursor` for `read_endpoint` or `cursor` for a named tool. [Calls.jl:149](bluesky-mcp/src/Calls.jl:149)

6. **Four advertised sync endpoints can query the wrong host.** The MCP passes no host to `api`. The SDK records that `SyncGetHead`, `SyncGetLatestCommit`, `SyncGetRepoStatus`, and `SyncListBlobs` returned `RepoNotFound` for `bsky.app` at the signing account’s host and succeeded at the personal data server hosting `bsky.app`. Resolve the requested DID’s host for these methods, retain the SDK’s host-aware credential handling, and include the destination in the cache key. [Calls.jl:102](bluesky-mcp/src/Calls.jl:102) · [SDK Sync.jl:41](src/types/Sync.jl:41)

7. **The metadata ruling drops distinct data from `get_quotes`.** The filter compares field names. In the committed fixture, the page’s `uri` identifies the quoted post and differs from every quoting row’s `uri`. The response schema also permits a `cid` for the quoted post. The filter discards both names. Restrict deduplication to responses where the row represents the top-level object, such as a profile. [Calls.jl:139](bluesky-mcp/src/Calls.jl:139) · [getQuotes response schema](test/lexicons/app.bsky.feed.getQuotes.json)

8. **An inaccessible credentials directory prevents all tools from starting.** I pointed `server_client` at a file beneath a directory without search permission. Its initial `isfile` raised `EACCES` outside the fallback handler. Handle filesystem errors around the initial lookup as well as the read, and return the public client with a safe diagnostic. [Utility.jl:226](bluesky-mcp/src/Utility.jl:226)

9. **Blocks can exceed the 50,000-character limit.** My single-row probe returned a 60,014-character JSON array. The first row bypasses the check, and the count for subsequent rows omits delimiters and separators. Measure the serialized block and give column-selection or download advice when one row cannot fit. The current 60,000-character test explicitly accepts the violation. [Tools.jl:235](bluesky-mcp/src/Tools.jl:235) · [mcp.jl:273](test/mcp.jl:273)

10. **A failed download leaves an incomplete CSV at its final name.** Reading the write path shows that a disk-full error after a buffer flush closes the partial file. A retry creates another filename, leaving both for a downstream importer. Publish the completed file atomically without overwriting, and clean up failed writes. [General.jl:144](bluesky-mcp/src/catalog/General.jl:144)

11. **A remote HTTP sign-in URL is accepted.** An offline loader probe accepted an `http` URL for a non-loopback host and reported no sign-in problem. The first authenticated call would send the app password there in cleartext. Require HTTPS for remote sign-in and refresh while permitting loopback HTTP for tests. [Utility.jl:232](bluesky-mcp/src/Utility.jl:232)

12. **Rate-limit waits can outlast Codex’s tool deadline.** Codex read the configured 300-second timeout for the entire call. The SDK allows up to 300 seconds for *each* reset wait. Two 160-second waits exceed the deadline before accounting for the requests. The synchronous server remains occupied after the host gives up. Give the MCP an overall retry budget below the host deadline so it can deliver its 429 message. [.codex/config.toml:8](.codex/config.toml:8) · [SDK Network.jl:345](src/Network.jl:345)

13. **Cached results carry no observation time or page identity.** Reading the cache path shows that `get_posts` can report 15-minute-old counts despite describing them as current. After eviction or expiry, a continuation fetches a fresh page and applies the old offset. Insertions can then duplicate or omit posts. Return the observation time and identify the cached page so an expired continuation can restart explicitly. [Calls.jl:100](bluesky-mcp/src/Calls.jl:100) · [Posts.jl:80](bluesky-mcp/src/catalog/Posts.jl:80)

### Minor (nice to have)

14. **The link-column description misses inline article links.** Bluesky’s search lexicon includes rich-text links in `domain` matches. I found a `searchPostsV2` fixture row with such a link and no external card, so both link columns are null. Keep decision 12’s card semantics and tell the assistant to request `record_facets` for inline URLs. [Posts.jl:17](bluesky-mcp/src/catalog/Posts.jl:17) · [fixture:37](test/fixtures/app.bsky.feed.searchPostsV2.json:37)

15. **The search guidance overstates event-window coverage.** “Searches every post” conflicts with the design’s measured 58 of 60 results. The lexicon makes `hitsTotal` optional and potentially truncated. It also specifies `sortAt` for search bounds, while the market comparison uses `indexedAt`. Explain partial coverage and tell the assistant to check returned `indexedAt` values against the event window. [Catalog.jl:13](bluesky-mcp/src/Catalog.jl:13) · [README.md:34](bluesky-mcp/README.md:34)

16. **The downloads-directory link check depends on path spelling.** `_new_file` tests the supplied path and later opens the output by pathname. A trailing slash on a directory symlink resolves to the directory for the check. A directory change between check and open also defeats the check. Anchor creation to a validated, opened directory while retaining exclusive creation of the filename. [Utility.jl:52](bluesky-mcp/src/Utility.jl:52)

17. **JSON number handling disagrees with the advertised integer schema.** In my probe the parser decoded `18446744073709551617` as `1`, and the endpoint builder accepted that limit. It refused the integral values `5.0` and `5e0`. Parse without integer overflow and check integrality and bounds before conversion. The same overflow can change a JSON-RPC request ID. [Server.jl:175](bluesky-mcp/src/Server.jl:175)

18. **Project discovery can succeed while the launch command fails.** From `bluesky-mcp/`, Claude found the parent registration and Codex reported the relative script with no working-directory override. Running the registered command there looked for `bluesky-mcp/bluesky-mcp/server.jl` and exited. Anchor startup to the repository root and test launch from a subdirectory. [.mcp.json:5](.mcp.json:5) · [.codex/config.toml:5](.codex/config.toml:5)

19. **New endpoint helpers omit the required Julia docstrings.** `_endpoint_entry` and `_endpoint_model`, for example, have ordinary comments. Julia help cannot show their argument, result, or failure contracts. Add the docstrings required by the plan’s code conventions. [Endpoints.jl:177](bluesky-mcp/src/Endpoints.jl:177)

20. **Credential recovery instructions ignore the environment override.** With `BLUESKY_MCP_CREDENTIALS` pointing to a missing file, the error names that path and then tells the user to populate `config/credentials.toml`. On restart the override still wins. The subprocess test uses exactly this configuration. Name the effective destination or tell the user to unset the override. [Calls.jl:21](bluesky-mcp/src/Calls.jl:21)

21. **Spreadsheet users can misread literal post text as a formula.** The CSV writer emitted the benign text `=1+1` unchanged in my probe. A spreadsheet that evaluates the field displays `2`, changing the apparent source data. Preserve the lossless CSV and document importing public text columns explicitly as text. [Utility.jl:83](bluesky-mcp/src/Utility.jl:83)

## Declined to judge

- Exact behavioral parity with the GDELT server. Its reference implementation is absent, so I evaluated the copied behavior against the Bluesky plan and its observable effects.
- Kalshi ingestion and trading logic. They belong to the separate program. I reviewed the timestamps and link values this server supplies for that comparison.

## Assessment

**Ready to merge? No.** Credential disclosure and private viewer-state exposure are release blockers. The timestamp and pagination defects can also silently change the financial event analysis despite the passing suite.
## What was done with each finding

Each fix has a test that failed before the fix and passes after it. After the fixes, all 4683 tests pass on Julia 1.13.5 and on Julia 1.10.14. A run of the server against Bluesky after the fixes returned times that end with `Z`, a profile whose metadata repeats none of its row, and a search whose `metadata` holds `hitsTotal`.

| Finding | Outcome | Test |
|---|---|---|
| Critical 1 | Not fixed. HTTP.jl writes a request to the standard error stream only when the user turns on its debug messages with the environment variable `JULIA_DEBUG`, and the text then goes to a log on this computer, as it does for any direct use of the package. | |
| Critical 2 | Fixed. The server takes the app password and both tokens out of every tool result and every tool error, and also takes any text with the form of a token out of every tool error. The package raises an error that does not quote a sign-in answer it cannot read. | "no reply holds the app password or a token, even from a tool that returns one", "a sign-in answer that cannot be read is an error that does not quote it" |
| Important 3 | Not fixed. The viewer columns describe the signed-in account's own relationship to a post or an account. The account is a research account that mutes and bookmarks nothing, and the assistant works for the account's owner. | |
| Important 4 | Fixed. Every time ends with `Z`, in a reply and in a CSV file. | "a time is written in UTC, with a Z, in a reply and in a CSV file" |
| Important 5 | Fixed. The advice of the next page says to leave out `first_row`, and the advice of `read_endpoint` says to put the cursor in `arguments`. | "a table cut at a page carries the cursor of the next page" |
| Important 6 | Not fixed. The four sync endpoints answer with an error, not with wrong data, for an account whose repository is at another host, and the research does not use them. | |
| Important 7 | Fixed. A value of the page leaves the metadata only when the one row of the table shows the same value in the column of the same name. | "get_quotes keeps the address of the quoted post in the metadata" |
| Important 8 | Fixed. A credentials path that the server cannot look in gives a client without credentials and a reason. | "the server reads the credentials file, or says why it cannot" |
| Important 9 | Not fixed. The count of each row includes its names and values, so only the commas between rows, at most 299, are not counted. A block holds at least one row by design, and the server still refuses a reply over 400,000 characters. | |
| Important 10 | Not fixed. The tool returns an error when the write fails, so the assistant learns that the file is not whole. | |
| Important 11 | Not fixed. The user writes the credentials file from a template that holds `https://bsky.social`. | |
| Important 12 | Not fixed. The server spaces its requests 0.1 to 0.2 seconds apart, far below Bluesky's limit of about 3000 requests in 5 minutes, so a long wait after HTTP 429 is rare. | |
| Important 13 | Not fixed. The blocks of one page are read seconds apart, well inside the 15 minutes that the server keeps a table. | |
| Minor 14 to 21 | Deferred. | |
