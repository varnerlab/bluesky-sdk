# BlueskySDK.jl

BlueskySDK.jl is a Julia package that reads [Bluesky](https://bsky.app), a social network whose posts, accounts, and follows are public. The package has 91 endpoint models, one for each read method of Bluesky that answered for a regular account on 2026-12-15. The package returns the answer of 86 methods as a DataFrame, and saves the answer of the other 5 methods, which is a file, to a folder. A recorder saves the posts of Bluesky's live feed that match your keywords, a gap filler recovers through search the posts that the recorder missed, and an MCP server lets an AI assistant read Bluesky. The package only reads, and never posts, likes, follows, or deletes.

## Install

With Julia 1.10 or later, install the packages from the repository folder, the folder that holds `Project.toml`.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate()'
```

## Sign-in

Of the 91 endpoints, 51 answer without an account. The search of posts, `app.bsky.feed.searchPosts`, and the other methods marked \* in the table of the section "The endpoints" need a signed-in Bluesky account. The package signs in with the account's handle and an app password, never the account's main password. Make an app password in the Bluesky app under Settings, Privacy and security, App passwords.

Copy `config/credentials-template.toml` to `config/credentials.toml`, and fill in the handle and the app password, as the comments of the template say. Git ignores `config/credentials.toml`, so the file stays out of the repository. The call `load_client("config/credentials.toml")` reads the file and returns a client that signs in at its first request that needs sign-in. Bluesky allows one account at most 30 sign-ins in 5 minutes and 300 in a day, so the client signs in once and renews its session itself.

## Three steps

Start Julia in the repository folder with `julia --project=. --startup-file=no -i -e 'using BlueskySDK'`. To read a profile, create a client, build the model of the method, and request the table.

```julia
client = BlueskyClient();
model = build(MyBlueskyActorGetProfileEndpointModel, (actor = "bsky.app",));
profile = api(client, model)
```

On 2026-12-17 the profile of the account `bsky.app` came back as one row with 22 columns, among them `followersCount`, the number of followers. The call `url(client, model)` returns the address of the request without sending it.

To search posts, read the credentials file first.

```julia
signed_in = load_client("config/credentials.toml");
search = build(MyBlueskyFeedSearchPostsEndpointModel, (q = "inflation", limit = 25));
posts = api(signed_in, search)
```

On 2026-12-17 the search returned 25 rows with 37 columns. Each row is a post: its address `uri`, its author, its text `record_text`, its counts of replies, reposts, likes, and quotes, and `indexedAt`, the time Bluesky received the post, in UTC. The metadata of the table holds `next_cursor`, the cursor of the next page, which is `nothing` when no page follows. The metadata also holds `hitsTotal`, Bluesky's estimate of the number of posts that match, when Bluesky sends that estimate. The call `api(signed_in, search; max_pages = 4)` follows the cursor for up to 4 pages.

## The endpoints

The package has 91 endpoint models in ten areas. Each model is named for its method: the model of `app.bsky.feed.searchPosts` is `MyBlueskyFeedSearchPostsEndpointModel`, and the model of `com.atproto.server.getSession` is `MyBlueskyServerGetSessionEndpointModel`. By default, a method marked \* goes to the account's host and needs the credentials file. The methods that read an account's repository also answer without sign-in at the server that hosts the account; the call `resolve_pds(client, actor)` returns that server's address, to pass as the keyword `host` of `api(...)`. A method marked † goes to the relay, the server that collects the repositories of all accounts. Every other method goes to the public host, `https://public.api.bsky.app`, and needs no account.

| Area | Models | Methods |
|---|---|---|
| Account | 5 | `app.bsky.bookmark.getBookmarks`\*, `app.bsky.draft.getDrafts`\*, `com.atproto.server.checkAccountStatus`\*, `com.atproto.server.describeServer`\*, `com.atproto.server.getSession`\* |
| Actor | 8 | `app.bsky.actor.getPreferences`\*, `app.bsky.actor.getProfile`, `app.bsky.actor.getProfiles`, `app.bsky.actor.getSuggestions`, `app.bsky.actor.searchActors`, `app.bsky.actor.searchActorsTypeahead`, `app.bsky.ageassurance.getConfig`, `app.bsky.ageassurance.getState`\* |
| Feed | 18 | `app.bsky.embed.getEmbedExternalView`, `app.bsky.feed.getActorFeeds`, `app.bsky.feed.getActorLikes`\*, `app.bsky.feed.getAuthorFeed`, `app.bsky.feed.getFeed`, `app.bsky.feed.getFeedGenerator`, `app.bsky.feed.getFeedGenerators`, `app.bsky.feed.getLikes`, `app.bsky.feed.getListFeed`, `app.bsky.feed.getPostThread`, `app.bsky.feed.getPostVersions`, `app.bsky.feed.getPosts`, `app.bsky.feed.getQuotes`, `app.bsky.feed.getRepostedBy`, `app.bsky.feed.getSuggestedFeeds`, `app.bsky.feed.getTimeline`\*, `app.bsky.feed.searchPosts`\*, `app.bsky.feed.searchPostsV2`\* |
| Graph | 18 | `app.bsky.graph.getActorStarterPacks`, `app.bsky.graph.getBlocks`\*, `app.bsky.graph.getFollowers`, `app.bsky.graph.getFollows`, `app.bsky.graph.getKnownFollowers`\*, `app.bsky.graph.getList`, `app.bsky.graph.getListBlocks`\*, `app.bsky.graph.getListMutes`\*, `app.bsky.graph.getLists`, `app.bsky.graph.getListsWithMembership`\*, `app.bsky.graph.getMutes`\*, `app.bsky.graph.getRelationships`, `app.bsky.graph.getStarterPack`, `app.bsky.graph.getStarterPacks`, `app.bsky.graph.getStarterPacksWithMembership`\*, `app.bsky.graph.getSuggestedFollowsByActor`, `app.bsky.graph.searchStarterPacks`, `app.bsky.graph.searchStarterPacksV2` |
| Identity | 1 | `com.atproto.identity.resolveHandle` |
| Label | 2 | `app.bsky.labeler.getServices`, `com.atproto.label.queryLabels` |
| Notification | 5 | `app.bsky.notification.getGroupedNotifications`\*, `app.bsky.notification.getPreferences`\*, `app.bsky.notification.getUnreadCount`\*, `app.bsky.notification.listActivitySubscriptions`\*, `app.bsky.notification.listNotifications`\* |
| Repo | 4 | `com.atproto.repo.describeRepo`\*, `com.atproto.repo.getRecord`, `com.atproto.repo.listMissingBlobs`\*, `com.atproto.repo.listRecords`\* |
| Sync | 13 | `com.atproto.sync.getBlob`\*, `com.atproto.sync.getBlocks`\*, `com.atproto.sync.getCheckout`\*, `com.atproto.sync.getHead`\*, `com.atproto.sync.getHostStatus`†, `com.atproto.sync.getLatestCommit`\*, `com.atproto.sync.getRecord`\*, `com.atproto.sync.getRepo`\*, `com.atproto.sync.getRepoStatus`\*, `com.atproto.sync.listBlobs`\*, `com.atproto.sync.listHosts`†, `com.atproto.sync.listRepos`\*, `com.atproto.sync.listReposByCollection`† |
| Unspecced | 17 | `app.bsky.unspecced.getAgeAssuranceState`\*, `app.bsky.unspecced.getAtmosphereRecordView`\*, `app.bsky.unspecced.getConfig`, `app.bsky.unspecced.getOnboardingSuggestedStarterPacks`, `app.bsky.unspecced.getPopularFeedGenerators`, `app.bsky.unspecced.getPostThreadOtherV2`, `app.bsky.unspecced.getPostThreadV2`, `app.bsky.unspecced.getSuggestedFeeds`, `app.bsky.unspecced.getSuggestedOnboardingUsers`\*, `app.bsky.unspecced.getSuggestedStarterPacks`, `app.bsky.unspecced.getSuggestedUsers`\*, `app.bsky.unspecced.getSuggestedUsersForDiscover`, `app.bsky.unspecced.getSuggestedUsersForExplore`, `app.bsky.unspecced.getSuggestedUsersForSeeMore`, `app.bsky.unspecced.getTaggedSuggestions`, `app.bsky.unspecced.getTrendingTopics`, `app.bsky.unspecced.getTrends` |

Five methods of the Sync area return a file, not a table: `com.atproto.sync.getBlob`, `getBlocks`, `getCheckout`, `getRecord`, and `getRepo`. The call `download(client, model, directory)` saves the file of such a model in `directory` and returns its path.

## The request limits of Bluesky

Bluesky limits the requests of one computer, e.g., 3000 requests in 5 minutes at the account's host. The client waits at least 0.1 seconds between two requests to the public host, and at least 0.2 seconds between two requests to the account's host or to the relay. All the clients of one Julia process share these waits. Two Julia processes that run at the same time, e.g., the MCP server and a Julia session, do not share the waits, so together the two processes can send requests faster than the waits allow and reach Bluesky's limit. A request that fails with a server error other than HTTP 501, or that gets no answer, is sent again after 1, 5, and 15 seconds. When Bluesky refuses a request with HTTP 429, the client waits until the time that Bluesky's answer names and sends the request again, unless that time is more than 300 seconds away; then the call raises a `BlueskyError`. When an answer of HTTP 429 names no time, the client sends the request again after 1, 5, and 15 seconds. When the third retry also fails, the call raises a `BlueskyError`.

## The recorder

The recorder listens to Jetstream, Bluesky's live feed of every new, edited, and deleted post. The recorder saves each new post that matches a keyword of `config/filters.toml`, and every later edit and deletion of a saved post, as one JSON line in the file of the day in `data/matched/`. The file `config/settings.toml` names the data folder, `data/`. Each line holds `received_at`, the time the event reached this computer, in UTC, the time to compare with a Kalshi recording made on the same computer. After a resume, the live feed replays the events that the recorder missed, and the `received_at` of a replayed event is the time of the replay. A line whose `received_at` is well after its `feed_time`, the time of the event in the live feed, came from a replay, so its `received_at` is not the time the post appeared. The recorder needs no Bluesky account.

The recorder reads `config/filters.toml` only when it starts, and the first run starts with the posts that arrive after the recorder connects. A new post that matches no keyword is not saved. To record the posts around an event:

1. Write the event's keywords in `config/filters.toml`. The file holds temporary test values.
2. Stop any recorder that you started by hand, so that the new recorder can lock the data folder.
3. Start the recorder some days before the event, and let the recorder run past the event. On a Mac, the command `bash scripts/launchd.sh install` runs the recorder as a background job. On another computer, run the command `julia --project=. --startup-file=no scripts/record.jl` in a terminal that stays open.
4. Run `julia --project=. --startup-file=no scripts/watchdog.jl` twice, a few minutes apart. Each report must show the state `connected`, and the position must move between the two reports. The watchdog also exits with the code 0 after a run that ended on purpose, which records nothing.
5. After the event, run the gap filler for any time the recorder was down, and for the time before the recorder started.

Run the recorder commands from the repository folder.

```bash
# Record until you press Control+C.
julia --project=. --startup-file=no scripts/record.jl

# Record for 120 seconds.
julia --project=. --startup-file=no scripts/record.jl 120

# Check the recorder's heartbeat once.
julia --project=. --startup-file=no scripts/watchdog.jl

# Run the recorder and the watchdog as background jobs of macOS.
bash scripts/launchd.sh install
```

A recorder started again resumes from its saved position in the live feed. The background jobs of `bash scripts/launchd.sh install` start the recorder at login, start the recorder again after a crash, and run the watchdog every 10 minutes, which shows a macOS notification when the recorder needs attention. The command `bash scripts/launchd.sh uninstall` stops and removes both jobs, and leaves the saved posts in place. The [recorder guide](docs/src/recorder.md) gives the files that the recorder writes, the fields of a saved line, the exit codes, and the rules of the watchdog.

## The gap filler

When the recorder is down, the posts of that time are missed. The gap filler recovers those posts through Bluesky's search of posts, which needs the credentials file, and saves them as JSON lines in `data/backfill/`, one file for each UTC day of `indexedAt`. The gap filler searches each keyword of `config/filters.toml`, and keeps a post only if the recorder's own matching rule keeps it.

```bash
# Fill every gap that the recorder noted in data/state/gaps.jsonl.
julia --project=. --startup-file=no scripts/backfill.jl --gaps

# Fill a range of times, in UTC.
julia --project=. --startup-file=no scripts/backfill.jl 2026-12-07T06:00:00Z 2026-12-07T18:00:00Z
```

Search cannot give three things that the live feed gives. A recovered post has no position number in the live feed, the edits and deletions made before the gap filler saved the post are lost, and search misses some posts: in the checks of 2026-12-15, search returned about 95% of the posts that Bluesky counted. The recorder saves in `data/matched/` the edits and deletions that come after the gap filler saves a post, with empty `matched_keywords`. The address of a post, `uri`, joins the lines of `data/matched/` and `data/backfill/`. The gap filler can run while the recorder runs.

## AI assistant

The folder `bluesky-mcp/` holds an MCP server that lets the Claude Code or the Codex command-line tool read Bluesky in plain English: search posts, read the posts and the threads of an account, look up accounts and their followers, read what is trending, and save pages of an endpoint to a CSV file. The server offers 70 of the 91 endpoints: the server leaves out the 5 methods that return a file and the 16 methods that read the private settings and lists of the signed-in account. The [README of the server](bluesky-mcp/README.md) says how to start the server.

## Not covered

The package leaves out these parts of Bluesky. Each answer is the one Bluesky gave on 2026-12-15.

| What | Why |
|---|---|
| Writes of any kind: posting, liking, reposting, following, blocking, muting, uploading, and deleting | The package only reads. |
| Direct messages (`chat.bsky.*`), moderation services (`tools.ozone.*`), server administration (`com.atproto.admin.*`), and the namespaces `com.atproto.temp`, `com.atproto.space`, `com.atproto.memberspace`, `com.atproto.managedspace`, and `com.atproto.personalspace` | A research account cannot use them. |
| `com.atproto.server.getServiceAuth`, `com.atproto.server.listAppPasswords`, `com.atproto.identity.getRecommendedDidCredentials`, `app.bsky.contact.getMatches`, and `app.bsky.contact.getSyncStatus` | They return a credential, manage the account's security, or match phone contacts. |
| The firehose, `com.atproto.sync.subscribeRepos`, and the label stream, `com.atproto.label.subscribeLabels` | Both send binary frames. The recorder reads Jetstream, which sends the repository events of the firehose as JSON. The package reads no label stream. |
| Jetstream's archive: `planSnapshot`, `getSegment`, `getBlock`, and `listSegments` | The archive needs an API key from Jetstream's operator. Jetstream answered HTTP 401, "invalid bearer credential", without a key, and its documentation gives no way to request a key. |
| `app.bsky.feed.describeFeedGenerator`, `app.bsky.feed.getFeedSkeleton`, and the 13 methods of `app.bsky.unspecced` whose names end in `Skeleton`: `getOnboardingSuggestedStarterPacksSkeleton`, `getOnboardingSuggestedUsersSkeleton`, `getSuggestedFeedsSkeleton`, `getSuggestedStarterPacksSkeleton`, `getSuggestedUsersForDiscoverSkeleton`, `getSuggestedUsersForExploreSkeleton`, `getSuggestedUsersForSeeMoreSkeleton`, `getSuggestedUsersSkeleton`, `getSuggestionsSkeleton`, `getTrendsSkeleton`, `searchActorsSkeleton`, `searchPostsSkeleton`, and `searchStarterPacksSkeleton` | Other services call these methods. Each answered HTTP 501, "Method Not Implemented", at the public host and at the account's host. |
| `app.bsky.feed.searchTopics`, and the video methods `app.bsky.video.getJobStatus`, `getUploadLimits`, and `getUploadStatus` | Each answered HTTP 501 at the public host and at the account's host. |
| The seven "Atmosphere" methods of `app.bsky.unspecced`: `getAtmosphereActivityRecommendations`, `getAtmosphereApps`, `getAtmosphereExploreArticleRecommendations`, `getAtmosphereExploreGalleryRecommendations`, `getAtmosphereExploreTab`, `getAtmosphereRecommendedActivity`, and `getAtmosphereTimelineV2` | At the account's host, each answered HTTP 501, or HTTP 403 with a message that the feature is not enabled. At the public host, `getAtmosphereTimelineV2` answered HTTP 401, and the other six methods answered as at the account's host. |
| `com.atproto.server.getAccountInviteCodes` | The account's host refused a session signed in with an app password: HTTP 400, "Bad token scope". |
| `com.atproto.identity.resolveDid`, `com.atproto.identity.resolveIdentity`, and `com.atproto.lexicon.resolveLexicon` | None of the hosts that were tried runs these three methods. Each method answered HTTP 501 at the public host, at the account's host, and at the server that holds the research account, where the method asked for sign-in first. |

## Layout

| Folder or file | What it holds |
|---|---|
| `src/` | The package: the client and the network code, the endpoint models in `src/types/` and their build methods in `src/factory/`, the tables of the answers, the live feed, the recorder, the watchdog, and the gap filler |
| `scripts/` | The commands of the recorder, the watchdog, the gap filler, the background jobs, and the check of the live feed |
| `config/` | The keywords, the settings of the recorder, and the credentials template |
| `bluesky-mcp/` | The MCP server for an AI assistant |
| `docs/` | The documentation site: the pages in `docs/src/` and the build file `docs/make.jl` |
| `.github/workflows/` | The checks that GitHub runs: the tests on Julia 1.10 and on the latest Julia, on Linux and on macOS, and the build of the documentation site |
| `test/` | The tests, with saved answers of Bluesky in `test/fixtures/` |

## Tests

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'
```

The tests send no request to Bluesky. The tests use saved answers of Bluesky, and a stand-in for Bluesky and for the live feed on this computer. The suite takes a few minutes. Warnings printed during the tests are expected; check the final summary.

## Documentation

The [documentation site](https://varnerlab.github.io/bluesky-sdk/) holds a [getting-started guide](docs/src/getting_started.md), a page for each area of endpoints, a [guide to the recorder and the gap filler](docs/src/recorder.md), and a reference of every function and type. To build the site on this computer, run the two commands from the repository folder.

```bash
julia --project=docs -e 'using Pkg; Pkg.develop(path="."); Pkg.instantiate()'
julia --project=docs docs/make.jl
```

The second command writes the pages as HTML files to the folder `build` of `docs/`, and fails on a missing docstring or on a link to a page or a docstring of the site that does not exist. The build does not check the links to other websites.

## Project

This is part of DSAI-1, **Prediction Markets and the Social Media Signal**, a Cornell MEng project (October 2026 to May 2027) advised by Prof. Jeffrey D. Varner. The project asks:

1. After an event, which responds first: the prediction market, or posts and news?
2. Do posts and news improve a forecast of the next price change beyond what the order book shows?

This repository covers the Bluesky data. Topic areas are economic data and Federal Reserve decisions, and sports (NFL, NBA and college basketball).

| Member | Area |
|---|---|
| Alexandra Chase | Market data |
| Samaa Zaman | Social media and news |
| Prince Annor | Modeling and statistics |
| Vivian Yin | Software infrastructure |
