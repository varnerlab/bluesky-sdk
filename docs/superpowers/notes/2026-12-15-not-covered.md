# The methods that BlueskySDK does not cover

This note lists the read methods of `app.bsky` and `com.atproto` that have no model in BlueskySDK, with the answer that each method gave on 2026-12-15. Plan 4 copies these lists into the README, under "Not covered".

## 27 methods that answered for no one

On 2026-12-15, each of these methods got one request without parameters at the public AppView, `https://public.api.bsky.app`, and one request with sign-in at the research account's host, `https://bsky.social`. No method answered HTTP `200` or named a missing parameter.

### 15 methods that other services call

An AppView calls the 13 methods of `app.bsky.unspecced` whose names end in `Skeleton` on a feed service or a search service. A feed generator serves `app.bsky.feed.describeFeedGenerator` and `app.bsky.feed.getFeedSkeleton`.

| Method | Public AppView | Account's host, signed in |
|---|---|---|
| `app.bsky.feed.describeFeedGenerator` | `501` | `501` |
| `app.bsky.feed.getFeedSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getOnboardingSuggestedStarterPacksSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getOnboardingSuggestedUsersSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedFeedsSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedStarterPacksSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedUsersForDiscoverSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedUsersForExploreSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedUsersForSeeMoreSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestedUsersSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getSuggestionsSkeleton` | `501` | `501` |
| `app.bsky.unspecced.getTrendsSkeleton` | `501` | `501` |
| `app.bsky.unspecced.searchActorsSkeleton` | `501` | `501` |
| `app.bsky.unspecced.searchPostsSkeleton` | `501` | `501` |
| `app.bsky.unspecced.searchStarterPacksSkeleton` | `501` | `501` |

The status `501` is "Method Not Implemented": the server does not run the method.

### 1 search method

| Method | Public AppView | Account's host, signed in |
|---|---|---|
| `app.bsky.feed.searchTopics` | `501` | `501` |

### 3 methods of the video upload service

| Method | Public AppView | Account's host, signed in |
|---|---|---|
| `app.bsky.video.getJobStatus` | `501` | `501` |
| `app.bsky.video.getUploadLimits` | `501` | `501` |
| `app.bsky.video.getUploadStatus` | `501` | `501` |

### 7 "Atmosphere" methods of `app.bsky.unspecced`

| Method | Public AppView | Account's host, signed in |
|---|---|---|
| `app.bsky.unspecced.getAtmosphereActivityRecommendations` | `501` | `501` |
| `app.bsky.unspecced.getAtmosphereApps` | `403`, "Atmosphere Explore is not enabled" | `403`, the same message |
| `app.bsky.unspecced.getAtmosphereExploreArticleRecommendations` | `501` | `501` |
| `app.bsky.unspecced.getAtmosphereExploreGalleryRecommendations` | `501` | `501` |
| `app.bsky.unspecced.getAtmosphereExploreTab` | `403`, "Atmosphere Explore is not enabled" | `403`, the same message |
| `app.bsky.unspecced.getAtmosphereRecommendedActivity` | `403`, "Atmosphere recommended activity is not enabled" | `403`, the same message |
| `app.bsky.unspecced.getAtmosphereTimelineV2` | `401`, "Authentication Required" | `403`, "Atmosphere timeline is not enabled" |

### 1 method that refuses an app password

| Method | Public AppView | Account's host, signed in |
|---|---|---|
| `com.atproto.server.getAccountInviteCodes` | `501` | `400` `InvalidToken`, "Bad token scope" |

A session that signed in with an app password cannot call `com.atproto.server.getAccountInviteCodes`.

## 3 methods that no host runs

The design left three methods unresolved: `com.atproto.identity.resolveDid`, `com.atproto.identity.resolveIdentity`, and `com.atproto.lexicon.resolveLexicon`. Each method answered `501` at the public AppView and at the account's host. The design expected the server that hosts the account to run these methods. For the research account, that server is `https://scalycap.us-west.host.bsky.network`.

On 2026-12-15, each method got one request at four places: the public AppView, the account's host with sign-in, and the account's server, once without sign-in and once with sign-in.

| Method and parameters | Public AppView | Account's host, signed in | Account's server, no sign-in | Account's server, signed in |
|---|---|---|---|---|
| `com.atproto.identity.resolveDid?did=did:plc:z72i7hdynmk6r22z27h6tvur` | `501` | `501` | `401`, "Authentication Required" | `501` |
| `com.atproto.identity.resolveIdentity?identifier=bsky.app` | `501` | `501` | `401`, "Authentication Required" | `501` |
| `com.atproto.lexicon.resolveLexicon?nsid=app.bsky.feed.post` | `501` | `501` | `401`, "Authentication Required" | `501` |

The account's server asks for sign-in before it looks at the method, and then answers `501`. No host runs these three methods, so BlueskySDK has no model for them. The DID `did:plc:z72i7hdynmk6r22z27h6tvur` is the DID of the account `bsky.app`. The plan asked for the account's server without sign-in only; the request with sign-in was added because the first answer was `401`.
