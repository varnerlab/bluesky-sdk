# Codex review of the package, 2026-12-15

Codex reviewed the commits `a5ab4ca..3c76986` of the branch `feature/bluesky-sdk` read-only, in a copy of the repository that held only committed files. Every file and line reference is to commit `3c76986`. The last section, written after the review, says what was done with each finding.

## Summary of what Codex ran

I reviewed the pinned range in passes. **All 3,142 offline tests passed on both Julia 1.10.14 and 1.13.5.** I ran them from temporary copies of the head commit. The checkout stayed clean and HEAD stayed at `3c76986`. For live server behavior, I relied on the committed definitions and recorded December 15 probes.

- All 91 models match their lexicons on parameter names, order, requiredness, and Julia types. The shared URL builder preserves field order, escapes values, and emits repeated query keys for arrays.
- The default one-page read, ordinary repeated-cursor detection, and empty tables with stable columns work. Thread rows preserve the URI and type of blocked and missing posts. For `getPosts`, Task 4 explicitly expects three returned rows for four requested URIs. The SDK preserves those three. Bluesky supplies no reason for the omitted URI.
- Serial calls reuse a session and refresh both before expiry and after `ExpiredToken`. The ordinary wrong-password response gives the credentials-file guidance. The retry tests distinguish transport failures from HTTP responses and cover a timed 429 reset, an excessive reset, a retryable 503, and an immediate 501.

## Critical

1. **A sign-in redirect can disclose the app password.** Reading the send loop shows that it reuses the POST method and its JSON body on every hop. The cross-host branch removes only the authorization header. Separately, `_host_key` omits the scheme, so a redirect or `host` override from HTTPS to HTTP on the same explicit port can retain a bearer token. Reject cross-origin redirects for credential-bearing POSTs and compare scheme, hostname, and effective port before attaching or retaining credentials. The existing redirect test covers a GET between different ports. [Network.jl:209](src/Network.jl:209) · [Factory.jl:50](src/Factory.jl:50) · [client.jl:210](test/client.jl:210)

2. **Five committed fixtures expose real account DIDs.** I percent-decoded the saved URLs and found **12 thumbnail values containing three distinct real DIDs**. The capture script replaces `thumb` but misses `thumbnail`. The privacy test searches the encoded string, so all five fixtures pass. Replace the affected media URLs, check decoded URI components independently of the media key, and remove the identifiers from the fixtures and the commits that contain them before sharing the branch. [capture_fixtures.jl:46](scripts/capture_fixtures.jl:46) · [fixtures.jl:72](test/fixtures.jl:72) · [example fixture:199](test/fixtures/app.bsky.feed.getAuthorFeed.page2.json:199)

3. **A download can recursively delete an existing directory.** In a temporary-directory probe, I placed a directory containing a sentinel file at the generated destination. `download` replaced the directory and its contents with the downloaded bytes. Julia’s `mv(...; force=true)` permits that removal. The fixed `.part` path also lets concurrent downloads share a staging file, and write failures have no cleanup. Use a unique temporary file in the destination directory, clean it in `finally`, and publish with a rename that atomically replaces a regular file and fails on a directory. [Network.jl:771](src/Network.jl:771)

## Important

1. **Error objects and retry logs can retain credentials.** By inspection, `_failure` copies the server’s error name and message, or its raw body, into `BlueskyError`. A proxy that echoes a sign-in request or bearer header puts the secret in the exception and, on a retry, in the warning. Even the special 401 preserves the server’s error-name field. Redact credential values before constructing or logging errors, and test the stored fields as well as the rendered error. [Network.jl:168](src/Network.jl:168) · [Network.jl:307](src/Network.jl:307) · [Network.jl:426](src/Network.jl:426)

2. **Concurrent reads sign in more than once.** Two simultaneous `api` calls on one fresh client produced two sign-ins in an in-memory transport probe. Both callers saw an empty session before either POST completed. The same race applies to rotating refresh tokens. Separate clients for the same account also start with independent sessions. Coordinate acquisition and refresh per account and origin, and recheck the session after acquiring the lock. [Network.jl:477](src/Network.jl:477)

3. **A rate-limited or unavailable refresh service triggers another sign-in.** Reading the catch block shows that every `BlueskyError` from refresh falls through to `createSession`, including a 429 whose reset exceeds 300 seconds or a 503 after the retries are exhausted. This masks the original failure and spends the account’s sign-in quota. Reauthenticate on a rejected refresh credential and propagate rate-limit, server, and transport failures. [Network.jl:488](src/Network.jl:488)

4. **One malformed timestamp can abort an entire page.** A posts-handler probe threw `ArgumentError` for a timestamp with Arabic-Indic year digits. The regex accepts Unicode digits, then `parse(Int, ...)` runs outside the guarded conversion. A separate probe converted the invalid offset `+25:68` into a plausible UTC time. Match ASCII digits, validate the offset hours and minutes, and return `missing` for every failed conversion. [Utility.jl:22](src/Utility.jl:22) · [Utility.jl:59](src/Utility.jl:59) · [Utility.jl:80](src/Utility.jl:80)

5. **A bounded timeline or list feed can read past `since` or throw at normal completion.** Both lexicons say that the server returns the supplied `since` cursor when the bounded range is exhausted. The generic loop follows it. My simulated exhausted list feed made a second request and then threw the repeated-cursor exception. Stop the bounded read when the returned cursor equals `since` and preserve that boundary for callers who explicitly want older items. [Network.jl:692](src/Network.jl:692) · [getListFeed definition:26](test/lexicons/app.bsky.feed.getListFeed.json:26)

6. **Thread replies can lose a known parent URI.** `getPostThreadOtherV2` omits the anchor by definition. Its direct replies therefore have no earlier depth-zero row. A handler probe returned `parent_uri = missing` even though the same row’s `record.reply.parent.uri` contained the anchor. Use the explicit reply reference when present and infer from displayed depth only as a fallback. This also matters when callers request a thread without its ancestors. [Handler.jl:588](src/Handler.jl:588) · [getPostThreadOtherV2 definition:7](test/lexicons/app.bsky.unspecced.getPostThreadOtherV2.json:7)

7. **Distinct records can overwrite the same download.** I downloaded two `sync.getRecord` models with record keys `a:b` and `a_b`. Both returned the same path. The long-name digest also hashes the already-sanitized stem, so it cannot distinguish inputs that collided during sanitization. Use reversible escaping or hash the original structured parameters whenever the filename transformation loses information. [Network.jl:588](src/Network.jl:588)

8. **Public PDS reads unnecessarily require an app password.** Host selection also determines whether to sign in. Reading that dispatch confirms that `describeServer` with `BlueskyClient()` fails before contacting the server, although the executor confirmed the method works anonymously. The same coupling affects public repository methods when the requested PDS is the client’s configured account host. Give each model a separate authentication requirement while retaining its correct default destination. [Account.jl:52](src/factory/Account.jl:52) · [Network.jl:506](src/Network.jl:506)

9. **The pacing floor can disappear when host settings overlap.** I configured the public endpoint to use `bsky.social` and supplied a different account host. The constructor accepted a zero public interval, and `_interval_seconds` returned zero for `bsky.social`. The reverse overlap also disabled the public AppView’s floor. Apply each service’s minimum to the actual destination. The global lock also sleeps while held, delaying unrelated hosts under concurrent load. Use per-host scheduling. [Factory.jl:599](src/Factory.jl:599) · [Network.jl:83](src/Network.jl:83)

10. **Whole-repository downloads must fit in memory.** By inspection, `download` obtains the entire response as a byte vector before opening the destination. A valid repository export larger than available memory can terminate the Julia process. Stream successful binary responses to the temporary file and restart that file cleanly on retry. [Network.jl:766](src/Network.jl:766)

11. **Some documented object fields stay nested.** The Task 4 ruling promises one-level flattening through an explicit column list. Reading `describeServer` shows that the list contains `links` and `contact`, so callers receive dictionaries where the plan specifies `links_privacyPolicy`, `links_termsOfService`, and `contact_email`. The reflection test gets its expected columns from the same implementation. Specify these columns from the output definition and test their values independently. [Account.jl:54](src/factory/Account.jl:54) · [operations.jl:204](test/operations.jl:204)

12. **The DataFrames compatibility range admits versions that cannot run `api`.** The project permits every DataFrames 1.x release. The installed DataFrames release notes confirm that table metadata arrived in 1.4, and every successful `api` call uses `metadata!`. An existing environment can satisfy the declared constraints and fail on an ordinary read. Set and test a lower bound that provides the metadata API. [Project.toml:16](Project.toml:16) · [Network.jl:712](src/Network.jl:712)

## Minor

1. **`resolve_pds` can report success without a usable PDS.** A document with an empty `serviceEndpoint` returned the empty string in my probe. The loop also accepts a service of any type with the matching ID suffix. Validate the service type and absolute HTTP(S) endpoint, continue past unusable entries, and raise a resolver error if none qualifies. [Network.jl:848](src/Network.jl:848)

2. **Several builders accept inputs their lexicons reject.** Probes accepted an empty search topic, a 65-grapheme hashtag, and a date-only `getUnreadCount.seenAt`. The definitions require a nonempty topic, at most 64 graphemes per hashtag, and a datetime for `seenAt`. The grouped-notifications cursor also lacks its 1,024-byte bound. Validate string elements and distinguish datetime-only parameters from search fields that permit a date. [Feed.jl:832](src/factory/Feed.jl:832) · [Notification.jl:91](src/factory/Notification.jl:91) · [Notification.jl:237](src/factory/Notification.jl:237)

3. **A malformed rate-limit header can replace the HTTP error with a Julia error.** A probe with `ratelimit-reset: NaN` returned `NaN` from the parser, and `sleep(NaN)` threw `ArgumentError`. Treat nonfinite header values as unusable and take the configured backoff. [Network.jl:183](src/Network.jl:183)

4. **A missing live input can abort unrelated captures and the entire smoke report.** Reading the shared setup shows it indexes recent replies, feeds, lists, and starter packs before applying the requested-method filter. The label lookup likewise returns `found[1]` when no qualifying label exists. One empty list can prevent even `resolveHandle` from being captured or tested. Resolve inputs only for dependent methods, report those failures, and continue with independent endpoints. Signed-in capture failures should also produce a failing exit status so an old fixture cannot look freshly captured. [fixture_requests.jl:136](scripts/fixture_requests.jl:136) · [fixture_requests.jl:176](scripts/fixture_requests.jl:176) · [capture_fixtures.jl:457](scripts/capture_fixtures.jl:457)

5. **Several model docstrings promise more than the definitions or dated probes establish.** `listRecords` promises chronological order for arbitrary collections, `searchActors` promises a particular set of indexed profile fields, and the search docs promise `hitsTotal` even though it is optional. The Atmosphere model says a missing view means an all-missing row, although a visible record can return associations alone. I compared the model text with the pinned definitions. Qualify these claims in both model and builder docs, and describe default page sizes as upper limits. [Repo.jl:67](src/types/Repo.jl:67) · [Actor.jl:85](src/types/Actor.jl:85) · [Feed.jl:388](src/types/Feed.jl:388) · [Unspecced.jl:396](src/types/Unspecced.jl:396)

6. **Several new helpers omit the plan’s required return declarations.** For example, `_assert_text` has a known return union, and `Base.showerror` returns `nothing`. Reading their definitions and neighboring helpers shows the same omission in several functions. Add the precise declarations and the required docstring sections where applicable. [Factory.jl:330](src/Factory.jl:330) · [Types.jl:322](src/Types.jl:322)

## Declined to judge

- Jetstream reconnection, silence detection, and the remaining recorder findings belong to plan 2. Task 1 explicitly permits the HTTP.jl timeout fallback.
- Gap filling and tracking edits to recovered posts belong to plan 2.
- MCP tools and their disclosure rules belong to plan 3.
- The README, Documenter site, and CI workflows belong to plan 4.
- Parsing CAR or blob contents is an explicit non-goal. Saving the bytes is covered above.
- Models for methods listed as excluded or unavailable fall outside the 91-method inventory. The note records the probe outcomes for the three previously unresolved methods.

## Assessment

**Ready to merge? No.** The branch can forward an app password to another origin, already contains identifiers the fixture policy requires it to scrub, and can delete a destination directory during a download. The passing suite on both Julia versions misses all three.

## What was done with each finding

Each fix has a test that failed before the fix and passes after it. After the fixes, all 3199 tests pass on Julia 1.13.5.

| Finding | Outcome | Test |
|---|---|---|
| Critical 1 | Fixed. A POST is never sent to another host, and a token goes only to the same scheme, host, and port. | "a POST that is redirected to another host is refused", "the scheme is part of a host" |
| Critical 2 | Fixed. The privacy test reads `%3A` as a colon, the capture script replaces `thumbnail` links and escaped DIDs, and the 12 links in the five fixtures are placeholders. Earlier commits still hold the three DIDs. | "the privacy check finds a DID inside a link", "no fixture holds private data" |
| Critical 3 | Fixed. The download writes a temporary file of a unique name, removes the temporary file on failure, and refuses a directory. | "a download never replaces a directory, and leaves no other file" |
| Important 1 | Fixed. Errors and retry warnings replace the app password, the tokens, and any JSON web token with `[redacted]`. | "an error and a retry warning never hold the app password or a token" |
| Important 2 | Fixed for one client, with a lock on the session. Two clients for one account still sign in twice. | "two tasks sign in once" |
| Important 3 | Fixed. Only a refusal of the refresh token (`400` or `401`) leads to a new sign-in. | "a refresh that the server cannot answer is raised, not a new sign-in" |
| Important 4 | Fixed. | "a time stamp with other digits or an offset out of range is missing" |
| Important 5 | Fixed. The pages stop when the `since` cursor comes back, and `next_cursor` is `nothing`. | "a feed read with since stops at the since cursor" |
| Important 6 | Fixed. | "a reply keeps the post it answers when the thread leaves that post out" |
| Important 7 | Fixed. A file name ends with a hash of the values as given when a value is not a DID and has a character other than a lowercase letter, a digit, `.`, or `-`. | "two different records never share a file name" |
| Important 8 | Not fixed. Option B gives each user credentials, the error names `load_client()`, and a repository read with `host = resolve_pds(...)` needs no token. A client without credentials still cannot call `describeServer`. | |
| Important 9 | Deferred as minor. The pacing floor is lost only when one address is set as both the public and the account host, and the shared lock slows requests to other hosts without breaking the pacing. | |
| Important 10 | Not fixed. Streaming needs a file that each retry starts over, inside the shared send loop, a larger change than one fix pass. A repository larger than the free memory still stops Julia. | |
| Important 11 | Fixed for `describeServer`, `notification.getPreferences`, and `getEmbedExternalView`, with the columns written out from the definitions. | "a nested object of a one-row answer becomes columns" |
| Important 12 | Fixed. The DataFrames compat starts at 1.4. | "the DataFrames compat starts at 1.4, the first release with table metadata" |
| Minor 1 to 6 | Deferred. | |
