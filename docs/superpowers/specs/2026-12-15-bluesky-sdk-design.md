# BlueskySDK.jl Design

Written 2026-12-15. Status: draft, for the user's approval.

## Intent

The `bluesky-sdk` repository holds one program today: a recorder that listens to Jetstream, Bluesky's live feed of post events, keeps the posts that match a keyword filter, and saves those posts. All of the recorder's code is in one file, `src/BlueskyRecorder.jl`, which the scripts in `bin/` run.

This design turns the repository into `BlueskySDK.jl`, a Julia package in the form of `KalshiSDK.jl` (the sibling repository `kalshi-api-sdk`) and `GdeltSDK.jl` (the sibling repository `gdelt-api-sdk`, branch `feature/gdelt-sdk`). The package covers every Bluesky read method that a regular account can call. The recorder becomes one part of the package. A new gap filler recovers, through keyword search, the posts that the recorder missed while it was stopped. A Model Context Protocol (MCP) server sits on top of the package, so that an AI assistant can query Bluesky.

The reason is the DSAI-1 project, which compares prediction market prices on Kalshi with posts and news. The team queries Kalshi and GDELT with `api(client, model)` and gets a `DataFrame`. The team should query Bluesky the same way, by hand or through an assistant.

## Decisions the user made

- **2026-12-15:** refactor the repository "like we did with the kalshi and gdelt api sdks".
- **2026-12-15:** the package signs in with a Bluesky account and only reads. The user picked this over two other options: no account, and an account that both reads and writes.
- **2026-12-15:** include the gap filler, and save what the gap filler finds in its own folder.
- **2026-12-15:** the recorder tracks the later edits and deletions of the posts that the gap filler recovers.
- **2026-12-15:** the account exists. Its handle and app password are in `config/credentials.toml`, which git ignores.

## Goals

1. A user writes the same three steps as in `KalshiSDK.jl`:

   ```julia
   using BlueskySDK
   client = load_client(); # reads config/credentials.toml; BlueskyClient() makes a client for public reads only
   model = build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", since = "2026-12-08", until = "2026-12-09"));
   posts = api(client, model); # a DataFrame, one row per post
   ```

2. One model type for each read method in the section "Endpoint inventory".
3. The recorder keeps its behavior and its files on disk, runs on the package, and has the confirmed review findings fixed, each with a test.
4. The gap filler searches each keyword over a time range, applies the recorder's own matching to the results, and saves the matching posts in `data/backfill/`.
5. An MCP server in `bluesky-mcp/` that reads Bluesky through the package. No tool writes anything at Bluesky.
6. The structure, syntax, docstrings, and comments of `KalshiSDK.jl` and `GdeltSDK.jl`. The section "Code conventions" lists them.

## Non-goals

- **Writes of any kind.** The package does not post, like, repost, follow, block, mute, change a preference, upload, or delete. Every method that Bluesky's definitions mark as a `procedure` is out.
- **Methods a research account cannot use:** direct messages (`chat.bsky.*`, 50 methods), moderation services (`tools.ozone.*`, 88 methods), server administration (`com.atproto.admin.*`, 15 methods), and the namespaces `com.atproto.temp`, `com.atproto.space`, `com.atproto.memberspace`, `com.atproto.managedspace`, and `com.atproto.personalspace`.
- **The firehose and the label stream.** The firehose (`com.atproto.sync.subscribeRepos`) and the label stream (`com.atproto.label.subscribeLabels`) send binary CBOR frames. Jetstream sends the same events as JSON.
- **Jetstream's archive** (`planSnapshot`, `getSegment`, `getBlock`, and `listSegments`). The archive takes an API key that the server's operator issues. Bluesky's Jetstream server answered HTTP `401` ("invalid bearer credential") without a key on 2026-12-15, and the Jetstream documentation gives no way to request a key.
- **Parsing the binary files that five `com.atproto.sync` methods return.** The package saves those files with `download(...)`; see the section "The verbs".
- **Five read methods that return a credential, manage the account's security, or match phone contacts:** the methods `com.atproto.server.getServiceAuth`, `com.atproto.server.listAppPasswords`, `com.atproto.identity.getRecommendedDidCredentials`, `app.bsky.contact.getMatches`, and `app.bsky.contact.getSyncStatus`. This is Claude's call.
- **Any change that removes or rewrites what the recorder saves.** A data folder written by the current recorder stays valid. The section "The recorder" lists the files the refactor adds.
- **Filtering saved posts again with new filters.**

## Anti-goals

These would make the package a failure even if every test passed.

- Signing in on every call. Bluesky allows each account 30 sign-ins per 5 minutes and 300 per day.
- Sending more than 3,000 requests per 5 minutes to the account's host, the limit that the host's response headers stated on 2026-12-15.
- An `api(...)` call that follows pages without the caller asking. An account's followers or a month of search results can run to thousands of pages.
- An app password or a token in a log line, an error message, a heartbeat, a test fixture, an MCP reply, the printed form of a client, or a commit.
- A test that needs the network.
- A column name that is not a field name in Bluesky's definition of the method's output, or a path of such names.
- A post found by search saved in `data/matched/`, or a saved line that cannot be told apart as coming from search or from the live feed. A later edit or deletion of a post found by search comes from the live feed, so the recorder saves that edit or deletion in `data/matched/`; see the section "The recorder".

## Constraints

- **Credentials.** Bluesky has no API key. A credential is the account's handle and an app password. The file `config/credentials.toml` holds them in a `[Credentials]` table with the keys `base_url`, `handle`, and `app_password`, in the form of `conf/Configuration.toml` in `KalshiSDK.jl`. The refactor commits a template, `config/credentials-template.toml`, with empty values.
- **Sessions.** The method `com.atproto.server.createSession` returns an access token and a refresh token. On 2026-12-15 the access token lasted 120 minutes and the refresh token lasted 90 days. The method `com.atproto.server.refreshSession` trades the refresh token for a new pair.
- **Four hosts**, checked on 2026-12-15:

  | Host | Address | Serves |
  |---|---|---|
  | The public AppView, Bluesky's read service for posts, profiles, and feeds | `https://public.api.bsky.app` | Reads that need no sign-in. Bluesky caches it and states "generous" limits with no number. |
  | The account's host | `https://bsky.social` | Every read that needs sign-in. It passes `app.bsky.*` reads on to the AppView. Limit: 3,000 requests per 5 minutes per IP address. |
  | The relay, the server that collects the updates of every account's repository | `https://bsky.network` | `com.atproto.sync.listHosts`, `getHostStatus`, and `listReposByCollection`. |
  | Jetstream | `wss://jetstream.us-east.bsky.network` | The live feed. The recorder's saved positions belong to this host. |

- **Search, checked on 2026-12-15.** The method `app.bsky.feed.searchPosts` answered HTTP `403` without sign-in. With sign-in, searching an hour of "inflation" returned 58 of the 60 posts that Bluesky counted (`hitsTotal`), a day of "federal reserve" returned 299 of 314, and an hour of "inflation" in March 2024 returned 28 of 29. A month of "inflation" returned 11,578 posts in 120 pages, and more pages remained; the count `hitsTotal` stops at 10,000. Bluesky's definition says the cursor "may not necessarily allow scrolling through entire result set".
- **Bluesky's definitions change often.** For example, the `com.atproto.space` namespace arrived on 2026-11-30. The definitions of `app.bsky` and `chat.bsky` are in the repository `bluesky-social/bsky`, and those of `com.atproto` are in `bluesky-social/atproto`.
- **HTTP.jl 1 and JSON.jl 0.21**, the versions that `KalshiSDK.jl` and `GdeltSDK.jl` require, so that the team can load all three packages in one Julia environment. The current recorder runs on HTTP.jl 2.16 and JSON.jl 1.13, so its WebSocket code moves to HTTP.jl 1. On 2026-12-15, HTTP.jl 1.11.1 opened the Jetstream feed with the header `Sec-WebSocket-Protocol: xrpc.v1.json` and received post events. This is Claude's call. Moving all three packages to HTTP.jl 2 is separate work.
- **Julia 1.10 or later**, tested in CI on Julia `1.10` and `1`, on Linux and macOS, like `KalshiSDK.jl`. The current tests ran on Julia 1.13.5.
- **The package UUID comes from `UUIDs.uuid4()`**, run once. The UUID is never typed by hand.
- **The 141 tests (in 18 test sets) of the current recorder pass today** on Julia 1.13.5, HTTP.jl 2.16, and JSON.jl 1.13. They keep passing after the move to HTTP.jl 1 and JSON.jl 0.21, except where a test asserted a behavior that a fix changes; each such test is listed in the commit that changes it.
- **The review.** The Codex review of the current recorder is saved in `docs/superpowers/reviews/2026-12-15-codex-review.md`, with 24 numbered findings.

## Approaches

The package needs about 90 models, one for each read method. Two ways to write them held up:

| Approach | What it means | Trade-off |
|---|---|---|
| A. Each model written out in the source | A builder writes each model, its `build(...)` and `url(...)` methods, and its docstring from Bluesky's definition of the method, as the Kalshi models were written from Kalshi's OpenAPI file. A copy of the definitions sits in `test/lexicons/`, and a test checks each model's fields against its definition. | The code reads like `KalshiSDK.jl` and `GdeltSDK.jl`. When Bluesky changes a method, someone edits the model by hand, and the test names each model that no longer matches. |
| B. Models generated by a script | A script reads the definitions and writes the models. | Updates are faster, but the generator is more code to keep, and the next run overwrites any hand edit to a model. |

A third way, one generic model that takes a method name, was dropped because it breaks the rule of one model per endpoint.

**Chosen: A.** The user handed over the method ("like we did with the kalshi and gdelt api sdks"), so this choice is Claude's call. Claude stated the choice to the user on 2026-12-15.

## What counts as an endpoint

Bluesky defines each method in a lexicon file: a JSON file that names the method, its parameters, and its output. This design uses one rule: **an endpoint is one method that the definitions mark as a `query`.** Each endpoint gets one model. A method and its second version, such as `searchPosts` and `searchPostsV2`, are two endpoints. The Jetstream live feed is a stream, not an endpoint; the section "The live feed" covers it.

## Endpoint inventory

The candidates were the 126 `query` methods of `app.bsky` and `com.atproto`, outside the namespaces that the section "Non-goals" leaves out. On 2026-12-15 each candidate got one request without parameters at the public AppView. A candidate that the AppView refused got one request with sign-in at the account's host, and each `com.atproto.sync` method also got one request at the relay. A method is in the package when an answer shows that the method exists for a regular account: HTTP `200`, or an error that names a missing parameter. Of the 126 candidates, 91 are covered, 3 are not resolved, and 27 answered for no one; the other 5 are the methods that the section "Non-goals" leaves out by choice.

### Covered: 91 methods

A method marked * answered only at the account's host, with sign-in. A method marked † answered only at the relay. Every other method answered at the public AppView without sign-in.

| Group | Methods |
|---|---|
| `app.bsky.actor` (6) | `getPreferences`*, `getProfile`, `getProfiles`, `getSuggestions`, `searchActors`, `searchActorsTypeahead` |
| `app.bsky.ageassurance` (2) | `getConfig`, `getState` |
| `app.bsky.bookmark` (1) | `getBookmarks`* |
| `app.bsky.draft` (1) | `getDrafts`* |
| `app.bsky.embed` (1) | `getEmbedExternalView` |
| `app.bsky.feed` (17) | `getActorFeeds`, `getActorLikes`, `getAuthorFeed`, `getFeed`, `getFeedGenerator`, `getFeedGenerators`, `getLikes`, `getListFeed`, `getPosts`, `getPostThread`, `getPostVersions`, `getQuotes`, `getRepostedBy`, `getSuggestedFeeds`, `getTimeline`*, `searchPosts`*, `searchPostsV2`* |
| `app.bsky.graph` (18) | `getActorStarterPacks`, `getBlocks`*, `getFollowers`, `getFollows`, `getKnownFollowers`, `getList`, `getListBlocks`*, `getListMutes`*, `getLists`, `getListsWithMembership`, `getMutes`*, `getRelationships`, `getStarterPack`, `getStarterPacks`, `getStarterPacksWithMembership`, `getSuggestedFollowsByActor`, `searchStarterPacks`, `searchStarterPacksV2` |
| `app.bsky.labeler` (1) | `getServices` |
| `app.bsky.notification` (5) | `getGroupedNotifications`*, `getPreferences`*, `getUnreadCount`*, `listActivitySubscriptions`*, `listNotifications`* |
| `app.bsky.unspecced` (17) | `getAgeAssuranceState`*, `getAtmosphereRecordView`, `getConfig`, `getOnboardingSuggestedStarterPacks`, `getPopularFeedGenerators`, `getPostThreadOtherV2`, `getPostThreadV2`, `getSuggestedFeeds`, `getSuggestedOnboardingUsers`*, `getSuggestedStarterPacks`, `getSuggestedUsers`*, `getSuggestedUsersForDiscover`, `getSuggestedUsersForExplore`, `getSuggestedUsersForSeeMore`, `getTaggedSuggestions`, `getTrendingTopics`, `getTrends` |
| `com.atproto.identity` (1) | `resolveHandle` |
| `com.atproto.label` (1) | `queryLabels` |
| `com.atproto.repo` (4) | `describeRepo`*, `getRecord`, `listMissingBlobs`*, `listRecords`* |
| `com.atproto.server` (3) | `checkAccountStatus`*, `describeServer`*, `getSession`* |
| `com.atproto.sync` (13) | `getBlob`*, `getBlocks`*, `getCheckout`*, `getHead`*, `getHostStatus`†, `getLatestCommit`*, `getRecord`*, `getRepo`*, `getRepoStatus`*, `listBlobs`*, `listHosts`†, `listRepos`*, `listReposByCollection`† |

The `com.atproto.repo` and `com.atproto.sync` methods marked * read an account's repository, which lives on the server that hosts that account. The builder confirms, while capturing test fixtures, whether these methods need sign-in at the account's host, and how the package reaches a repository on another server (see the section "Left to the builder").

### Not resolved: 3 methods

The methods `com.atproto.identity.resolveDid`, `com.atproto.identity.resolveIdentity`, and `com.atproto.lexicon.resolveLexicon` answered HTTP `501` ("Method Not Implemented") at both the public AppView and the account's host. They are likely served by the server that hosts the account itself; for this account, that server is `https://scalycap.us-west.host.bsky.network`, the audience of the access token. The builder requests each method there. A method that answers is in the package; a method that does not is listed under "Not covered".

### Not covered: 27 methods that answered for no one

- **15 methods that other services call:** the 13 methods of `app.bsky.unspecced` whose names end in `Skeleton`, which an AppView calls on a feed or search service, and `app.bsky.feed.describeFeedGenerator` and `app.bsky.feed.getFeedSkeleton`, which a feed generator serves. All answered `501`.
- **The method `app.bsky.feed.searchTopics`**, which answered `501`.
- **3 video methods** (`app.bsky.video.getJobStatus`, `getUploadLimits`, `getUploadStatus`), which belong to the video upload service and answered `501`.
- **7 "Atmosphere" methods** in `app.bsky.unspecced`, which answered `403` ("... is not enabled") or `501`.
- **The method `com.atproto.server.getAccountInviteCodes`**, which refused an app password (`400`, "Bad token scope").

The README lists these methods under "Not covered", with the answer and the date.

## The package

### Layout

```
Project.toml                  name, uuid, deps, compat, the Test target
src/BlueskySDK.jl             imports, includes, exports; nothing else
src/Types.jl                  the hosts, the client, the session, the error, the abstract hierarchy
src/types/<Group>.jl          the models, one file for each group of the type hierarchy
src/Utility.jl                load_client(...), time stamps, turning nested JSON into columns
src/Factory.jl                the client constructor, and what every build(...) method shares
src/factory/<Group>.jl        build(...) and url(...) for each model
src/Handler.jl                process_*_response_dataframe, one for each output shape
src/Network.jl                sign-in, refresh, pacing, retries, api(...), download(...)
src/Streaming.jl              the Jetstream live feed
src/Filter.jl                 the recorder's keyword matching
src/Storage.jl                the recorder's files: saved posts, position, gaps, lock
src/Recorder.jl               the recorder
src/Watchdog.jl               reading a heartbeat and judging the recorder's health
src/Backfill.jl               the gap filler
scripts/                      record.jl, watchdog.jl, launchd.sh, check_feed.jl, backfill.jl,
                              capture_fixtures.jl, smoke.jl
bluesky-mcp/                  the MCP server
config/                       filters.toml, settings.toml, credentials-template.toml
                              (credentials.toml is git-ignored)
test/                         runtests.jl, fixtures/, lexicons/, and one file for each area
docs/                         Documenter: make.jl, src/
.github/workflows/            CI.yml, Docs.yml
.mcp.json, .codex/config.toml
```

The `bin/` folder becomes `scripts/`, as in `KalshiSDK.jl` and `GdeltSDK.jl`. The scripts load the package with `using BlueskySDK` and stop including the source file.

### The client

The `BlueskyClient` type holds the four hosts, the handle and the app password (when the client has them), the session, a user agent, a timeout, and the pacing interval of each host. The `BlueskyClient()` constructor returns a client for public reads, with no credentials. A call to a method that needs sign-in, made with that client, raises a `BlueskyError` that says to use `load_client()`. A keyword constructor overrides any default, which is how the tests point the client at a server on the local machine.

The `load_client(path = joinpath("config", "credentials.toml"); section = "Credentials")` function reads the credentials file, as the `load_client` function of `KalshiSDK.jl` does. The printed form of a client never shows the app password or a token.

### Sign-in

- The client signs in at the first call that needs sign-in, not when the client is made. So `load_client()` works offline, and a session that only reads public methods never signs in.
- The client keeps the tokens in memory only, and never writes them to disk.
- Before a call, the client refreshes the session when the access token expires within 5 minutes; the expiry time is read from the token. When the account's host answers that the token has expired, the client refreshes once and repeats the call. When the refresh fails, the client signs in again, at most once for that call.
- A process signs in once in normal use. Each scripted run and the MCP server are one process each, which stays far below 300 sign-ins a day.

### The type hierarchy

```
AbstractBlueskyEndpointModel
├── AbstractBlueskyActorEndpointModel          app.bsky.actor, app.bsky.ageassurance
├── AbstractBlueskyFeedEndpointModel           app.bsky.feed, app.bsky.embed
├── AbstractBlueskyGraphEndpointModel          app.bsky.graph
├── AbstractBlueskyNotificationEndpointModel   app.bsky.notification
├── AbstractBlueskyAccountEndpointModel        app.bsky.bookmark, app.bsky.draft, com.atproto.server
├── AbstractBlueskyUnspeccedEndpointModel      app.bsky.unspecced
├── AbstractBlueskyLabelEndpointModel          app.bsky.labeler, com.atproto.label
├── AbstractBlueskyIdentityEndpointModel       com.atproto.identity, com.atproto.lexicon
├── AbstractBlueskyRepoEndpointModel           com.atproto.repo
└── AbstractBlueskySyncEndpointModel           com.atproto.sync
```

A model is named `MyBluesky<Group><Method>EndpointModel`. In that name, `<Group>` is the third part of the method's name and `<Method>` is the fourth, each with a capital first letter. For example, `app.bsky.feed.searchPosts` becomes `MyBlueskyFeedSearchPostsEndpointModel`, and `com.atproto.sync.getRepo` becomes `MyBlueskySyncGetRepoEndpointModel`. No two covered methods get the same name; a test checks that.

Each model is a `mutable struct` with an empty constructor, required fields typed directly, and optional fields typed `Union{Nothing,T}`, as in `KalshiSDK.jl`. A field has the exact name of the parameter in Bluesky's definition, such as `excludeAuthors`, so that the test in the section "Tests" can compare the two. This is Claude's call; it departs from the snake_case of the Kalshi fields, which copy Kalshi's own parameter names.

### The verbs

- The `build(model::Type{T}, data::NamedTuple) -> T` method fills in the fields and checks every value: an unknown key, a missing required key, a wrong type, a number outside the bounds that the definition gives (for example, `limit` from `1` to `100`), a value outside the definition's list (for example, `sort` takes `"top"` or `"latest"`), and a time that is not a date or a datetime. The error names the model, the key, and the accepted values.
- The `url(client, model) -> String` method returns the address of the request, on the host that the method uses. The `url` method sends no request.
- The `api(client, model; handler = <default>, max_pages = 1) -> DataFrame` method makes the request and returns the table. A method whose definition has a `cursor` parameter is paginated, and the `api` method follows the cursor up to `max_pages` pages; `max_pages = nothing` follows every page. A table that `max_pages` stopped carries the next cursor in its metadata under `"next_cursor"`, as in `KalshiSDK.jl`. The default of `1` departs from `KalshiSDK.jl`, whose default follows every page, because many Bluesky lists have no practical end. This is Claude's call.
- The `download(client, model, directory) -> String` method is defined for the five `com.atproto.sync` methods that return binary data: `getBlob`, `getBlocks`, `getCheckout`, `getRecord`, and `getRepo`. The method saves the response as Bluesky serves it and returns the path. The `api` method refuses these five models, with an error that says to use `download(...)`.

### Tables

- **One row for each item** of the list in the output: a post, an account, a feed, a list, a starter pack, a notification, a label, a record, a trend, a host, or a repository. A method that returns one object, such as `getProfile`, returns one row.
- **Threads.** The `getPostThread` and `getPostThreadV2` tables have one row for each post in the thread, with the columns `depth` and `parent_uri`.
- **Column names** are the field names of the output in Bluesky's definition. A nested object is flattened one level, with its field names joined by an underscore, so that `author.handle` becomes `author_handle` and `record.text` becomes `record_text`. A value nested deeper stays nested. The columns `createdAt` and `indexedAt`, and every other column that the definition gives the `datetime` format, are parsed to `DateTime` in UTC.
- **Handlers.** One handler for each output shape in the definitions, such as the post view `app.bsky.feed.defs#postView`, named `process_<shape>_response_dataframe`, for example `process_posts_response_dataframe`.

### Pacing, retries, and errors

- Before each request, the package waits until the host's pacing interval has passed since the last request to that host. The time of the last request is kept in the module, keyed by host, so two clients in one process share one clock. Two processes, such as the MCP server and a REPL session, are not coordinated; the retry of an HTTP `429` covers a collision between them, and the README says so.
- The default intervals are 0.2 seconds at the account's host (half the stated limit of 3,000 requests per 5 minutes), 0.1 seconds at the public AppView, and 0.2 seconds at the relay. The `BlueskyClient` constructor refuses a shorter interval for Bluesky's own hosts; any other host, such as the local server of the tests, takes any interval, including `0`. These numbers are Claude's call.
- An HTTP `429` is retried after the time that the `ratelimit-reset` header gives, or after a back-off when the header is missing, up to three times. A server error (`500` and above) and a transport failure are retried the same way. Any other status is not retried.
- A failure raises `BlueskyError`, which holds the status, the error name that Bluesky sent (such as `InvalidRequest` or `ExpiredToken`), Bluesky's message, and the address. The error never holds a token. A transport failure and an HTTP status are told apart by the error of the HTTP library, never by a status of `0`.
- The package uses HTTP.jl 1 for every request and for the WebSocket, as `KalshiSDK.jl` and `GdeltSDK.jl` do. Codex finding 10, about the WebSocket reader of HTTP.jl 2.16, is reproduced again against HTTP.jl 1 before it is fixed.

## The live feed

The file `src/Streaming.jl` connects to Jetstream's `network.bsky.jetstream.subscribeEvents` stream, in the form of the `KalshiStream` type of `KalshiSDK.jl`: a `BlueskyStream` type, a `connect_stream(client; collections, dids, kinds, cursor)` function, the callbacks `on_commit`, `on_identity`, `on_account`, `on_connect`, and `on_disconnect`, and the `start!`, `stop!`, and `isrunning` functions. The stream needs no account. The recorder reads Jetstream through this file.

## The recorder

The recorder keeps its job, its settings files, and the layout of its data folder. It moves into `src/Filter.jl`, `src/Storage.jl`, `src/Recorder.jl`, and `src/Watchdog.jl`, and it reads Jetstream through `src/Streaming.jl`. The recorder needs no account.

### Public names

```julia
recorder = connect_recorder(root);              # reads config/settings.toml and config/filters.toml
record!(recorder; duration_seconds = nothing);  # runs until stopped, or for the duration
stop!(recorder);
healthy, lines = check_recorder(data_dir);      # what scripts/watchdog.jl prints
```

The name `BlueskyRecorder` moves from the module to the recorder type, as `GdeltRecorder` did in `GdeltSDK.jl`. The exit codes and the argument parsing move into `scripts/record.jl`.

### Posts that the gap filler recovered

Today the recorder saves the later edits and deletions of every post it has saved, even when the edit matches no keyword, and it learns which posts it has saved by reading `data/matched/`. After the refactor, the recorder also counts the posts in `data/backfill/` as saved, by the user's decision of 2026-12-15:

- When the recorder starts, it reads the post addresses in `data/backfill/` as well as those in `data/matched/`.
- The gap filler can run while the recorder runs, so the recorder reads the lines added to `data/backfill/` since its last read about once a minute.
- The recorder saves a later edit or deletion of a recovered post in `data/matched/`, in the same form as an edit or deletion of a post that the recorder saved itself, with empty `matched_keywords` and `matched_in`.
- The README says that such a line in `data/matched/` can belong to a post saved in `data/matched/` or to a post saved in `data/backfill/`, and that the post's address (`uri`) joins the two.

An edit or deletion made before the gap filler saves a post is not recorded as a change: search returns only the current version of each post, and a deleted post does not appear in search.

### Files the refactor adds to the data folder

These are Claude's calls. No existing file changes its format.

- **The files `data/unrecognized/messages-YYYY-MM-DD.jsonl`.** A message that the recorder does not understand is saved in these files, and synced to disk, before the saved position moves past it (Codex finding 2).
- **The file `data/state/gaps.jsonl`.** One line for each gap that the recorder knows of: a refused resume, or a "possible gap" after a resume. Each line holds the time of the last collection before the gap, the time of the first event after the gap, the reason, and the positions. The gap filler reads this file.
- **The folder `data/backfill/` and the file `data/state/backfill.jsonl`.** The gap filler's files; see the section "The gap filler".

### Fixes

Codex found 24 defects, numbered 1 to 24 in `docs/superpowers/reviews/2026-12-15-codex-review.md`. The builder reproduces each finding with a failing test before fixing it. A finding that cannot be reproduced is dropped and named in the final report. These findings have a fix that is a choice, and the choices are made here, with the Codex number in parentheses:

- **The lock (Codex 1 and 15).** The lock becomes `FileWatching.Pidfile.mkpidlock`, from the Julia standard library, held for the whole run, as in `GdeltSDK.jl`. The recorder writes its last heartbeat while it still holds the lock.
- **A message that the recorder does not understand (Codex 2).** The recorder saves the raw message in `data/unrecognized/` before the saved position moves past it. Jetstream's informational messages are handled on their own and are not counted as unrecognized. A `create` or `update` event with no `record` counts as unrecognized.
- **The position never moves back (Codex 3).** A replayed older event is handled, and saved if it is new, but the saved position stays at the highest position handled. A position must be a whole number of zero or more; `true` is refused.
- **A refused resume (Codex 4).** A refusal is an HTTP `400` at the start of the connection or a `CursorTooOld` error message. The recorder gives up a saved position only after three refusals of that position in a row; any other outcome resets the count.
- **The first save fails (Codex 6).** The recorder saves the position of the first event it receives as a pending start, before the first save, so that the next run retries from there.
- **A failed start (Codex 7).** A recorder that halts before it has read its settings writes the `halted` heartbeat to the default data folder, `data/` under the repository root, which the watchdog reads by default. A recorder that halts because another copy holds the lock prints the reason and writes no heartbeat. The watchdog reports a settings file that it cannot read as unhealthy and still sends the notification. These are the choices of `GdeltSDK.jl`.
- **Control+C and launchd's stop signal (Codex 9).** The recorder copies the solution of `GdeltSDK.jl`: a function registered with `atexit` writes the `stopped` heartbeat and the last log line while the lock is held, and then `scripts/record.jl` ends the process with exit code `0`.
- **Settings (Codex 13).** An empty or missing settings file halts the recorder, as the README already says. A `data_dir` that is not text, a `warn_free_gb` or `stop_free_gb` that is not a finite number, a `stop_free_gb` above `warn_free_gb`, and keywords that are not a list of text halt the recorder with a message that names the key.
- **Matching (Codex 19 and 20).** The recorder also searches the hashtags that a post marks in its text (rich-text tag facets), and it normalizes the keywords and the post text to Unicode NFC, keeping a combining mark inside its word. Both fixes change which posts match; the README records the date of the change.

The other findings (Codex 5, 8, 10, 11, 12, 14, 16, 17, 18, 21, 22, 23, and 24) have one plain fix each, as Codex describes, and follow the same reproduce-then-fix rule.

One documented behavior does not change: a new filter version does not go back over earlier posts.

## The gap filler

The gap filler recovers posts that the recorder missed while it was stopped, through keyword search. Search needs sign-in, so the gap filler needs the account.

```julia
client = load_client();
recorder = connect_recorder(root);
backfill!(recorder, client; start = DateTime(2026, 12, 7, 6), stop = DateTime(2026, 12, 7, 18)); # times in UTC
```

The script `scripts/backfill.jl` runs the gap filler from the shell:

```
julia --project=. scripts/backfill.jl 2026-12-07T06:00:00Z 2026-12-07T18:00:00Z
julia --project=. scripts/backfill.jl --gaps     # every gap in data/state/gaps.jsonl not yet filled
```

What the gap filler does:

1. For each keyword in `config/filters.toml`, the gap filler searches `app.bsky.feed.searchPosts` with the keyword as the query (in double quotes when the keyword has more than one word), `sort = "latest"`, `since` and `until` set to the time range, and `limit = 100`. The gap filler follows the cursor up to a page cap, and records when the cap stopped a search.
2. The gap filler applies the recorder's own matching to the record of each post that search returns: the same searched parts of a post and the same whole-word rule. A post that does not match is dropped, because Bluesky's search can match where the recorder's rule does not.
3. The gap filler skips a post whose address has a `create` line in `data/matched/`, because the live feed already saved that post, and a post already in `data/backfill/` with the same address and version (`cid`).
4. The gap filler saves one JSON line for each post in `data/backfill/posts-YYYY-MM-DD.jsonl`, by the UTC date of the post's `indexedAt` time.
5. The gap filler records each filled time range in `data/state/backfill.jsonl`, with the number of pages and posts for each keyword, Bluesky's `hitsTotal`, and whether the page cap stopped the search.

Each saved line holds `source` (always `"search"`), `searched_at`, `query`, `window_start`, `window_stop`, `uri`, `cid`, `created_at`, `indexed_at`, `filter_version`, `matched_keywords`, `matched_in`, and `post` (the post as Bluesky's search returned it). A line has no `seq` and no `change_id`, because search gives neither.

The gap filler holds its own lock, `data/state/backfill.pid`, and not the recorder's lock, so that it can run while the recorder runs. The gap filler only reads `data/matched/`, and skips a half-written last line in a file there.

What search cannot give, which the README states: the feed's position number, the edits and deletions made before the gap filler saves a post, and every post. Search returned about 95% of the posts that Bluesky counted in the checks of 2026-12-15. The recorder saves the edits and deletions that come after the gap filler saves a post; see the subsection "Posts that the gap filler recovered".

## The MCP server

The server is in `bluesky-mcp/`, started by `julia --startup-file=no --project=. bluesky-mcp/server.jl`, and registered in `.mcp.json` for Claude Code and `.codex/config.toml` for Codex. Its protocol code (the server loop, the tool and server models, the paging of long results) is copied from `gdelt-mcp/src/` in `gdelt-api-sdk` and renamed; the servers do not share a package.

| Area | Tools | What they do |
|---|---|---|
| Posts | `search_posts`, `get_author_feed`, `get_post_thread`, `get_posts`, `get_quotes` | Keyword search, an account's posts, a thread, posts by address, and the posts that quote a post |
| Accounts | `get_profile`, `search_accounts`, `get_followers`, `get_follows` | Profiles, account search, and follow lists |
| Trends | `get_trends`, `get_trending_topics` | What Bluesky lists as trending |
| Download | `download_data` | Saves the table of any endpoint to a CSV file in `bluesky-mcp/downloads/` and returns the path and the first 5 rows |
| Every endpoint | `list_endpoints`, `describe_endpoint`, `read_endpoint` | Find, describe, and call any endpoint of the package |

- The server reads `config/credentials.toml` when it starts. Without that file, the tools that need sign-in answer with an error that says to fill in the file; the other tools work.
- The server reads the list of endpoints from the package when it starts, so a model added to the package is offered with no change to the server.
- The server leaves out the methods that read the account's own settings and private lists: preferences, bookmarks, drafts, notifications, mutes, blocks, the session, and the account status. An assistant's replies leave the machine, and these methods hold the account's email address and private settings. This is Claude's call.
- Every tool call runs in the one server process, so the server keeps one session and one pacing clock across tool calls.
- A long table comes back in blocks of at most 300 rows, as in the GDELT server.
- The server has no write tool and never returns a token.

## Tests

- **Offline.** The `scripts/capture_fixtures.jl` script requests each endpoint once, with sign-in where the method needs it, and saves a trimmed response in `test/fixtures/`. The fixtures are committed, as in `GdeltSDK.jl`. The tests start an HTTP server and a WebSocket server on the local machine that serve the fixtures, and point a `BlueskyClient` at them.
- **What a fixture may hold.** The script replaces the account's email address and every token with a placeholder. The script also replaces whatever identifies or quotes another Bluesky user (their DID, which is the account's permanent identifier, their handle, display name, profile description, avatar and banner addresses, post text, and any address that holds their DID) with a placeholder, and the same value gets the same placeholder throughout a fixture, so the links between rows still hold. A test checks that no fixture holds the email address, a token, or another user's handle. This is Claude's call: the repository is private today, and the README lists Bluesky's terms on storing posts as an open item.
- **Empty lists.** A method that reads the research account's own lists (notifications, bookmarks, drafts, mutes, and blocks) is captured with whatever the account holds, which may be nothing. A handler returns the documented columns for an empty list too, and the every-model test checks the columns of that empty table.
- **Every model.** A reflection test finds every exported endpoint model and checks that the model has a docstring, a `build` method, a `url` method, a default handler, and a fixture, and that `api` returns a `DataFrame` with the documented columns.
- **The definitions.** The folder `test/lexicons/` holds a copy of Bluesky's definition of every covered method. A test checks each model's fields against the parameters of its definition: the names, which ones are required, and the types. A script copies newer definitions from `bluesky-social/bsky` and `bluesky-social/atproto`; after the copy, the test names each model that no longer matches.
- **The client.** Sign-in at the first call that needs it, a refresh before expiry and after an expired-token answer, pacing, the `429` retry with the `ratelimit-reset` header, the split between a transport failure and an HTTP status, and the absence of the app password and the tokens from every error and from the printed client.
- **The recorder.** The 141 current tests, moved to the new names, plus one test for each fix, plus tests that the recorder saves an edit and a deletion of a post found only in `data/backfill/`, including a post that the gap filler adds while the recorder runs.
- **The gap filler.** Against the local server: the recorder's matching applied to search results, the two kinds of skip, the separate folder, the separate lock, the page cap, and the record of each filled range.
- **The MCP server.** Each tool against the local server, as `test/mcp.jl` does in `gdelt-api-sdk`.
- **Live, by hand.** The `scripts/smoke.jl` script calls every endpoint at Bluesky, paced and signed in. The script is not part of `Pkg.test()`.

## Code conventions

These are the conventions of `KalshiSDK.jl` and `GdeltSDK.jl`. The builder reads `src/Recorder.jl`, `src/Utility.jl`, and the top of `src/Types.jl` in `kalshi-api-sdk` before writing code.

- A banner at the top of each file that says what the file holds.
- Rulers that separate the types, the private methods, and the public methods.
- A docstring on every type and every function: the signature, what it does, the fields or the arguments, and what it returns.
- Private helpers start with an underscore. Every function declares its return type.
- Explicit `if` blocks. No `x || return`, no `cond && action`, no ternary chains, no closures or `do` blocks where a named function reads as well.
- A comment that ends in ` -` above each step.
- Docs follow the user's writing rules: exact terms, no vague referents, and no sentence that starts with a backticked name.

## Docs and CI

- **The file `README.md`:** install, the credentials file, the three steps, the endpoint list by area, the recorder, the gap filler, the MCP server, "Not covered", and the project section of the current README.
- **The folder `docs/`:** a Documenter site with a getting-started page, one page for each group of endpoints, a page for the recorder and the gap filler, and API pages for the client, the verbs, the stream, the recorder, and the types.
- **The workflows `.github/workflows/CI.yml` and `Docs.yml`**, copied from `kalshi-api-sdk`.

## Order of work

All work is on the branch `feature/bluesky-sdk`. Each stage ends with passing tests and one commit. Nothing is pushed without the user's go-ahead.

1. The package skeleton, the client, the network code for public reads, and the public models of `app.bsky.actor` and `app.bsky.feed`. This stage proves the pattern.
2. Sign-in and the session, and the models that need sign-in, including `searchPosts`.
3. The other models, the relay methods, and the `download(...)` verb.
4. The live feed, and the recorder moved onto the package, with the fixes.
5. The gap filler.
6. The MCP server.
7. The README, the Documenter site, and CI.

## Left to the builder

- The exact fields of each model, from its definition and a captured response.
- Which methods share a handler, and the exact columns of each handler within the rules of the section "Tables".
- How the package reaches the repository of an account that another server hosts, for the `com.atproto.repo` and `com.atproto.sync` methods, and whether those methods need sign-in. The `url` method sends no request, so a model may take the host as an optional field.
- The three methods of the subsection "Not resolved".
- Whether the gap filler uses `searchPostsV2` with `allTime = true` in place of `searchPosts`. The gap filler uses `searchPosts`, which reached March 2024 on 2026-12-15, unless the builder shows that `searchPostsV2` returns more posts on the same time ranges.
- The page cap of the gap filler.
- The split of the model and factory files into one file for each group.
- The names of the MCP tools beyond the ones in the table, and the wording of the server's instructions.
- The lower bounds in `[compat]` of the packages other than HTTP.jl and JSON.jl, set to the versions the tests ran with.
