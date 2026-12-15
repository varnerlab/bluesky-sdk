# BlueskySDK.jl Package Implementation Plan (plan 1 of 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the `BlueskySDK` package: the client, the network code, sign-in, and one endpoint model for each of the 91 covered Bluesky read methods, so that `api(client, model)` returns a `DataFrame`.

**Architecture:** The package follows `KalshiSDK.jl` (`/Users/jdv27/Desktop/julia_work/kalshi-api-sdk`) and `GdeltSDK.jl` (`/Users/jdv27/Desktop/julia_work/gdelt-api-sdk`, branch `feature/gdelt-sdk`). A model type holds one request, `build(...)` fills and checks the model, `url(...)` builds the address, and `api(...)` makes the request, follows the cursor when asked, and hands each page to a handler that returns a `DataFrame`. The tests run against an HTTP server on the local machine that serves saved Bluesky responses.

**Tech Stack:** Julia 1.10 or later; HTTP.jl 1, JSON.jl 0.21, DataFrames.jl; the standard libraries `Dates`, `TOML`, `Base64`, `SHA`, and `Test`.

**Spec:** `docs/superpowers/specs/2026-12-15-bluesky-sdk-design.md`. This plan covers stages 1 to 3 of the spec section "Order of work". Plan 2 adds the live feed, moves the recorder onto the package, and adds the gap filler; plan 3 builds the MCP server; plan 4 writes the README, the Documenter site, and CI. Each of those plans is written when its stage starts, because it uses the names that this plan produces.

## Global Constraints

- **Julia and the libraries.** The `[compat]` entries are `julia = "1.10"`, `HTTP = "1"`, and `JSON = "0.21"`, the versions of `kalshi-api-sdk` and `gdelt-api-sdk`.
- **UUID.** Run `julia -e 'using UUIDs; print(uuid4())'` once and paste the output into `Project.toml`. Never type a UUID by hand. Add each dependency with `Pkg.add`, which writes the UUID of the dependency.
- **No network in a test.** Only `scripts/capture_fixtures.jl`, `scripts/update_lexicons.jl`, `scripts/smoke.jl`, and `bin/check_feed.jl` call Bluesky or GitHub.
- **The credentials file.** The file `config/credentials.toml` holds the research account's app password. Never print the file, never read its values into a log or an error, and run `git diff --cached --name-only` before each commit to check that the file is not staged.
- **Sign-in.** A process signs in with `com.atproto.server.createSession` at most once in normal use. Bluesky allows each account 30 sign-ins per 5 minutes and 300 per day.
- **Pacing.** Before each request, the package waits until the host's interval has passed since the last request to that host in the Julia process: `0.2` seconds at `https://bsky.social`, `0.1` seconds at `https://public.api.bsky.app`, and `0.2` seconds at `https://bsky.network` and `https://plc.directory`.
- **Retries.** An HTTP `429` is retried after the time in its `ratelimit-reset` header (a Unix time in seconds), or after the next value of `retry_wait_seconds` when the header is missing; a wait longer than `300` seconds is not made, and the error is raised. An HTTP status of `500` or above and a transport failure are retried after `1`, `5`, and `15` seconds, then raised. Any other status is raised at once.
- **The current recorder.** The files `src/BlueskyRecorder.jl`, `bin/`, and `config/` change only as Task 1 says. The 141 recorder tests keep passing.
- **Fixtures.** A fixture is a real Bluesky response, captured by `scripts/capture_fixtures.jl`, with every list trimmed to its first 5 items, at most 20 KB, and scrubbed by the rules of Task 3. A fixture holds no made-up record. A fixture is named after its method, for example `test/fixtures/app.bsky.feed.getAuthorFeed.json`.
- **Models.** A model is named `MyBluesky<Group><Method>EndpointModel`, where `<Group>` is the third part of the method's name and `<Method>` is the fourth, each with a capital first letter: `app.bsky.feed.searchPosts` is `MyBlueskyFeedSearchPostsEndpointModel`, and `app.bsky.ageassurance.getConfig` is `MyBlueskyAgeassuranceGetConfigEndpointModel`. A model has one field for each parameter of its method's definition, with the parameter's exact name and in the definition's order, and no other field. A `string` parameter is `String`, an `integer` is `Int64`, a `boolean` is `Bool`, and an `array` is `Vector{String}`. A required parameter is typed directly; an optional one is `Union{Nothing,T}`. The definitions are in `bluesky-social/bsky` (`lexicons/app/bsky/...`) and `bluesky-social/atproto` (`lexicons/com/atproto/...`) on GitHub.
- **Code conventions.** Read `src/Recorder.jl`, `src/Utility.jl`, and the first 120 lines of `src/Types.jl` in `kalshi-api-sdk`, and `src/Factory.jl` and `src/Network.jl` in `gdelt-api-sdk`, before writing code, and match them:
  - a banner at the top of each file, and rulers around the types, the private methods, and the public methods;
  - a docstring on every type and function, with the signature, the purpose, `### Fields` or `### Arguments`, `### Returns`, and `### Throws` where the function throws;
  - a private helper starts with an underscore, and every function declares its return type;
  - explicit `if` blocks with the condition compared to `true` or `false`; no `x || return`, no `cond && action`, no ternary, no closure or `do` block where a named function reads as well;
  - a comment that ends in ` -` above each step, and a semicolon at the end of each statement.
- **Writing rules for docstrings and comments.** Use Bluesky's exact term (handle, DID, post, record, feed generator, starter pack). Name the thing at every mention; no "it", "this", "the above". Never start a sentence with a backticked name: write "The `build` method fills…", not "`build` fills…".
- **Commits.** One commit per task, on the branch `feature/bluesky-sdk`. Never push. End each commit message with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

Each line is pinned by a test in the task named at its end.

1. **A time stamp in an unusual form.** Bluesky writes `2026-12-08T14:59:20.346Z`, but an author's app can write `2024-03-12T12:59:07Z`, `2026-12-08T14:59:20.346812Z`, `2026-12-08T09:59:20-05:00`, or text that is not a time. A time column holds a `DateTime` in UTC, or `missing` for text that is not a time; the handler never throws. (Task 3)
2. **A cursor that comes back.** A page returns a cursor that an earlier page returned. The `api` method throws an `ErrorException` that names the model, rather than requesting the same pages without end, as `KalshiSDK.jl` does. (Task 3)
3. **An empty list.** A search with no hits, or an account with no bookmarks, returns a list with no items. The `api` method returns a `DataFrame` with zero rows and the handler's documented columns. (Tasks 4 and 6)
4. **A missing or blocked post.** A thread holds a deleted post (`notFoundPost`) or a blocked post (`blockedPost`), and `getPosts` returns fewer posts than it was asked for. The thread table has a row for each such item, with its `uri` and its `type`, and `missing` in the post columns; nothing throws. (Task 4)
5. **A wrong app password.** The account's host answers `createSession` with HTTP `401`. The `api` method throws a `BlueskyError` that says to check `config/credentials.toml`, and neither the error nor its printed text holds the app password. (Task 5)

## File Structure

| File | Responsibility |
|---|---|
| `Project.toml` | The name `BlueskySDK`, the UUID, the dependencies, `[compat]`, the `Test` target |
| `src/BlueskySDK.jl` | Imports, includes, exports; nothing else |
| `src/Types.jl` | The host constants, `BlueskyClient`, `BlueskySession`, `BlueskyError`, the abstract hierarchy |
| `src/types/Actor.jl`, `Feed.jl`, `Graph.jl`, `Notification.jl`, `Account.jl`, `Unspecced.jl`, `Label.jl`, `Identity.jl`, `Repo.jl`, `Sync.jl` | The endpoint models, one file for each abstract type, included by `src/Types.jl` |
| `src/Utility.jl` | `load_client`, the time parser, the flattening of nested JSON into columns, the reading of a token's expiry |
| `src/Factory.jl` | The shared `_assert_*` and `_*_value` helpers, the `BlueskyClient` keyword constructor, the query-string builder, and the one `url` method that every model uses |
| `src/factory/<Group>.jl` | The `build`, `_method`, `_host_kind`, and `_default_handler` methods of each model, one file for each file in `src/types/` |
| `src/Handler.jl` | The `process_*_response_dataframe` functions and their column constants |
| `src/Network.jl` | The pacing, the HTTP call with retries, sign-in and refresh, `api`, `download`, `resolve_pds` |
| `config/credentials-template.toml` | The empty form of `config/credentials.toml` |
| `test/runtests.jl` | Includes the other test files |
| `test/server.jl` | The local HTTP server, the fixture helpers, the fake sign-in |
| `test/recorder.jl` | The 141 current recorder tests, moved from `test/runtests.jl` unchanged |
| `test/client.jl`, `test/session.jl`, `test/feed.jl`, `test/actor.jl`, `test/signed_in.jl`, `test/graph.jl`, `test/atproto.jl`, `test/fixtures.jl`, `test/operations.jl` | The package tests |
| `test/fixtures/`, `test/lexicons/` | The saved Bluesky responses, and the copy of Bluesky's definitions |
| `scripts/capture_fixtures.jl`, `scripts/update_lexicons.jl`, `scripts/smoke.jl` | The three scripts that call Bluesky or GitHub |

---

### Task 1: The package, the client, the error, and the move to HTTP.jl 1

**Files:**
- Modify: `Project.toml`, `.gitignore`, `src/BlueskyRecorder.jl` (only `connect_feed`), `bin/check_feed.jl` (only its connection)
- Create: `src/BlueskySDK.jl`, `src/Types.jl`, `src/Factory.jl`, `config/credentials-template.toml`, `test/client.jl`, `test/recorder.jl`
- Modify: `test/runtests.jl` (its current content moves to `test/recorder.jl`)

**Interfaces:**
- Produces:
  - `const BLUESKY_PUBLIC_BASE_URL = "https://public.api.bsky.app"`, `const BLUESKY_ACCOUNT_BASE_URL = "https://bsky.social"`, `const BLUESKY_RELAY_BASE_URL = "https://bsky.network"`, `const BLUESKY_PLC_BASE_URL = "https://plc.directory"`, and `const BLUESKY_JETSTREAM_URL = "wss://jetstream.us-east.bsky.network"`.
  - `mutable struct BlueskySession` with the fields `did::String`, `handle::String`, `access_jwt::String`, `refresh_jwt::String`, `access_expires_unix::Float64`.
  - `mutable struct BlueskyClient` with the fields `public_base_url::String`, `account_base_url::String`, `relay_base_url::String`, `plc_base_url::String`, `jetstream_url::String`, `handle::Union{Nothing,String}`, `app_password::Union{Nothing,String}`, `session::Union{Nothing,BlueskySession}`, `sign_ins::Int64`, `user_agent::String`, `timeout_seconds::Float64`, `public_interval_seconds::Float64`, `account_interval_seconds::Float64`, `relay_interval_seconds::Float64`, `retry_wait_seconds::Vector{Float64}`.
  - `BlueskyClient(; public_base_url, account_base_url, relay_base_url, plc_base_url, jetstream_url` (each defaulting to its constant)`, handle = nothing, app_password = nothing, user_agent = "BlueskySDK.jl", timeout_seconds = 60.0, public_interval_seconds = 0.1, account_interval_seconds = 0.2, relay_interval_seconds = 0.2, retry_wait_seconds = [1.0, 5.0, 15.0])`. The constructor sets `session = nothing` and `sign_ins = 0`.
  - `struct BlueskyError <: Exception` with the fields `status::Union{Nothing,Int64}`, `error::String` (the error name that Bluesky sent, or `""`), `url::String`, `message::String`. The status is `nothing` for a transport failure.
  - `Base.show(io::IO, client::BlueskyClient)` and `Base.show(io::IO, session::BlueskySession)`, which never print the app password or a token.
  - `abstract type AbstractBlueskyEndpointModel end` and the ten abstract types of the spec section "The type hierarchy", with those exact names.

- [ ] **Step 1: Move the recorder tests.** Run `git mv test/runtests.jl test/recorder.jl`. Create `test/runtests.jl` that holds `using Test`, one `@testset "BlueskySDK"` block, and inside the block `include("recorder.jl")` and `include("client.jl")`.

- [ ] **Step 2: Write the failing test** in `test/client.jl`:

```julia
using BlueskySDK

@testset "the client" begin
    client = BlueskyClient();
    @test client.public_base_url == "https://public.api.bsky.app"
    @test client.account_base_url == "https://bsky.social"
    @test client.relay_base_url == "https://bsky.network"
    @test client.account_interval_seconds == 0.2
    @test client.public_interval_seconds == 0.1
    @test client.session === nothing
    @test client.sign_ins == 0
    @test_throws ArgumentError BlueskyClient(account_interval_seconds = 0.1)   # Bluesky's own hosts have a floor
    @test_throws ArgumentError BlueskyClient(public_interval_seconds = 0.05)
    @test_throws ArgumentError BlueskyClient(account_base_url = "https://bsky.social/", account_interval_seconds = 0.0)
    local_client = BlueskyClient(account_base_url = "http://127.0.0.1:8080", account_interval_seconds = 0.0);
    @test local_client.account_interval_seconds == 0.0                       # any other host takes any interval
    @test_throws ArgumentError BlueskyClient(timeout_seconds = 0.0)
    @test_throws ArgumentError BlueskyClient(retry_wait_seconds = [-1.0])
    secret = BlueskyClient(handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
    @test occursin("account.test", sprint(show, secret))
    @test occursin("abcd", sprint(show, secret)) == false
    @test sprint(showerror, BlueskyError(400, "InvalidRequest", "https://x/xrpc/m", "Bad")) == "BlueskyError: HTTP 400 InvalidRequest from https://x/xrpc/m: Bad"
    @test sprint(showerror, BlueskyError(404, "", "https://x/xrpc/m", "Not Found")) == "BlueskyError: HTTP 404 from https://x/xrpc/m: Not Found"
    @test sprint(showerror, BlueskyError(nothing, "", "https://x/xrpc/m", "connection refused")) == "BlueskyError: no response from https://x/xrpc/m: connection refused"
    @test AbstractBlueskyFeedEndpointModel <: AbstractBlueskyEndpointModel
    @test AbstractBlueskySyncEndpointModel <: AbstractBlueskyEndpointModel
end
```

- [ ] **Step 3: Run the test to verify that it fails.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: an error, because `Project.toml` does not yet name a package.

- [ ] **Step 4: Write `Project.toml`.** Set `name = "BlueskySDK"`, the UUID from `uuid4()`, `authors = ["Cornell MEng Prediction Markets Team"]`, and `version = "0.1.0"`. Remove HTTP.jl 2 and JSON.jl 1, then add `HTTP` at version 1, `JSON` at version 0.21, and `DataFrames`, `Dates`, `TOML`, `Base64`, and `SHA` with `Pkg.add`. Add `Test` under `[extras]` and `test = ["Test"]` under `[targets]`. Set `[compat]` as the Global Constraints say, and each other lower bound to the major version that `Pkg.status()` shows. Run `git rm --cached Manifest.toml` and add `/Manifest.toml` to `.gitignore`, as `kalshi-api-sdk` does.

- [ ] **Step 5: Move the recorder to HTTP.jl 1.** In `connect_feed` of `src/BlueskyRecorder.jl` and in the connection of `bin/check_feed.jl`, replace `subprotocols = ["xrpc.v1.json"]` with the header `"Sec-WebSocket-Protocol" => "xrpc.v1.json"` and replace `read_idle_timeout = 30` with `readtimeout = 30`. On 2026-12-15, HTTP.jl 1.11.1 received Jetstream post events with that header. If HTTP.jl 1 refuses `readtimeout` for a WebSocket, or the check of Step 8 shows the connection closing while events still arrive, leave the keyword out and say in the commit message that the silence timeout returns in plan 2, with the fix of Codex finding 10. Change nothing else in either file. If a recorder test fails only because JSON.jl 0.21 returns a `Dict` where JSON.jl 1 returned another `AbstractDict`, make the smallest change that restores the test, and list each change in the commit message.

- [ ] **Step 6: Write `src/Types.jl`, `src/Factory.jl`, `src/BlueskySDK.jl`, and `config/credentials-template.toml`.** The keyword constructor in `src/Factory.jl` throws `ArgumentError` for the cases in the test. The floor applies to an interval whose host, after `rstrip(url, '/')`, equals the matching constant. The template holds the `[Credentials]` table of the current `config/credentials.toml` with empty values, and its banner says to copy it to `config/credentials.toml`, as `conf/Configuration-template.toml` of `kalshi-api-sdk` says.

- [ ] **Step 7: Run the tests to verify that they pass.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: every test passes, with 141 passes from `test/recorder.jl`.

- [ ] **Step 8: Check the feed connection.** Run `julia --project=. --startup-file=no bin/check_feed.jl`. Expected: the summary reports received events and a resume, as on 2026-11-30.

- [ ] **Step 9: Commit.** `git add -A Project.toml .gitignore src bin test config/credentials-template.toml && git commit -m "Make the repository a package on HTTP.jl 1, and add the client and the error"`

---

### Task 2: The network code

**Files:**
- Create: `src/Network.jl`, `test/server.jl`
- Modify: `src/BlueskySDK.jl`, `test/client.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: `BlueskyClient`, `BlueskyError` from Task 1.
- Produces:
  - `_pace!(client::BlueskyClient, request_url::String)::Nothing`. The interval is the one of the client host that `request_url` starts with: `public_interval_seconds` for `public_base_url`, `relay_interval_seconds` for `relay_base_url` and `plc_base_url`, and `account_interval_seconds` for `account_base_url` and for any other host, such as an account's PDS. The time of the last request is in `const _LAST_REQUEST_TIME = Dict{String,Float64}()`, keyed by host and guarded by `const _PACE_LOCK = ReentrantLock()`.
  - `_http_get(client::BlueskyClient, request_url::String; headers::Vector{Pair{String,String}} = Pair{String,String}[])::Vector{UInt8}` and `_http_post(client::BlueskyClient, request_url::String, body::String; headers::Vector{Pair{String,String}} = Pair{String,String}[])::Vector{UInt8}`, which sends the body as `application/json`. Each paces, sends the `User-Agent` header and `readtimeout = client.timeout_seconds`, follows redirects, retries as the Global Constraints say, and throws `BlueskyError`. For an error body of the form `{"error": ..., "message": ...}`, the `error` and `message` fields come from that body; otherwise `message` holds the first 300 characters of the body, or of the rendered transport error.
  - In `test/server.jl`: `fixture(name::String)::Vector{UInt8}`, which reads `test/fixtures/<name>`; `start_server(respond::Function)::Tuple{HTTP.Server,String}`, where `respond(request::HTTP.Request)::HTTP.Response` and the second value is the base URL; `test_client(base_url::String; kwargs...)::BlueskyClient`, which sets every host to `base_url`, every interval to `0.0`, and `retry_wait_seconds = [0.0, 0.0, 0.0]`; and `xrpc_responder(; routes::Dict{String,Function} = Dict())::Function`, which answers `GET /xrpc/<method>` with the fixture `<method>.json` and `<method>.page2.json` when the query holds the `cursor` of `<method>.json`. Copy `free_port()` from `test/runtests.jl` of `kalshi-api-sdk`.

- [ ] **Step 1: Write the failing tests** in `test/client.jl`, each in its own `@testset`, with a `respond` function that counts its calls:
  - **"a 200 returns the body"**: `_http_get` returns `Vector{UInt8}("hello")`, and the request carried `User-Agent: BlueskySDK.jl`.
  - **"a 429 waits for ratelimit-reset"**: the server answers `429` with `ratelimit-reset` set to `ceil(Int, time()) + 2`, then `200`. The call returns the body, takes at least `1.0` seconds, and the server saw 2 requests.
  - **"a far ratelimit-reset is raised"**: the server answers `429` with `ratelimit-reset` set to `time() + 3600`. The call throws `BlueskyError` with `status == 429` after 1 request, at once.
  - **"a 500 is retried, then raised"**: the server always answers `503`; `BlueskyError` with `status == 503` after 4 requests.
  - **"a 400 is raised at once, with Bluesky's error name"**: the server answers `400` with `{"error":"InvalidRequest","message":"Params must have the property \"actor\""}`; `BlueskyError` with `status == 400`, `error == "InvalidRequest"`, and that message, after 1 request.
  - **"a transport failure has no status"**: a client whose hosts point to a free port with no server throws `BlueskyError` with `status === nothing` after 4 attempts.
  - **"requests to one host are paced"**: with `account_interval_seconds = 0.3`, three calls to the account host take at least `0.6` seconds; a second client with the same `account_base_url` shares the clock.
  - **"two hosts have two clocks"**: with `account_interval_seconds = 0.3` on one local server and `public_interval_seconds = 0.0` on a second local server, three calls to the public host take under `0.3` seconds right after a call to the account host.

- [ ] **Step 2: Run the tests to verify that they fail.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: `UndefVarError` for `_http_get`.

- [ ] **Step 3: Write `src/Network.jl` and `test/server.jl`** with the functions of the Interfaces block. Tell a transport failure from an HTTP status by the exception type of HTTP.jl (`HTTP.Exceptions.StatusError` against the others), never by a status of `0`, as `src/Network.jl` of `gdelt-api-sdk` does.

- [ ] **Step 4: Run the tests to verify that they pass.** Same command. Expected: every test passes.

- [ ] **Step 5: Commit.** `git commit -m "Add the paced HTTP call, with retries"`

---

### Task 3: The author feed, end to end, and the fixture rules

**Files:**
- Create: `src/types/Feed.jl`, `src/factory/Feed.jl`, `src/Handler.jl`, `src/Utility.jl`, `scripts/capture_fixtures.jl`, `test/feed.jl`, `test/fixtures.jl`, `test/fixtures/app.bsky.feed.getAuthorFeed.json`, `test/fixtures/app.bsky.feed.getAuthorFeed.page2.json`
- Modify: `src/Types.jl`, `src/Factory.jl`, `src/Network.jl`, `src/BlueskySDK.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces:
  - `MyBlueskyFeedGetAuthorFeedEndpointModel` with the fields `actor::String`, `limit`, `cursor`, `filter`, `includePins` (`Union{Nothing,T}` each).
  - For every model type `T`, these methods, which later tasks write for their own models: `_method(::Type{T})::String` (the method's name, such as `"app.bsky.feed.getAuthorFeed"`), `_host_kind(::Type{T})::Symbol` (`:public`, `:account`, or `:relay`), and `_default_handler(::Type{T})::Function`. A model is paginated when `hasfield(T, :cursor)` is `true`.
  - `build(model::Type{T}, data::NamedTuple)::T`, one method for each model.
  - `url(client::BlueskyClient, model::AbstractBlueskyEndpointModel; host::Union{Nothing,String} = nothing)::String`, one method in `src/Factory.jl` for every model: the host that `_host_kind` names (or `host`, when given), then `/xrpc/`, `_method(typeof(model))`, and `?` with `_query_string` of the model's fields in their order. Every Bluesky method builds its address this way, so one method replaces 91 copies; each model's docstring still states its address.
  - `api(client::BlueskyClient, model::AbstractBlueskyEndpointModel; handler::Function = _default_handler(typeof(model)), max_pages::Union{Nothing,Int64} = 1, host::Union{Nothing,String} = nothing)::DataFrame`. A handler is called as `handler(typeof(model), body::String)` and returns one page's table. The pages are joined with `vcat`. The table's metadata holds `"next_cursor"` (the cursor after the last page read, or `nothing`) and, under its own name, every other top-level key of the first page's response whose value is a string, a number, or a boolean, such as `"hitsTotal"` of `searchPosts`.
  - In `src/Factory.jl`: `_assert_keys`, `_required_value`, `_optional_value`, `_assert_one_of`, `_assert_between`, and `_assert_built`, copied from `src/Factory.jl` of `gdelt-api-sdk` with the error text naming Bluesky; `_assert_time(value::Union{Nothing,String}, field::String, name::String)`, which accepts `yyyy-mm-dd` or an ISO 8601 datetime with `Z` or an offset; and `_query_string(pairs::Vector{<:Pair})::String`, which leaves out `nothing`, writes `true` and `false` in lowercase, repeats the key for each element of a vector (`uris=a&uris=b`), and percent-encodes each value with `HTTP.escapeuri`.
  - In `src/Utility.jl`: `_bluesky_time(value)::Union{Missing,DateTime}`, which returns the time in UTC for the forms of Review Focus line 1 (a fraction longer than 3 digits is cut to milliseconds, an offset is subtracted), and `missing` for anything else; and `_flatten(object::AbstractDict, prefix::String, fields::Vector{String})::Dict{String,Any}`, which returns `prefix * "_" * field => value` for each field, with `missing` for an absent field.
  - In `src/Handler.jl`: `const BLUESKY_POST_COLUMNS::Vector{String}`, `const BLUESKY_FEED_COLUMNS::Vector{String}`, `process_posts_response_dataframe(T::Type, body::String)::DataFrame` (rows from the first array in the response whose items are `app.bsky.feed.defs#postView`), and `process_feed_response_dataframe(T::Type, body::String)::DataFrame` (rows from the `feed` array of `app.bsky.feed.defs#feedViewPost` items).
  - The post columns, in this order: `uri`, `cid`, the 12 fields of `app.bsky.actor.defs#profileViewBasic` prefixed `author_` (`author_did`, `author_handle`, `author_displayName`, `author_avatar`, `author_createdAt`, `author_pronouns`, `author_associated`, `author_labels`, `author_status`, `author_verification`, `author_viewer`, `author_debug`), the 10 fields of the `app.bsky.feed.post` record prefixed `record_` (`record_text`, `record_createdAt`, `record_langs`, `record_tags`, `record_facets`, `record_embed`, `record_reply`, `record_labels`, `record_entities`, `record_topic`), then `embed`, `replyCount`, `repostCount`, `likeCount`, `quoteCount`, `bookmarkCount`, `viewCount`, `indexedAt`, `editedAt`, `labels`, `threadgate`, `viewer`, `debug`. The time columns `author_createdAt`, `record_createdAt`, `indexedAt`, and `editedAt` hold `_bluesky_time` of the text. A nested value stays as JSON.jl parsed it.
  - The feed columns: the post columns, then `reply_root_uri`, `reply_parent_uri`, `reason`, `feedContext`, `reqId`.

- [ ] **Step 1: Write `scripts/capture_fixtures.jl`, with the getAuthorFeed capture only.** The script loads the client with `load_client()` once Task 5 exists; until then it uses `BlueskyClient()`. For each capture it requests the method, applies `_trim` and `_scrub`, writes the fixture with `JSON.print(io, value, 2)`, and prints the method and the file size. Capture `app.bsky.feed.getAuthorFeed` with `actor = "bsky.app"` and `limit = 3`, and its second page with the first page's cursor, as `app.bsky.feed.getAuthorFeed.json` and `.page2.json`.
  - `_trim(value)` cuts every array, at any depth, to its first 5 elements.
  - `_scrub(value)` replaces, consistently across one fixture, so the same input gets the same placeholder: every DID in any string (`did:plc:...` or `did:web:...`) with `did:plc:account` for the signed-in account and `did:plc:user<N>` for the others, numbered in order of first appearance; every value under the key `handle` with `account.test` or `user<N>.test`, with the `<N>` of the DID of the same object (or the next unused `<N>` when the object has no DID), except `handle.invalid`; every value under the keys `displayName`, `description`, `text`, `alt`, `title`, `pronouns`, and `website` with `"<key> <N>"`, numbered for each key in order of appearance; every value under the keys `avatar`, `banner`, `thumb`, `fullsize`, and `playlist` with `"https://cdn.example.test/<key>/<N>"`; every value under the key `email`, and every other string that looks like an email address, with `account@example.test`; and every string that starts with `eyJ` and holds two dots with `token`.
- [ ] **Step 2: Run the capture.** Run `julia --project=. --startup-file=no scripts/capture_fixtures.jl`. Expected: two fixtures, each under 20 KB.
- [ ] **Step 3: Write the failing tests.** In `test/fixtures.jl`, one `@testset "no fixture holds private data"` that walks every `test/fixtures/*.json` file and checks: every DID in any string matches `^did:plc:(account|user\d+)$`; every value under `handle` matches `^(account|user\d+)\.test$` or equals `handle.invalid`; no string is an email address (matches `^[^@\s/]+@[^@\s/]+\.[A-Za-z]{2,}$`) other than `account@example.test`; no string starts with `eyJ`. In `test/feed.jl`:
  - **"build checks the data"**: `build(MyBlueskyFeedGetAuthorFeedEndpointModel, (actor = "bsky.app", limit = 3))` succeeds; an unknown key, a missing `actor`, `limit = 101`, `limit = 0`, `limit = "3"`, and `filter = "posts_with_everything"` each throw `ArgumentError` whose message names the model and the key, and for `filter` the six accepted values.
  - **"url"**: `url(client, model)` with `limit = 3` and `includePins = true` equals `"<public host>/xrpc/app.bsky.feed.getAuthorFeed?actor=bsky.app&limit=3&includePins=true"`; with `host = "https://example.test"` the address starts with that host.
  - **"the query string"**: `_query_string(["q" => "\"federal reserve\" café:x", "uris" => ["at://a", "at://b"], "since" => nothing])` equals `"q=%22federal%20reserve%22%20caf%C3%A9%3Ax&uris=at%3A%2F%2Fa&uris=at%3A%2F%2Fb"`.
  - **"one page"**: `api` against `xrpc_responder()` returns 3 rows, `names(table) == BLUESKY_FEED_COLUMNS`, `eltype` of the `indexedAt` column is `Union{Missing,DateTime}`, and `metadata(table, "next_cursor")` equals the cursor of the fixture.
  - **"two pages"**: with `max_pages = 2`, 6 rows and `metadata(table, "next_cursor")` equal to the cursor of the second fixture; with `max_pages = nothing`, against a route that serves the second page without its `cursor` key, 6 rows and `metadata(table, "next_cursor") === nothing`.
  - **"a repeated cursor"**: a responder that always returns the first page; `api(...; max_pages = nothing)` throws `ErrorException` whose message names the model. (Review Focus 2)
  - **"time stamps"**: `_bluesky_time` gives `DateTime(2026,12,8,14,59,20,346)` for `"2026-12-08T14:59:20.346Z"` and `"2026-12-08T14:59:20.346812Z"`, `DateTime(2024,3,12,12,59,7)` for `"2024-03-12T12:59:07Z"`, `DateTime(2026,12,8,14,59,20)` for `"2026-12-08T09:59:20-05:00"`, and `missing` for `"yesterday"`, `""`, and `nothing`. (Review Focus 1)
- [ ] **Step 4: Run the tests to verify that they fail.** Expected: `UndefVarError` for the model.
- [ ] **Step 5: Write the model, its `build`, `_method`, `_host_kind`, and `_default_handler` methods, the `url` method, the helpers, the two handlers, and `api`.** Detect a repeated cursor with a `Set{String}` of the cursors seen, as `src/Network.jl` of `kalshi-api-sdk` does.
- [ ] **Step 6: Run the tests to verify that they pass.**
- [ ] **Step 7: Commit.** `git commit -m "Add the author feed model, with build, url, api, and the fixture rules"`

---

### Task 4: The other public models of the actor and feed groups

**Files:**
- Create: `src/types/Actor.jl`, `src/factory/Actor.jl`, `test/actor.jl`, one fixture for each model
- Modify: `src/types/Feed.jl`, `src/factory/Feed.jl`, `src/Handler.jl`, `src/Types.jl`, `src/Factory.jl`, `src/BlueskySDK.jl`, `scripts/capture_fixtures.jl`, `test/feed.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Task 3.
- Produces the 21 models of this table, each with host `:public`, and these handlers with their column constants: `process_actors_response_dataframe` with `BLUESKY_ACTOR_COLUMNS` (the fields of `app.bsky.actor.defs#profileViewDetailed` in this order: `did`, `handle`, `displayName`, `description`, `pronouns`, `website`, `avatar`, `banner`, `followersCount`, `followsCount`, `postsCount`, `createdAt`, `indexedAt`, `associated`, `joinedViaStarterPack`, `labels`, `links`, `pinnedPost`, `status`, `verification`, `viewer`, `debug`; a row from a `profileView` or `profileViewBasic` holds `missing` in the fields it lacks); `process_thread_response_dataframe` with `BLUESKY_THREAD_COLUMNS` (`depth`, `parent_uri`, `type`, then the post columns); `process_feed_generators_response_dataframe`; `process_likes_response_dataframe`; and `process_object_response_dataframe`, which returns one row whose columns are the top-level fields of the method's output definition, each object-valued field flattened one level with `_flatten`, in the order of the definition, from `_columns(::Type{T})::Vector{String}` that each model using this handler defines.

| Method | Handler |
|---|---|
| `app.bsky.actor.getProfile`, `getProfiles`, `getSuggestions`, `searchActors`, `searchActorsTypeahead` | actors |
| `app.bsky.feed.getRepostedBy` | actors |
| `app.bsky.feed.getActorLikes`, `getFeed`, `getListFeed` | feed (Task 3) |
| `app.bsky.feed.getPosts`, `getQuotes`, `getPostVersions` | posts (Task 3) |
| `app.bsky.feed.getPostThread` | thread |
| `app.bsky.feed.getActorFeeds`, `getFeedGenerator`, `getFeedGenerators`, `getSuggestedFeeds` | feed generators |
| `app.bsky.feed.getLikes` | likes |
| `app.bsky.ageassurance.getConfig`, `getState`; `app.bsky.embed.getEmbedExternalView` | object |

The thread handler walks the nested `thread` of `getPostThread`: the anchor post has depth `0`, each `parent` has a depth one lower than its child, and each item of `replies` has a depth one higher than its parent. The `type` column holds `"post"` for `app.bsky.feed.defs#threadViewPost`, `"notFound"` for `#notFoundPost`, and `"blocked"` for `#blockedPost`.

- [ ] **Step 1: Capture one fixture for each model**, adding each capture to `scripts/capture_fixtures.jl`. Take the inputs from earlier captures: the actor `bsky.app`, the first post of `app.bsky.feed.getAuthorFeed` for the post methods, Bluesky's "Discover" feed generator (`at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot`) for the feed methods, and a list from `app.bsky.graph.getLists` of `bsky.app` for `getListFeed`. For `ageassurance.getState`, use `countryCode = "US"`. Capture `getPostThread` of a post with replies, and capture `getPosts` with one address of a deleted post (a made-up record key under the DID of `bsky.app`) among three real ones. If a method answers HTTP `401` at the public host with valid parameters, set its `_host_kind` to `:account`, capture it after Task 5, and say so in the commit message.
- [ ] **Step 2: Write the failing tests**, table-driven over the table, in `test/actor.jl` and `test/feed.jl`: `build` accepts the fields of the method's definition and refuses an unknown key and a missing required key; `url` starts with `<public host>/xrpc/<method>?`; `api` returns as many rows as the fixture's list holds (one for the object handler), and `names(table)` equals the handler's constant. Also:
  - **"a thread with missing and blocked posts"**: in a copy of the thread fixture where the test replaces one reply with `{"$type": "app.bsky.feed.defs#notFoundPost", "uri": "at://did:plc:user9/app.bsky.feed.post/x", "notFound": true}` and another with a `#blockedPost`, the table has a row of `type == "notFound"` with that `uri` and `missing` in `record_text`, and a row of `type == "blocked"`. (Review Focus 4)
  - **"getPosts returns fewer posts"**: the `getPosts` fixture gives 3 rows for 4 addresses, and nothing throws. (Review Focus 4)
  - **"an empty list"**: `process_actors_response_dataframe` of `{"actors": []}` has 0 rows and `names == BLUESKY_ACTOR_COLUMNS`; the same for the posts, feed, feed generators, and likes handlers. (Review Focus 3)
- [ ] **Step 3: Run the tests to verify that they fail.**
- [ ] **Step 4: Write the models, their methods, and the handlers.**
- [ ] **Step 5: Run the tests to verify that they pass.**
- [ ] **Step 6: Commit.** `git commit -m "Add the public models of the actor and feed groups"`

---

### Task 5: Sign-in and the session

**Files:**
- Create: `test/session.jl`
- Modify: `src/Utility.jl`, `src/Network.jl`, `src/BlueskySDK.jl`, `test/server.jl`, `test/runtests.jl`, `scripts/capture_fixtures.jl`

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces:
  - `load_client(path::AbstractString = joinpath("config", "credentials.toml"); section::AbstractString = "Credentials")::BlueskyClient`. The function reads `base_url`, `handle`, and `app_password`, and sets `account_base_url` to `base_url`. A missing file throws `ArgumentError` that names the path and says to copy `config/credentials-template.toml`; a missing section or an empty `handle` or `app_password` throws `ArgumentError` that names the key and never the value. The function sends no request.
  - `_token_expiry(jwt::String)::Float64`: the `exp` claim of the token's payload, read with `Base64.base64decode` after the URL-safe characters are replaced and the padding added.
  - `_session!(client::BlueskyClient; force_refresh::Bool = false)::BlueskySession`. With no session, the function signs in with `POST <account host>/xrpc/com.atproto.server.createSession` and the body `{"identifier": handle, "password": app_password}`, and adds `1` to `client.sign_ins`. With a session whose access token expires within `300` seconds, or with `force_refresh = true`, the function calls `POST /xrpc/com.atproto.server.refreshSession` with the refresh token. When the refresh answers an error, the function signs in again. A client without a handle throws `ArgumentError` with the message `"This method needs sign-in. Make the client with load_client(), which reads config/credentials.toml."`, before any request.
  - Inside `api`, a model whose `_host_kind` is `:account` sends `Authorization: Bearer <access token>`. The token goes only to `client.account_base_url`: when the `host` argument names another address, the request carries no `Authorization` header, so that a token never reaches a server the account did not sign in to. When the answer is an error named `ExpiredToken` or `InvalidToken`, `api` calls `_session!(client; force_refresh = true)` once and repeats the request once.
  - A `401` from `createSession` throws `BlueskyError` with `status == 401` and the message `"Bluesky refused the handle and app password. Check config/credentials.toml."`.
  - In `test/server.jl`: `fake_session_routes(; lifetime_seconds = 7200.0)::Dict{String,Function}`, which answers `createSession` and `refreshSession` with tokens of the form `"eyJ" * <base64url header> * "." * <base64url {"exp": time() + lifetime_seconds}> * ".sig"` and counts the calls.

- [ ] **Step 1: Write the failing tests** in `test/session.jl`:
  - **"load_client reads the file"**: a temporary credentials file gives a client with that handle and `account_base_url`, `client.session === nothing`, and `client.sign_ins == 0`; a file with `app_password = ""` throws `ArgumentError` whose message holds `app_password`; a missing file throws `ArgumentError` whose message holds `credentials-template.toml`.
  - **"sign in once"**: with `fake_session_routes()` and a test-only model type defined in `test/session.jl` (with its own `_method`, `_host_kind` returning `:account`, and `_default_handler`), three `api` calls send one `createSession`, and each request carries `Authorization: Bearer eyJ...`.
  - **"refresh before expiry"**: with `lifetime_seconds = 100.0`, the second call sends `refreshSession`, not `createSession`.
  - **"refresh after an expired token"**: the data route answers `400 {"error":"ExpiredToken"}` once, then `200`; the call succeeds after one `refreshSession` and two data requests.
  - **"a failed refresh signs in again"**: with `lifetime_seconds = 100.0`, `refreshSession` answers `400`; the call signs in again, and `client.sign_ins == 2`.
  - **"a wrong app password"**: `createSession` answers `401 {"error":"AuthenticationRequired","message":"Invalid identifier or password"}`; `api` throws `BlueskyError` with `status == 401`, and neither `sprint(showerror, error)` nor `sprint(show, client)` holds the app password. (Review Focus 5)
  - **"no handle"**: `api(BlueskyClient(), <the test-only account model>)` throws `ArgumentError` with the message of the Interfaces block, and the server saw no request.
- [ ] **Step 2: Run the tests to verify that they fail.**
- [ ] **Step 3: Write the functions of the Interfaces block**, and switch `scripts/capture_fixtures.jl` to `load_client()`.
- [ ] **Step 4: Run the tests to verify that they pass.**
- [ ] **Step 5: Commit.** `git commit -m "Sign in with an app password, and refresh the session"`

---

### Task 6: The models that need sign-in

**Files:**
- Create: `src/types/Notification.jl`, `src/types/Account.jl`, `src/types/Graph.jl`, `src/types/Unspecced.jl`, and their factory files, `test/signed_in.jl`, one fixture for each model
- Modify: `src/types/Actor.jl`, `src/types/Feed.jl`, and their factory files, `src/Handler.jl`, `src/BlueskySDK.jl`, `scripts/capture_fixtures.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Tasks 3 to 5.
- Produces the 21 models of this table, each with host `:account`, and the handlers `process_lists_response_dataframe`, `process_notifications_response_dataframe`, `process_bookmarks_response_dataframe`, and `process_drafts_response_dataframe`, each with a column constant from the definition of its item shape.

| Method | Handler |
|---|---|
| `app.bsky.feed.searchPosts`, `searchPostsV2` | posts (Task 3) |
| `app.bsky.feed.getTimeline` | feed (Task 3) |
| `app.bsky.actor.getPreferences`; `app.bsky.notification.getPreferences`, `getUnreadCount`; `app.bsky.unspecced.getAgeAssuranceState`; `com.atproto.server.checkAccountStatus`, `describeServer`, `getSession` | object (Task 4) |
| `app.bsky.graph.getBlocks`, `getMutes`; `app.bsky.notification.listActivitySubscriptions`; `app.bsky.unspecced.getSuggestedOnboardingUsers`, `getSuggestedUsers` | actors (Task 4) |
| `app.bsky.graph.getListBlocks`, `getListMutes` | lists |
| `app.bsky.notification.listNotifications`, `getGroupedNotifications` | notifications |
| `app.bsky.bookmark.getBookmarks` | bookmarks |
| `app.bsky.draft.getDrafts` | drafts |

The three `com.atproto.server` models are `<: AbstractBlueskyAccountEndpointModel`, as the spec's type hierarchy says.

- [ ] **Step 1: Capture one fixture for each model**, signed in. Capture `searchPosts` with `q = "inflation"`, `since = "2026-12-08T14:00:00Z"`, `until = "2026-12-08T15:00:00Z"`, and `limit = 5`, and `searchPostsV2` with `query = "inflation"` and `limit = 5`. A list that the research account leaves empty is captured empty; do not act with the account to fill it.
- [ ] **Step 2: Write the failing tests** in `test/signed_in.jl`, table-driven as in Task 4, against `xrpc_responder(routes = fake_session_routes())`, and also:
  - **"a signed-in model sends the token"**: every request of these models carries `Authorization: Bearer eyJ...`; a request of a Task 4 model carries no `Authorization` header.
  - **"search keeps hitsTotal"**: `metadata(api(client, searchPosts model), "hitsTotal")` equals the fixture's `hitsTotal`.
  - **"search times"**: `build` of `searchPosts` accepts `since = "2026-12-08"` and `since = "2026-12-08T14:00:00Z"`, and refuses `since = "last week"` with an `ArgumentError` that names `since`.
  - **"an empty list"**: the notifications, lists, bookmarks, and drafts handlers return 0 rows with their column constants for a response whose list is empty. (Review Focus 3)
- [ ] **Step 3: Run the tests to verify that they fail.**
- [ ] **Step 4: Write the models, their methods, and the handlers.**
- [ ] **Step 5: Run the tests to verify that they pass.**
- [ ] **Step 6: Commit.** `git commit -m "Add the models that need sign-in, with keyword search"`

---

### Task 7: The other public models

**Files:**
- Create: `src/types/Label.jl`, `src/factory/Label.jl`, `test/graph.jl`, one fixture for each model
- Modify: `src/types/Graph.jl`, `src/types/Unspecced.jl`, and their factory files (from Task 6), `src/Handler.jl`, `src/BlueskySDK.jl`, `scripts/capture_fixtures.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Tasks 3, 4, and 6.
- Produces the 29 models of this table, each with host `:public`, and the handlers `process_list_items_response_dataframe`, `process_starter_packs_response_dataframe`, `process_trends_response_dataframe`, `process_labelers_response_dataframe`, and `process_list_response_dataframe` (the rows of the one array in the response, each item flattened one level with `_flatten`, with columns from `_columns(::Type{T})`; an array of strings gives one column named by `_columns`).

| Method | Handler |
|---|---|
| `app.bsky.graph.getFollowers`, `getFollows`, `getKnownFollowers`, `getSuggestedFollowsByActor` | actors (Task 4) |
| `app.bsky.unspecced.getSuggestedUsersForDiscover`, `getSuggestedUsersForExplore`, `getSuggestedUsersForSeeMore` | actors (Task 4) |
| `app.bsky.graph.getLists`, `getListsWithMembership` | lists (Task 6) |
| `app.bsky.graph.getList` | list items |
| `app.bsky.graph.getActorStarterPacks`, `getStarterPack`, `getStarterPacks`, `getStarterPacksWithMembership`, `searchStarterPacks`, `searchStarterPacksV2`; `app.bsky.unspecced.getOnboardingSuggestedStarterPacks`, `getSuggestedStarterPacks` | starter packs |
| `app.bsky.unspecced.getPopularFeedGenerators`, `getSuggestedFeeds` | feed generators (Task 4) |
| `app.bsky.unspecced.getPostThreadV2`, `getPostThreadOtherV2` | thread (Task 4); the depth comes from each item's `depth` |
| `app.bsky.unspecced.getTrends`, `getTrendingTopics` | trends |
| `app.bsky.labeler.getServices` | labelers |
| `app.bsky.graph.getRelationships`; `app.bsky.unspecced.getTaggedSuggestions` | list |
| `app.bsky.unspecced.getConfig`, `getAtmosphereRecordView` | object (Task 4) |

For `getListsWithMembership` and `getStarterPacksWithMembership`, each row is the item's `list` or `starterPack`, and the table adds the column `listItem_uri`, the address of the actor's membership, or `missing`. For `getTrendingTopics`, the trends table has the column `group`, which holds `"topics"` or `"suggested"`, the name of the array the row came from.

- [ ] **Step 1: Capture one fixture for each model**, with inputs from earlier captures, and with the same rule for a method that answers `401` as in Task 4, Step 1.
- [ ] **Step 2: Write the failing tests** in `test/graph.jl`, table-driven as in Task 4, and an empty-list test for each new handler.
- [ ] **Step 3: Run the tests to verify that they fail.**
- [ ] **Step 4: Write the models, their methods, and the handlers.**
- [ ] **Step 5: Run the tests to verify that they pass.**
- [ ] **Step 6: Commit.** `git commit -m "Add the public models of the graph, unspecced, and labeler groups"`

---

### Task 8: The com.atproto models, the relay, and the download verb

**Files:**
- Create: `src/types/Identity.jl`, `src/types/Repo.jl`, `src/types/Sync.jl`, their factory files, `test/atproto.jl`, one fixture for each model that returns JSON, `docs/superpowers/notes/2026-12-15-not-covered.md`
- Modify: `src/types/Label.jl`, `src/factory/Label.jl`, `src/Handler.jl`, `src/Network.jl`, `src/BlueskySDK.jl`, `scripts/capture_fixtures.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Tasks 3 to 7.
- Produces the 19 models of this table; `process_labels_response_dataframe`, `process_records_response_dataframe` (one row for each record, with the columns `uri`, `cid`, and `value`, the record as Bluesky returned it, kept nested because its fields depend on the record's type), `process_repos_response_dataframe`, and `process_hosts_response_dataframe`; and:
  - `resolve_pds(client::BlueskyClient, actor::String)::String`. For a handle, the function first resolves the DID with `com.atproto.identity.resolveHandle` at the public host. For a `did:plc:` DID, the function reads `<plc host>/<did>`; for a `did:web:` DID, `https://<domain>/.well-known/did.json`. The function returns the `serviceEndpoint` of the service whose `id` ends in `#atproto_pds`, and throws `BlueskyError` when the document has none.
  - `Base.download(client::BlueskyClient, model::T, directory::AbstractString; host::Union{Nothing,String} = nothing)::String` for the five binary models. The function saves the response body under a name made from the method and the fields, such as `com.atproto.sync.getRepo_<did with : replaced by _>.car` (`.bin` for `getBlob`), and returns the path. The `api` method throws `ArgumentError` for these five models, with the message `"<model> returns a binary file. Use download(client, model, directory)."`.

| Method | Host | Handler |
|---|---|---|
| `com.atproto.identity.resolveHandle` | `:public` | object |
| `com.atproto.label.queryLabels` | `:public` | labels |
| `com.atproto.repo.getRecord` | `:public` | records |
| `com.atproto.repo.describeRepo` | `:account` | object |
| `com.atproto.repo.listRecords` | `:account` | records |
| `com.atproto.repo.listMissingBlobs` | `:account` | list |
| `com.atproto.sync.getHead`, `getLatestCommit`, `getRepoStatus` | `:account` | object |
| `com.atproto.sync.listBlobs` | `:account` | list (one column, `cid`) |
| `com.atproto.sync.listRepos` | `:account` | repos |
| `com.atproto.sync.getBlob`, `getBlocks`, `getCheckout`, `getRecord`, `getRepo` | `:account` | binary: `download` only |
| `com.atproto.sync.listHosts` | `:relay` | hosts |
| `com.atproto.sync.getHostStatus` | `:relay` | object |
| `com.atproto.sync.listReposByCollection` | `:relay` | repos |

- [ ] **Step 1: Settle where each repository method reads another account's repository.** For each `:account` method of this table, request the method for the repository of `bsky.app` twice: at the account's host with sign-in, and at `resolve_pds(client, "bsky.app")` without sign-in. For `getRepo` and `getCheckout`, which return a whole repository, use the research account's repository instead. Write both answers in the method's docstring, with the date. If only the second request succeeds, the docstring says to pass `host = resolve_pds(client, actor)`.
- [ ] **Step 2: Settle the three unresolved methods.** Request `com.atproto.identity.resolveDid`, `com.atproto.identity.resolveIdentity`, and `com.atproto.lexicon.resolveLexicon` at the public host, at the account's host with sign-in, and at `resolve_pds(client, client.handle)` without sign-in. A method that answers `200` at one of the three hosts, or an error that names a missing parameter, gets a model in this task, `<: AbstractBlueskyIdentityEndpointModel`, with the object handler and the host kind of the first host that answered (`:public` or `:account`). When only the PDS answered, the model's host kind is `:account` and its docstring says to pass `host = resolve_pds(client, actor)`. Write the result for each method, with the address and the answer, in `docs/superpowers/notes/2026-12-15-not-covered.md`, after the 27 methods of the spec subsection "Not covered", which that file lists with their answers of 2026-12-15. Plan 4 copies the list into the README.
- [ ] **Step 3: Capture one fixture for each JSON model.** For the binary models, capture nothing: the tests serve a few bytes.
- [ ] **Step 4: Write the failing tests** in `test/atproto.jl`, table-driven as in Task 4, and also:
  - **"resolve_pds"**: a local server that answers `resolveHandle` with `{"did":"did:plc:user1"}` and `/did:plc:user1` with a DID document whose `service` holds `{"id":"#atproto_pds","type":"AtprotoPersonalDataServer","serviceEndpoint":"https://pds.example.test"}` gives `"https://pds.example.test"` for the handle `user1.test`; a document without that service throws `BlueskyError`.
  - **"download saves the bytes"**: a server that answers `getRepo` with the bytes `0x01 0x02 0x03` gives a path in a temporary directory whose content is those bytes; `api` of the same model throws `ArgumentError` whose message holds `download(client, model, directory)`.
  - **"the host argument"**: `url(client, model; host = "https://pds.example.test")` starts with that host for a `:account` model, and `api` of a `:account` model with `host` set to a second local server sends no `Authorization` header to that server.
- [ ] **Step 5: Run the tests to verify that they fail.**
- [ ] **Step 6: Write the models, their methods, the handlers, `resolve_pds`, and `download`.**
- [ ] **Step 7: Run the tests to verify that they pass.**
- [ ] **Step 8: Commit.** `git commit -m "Add the com.atproto models, the relay, and the download verb"`

---

### Task 9: Every model, checked by reflection and against Bluesky's definitions, and the smoke script

**Files:**
- Create: `scripts/update_lexicons.jl`, `test/lexicons/` (one file for each covered method), `test/operations.jl`, `scripts/smoke.jl`
- Modify: `test/runtests.jl`, `src/BlueskySDK.jl`

**Interfaces:**
- Consumes: every model of Tasks 3 to 8, and `const FIXTURE_OF = Dict{Type,String}`, which `test/operations.jl` defines with one entry for each model that returns JSON.

- [ ] **Step 1: Write `scripts/update_lexicons.jl` and run it.** For each model, the script downloads the definition of `_method(T)` from `https://raw.githubusercontent.com/bluesky-social/bsky/main/lexicons/<path>.json` for an `app.bsky` method, or from `bluesky-social/atproto` for a `com.atproto` method, where `<path>` is the method's name with each `.` replaced by `/`, and saves it as `test/lexicons/<method>.json`.
- [ ] **Step 2: Write the tests** in `test/operations.jl`. Find every exported concrete type `<: AbstractBlueskyEndpointModel` with `names(BlueskySDK)`, as `ENDPOINT_TYPES` in `test/runtests.jl` of `kalshi-api-sdk` does. For each type, check:
  - the type has a docstring of at least 3 lines, found with `Docs.doc`, and the docstring holds `### Fields` and `### Constructors`;
  - a `build` method, `_method`, `_host_kind`, and `_default_handler` exist for the type, found with `hasmethod`;
  - the name is the one the Global Constraints rule makes from `_method(T)`;
  - the definition `test/lexicons/<_method(T)>.json` exists, its `defs.main.type` is `"query"`, and the type's field names, as a set, equal the definition's parameter names (JSON.jl 0.21 does not keep the order of keys); a field is typed directly exactly when the definition lists the parameter as required; and each field's type follows the rule of the Global Constraints;
  - for a model that returns JSON, `FIXTURE_OF` has the type, the fixture file exists and is at most 20 KB, and `api` against `xrpc_responder` returns a `DataFrame` whose names equal the default handler's columns.

  Also check that the number of types is at least 91, that no two types share a name, and that every export of `BlueskySDK` has a docstring.
- [ ] **Step 3: Run the tests.** A model that fails a check is a gap in an earlier task: fix the model, not the check.
- [ ] **Step 4: Write `scripts/smoke.jl`.** The script loads the client with `load_client()`, builds one model of every endpoint type with the arguments of that type's fixture capture, calls `api` against Bluesky (or `download` into a temporary directory for a binary model), and prints one line for each endpoint: the model name, the number of rows and columns or the file size, or the error. The script exits with the status `1` when an endpoint returns an error.
- [ ] **Step 5: Run the smoke script once**, with `julia --project=. --startup-file=no scripts/smoke.jl`. Expected: no error line, and one sign-in. Fix what the run finds, and add a test for each fix.
- [ ] **Step 6: Run the whole test suite.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: every test passes, with the 141 recorder tests among them.
- [ ] **Step 7: Commit.** `git commit -m "Check every endpoint model by reflection and against Bluesky's definitions, and add the smoke script"`
