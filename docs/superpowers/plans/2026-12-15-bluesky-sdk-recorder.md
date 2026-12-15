# BlueskySDK.jl Live Feed, Recorder, and Gap Filler Implementation Plan (plan 2 of 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the Jetstream live feed to `BlueskySDK`, move the recorder onto the package with the 24 Codex fixes, and add the gap filler, which recovers missed posts through keyword search.

**Architecture:** The file `src/Streaming.jl` holds `BlueskyStream`, in the form of `KalshiStream` (`/Users/jdv27/Desktop/julia_work/kalshi-api-sdk/src/Streaming.jl`): a background task connects to Jetstream, hands each message to callbacks, resumes from the last event whose callbacks returned, and reconnects with a growing wait. The recorder takes the form of the GDELT recorder (`/Users/jdv27/Desktop/julia_work/gdelt-api-sdk`, branch `feature/gdelt-sdk`): the files `src/Filter.jl`, `src/Storage.jl`, `src/Recorder.jl`, and `src/Watchdog.jl`, a `BlueskyRecorder` type, and `record!`, which runs a stream and saves posts from its callbacks. The file `src/Backfill.jl` searches each keyword over whole UTC hours through `api(...)`, applies the recorder's matching, and saves the matching posts in `data/backfill/`. The tests run against a fake Jetstream server and the local HTTP server of plan 1.

**Tech Stack:** Julia 1.10 or later; HTTP.jl 1 (the WebSocket client, and the WebSocket server of the tests), JSON.jl 0.21, DataFrames.jl; the standard libraries `Dates`, `SHA`, `TOML`, `FileWatching`, and `Test`.

**Spec:** `docs/superpowers/specs/2026-12-15-bluesky-sdk-design.md`: the sections "The live feed", "The recorder", and "The gap filler", the bullets "The recorder" and "The gap filler" of the section "Tests", and stages 4 and 5 of the section "Order of work". The Codex findings are numbered 1 to 24 in `docs/superpowers/reviews/2026-12-15-codex-review.md`. Precedent: `docs/superpowers/plans/2026-12-12-gdelt-recorder-on-package.md` in `gdelt-api-sdk`, and the current GDELT files that this plan names, which went further than that plan.

## Facts checked on 2026-12-15

- **The messages.** Jetstream's definition of the stream is `lexicons/network/bsky/jetstream/subscribeEvents.json` in the GitHub repository `bluesky-social/jetstream`. Each event arrives as `{"$type": "message", "payload": {...}}`. The payload's `$type` is `network.bsky.jetstream.subscribeEvents#commit` (fields `cid`, `collection`, `did`, `operation`, `record`, `rev`, `rkey`, `seq`, `time`, `witnessedAt`), `#identity`, `#account`, `#sync`, or `#info`. An `#info` payload holds `name` and `message`, and no `seq`. An error arrives as `{"$type": "error", "error": ..., "message": ...}`; the definition names the error `ConsumerTooSlow`.
- **The position.** The `seq` of an event is a counter (`28820544131` on 2026-12-15), not a time. A cursor is inclusive: Jetstream replays from the event whose `seq` equals the cursor.
- **A refused resume.** A cursor that Jetstream does not resume from (`1`, `-5`, `abc`, and a position 120 million events back were tried) gets HTTP `400` at the handshake. HTTP.jl 1.11.1 throws an `HTTP.Exceptions.RequestError` whose `request.response.status` is `400`. The definition says that `CursorTooOld` arrives this way only, never as a message.

## Global Constraints

- **Branch and commits.** Make the branch `feature/bluesky-sdk` again from `main` (commit `9608604`; the branch of plan 1 was merged and deleted). One commit per task. Never push. End each commit message with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Before each commit, `git diff --cached --name-only | grep -c 'credentials.toml$'` prints `0`.
- **The job does not change.** These files keep their names and their formats, and a data folder that the current recorder wrote works with no conversion: `matched/posts-YYYY-MM-DD.jsonl` (the fields `received_at`, `feed_time`, `witnessed_at`, `created_at`, `operation`, `uri`, `change_id`, `seq`, `filter_version`, `matched_keywords`, `matched_in`, `event`, in that order), `state/position.txt` (one whole number and a newline), `state/position.txt.rejected`, `state/last_collection.txt`, `filters/<version>.toml`, and `logs/recorder.log` (lines of the form `<time> <LEVEL> <message>`). The heartbeat `state/heartbeat.json` keeps every key and gains `last_advance_unix`. The file `state/recorder.pid` takes the form that `FileWatching.Pidfile` writes, as the spec's choice of lock implies. A new filter version still does not go back over earlier posts.
- **New files in the data folder**, with the line formats of the section "Line formats": `unrecognized/messages-YYYY-MM-DD.jsonl`, `state/gaps.jsonl`, `state/pending_start.txt`, `state/recorder.lock`, `backfill/posts-YYYY-MM-DD.jsonl`, `state/backfill.jsonl`, `state/backfill.lock`, and `state/backfill.pid`.
- **Reproduce, then fix.** Each Codex finding gets a test of the new code that the behavior of the current recorder would fail. Before writing the fix, confirm the finding against `src/BlueskyRecorder.jl`, by a scratch run or by the code, and write in the ledger how it was confirmed. A finding that cannot be confirmed is dropped, and the ledger and the final report name it.
- **The old recorder stays until Task 7.** The files `src/BlueskyRecorder.jl` and `bin/` stay, and keep passing their remaining tests, until Task 7 deletes them. Each task moves the test sets it owns from the old names to the new names, under their current names. A moved test whose assertion a fix changes is listed, with the reason, in the commit message of the task.
- **No network in a test.** A test reads Jetstream from the fake server of `test/jetstream_server.jl`, and Bluesky from the local HTTP server of `test/server.jl`. Only the steps marked "live" connect to Bluesky.
- **Little real waiting in a test.** The stream and the recorder hold their waits, their clock, and their disk probe as replaceable functions, and a test replaces them. The waiting that remains is what a connection on the local machine takes, and the subprocess tests of Tasks 3, 7, and 8.
- **Dependencies.** Add `FileWatching` with `Pkg.add`. Add nothing else; the fake server uses `HTTP.Sockets`.
- **Code conventions and writing rules** of plan 1 (`docs/superpowers/plans/2026-12-15-bluesky-sdk-package.md`, "Global Constraints"). A halt message names the file and the key that the operator must fix.

## Line formats

These are Claude's calls, within the spec's section "Files the refactor adds to the data folder".

- **A line of `unrecognized/messages-YYYY-MM-DD.jsonl`**, by the UTC date of arrival: `{"received_at": <time>, "note": <what is wrong, without post text>, "message": <the message as received>}`.
- **A line of `state/gaps.jsonl`:** `{"recorded_at": <time>, "reason": "refused resume" or "possible gap", "last_position": <the cursor before the gap>, "last_collection": <the text of state/last_collection.txt, or null>, "next_position": <the seq of the first event after the gap>, "next_feed_time": <the time of that event>}`.
- **The file `state/pending_start.txt`:** one whole number and a newline.
- **A line of `backfill/posts-YYYY-MM-DD.jsonl`:** the 13 fields of the spec's section "The gap filler", in its order.
- **A line of `state/backfill.jsonl`**, one for each window searched to the end: `{"filled_at": <time>, "window_start": <time>, "window_stop": <time>, "filter_version": <version>, "searches": [{"keyword", "query", "pages", "posts", "saved", "hitsTotal", "capped"}, ...]}`.

Every time that the recorder or the gap filler makes is written as `yyyy-mm-ddTHH:MM:SS.sssZ`, in UTC, as `utc_text` of the old recorder writes it. The fields `next_feed_time` and `last_collection` are copied as Jetstream and `state/last_collection.txt` give them.

## Review Focus

Each line is pinned by a test in the task named at its end.

1. **A data folder that the current recorder wrote**: a `position.txt`, a `recorder.pid` of the old form naming a dead process, saved lines, and a heartbeat with no `last_advance_unix`. The new recorder resumes from the position, treats the saved posts as saved, and the health check judges that heartbeat. (Tasks 5 and 6)
2. **A line of `data/backfill/` that the gap filler is still writing** when the recorder reads the folder. The recorder takes the post's address only once the line is complete, and takes it once. (Task 4)
3. **A gap filler run that stops partway**, because a search still fails after its retries. The run throws, the window is not recorded as filled, the posts already saved stay, and the next run saves the rest without a second copy. (Task 8)
4. **A search result with an unusual post**: a record with no `text`, a `text` that is a number, an image-only post, or an `indexedAt` with an offset. The matching does not throw, and the post's file is named by the UTC date. (Task 8)
5. **A post record with fields of unexpected types**: a `facets` value that is not a list, a facet feature with no `$type`, or a tag that is a number. The matching does not throw. (Task 2)

## File Structure

| File | Responsibility |
|---|---|
| `src/Streaming.jl` | `BlueskyStream`, `connect_stream`, the callbacks, `start!`, `stop!`, `isrunning`, and the reading of one message |
| `src/Types.jl` | Gains `BlueskyRecorderHalt`, beside `BlueskyError` |
| `src/Filter.jl` | `BlueskyFilters`, reading `config/filters.toml`, and the matching of one post record |
| `src/Storage.jl` | Atomic writes, appends, the log, the position, the pending start, the gaps, the unrecognized messages, the filter archive, the lock, and the index of the saved posts |
| `src/Watchdog.jl` | Writing `state/heartbeat.json`, and `check_recorder` |
| `src/Recorder.jl` | `BlueskyRecorderSettings`, `BlueskyRecorder`, `connect_recorder`, `record!`, `stop!` |
| `src/Backfill.jl` | `backfill!` and `backfill_gaps!` |
| `src/BlueskySDK.jl` | Includes, after `Network.jl`: `Streaming.jl`, `Filter.jl`, `Storage.jl`, `Watchdog.jl`, `Recorder.jl`, `Backfill.jl`; and the exports |
| `scripts/record.jl`, `scripts/watchdog.jl`, `scripts/launchd.sh`, `scripts/check_feed.jl`, `scripts/backfill.jl` | The entry points: arguments, printing, notifications, exit codes |
| `test/jetstream_server.jl` | The fake Jetstream server, the made-up events, and the helpers that run a recorder against the server |
| `test/stream.jl`, `test/recorder.jl`, `test/scripts.jl`, `test/backfill.jl` | The tests of the stream, the recorder, the scripts, and the gap filler |
| Deleted in Task 7 | `src/BlueskyRecorder.jl`, `bin/run.jl`, `bin/watchdog.jl`, `bin/launchd.sh`, `bin/check_feed.jl` |

## Public names

```julia
export BlueskyStream, connect_stream, start!, stop!, isrunning
export on_commit, on_identity, on_account, on_info, on_unrecognized, on_gap, on_connect, on_disconnect
export BlueskyFilters, BlueskyRecorderHalt, BlueskyRecorderSettings, BlueskyRecorder
export connect_recorder, record!, check_recorder, backfill!, backfill_gaps!
```

- The function `connect_stream(client::BlueskyClient; collections::Vector{String} = String[], dids::Vector{String} = String[], kinds::Vector{String} = String[], cursor::Union{Nothing,Int64} = nothing, silence_seconds::Union{Nothing,Float64} = 60.0, first_wait_seconds::Float64 = 1.0, longest_wait_seconds::Float64 = 60.0, pause::Function = _wait_before_reconnect)::BlueskyStream` returns a stream that has not connected. The stream needs no account.
- The function `connect_recorder(root::AbstractString; client::BlueskyClient = BlueskyClient())::BlueskyRecorder` reads `config/settings.toml` and `config/filters.toml` under `root`, checks both, and returns a recorder that has made no connection and written no file.
- The method `record!(recorder::BlueskyRecorder; duration_seconds::Union{Nothing,Real} = nothing, exit_process::Bool = false)::BlueskyRecorder` takes the lock, records until `stop!`, an interrupt, or the end of the duration, writes the last heartbeat, and releases the lock.
- The method `stop!(recorder::BlueskyRecorder)::BlueskyRecorder` asks `record!` to return.
- The function `check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 120.0, quiet_seconds::Float64 = 180.0)::Tuple{Bool,Vector{String}}` reads the heartbeat and the end of the log, and returns whether the recorder is healthy and the lines to print.
- The methods `backfill!(recorder::BlueskyRecorder, client::BlueskyClient; start::DateTime, stop::DateTime, max_pages::Int64 = 50)::Vector{Dict{String,Any}}` and `backfill_gaps!(recorder::BlueskyRecorder, client::BlueskyClient; max_pages::Int64 = 50)::Vector{Dict{String,Any}}` return the lines that they added to `state/backfill.jsonl`.
- The error `BlueskyRecorderHalt(reason::String, retry::Bool)`, with the constructor `BlueskyRecorderHalt(reason)` for `retry = false`, is the error that a restart cannot fix, copied from `GdeltRecorderHalt` in `gdelt-api-sdk/src/Storage.jl`. Every other exception that leaves `record!` is a crash.

## Decisions on the findings

The spec decides Codex 1, 2, 3, 4, 6, 7, 9, 13, 15, 19, and 20 in its section "Fixes". This table adds what the spec leaves open; each line is a `Ruling:` line in the ledger when its task runs.

| Codex | Decision | Task |
|---|---|---|
| 1 | The lock of `gdelt-api-sdk/src/Storage.jl` (`_RecorderLock`, `_lock_holder`, `_try_guard`, `_held_folder`, `_claim_lock!`, `_release_lock!`), copied with a `name` argument: the recorder holds `state/recorder.lock` and `state/recorder.pid`, and the gap filler holds `state/backfill.lock` and `state/backfill.pid`. A held folder is a halt with `retry = true`. | 3 |
| 2 | The stream hands a message it does not understand to `on_unrecognized`, and the recorder appends the message to `unrecognized/` and syncs the file before the callback returns. An `#info` payload goes to `on_info`, an error message becomes the reason of the disconnect, and a `#sync` payload moves the cursor with no callback; none of the three counts as unrecognized. A commit is unrecognized when its `operation` is not `create`, `update`, or `delete`, when a field that the definition requires (`seq`, `did`, `time`, `rev`, `operation`, `collection`, `rkey`) is missing or is not text, and when a `create` or `update` has no `record` object. | 1, 3, 5 |
| 3 | A `seq` must be an `Int64` of `0` or more; JSON's `true` parses to a `Bool`, which is not an `Int64`. The cursor of the stream is the highest `seq` whose callbacks returned. The stream reports a possible gap only when the first event after a resume has a `seq` above the cursor. | 1, 3 |
| 4 | A refusal is HTTP `400` at the handshake of a connection that sent a cursor. A `400` on a connection without a cursor stops the stream with a `BlueskyError`, because the request itself is wrong. | 1, 5 |
| 5 | The function `_write_atomic` writes `<path>.part` in the same folder, checks the number of bytes written, syncs the file, renames it with `Base.Filesystem.rename`, and syncs the folder. A directory at the destination halts with a message that names the path, and the directory is left as it was. The function `_append_line` syncs the folder when it creates the file. | 3 |
| 6 | The pending start is `state/pending_start.txt`. A run starts at the position, else at the pending start, else with new posts; the first checkpoint removes the file. | 3, 5 |
| 7 | The functions `_default_data_dir`, `_settings_data_dir`, `_halt_data_dir`, and `_halt_before_start!` of `gdelt-api-sdk/src/Recorder.jl`, and the exit code `75` for a held data folder, as in `gdelt-api-sdk/scripts/record.jl`. | 5, 7 |
| 8 | The index of the saved posts maps each address (`uri`) to the lowest `seq` saved for it, and each address in `data/backfill/` to `0`. An event that matches no keyword is kept only when its address is in the index with a `seq` at or below the event's `seq`. | 4 |
| 9 | The functions `_stop_at_exit!` and `_wait_for_exit` of `gdelt-api-sdk/src/Recorder.jl`, the `exit_process` keyword, and the compiling of the exit function when `record!` registers it. | 5, 7 |
| 10 | The stream closes a connection that has sent no text message for `silence_seconds`, from a `Timer`, and reconnects. The wait between connections ends within 0.1 seconds of `stop!`. The recorder uses `silence_seconds = 60.0`. | 1 |
| 11 | The wait between connections starts short again only after a connection that moved the cursor. The heartbeat's `last_event_unix` is the time of the last event that the recorder understood, and its new `last_advance_unix` is the time the position last moved forward. The health check judges a quiet feed by `last_advance_unix`, and by `last_event_unix` in a heartbeat that has no `last_advance_unix`. | 1, 5, 6 |
| 12 | A run checks the free space right after the lock and the `starting` heartbeat, before any other write; in the commit callback before an append, when 5 seconds have passed since the last check; and every 5 seconds in the main loop, also between connections. | 5 |
| 13 | The settings file must hold exactly the keys `data_dir` (text), `warn_free_gb`, and `stop_free_gb` (finite numbers of `0` or more, not `true` or `false`, with `stop_free_gb` at most `warn_free_gb`). A missing key or any other key halts, naming the key. The filter file holds only `keywords`, a list of text. | 2, 5 |
| 14 | The function `_load_filters` reads the file once and keeps its bytes in `source`; the version is the first 12 hex digits of the SHA-256 of `source`, as today, so the existing archives keep their names. The archive is written from `source`. An archive whose bytes have another hash is written again. | 2, 3 |
| 15 | The `finally` block of `record!` writes the last heartbeat and log line, then stops the heartbeat task, then releases the lock, in that order. | 5 |
| 16 | The `starting` heartbeat is written right after the lock is taken, and a heartbeat task rewrites the heartbeat every `heartbeat_seconds` (`15.0`) until the run ends, as `_beat_loop` of `gdelt-api-sdk/src/Recorder.jl` does. | 5 |
| 17 | The script `scripts/launchd.sh` finds the data folder with `"$JULIA" --startup-file=no -e '<code>' "$ROOT"`, where the code reads `config/settings.toml` with the `TOML` standard library, and puts the job logs in `<data folder>/logs`. | 7 |
| 18 | The install command of `gdelt-api-sdk/scripts/launchd.sh` (stage and lint both files, stop both jobs, start both or neither), plus: the job files already installed are copied to the staging folder first, and are put back when a start fails. | 7 |
| 19, 20 | Per the spec. The text is normalized with `Base.Unicode.normalize(text, :NFC)`, and the word rule becomes `[^\p{L}\p{N}\p{M}]+`. | 2 |
| 21 | A heartbeat that is not a JSON object, whose `state` is not one of the eight states, or whose `unix` is not a number is unhealthy, with a line that names the field. | 6 |
| 22 | The `status` command exits with the exit code of the watchdog, and with `1` when a job is not loaded. | 7 |
| 23 | The script `scripts/check_feed.jl` reads the feed through `BlueskyStream`, so an `#info` payload never counts as the first event; `resume_verdict` compares the first commit after the resume. | 7 |
| 24 | The health check reads at most the last 64 KB of `logs/recorder.log`, as `_recent_problems` of `gdelt-api-sdk/src/Watchdog.jl` does. | 6 |

## Handed to plan 4

Plan 4 writes these into the README, from the ledger: the date of the commit of Task 2, from which the matching searches tag facets and normalizes Unicode (Codex 19 and 20); that an edit or a deletion in `data/matched/` can belong to a post whose first copy is in `data/backfill/`, and that the post's address (`uri`) joins the two files; what search cannot give, from the spec's section "The gap filler"; the exit code `75`; and the new files of the data folder.

---

### Task 1: The live feed

**Files:**
- Create: `src/Streaming.jl`, `test/jetstream_server.jl`, `test/stream.jl`
- Modify: `src/BlueskySDK.jl`, `test/runtests.jl` (include `server.jl` and `jetstream_server.jl` before `recorder.jl`, and add `stream.jl`)

**Interfaces:**
- Consumes: `BlueskyClient` (its `jetstream_url` and `user_agent`), `BlueskyError`, and `_query_string` of `src/Factory.jl`.
- Produces:
  - `mutable struct BlueskyStream` with the fields `client`, `collections`, `dids`, `kinds`, `cursor::Union{Nothing,Int64}`, `silence_seconds`, `first_wait_seconds`, `longest_wait_seconds`, `pause::Function`, eight callback lists (`commit_callbacks`, `identity_callbacks`, `account_callbacks`, `info_callbacks`, `unrecognized_callbacks`, `gap_callbacks`, `connect_callbacks`, `disconnect_callbacks`, each `Vector{Any}`), `connections::Int64`, `refusals::Int64`, `message_count::Int64`, `last_message_unix::Union{Nothing,Float64}`, `last_advance_unix::Union{Nothing,Float64}`, `failure::Union{Nothing,Exception}`, `task::Union{Nothing,Task}`, `running::Bool`, `ws::Any`. The constructor sets each field by name, as `KalshiStream` does.
  - The function `connect_stream`, as under "Public names". The function throws `ArgumentError`, naming the key, for a kind other than `commit`, `identity`, and `account`; for more than 100 collections; for a negative cursor; for a `silence_seconds` of `0` or less; and for a negative wait.
  - `_subscribe_url(stream::BlueskyStream)::String`: `rstrip(jetstream_url, '/') * "/xrpc/network.bsky.jetstream.subscribeEvents"`, then `?` and `_query_string(["collections" => collections, "dids" => dids, "kinds" => kinds, "cursor" => cursor])` when that string is not empty.
  - `_read_message(text::AbstractString)::NamedTuple` with `kind::Symbol` (`:commit`, `:identity`, `:account`, `:sync`, `:info`, `:error`, or `:unrecognized`), `payload::Union{Nothing,Dict{String,Any}}`, `seq::Union{Nothing,Int64}`, and `note::String`. The note of an unrecognized message or of an error names the `$type` values, the sorted field names, and Bluesky's `error` and `message` when present, and never holds post text.
  - `on_commit`, `on_identity`, `on_account`, `on_info` (each callback gets the payload, a `Dict{String,Any}`), `on_unrecognized` (the callback gets `(text = ..., note = ...)`), `on_gap` (the callback gets `(reason::String, last_position::Int64, next_position::Int64, next_feed_time::Union{Nothing,String})`), `on_connect` (the callback gets the address), and `on_disconnect` (the callback gets the reason, a `String`). Each takes `(stream::BlueskyStream, callback)` and returns the stream.
  - `start!`, `stop!`, `Base.wait`, `isrunning`, and `_handshake_status`, copied from `KalshiStream`, with the stop wait of 5 seconds. The function `_wait_before_reconnect(stream::BlueskyStream, seconds::Float64)::Nothing` waits in steps of 0.1 seconds while `stream.running` is `true`.
- **One connection**, which the docstring of `_connection_loop!` states:
  1. Open `_subscribe_url(stream)` with the headers `Sec-WebSocket-Protocol: xrpc.v1.json` and `User-Agent`, add `1` to `connections`, and call the connect callbacks. A `Timer` closes the socket when no text message has arrived for `silence_seconds`.
  2. For each text message: add `1` to `message_count`, set `last_message_unix`, and read the message. For a commit, identity, or account event, first call the gap callbacks when a gap is due (step 4), then the callbacks of the event's kind, then set `cursor` to the event's `seq` when `cursor` is `nothing` or lower, and when the cursor moved set `last_advance_unix` and note that this connection moved the cursor. A `#sync` payload moves the cursor the same way, with no callback. An `#info` payload goes to the info callbacks, an unrecognized message to the unrecognized callbacks, and an error message is kept as the reason of the disconnect.
  3. A callback that throws stops the stream: the field `failure` holds the error, `running` becomes `false`, the socket is closed, the cursor stays where it was, and `wait(stream)` throws `TaskFailedException`.
  4. A gap is due at the first event of a connection that sent a cursor `C`, when the event's `seq` is above `C` (reason `"possible gap"`), and at the first event after the stream gave up a cursor (reason `"refused resume"`, with the cursor given up as `last_position`).
  5. When the connection ends and the stream still runs, the disconnect callbacks get the reason. A handshake answered with `400` on a connection without a cursor then stops the stream with `BlueskyError(400, "", <address>, "Jetstream refused the request. Check the collections, dids, and kinds.")`. A handshake answered with `400` on a connection that sent a cursor adds `1` to `refusals`; at `3`, the stream gives up the cursor (`cursor = nothing`), sets `refusals = 0`, and connects again at once. Any other end sets `refusals = 0`. In every case but those two, the stream calls `pause(stream, wait)`. The first wait, and every wait after a connection that moved the cursor, is `first_wait_seconds`; every other wait is twice the wait before, up to `longest_wait_seconds`.

- [ ] **Step 1: Reproduce Codex 10 against HTTP.jl 1**, with a scratch script that is not committed. A local WebSocket server sends a ping every 0.1 seconds and no text. A task that calls `HTTP.WebSockets.receive` with no `readtimeout` is still waiting after 3 seconds. Write the result in the ledger. Plan 1, ruling 4, removed `readtimeout` because it closed a working connection, so the fix is the `Timer` of the Interfaces block, not `readtimeout`.
- [ ] **Step 2: Write `test/jetstream_server.jl`.**
  - `mutable struct FakeJetstream` with the fields `plans::Vector{Any}`, `urls::Vector{String}` (the request target of each connection), and `after_last::Function` (called once, when a connection arrives after the last plan, so that every earlier connection and its wait are over). A plan is a `Vector{String}` of messages, sent in order before the server closes the connection; `400`, which answers the handshake with that status; `:drop`, which closes the TCP connection without an answer; `:pings`, which sends a ping every 0.1 seconds and no text until the client closes; or `:posts`, which sends `jetstream_message(n)` for `n = 1, 2, ...` every 0.05 seconds until the client closes. A connection after the last plan is held open, with nothing sent, until the client closes it.
  - `start_jetstream(fake::FakeJetstream)::Tuple{HTTP.Server,String}`, built on `HTTP.listen!` and `HTTP.WebSockets.upgrade`, returning the server and `"ws://127.0.0.1:<port>"`.
  - `jetstream_event(seq; operation = "create", rkey = "post1", rev = "rev$(seq)", text = "NFL tonight", extra = Dict())::Dict{String,Any}` and `jetstream_message(seq; kwargs...)::String`, moved from the helpers `event` and `message` of `test/recorder.jl`, with the `$type` values written out.
- [ ] **Step 3: Write the failing tests** in `test/stream.jl`, each in its own `@testset`:
  - **"the address of the live feed"**: with `collections = ["app.bsky.feed.post"]` and `kinds = ["commit"]`, `_subscribe_url` equals `"<jetstream>/xrpc/network.bsky.jetstream.subscribeEvents?collections=app.bsky.feed.post&kinds=commit"`, and with `cursor = 123` it ends with `"&cursor=123"`. Each refusal of the Interfaces block throws `ArgumentError` whose message names the key.
  - **"reading one message"**: a commit gives `:commit` and its `seq`; an `#info` payload with `name = "OutdatedCursor"` gives `:info`; `{"$type":"error","error":"ConsumerTooSlow","message":"slow"}` gives `:error` with `ConsumerTooSlow` in the note; a `#sync` payload gives `:sync`. These give `:unrecognized` with `seq === nothing`: `"not json"`, `"[1, 2]"`, an operation `"mystery"`, a `seq` of `true`, a `seq` of `-1`, a `create` with no `record`, and a commit with no `rev`. (Codex 2 and 3)
  - **"events reach their callbacks in order"**: with no kinds given, the plan `[commit 10, identity 11, account 12, info]` calls each callback once with its payload, and leaves `cursor == 12`.
  - **"an older replay does not move the cursor back"**: the plans `[[commit 100], [commit 99, commit 100, commit 101]]`; the second address ends with `cursor=100`, the commit callback sees 99, and the cursor is never below 100 and ends at 101. (Codex 3)
  - **"a callback that throws stops the stream, and the cursor stays"**: the commit callback throws at 11 in the plan `[commit 10, commit 11, commit 12]`; `isrunning(stream) == false`, `stream.failure isa ErrorException`, `stream.cursor == 10`, and `wait(stream)` throws `TaskFailedException`.
  - **"a message the stream does not understand"**: in the plan `[commit 100, operation "mystery" at 101, create without record at 102, commit 103]`, the callbacks run in the order commit 100, unrecognized, unrecognized, commit 103, and the cursor moves from 100 to 103 only after the second unrecognized callback has returned. (Codex 2)
  - **"waits grow while the cursor does not move"**: with a `pause` that records the seconds, the plans `[[commit 10, commit 11], [commit 11, commit 12], [], []]` give the waits `[1.0, 1.0, 2.0, 4.0]`; with the cursor `77`, five plans that each send only commit 77 give `[1.0, 2.0, 4.0, 8.0, 16.0]`. (Codex 11)
  - **"three refusals in a row give up the cursor"**: with the cursor `77`, the plans `[400, 400, 400, [commit 900]]`; the first three addresses end with `cursor=77`, the fourth has no cursor, the waits are `[1.0, 2.0, 1.0]`, and the gap callback gets `(reason = "refused resume", last_position = 77, next_position = 900, ...)`. (Codex 4)
  - **"any other outcome breaks a refusal streak"**: with the cursor `77`, the plans `[400, :drop, 400, :drop, 400, :drop]`; every address ends with `cursor=77`, and no gap is reported. (Codex 4)
  - **"a possible gap"**: the plans `[[commit 10], [commit 500]]` report `(reason = "possible gap", last_position = 10, next_position = 500, ...)`; the plans `[[commit 10], [commit 10, commit 11]]` report no gap.
  - **"a silent connection is closed and opened again"**: the plans `[:pings, :pings]`, with `silence_seconds = 0.5` and a `pause` that returns at once; within 3 seconds, `stream.connections >= 2`, and a disconnect reason names the silence. (Codex 10)
  - **"stop! ends a wait between connections"**: no server at the address, `first_wait_seconds = 30.0`, and the default `pause`; `stop!` called 0.3 seconds after `start!` returns within 1 second, and `isrunning(stream) == false`. (Codex 10)
  - **"a refusal without a cursor stops the stream"**: the plan `[400]` and no cursor; `stream.failure isa BlueskyError` with `status == 400`, and `stream.connections == 1`.
- [ ] **Step 4: Run the tests to verify that they fail.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: `UndefVarError` for `connect_stream`.
- [ ] **Step 5: Write `src/Streaming.jl`**, with the include and the exports in `src/BlueskySDK.jl`.
- [ ] **Step 6: Run the tests to verify that they pass.** Same command. Expected: every test passes, the old recorder's tests among them.
- [ ] **Step 7: Commit.** `git commit -m "Add the Jetstream live feed as BlueskyStream"`

---

### Task 2: The filters

**Files:**
- Create: `src/Filter.jl`
- Modify: `src/Types.jl` (add `BlueskyRecorderHalt`), `src/BlueskySDK.jl`, `test/recorder.jl` (the test sets "matching" and "filter file")

**Interfaces:**
- Produces:
  - `BlueskyRecorderHalt`, as under "Public names", in `src/Types.jl`.
  - `struct BlueskyFilters` with the fields `keywords::Vector{Tuple{String,String}}` (each keyword as written, and its search form), `version::String`, and `source::Vector{UInt8}` (the bytes of the filter file).
  - `_as_words(text::AbstractString)::String`: the text with each invalid character replaced by a space, normalized to NFC, in lowercase, with each run of characters outside `[\p{L}\p{N}\p{M}]` replaced by one space, and one space at each end.
  - `_load_filters(path::AbstractString)::BlueskyFilters`, which throws `BlueskyRecorderHalt` with a message that names `path` and the key.
  - `_searchable_texts(record)::Vector{Tuple{String,String}}`: the labels `"text"`, `"tags"` (the top-level `tags`, and the `tag` of each facet feature whose `$type` is `app.bsky.richtext.facet#tag`), `"link_title"`, and `"link_description"`; a value that is not text is skipped.
  - `_find_matches(record, filters::BlueskyFilters)::NamedTuple` with `keywords::Vector{String}` and `places::Vector{String}`.

- [ ] **Step 1: Move the two test sets.** At the top of `test/recorder.jl`, wrap the include of the old recorder in `module OldRecorder ... end` and set `const R = OldRecorder.BlueskyRecorder`, so that the module of the old recorder cannot clash with the type that Task 5 exports. Move "matching" and "filter file" to `_find_matches` and `_load_filters`, with `FILTERS = BlueskyFilters([("nfl", " nfl "), ("federal reserve", " federal reserve ")], "testversion1", UInt8[])`. Add these failing tests:
  - **Codex 19**: a record with the text `"Football"` and a facet feature `{"$type": "app.bsky.richtext.facet#tag", "tag": "nfl"}` matches `["nfl"]` in `["tags"]`.
  - **Codex 20**: with the keywords `café` and `cafe`, the text `"cafe\u0301 au lait"` (a plain `e` and a combining accent) matches only `café`, and `"Cafe au lait"` matches only `cafe`.
  - **Review Focus 5**: the records with `facets = "x"`, with `facets = [Dict("features" => "y")]`, with a feature that has no `$type`, with a tag feature whose `tag` is `5`, and with `tags = [5, nothing]` each match nothing, and nothing throws.
  - **Codex 14**: the function `_load_filters` keeps the file's bytes in `source`; `version == bytes2hex(sha256(source))[1:12]`; and the version of a file equals `R.load_filters(path).version` of the old recorder.
  - **Codex 13**: the filter files `keywords = "nfl"`, `keywords = ["nfl", 5]`, and `keywords = ["nfl"]` plus `themes = ["x"]` each throw `BlueskyRecorderHalt` whose reason names the key.
- [ ] **Step 2: Run the tests to verify that they fail.** Expected: `UndefVarError` for `BlueskyFilters`.
- [ ] **Step 3: Write `src/Filter.jl` and `BlueskyRecorderHalt`.**
- [ ] **Step 4: Run the tests to verify that they pass.**
- [ ] **Step 5: Commit.** `git commit -m "Move the recorder's filters into the package, with tag facets and Unicode normalization"`

---

### Task 3: The files and the lock

**Files:**
- Create: `src/Storage.jl`
- Modify: `Project.toml` (add `FileWatching`), `src/BlueskySDK.jl`, `test/recorder.jl` (the test sets "saved position" and "only one copy at a time")

**Interfaces:**
- Consumes: `BlueskyRecorderHalt`, `BlueskyFilters` (Task 2).
- Produces:
  - `_utc_text(time::DateTime)::String`, in the form of the section "Line formats".
  - `_write_atomic(path::AbstractString, content::Union{Vector{UInt8},AbstractString}; sync::Bool = true)::Nothing` and `_sync_directory(path::AbstractString)::Nothing`, as the decision on Codex 5 says. A short write throws before the rename.
  - `_append_line(path::AbstractString, line::AbstractString)::Nothing`, which starts on a new line after a half-written line, as `append_line` of the old recorder does, and syncs.
  - `_log_line(data_dir::AbstractString, level::String, message::AbstractString)::Nothing`, which prints the line and appends it to `logs/recorder.log`, and prints a failure to append.
  - `_position_path(data_dir)::String`, `_load_position(data_dir)::Union{Nothing,Int64}` (a file that does not hold a whole number of `0` or more, or a directory, halts with a message that names the path), and `_save_position!(data_dir, position::Int64)::Nothing`.
  - `_load_pending_start(data_dir)::Union{Nothing,Int64}`, `_save_pending_start!(data_dir, seq::Int64)::Nothing`, and `_clear_pending_start!(data_dir)::Nothing`.
  - `_save_unrecognized!(data_dir, text::AbstractString, note::AbstractString, received_at::DateTime)::Nothing` and `_note_gap!(data_dir, fields::Dict{String,Any})::Nothing`, in the line formats.
  - `_save_filters_copy!(data_dir, filters::BlueskyFilters)::Nothing`, as the decision on Codex 14 says.
  - The lock, as the decision on Codex 1 says: `_claim_lock!(data_dir::AbstractString; name::String = "recorder")::_RecorderLock` and `_release_lock!(lock::_RecorderLock)::Nothing`.

- [ ] **Step 1: Move the two test sets**, and add these failing tests. "Saved position" moves to `_load_position` and `_save_position!` without its two `feed_url` assertions, which Task 1 covers. "Only one copy at a time" is rewritten for the new lock, because Codex 1 changes what the lock is; the commit message lists it.
  - **Codex 1**: a Julia subprocess that runs `using BlueskySDK; held = BlueskySDK._claim_lock!(ARGS[1]); println("held"); flush(stdout); sleep(60)` holds the lock; `_claim_lock!` in the test process throws `BlueskyRecorderHalt` with `retry == true` and the subprocess's process id in the reason, and `_claim_lock!(dir; name = "backfill")` succeeds. After `kill` of the subprocess, `_claim_lock!` succeeds. A `state/recorder.pid` of the old form, `"99999999\n"`, does not stop a claim.
  - **Codex 3**: a `position.txt` that holds `true`, `-5`, or `12x` makes `_load_position` throw `BlueskyRecorderHalt` whose reason names `state/position.txt`.
  - **Codex 5**: with a directory at `state/position.txt` that holds a file, `_save_position!` and `_load_position` throw `BlueskyRecorderHalt` naming the path, and the directory and its file remain. After `_save_position!` of `77` and then `78`, the file holds `78` and no `.part` file remains. With the `state` folder made read-only after a save of `77`, `_save_position!` of `78` throws and the file still holds `77`.
  - **Codex 14**: a subprocess run as `bash -c 'trap "" XFSZ; ulimit -f 64 && exec <julia> -e <code>'`, where `<julia>` is `Base.julia_cmd()` with `--project` set to the test's active project, so that the subprocess loads the compiled package and writes no cache file, and the code loads `BlueskySDK`, prints `loaded`, and calls `_write_atomic` with 200,000 bytes over a file that holds `"old"`. The subprocess printed `loaded`, and the file still holds `"old"` (skipped on Windows). The `trap` makes the write fail with an error in place of a signal, and the `loaded` line shows that Julia started, so that a subprocess that failed to start cannot pass the test. The function `_save_filters_copy!` writes `source`, writes again an archive with other bytes, and halts on a directory at the archive's path.
  - **Codex 6 and 2**: the functions `_save_pending_start!`, `_load_pending_start`, and `_clear_pending_start!` keep and remove the number; the function `_save_unrecognized!` writes one line to `unrecognized/messages-2026-11-30.jsonl` whose `message` is the text as given.
- [ ] **Step 2: Run the tests to verify that they fail.** Expected: `UndefVarError` for `_claim_lock!`.
- [ ] **Step 3: Write `src/Storage.jl`**, and add `FileWatching` with `Pkg.add`.
- [ ] **Step 4: Run the tests to verify that they pass.**
- [ ] **Step 5: Commit.** `git commit -m "Move the recorder's files into the package, with a real lock and safe replacement"`

---

### Task 4: The index of the saved posts

**Files:**
- Modify: `src/Storage.jl`, `test/recorder.jl` (the test sets "what gets saved" and "half-written line")

**Interfaces:**
- Consumes: Tasks 2 and 3.
- Produces:
  - `mutable struct _SavedPosts` with the fields `first_seq::Dict{String,Int64}`, `changes::Set{String}`, `damaged_lines::Int64`, and `backfill_offsets::Dict{String,Int64}` (the bytes already read of each file in `data/backfill/`).
  - `_open_saved_posts(data_dir::AbstractString)::_SavedPosts`, which reads every `matched/*.jsonl` line as `open_store` of the old recorder does, keeping the lowest `seq` of each address, and then calls `_read_backfill!`.
  - `_read_backfill!(saved::_SavedPosts, data_dir::AbstractString)::Int64`, which reads each `backfill/*.jsonl` file from its offset up to its last newline, sets the `first_seq` of each new address to `0`, moves the offset past the complete lines only, and returns the number of new addresses.
  - `_process_event!(saved::_SavedPosts, data_dir::AbstractString, filters::BlueskyFilters, event::Dict{String,Any}, received_at::DateTime)::Symbol`, which returns `:saved`, `:duplicate`, or `:not_matched`, by the rule of `process_event!` of the old recorder with the decision on Codex 8. The stream has already refused what it does not understand.

- [ ] **Step 1: Move the two test sets** to `_open_saved_posts` and `_process_event!` with the payload of `jetstream_event`. The assertions on `:unrecognized` and on the operation of a skipped message move out, because the stream now decides both (Task 1); the commit message lists them. Add these failing tests:
  - **Codex 8**: a create at 11 that matches nothing, then an update at 12 that matches; after `_open_saved_posts` again, the create at 11 gives `:not_matched`, and the saved lines have the `seq` values `[12]`.
  - **"an edit and a deletion of a recovered post"**: a line of `backfill/posts-2026-12-07.jsonl` with the address `at://did:plc:test/app.bsky.feed.post/found`; an update of that post that matches no keyword, and then its delete, each give `:saved` in `matched/`, with empty `matched_keywords` and `matched_in`.
  - **Review Focus 2**: a backfill line without its newline gives `_read_backfill! == 0`, and the address is not known; after the rest of the line is appended, `_read_backfill! == 1` and the address is known; a third call gives `0`.
- [ ] **Step 2: Run the tests to verify that they fail.**
- [ ] **Step 3: Write the functions** in `src/Storage.jl`.
- [ ] **Step 4: Run the tests to verify that they pass.**
- [ ] **Step 5: Commit.** `git commit -m "Index the saved posts by their first position, with the posts that the gap filler saved"`

---

### Task 5: The recorder

**Files:**
- Create: `src/Recorder.jl`, `src/Watchdog.jl` (the heartbeat writer only; `check_recorder` is Task 6)
- Modify: `src/BlueskySDK.jl`, `test/jetstream_server.jl`, `test/recorder.jl` (the test sets "disk space", "reconnect and resume", "feed refuses an old position", "a dropped network keeps the position", "gap is logged", "stops when saving fails", "stops when the disk is nearly full", "heartbeat file", and "ending a run")

**Interfaces:**
- Consumes: Tasks 1 to 4.
- Produces:
  - `struct BlueskyRecorderSettings` with `data_dir::String`, `warn_free_gb::Float64`, and `stop_free_gb::Float64`; `_load_settings(path::AbstractString, root::AbstractString)::BlueskyRecorderSettings`, as the decision on Codex 13 says; and the four functions of the decision on Codex 7.
  - `mutable struct BlueskyRecorder` with the fields `client`, `root`, `settings`, `filters`, `saved::Union{Nothing,_SavedPosts}`, `stream::Union{Nothing,BlueskyStream}`; the counters of the old `Progress` type (`received`, `saved_count`, which the heartbeat still writes under the key `saved`, `not_matched`, `duplicates`, `unrecognized`, `gaps`, `connections`, `seen::Dict{String,Int64}`), `state`, `started_at`, `started_unix`, `last_event_unix`, `feed_time`, `saved_position`, and the times of the last save, report, space check, and backfill read; `running`, `stop_requested`, `exiting`, `exit_process`, `lock`, `beat_task`, `beat_lock::ReentrantLock`, and `state_lock::ReentrantLock`; the replaceable functions `pause::Function` (called `pause(recorder, seconds)`, returns early on `stop!`), `stream_pause::Function` (given to `connect_stream`), `clock::Function` (returns the `DateTime` in UTC), and `free_space::Function` (bytes free at a path); and the intervals `heartbeat_seconds = 15.0`, `save_seconds = 5.0`, `report_seconds = 60.0`, `backfill_seconds = 60.0`, and `silence_seconds = 60.0`.
  - `connect_recorder`, `record!`, and `stop!`, as under "Public names".
  - In `src/Watchdog.jl`: `_heartbeat_path(data_dir)::String` (`state/heartbeat.json`), `_write_heartbeat!(data_dir, fields::Dict{String,Any})::Nothing` (adds `time`, `unix`, and `pid`, as `write_heartbeat!` of the old recorder does, with `sync = false`), and `_publish_heartbeat!(recorder::BlueskyRecorder, state::String)::Nothing` (the fields of `heartbeat!` of the old recorder, with `position` and `last_advance_unix` read from the stream, under `beat_lock`).
- **A run of `record!`**, which its docstring states:
  1. Claim the lock; a held folder throws its halt and writes no heartbeat. Set `running`, register `_stop_at_exit!` with `atexit`, start the heartbeat task, and write the `starting` heartbeat.
  2. Check the free space. Write the filter archive. Open the index of the saved posts, and log the damaged lines. Take the start cursor from the decision on Codex 6, and log `"Resuming from position N"` or `"No saved position: starting with new posts only"`.
  3. Set the state `connecting`, then connect a stream with `collections = ["app.bsky.feed.post"]`, `kinds = ["commit"]`, the start cursor, `silence_seconds`, and `pause = recorder.stream_pause`, and start it. The callbacks: commit → `_handle_commit!` (under `state_lock`: check the free space when a check is due; save the pending start when there is no position and no pending start; `_process_event!`; the counters, `last_event_unix`, and `feed_time`); unrecognized → `_save_unrecognized!`, the counter, and a `WARN` line for each of the first 20; info → an `INFO` line; connect → the state `connected`; disconnect → the state `reconnecting` and the line `"Connection problem: <reason>"`; gap → the counter, the `WARN` line of the old recorder for its reason, for a refused resume the rename of `position.txt` to `position.txt.rejected`, and `_note_gap!`.
  4. Until `stop!` or the deadline: call `pause(recorder, seconds)`, with the smaller of `1.0` and the seconds left before the deadline; throw the stream's `failure` when the stream has one; every `save_seconds`, check the free space and call `_checkpoint!` (save the stream's cursor when it moved, write `state/last_collection.txt`, and clear the pending start); every `backfill_seconds`, call `_read_backfill!` under `state_lock`; every `report_seconds`, log the progress line of the old recorder.
  5. Stop the stream, checkpoint, and write the `finished` or `stopped` heartbeat and log line. In the `finally` block, as the decision on Codex 15 says: for a halt or a crash, the `halted` or `crashed` heartbeat and log line; then stop the heartbeat task; then release the lock.

- [ ] **Step 1: Add the recorder helpers to `test/jetstream_server.jl`**: `recorder_root(; keywords = ["nfl"], settings = "data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = 2\n")::String`, which makes a root folder with `config/settings.toml` and `config/filters.toml`; and `run_recorder(root, plans; free_space = _ -> 100e9, stream_pause = <records the waits and returns>, kwargs...)::NamedTuple`, which starts a `FakeJetstream` whose `after_last` calls `stop!` on the recorder, sets each other keyword (such as `pause`, `clock`, `heartbeat_seconds`, or `backfill_seconds`) on the recorder by name, runs `record!` with a client from `test_client` whose `jetstream_url` is the fake server, and returns `(recorder, urls, waits, data_dir)`.
- [ ] **Step 2: Move the nine test sets** to `run_recorder` and the new names. Three assertions change, and the commit message lists them: the last heartbeat of "reconnect and resume" says `stopped` (the run now ends with `stop!`, where the old test threw from inside `pause`); the log holds `"Connection problem"` in place of the pretend error's text; and "ending a run" checks the heartbeat and the log that `record!` writes for each way a run ends. Add these failing tests:
  - **Codex 2**: an unknown operation at 101 between 100 and 102; `unrecognized/` holds the message, the position is `102`, and the counter `unrecognized` is `1`.
  - **Codex 4**: with the position `77` and the plans `[400, 400, 400, [commit 900]]`, `state/gaps.jsonl` holds one line with the reason `"refused resume"`, `last_position == 77`, `next_position == 900`, and the `last_collection` of `state/last_collection.txt`.
  - **Codex 6**: with no position and a file at `matched`, the save of 10 fails, the run crashes, and `state/pending_start.txt` holds `10`. After the file is removed, the next run's first address ends with `cursor=10`, the post at 10 is saved, and `state/pending_start.txt` is gone after the checkpoint.
  - **Codex 11**: a run whose plan sends only messages that are not JSON leaves `last_event_unix` and `last_advance_unix` as `null` in the heartbeat.
  - **Codex 12**: with free space that drops to `0` after the first check, 20 plans of `:drop`, a `pause` that returns at once, and a `clock` that moves 1 second forward at each call of `pause`, the run halts within 10 calls of `pause`, and the heartbeat says `halted`. With too little space from the start, the run halts and writes no `filters/` folder.
  - **Codex 13**: the function `connect_recorder` throws `BlueskyRecorderHalt` naming the key for an empty settings file, a missing settings file, `data_dir = 5`, `warn_free_gb = "ten"`, `stop_free_gb = nan`, `stop_free_gb = 20` with `warn_free_gb = 10`, a key `stop_free_db`, and `keywords = "nfl"`.
  - **Codex 15**: a task that tries `_claim_lock!` every 10 milliseconds while a run ends in a crash reads the heartbeat at the moment its claim succeeds, and the state there is `crashed`.
  - **Codex 16**: the `free_space` function, at its first call, reads the heartbeat state `starting` with this process's id. With `heartbeat_seconds = 0.1` and a `stream_pause` that sleeps 1 second, the heartbeat is younger than 0.5 seconds at the end of that sleep.
  - **Codex 7**: with no settings file and a `finished` heartbeat in `data/` under the root, `connect_recorder` throws, and the heartbeat there says `halted`.
  - **Codex 9**: the function `_stop_at_exit!`, called on a running recorder, with `exit_process = false`, writes the `stopped` heartbeat and the line `"Stopped: the Julia process is exiting."`, and sets `exiting`.
  - **"an edit of a post that the gap filler saves while the recorder runs"**: with `backfill_seconds = 0.0`, the test writes a backfill line for an address after the first connection; an update of that address in the next plan is saved in `matched/` with empty `matched_keywords`.
  - **"stop! from another task"** ends `record!` with the `stopped` heartbeat.
  - **Codex 10**: a run for a duration of 1.5 seconds against 20 plans of `:drop`, with the default `stream_pause`, ends within 2.5 seconds with the `finished` heartbeat. At the deadline, the stream is in its second wait, of 2 seconds, which would last until about 3 seconds.
  - **Review Focus 1**: a data folder with `position.txt` = `77`, a `recorder.pid` of `"99999999\n"`, a saved line of the post `post1` at 70, and a heartbeat of the old form; the first address ends with `cursor=77`, and an update of `post1` that matches no keyword is saved.
- [ ] **Step 3: Run the tests to verify that they fail.** Expected: `UndefVarError` for `connect_recorder`.
- [ ] **Step 4: Write `src/Watchdog.jl` (the heartbeat writer) and `src/Recorder.jl`.**
- [ ] **Step 5: Run the tests to verify that they pass.**
- [ ] **Step 6: Commit.** `git commit -m "Move the recorder into the package as BlueskyRecorder, on the live feed"`

---

### Task 6: The health check

**Files:**
- Modify: `src/Watchdog.jl`, `src/BlueskySDK.jl`, `test/recorder.jl` (the test set "watchdog")

**Interfaces:**
- Consumes: `_write_heartbeat!` (Task 5).
- Produces: `check_recorder`, as under "Public names", with the lines and the judgments of `check` in `bin/watchdog.jl`, and `_recent_problems(data_dir::AbstractString)::Vector{String}`.

- [ ] **Step 1: Move the test set** "watchdog" to `check_recorder`, with `stale_seconds = 120.0` and `quiet_seconds = 180.0`, and add these failing tests:
  - **Codex 11**: a `connected` heartbeat with `last_event_unix` 1 second old and `last_advance_unix` 900 seconds old is unhealthy.
  - **Codex 21**: a heartbeat with `state = "bogus"` is unhealthy; one with `unix = "x"` is unhealthy and does not throw; a heartbeat file that holds a JSON array is unhealthy.
  - **Codex 24**: in a log of 1 MB, a `WARN` line in the first line is not reported, and a `WARN` line in the last 64 KB is.
  - **Review Focus 1**: a `connected` heartbeat with no `last_advance_unix` and a `last_event_unix` 900 seconds old is unhealthy, and with a `last_event_unix` 1 second old it is healthy.
- [ ] **Step 2: Run the tests to verify that they fail.**
- [ ] **Step 3: Write `check_recorder` and `_recent_problems`.**
- [ ] **Step 4: Run the tests to verify that they pass.**
- [ ] **Step 5: Commit.** `git commit -m "Move the recorder's health check into the package"`

---

### Task 7: The scripts, and the removal of the old recorder

**Files:**
- Create: `scripts/record.jl`, `scripts/watchdog.jl`, `scripts/launchd.sh`, `scripts/check_feed.jl`, `test/scripts.jl`
- Delete: `src/BlueskyRecorder.jl`, `bin/`
- Modify: `config/settings.toml` and `config/filters.toml` (comments only: name `scripts/`), `README.md` (each command that names `bin/` becomes its `scripts/` command; nothing else, because plan 4 rewrites the README), `test/recorder.jl` (remove `OldRecorder`), `test/runtests.jl`

**Interfaces:**
- Consumes: the public names.
- Produces:
  - In `scripts/record.jl`: `main(root::String, arguments::Vector{String}; client::BlueskyClient = BlueskyClient())::Int`, the form of `main` in `gdelt-api-sdk/scripts/record.jl`: the exit code `0` for a finished or stopped run and for a halt, `75` for a halt with `retry`, and `1` for a crash. An argument that is not a number of seconds prints a halt message that gives the command `julia --project=. --startup-file=no scripts/record.jl 120`, and returns `0`.
  - In `scripts/watchdog.jl`: `main(root::String, arguments::Vector{String})::Int`, which keeps the environment settings `STALE_SECONDS`, `QUIET_SECONDS`, and `NOTIFY` of `bin/watchdog.jl`, returns `0` for healthy and `1` for unhealthy, and reports a settings file that it cannot read as unhealthy, with the notification.
  - In `scripts/check_feed.jl`: `resume_verdict(requested::Int64, first_position::Union{Nothing,Int64}, errors::Vector{String})::String`, which says that the feed sent the requested event again, that the first position differed, or that the check is inconclusive because no commit arrived, and lists the errors on their own line; and the check of `bin/check_feed.jl`, rewritten on `BlueskyStream`, which runs only when Julia was started with the script.
  - The script `scripts/launchd.sh`, with the commands `install`, `status [data folder]`, `show`, and `uninstall`, the labels of `bin/launchd.sh`, the decisions on Codex 17, 18, and 22, and the XML escaping of `gdelt-api-sdk/scripts/launchd.sh`.

- [ ] **Step 1: Move the test set** "main" to `main` of `scripts/record.jl`, included into a module of `test/scripts.jl`. The argument `soon` now returns `0` with the halt message, in place of `1`, because the exit codes follow `GdeltSDK.jl`; the commit message lists it. Add these failing tests:
  - **Codex 9**: copy `signal_run` of `gdelt-api-sdk/test/recorder.jl`, with a fake Jetstream server in the test process. For `SIGINT` and `SIGTERM`, each during a connection (the plan `:posts`) and during a wait between connections (50 plans of `:drop`): the subprocess exits with `0`, the heartbeat says `stopped`, and the lock is free.
  - **Codex 7**: with a `finished` heartbeat in `data/` under the root and no `config/settings.toml`, `main` returns `0` and the heartbeat says `halted`. With the lock held by a subprocess, `main` returns `75` and the subprocess's heartbeat is unchanged. The `main` of `scripts/watchdog.jl` on a root whose `config/settings.toml` does not parse returns `1` and prints the parse error.
  - **Codex 17**: `bash scripts/launchd.sh show`, from a copy of the checkout whose `config/settings.toml` sets `data_dir = "elsewhere"` and with `JULIA` set, prints log paths under `<root>/elsewhere/logs`.
  - **Codex 18** (macOS only): with `HOME` set to a temporary folder that holds two earlier job files, and a fake `launchctl` first on `PATH` that records its arguments and fails the bootstrap of the watchdog, `bash scripts/launchd.sh install` exits with a status other than `0`, the fake recorded a `bootout` of the recorder after its `bootstrap`, and both earlier job files are back in `$HOME/Library/LaunchAgents` unchanged.
  - **Codex 22**: with a fake `launchctl` that reports both jobs as loaded, `bash scripts/launchd.sh status <dir>` exits with `1` for a `halted` heartbeat and with `0` for a `stopped` heartbeat; an unknown command exits with `2`.
  - **Codex 23**: `resume_verdict(77, 77, String[])` says that the event was sent again; `resume_verdict(77, nothing, String[])` says the check is inconclusive; `resume_verdict(77, 80, ["ConsumerTooSlow"])` says the position differed and names the error.
  - The XML test of the test set "scripts: launchd.sh" in `gdelt-api-sdk/test/recorder.jl`, for a checkout whose path holds `R&D <1>`.
- [ ] **Step 2: Run the tests to verify that they fail.** Expected: `scripts/record.jl` is not found.
- [ ] **Step 3: Write the four scripts**, delete `src/BlueskyRecorder.jl` and `bin/`, and make the changes to `config/`, `README.md`, and the tests.
- [ ] **Step 4: Run the tests to verify that they pass.** Expected: every test passes, and no test includes `src/BlueskyRecorder.jl`.
- [ ] **Step 5: Live: check the feed.** Run `julia --project=. --startup-file=no scripts/check_feed.jl`. Expected: received events by kind, and the verdict that the feed sent the requested event again.
- [ ] **Step 6: Live: record for 60 seconds** on a temporary root: copy `config/settings.toml` and `config/filters.toml` to a temporary folder, set `data_dir` there to a temporary path, and run `julia --project=. --startup-file=no -e 'include("scripts/record.jl"); exit(main(ARGS[1], ["60"]))' <temporary root>`. Expected: the exit code `0`, the heartbeat `finished`, a `received` counter above `0`, and no line in `unrecognized/`.
- [ ] **Step 7: Commit.** `git commit -m "Move the recorder's scripts to scripts/, and delete the old recorder"`

---

### Task 8: The gap filler

**Files:**
- Create: `src/Backfill.jl`, `scripts/backfill.jl`, `test/backfill.jl`
- Modify: `src/BlueskySDK.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: `connect_recorder`, the index and the files of Tasks 3 and 4, `_find_matches`, `build`, `api`, `MyBlueskyFeedSearchPostsEndpointModel`, and `_bluesky_time`.
- Produces:
  - `backfill!` and `backfill_gaps!`, as under "Public names".
  - `_hour_windows(start::DateTime, stop::DateTime)::Vector{Tuple{DateTime,DateTime}}`: the whole UTC hours from `floor(start, Hour)` to `ceil(stop, Hour)`. The `backfill!` method throws `ArgumentError` when `start` is not before `stop`, or when `stop` is after `recorder.clock()`.
  - `_search_query(keyword::String)::String`: the keyword, in double quotes when it holds more than one word.
  - `_created_uris(data_dir)::Set{String}` (the addresses of the `create` lines of `matched/`, skipping a half-written last line) and `_backfilled(data_dir)::Set{Tuple{String,String}}` (the address and `cid` of each line of `backfill/`).
  - `_raw_posts_response_dataframe(T::Type, body::String)::DataFrame`, a handler with the one column `post`, the post as Bluesky returned it.
  - In `scripts/backfill.jl`: `main(root::String, arguments::Vector{String}; client::Union{Nothing,BlueskyClient} = nothing)::Int`, which reads `config/credentials.toml` under `root` when `client` is `nothing`. The arguments are two times such as `2026-12-07T06:00:00Z`, or `--gaps`. The exit codes are those of `scripts/record.jl`, plus `2` for arguments it cannot read.
- **A run of `backfill!`**, which its docstring states: take the lock named `"backfill"`; read `_created_uris` and `_backfilled`; for each window of `_hour_windows`, check the free space with the recorder's settings, then for each keyword request `searchPosts` with `q = _search_query(keyword)`, `sort = "latest"`, `since` and `until` the window's ends in the form of `_utc_text`, `limit = 100`, and the cursor of the page before, through `api(...; handler = _raw_posts_response_dataframe, max_pages = 1)`, up to `max_pages` pages. Keep a post whose record matches by `_find_matches`, whose address has no `create` line, and whose address and `cid` are not in `data/backfill/`; append its line to `backfill/posts-<day>.jsonl`, by the UTC date of `_bluesky_time` of its `indexedAt`, or of the window's start when that time is `missing`. When every keyword of the window is done, append the window's line to `state/backfill.jsonl`. A search that throws ends the run, and the window gets no line. The `backfill_gaps!` method runs the windows of each gap in `state/gaps.jsonl`, from `last_collection` to `next_feed_time`, both read with `_bluesky_time`, that have no line in `state/backfill.jsonl` with the current filter version; it skips a gap with no `last_collection`, and prints the gap's `recorded_at` and the command to fill it with times.

- [ ] **Step 1: Live: compare `searchPosts` with `searchPostsV2`**, signed in, as the spec's section "Left to the builder" asks: the keyword `inflation` on 2026-12-08 from 14:00 to 15:00 UTC, and on 2024-03-12 from 12:00 to 13:00 UTC, with every page of each. Write the counts in the ledger. The gap filler uses `searchPosts` unless `searchPostsV2` returned more posts on both ranges; a change is a ruling.
- [ ] **Step 2: Write the failing tests** in `test/backfill.jl`, against `xrpc_responder` with `fake_session_routes()` and a `searchPosts` route that the test builds from made-up post views:
  - **"the windows and the query"**: `_hour_windows(DateTime(2026,12,7,6,20), DateTime(2026,12,7,8,5))` gives the hours 6, 7, and 8; `_search_query("nfl") == "nfl"` and `_search_query("federal reserve") == "\"federal reserve\""`.
  - **"search results go through the recorder's matching, and the two skips"**: for one window and the keyword `nfl`, the route returns five posts: A holds `nfl` in its text; B holds `NFLX`, which the whole-word rule does not match; C has a `create` line in `matched/`; D is in `data/backfill/` with the same `cid`; and E has the address of D and a new `cid`. Only A and E are saved, each line with the 13 fields, `source == "search"`, and `query == "nfl"`. The request held `q`, `sort=latest`, `since`, `until`, and `limit=100`, and `matched/` is byte for byte unchanged.
  - **"the page cap"**: a route that always returns a cursor; with `max_pages = 2`, two requests are made, and the window's line has `capped == true` and the route's `hitsTotal`.
  - **"the separate lock"**: with the recorder's lock held in the test process, `backfill!` runs; with the `"backfill"` lock held by a subprocess, `backfill!` throws `BlueskyRecorderHalt` with `retry == true`.
  - **"each gap is filled once"**: `state/gaps.jsonl` with one gap from 06:20 to 07:10 makes `backfill_gaps!` search the hours 6 and 7; a second call searches nothing. A gap with no `last_collection` is skipped.
  - **Review Focus 3**: the route answers the first keyword and answers `500` for the second; `backfill!` throws `BlueskyError`, the first keyword's posts are saved, and `state/backfill.jsonl` has no line. A second run with a working route saves only the new posts, and adds the window's line.
  - **Review Focus 4**: the route returns four posts: one with no `text`, one whose `text` is `5`, an image-only post whose image `alt` holds `nfl`, and one with `nfl` in its text and `indexedAt = "2026-12-07T01:30:00-05:00"`. Nothing throws. Only the fourth post is saved, because the matching does not search the `alt` text, and its line is in `backfill/posts-2026-12-07.jsonl`.
  - **"the script's arguments"**: `main` of `scripts/backfill.jl` returns `2` for one time, for a time without `Z`, and for an unknown flag.
- [ ] **Step 3: Run the tests to verify that they fail.** Expected: `UndefVarError` for `backfill!`.
- [ ] **Step 4: Write `src/Backfill.jl` and `scripts/backfill.jl`.**
- [ ] **Step 5: Run the tests to verify that they pass.** Expected: every test passes.
- [ ] **Step 6: Live: fill one past hour** on a temporary root, made as in Task 7, Step 6: `julia --project=. --startup-file=no -e 'using BlueskySDK, Dates; recorder = connect_recorder(ARGS[1]); client = load_client("config/credentials.toml"); lines = backfill!(recorder, client; start = DateTime(ARGS[2]), stop = DateTime(ARGS[2]) + Hour(1)); println(lines)' <temporary root> <an hour of yesterday, such as 2026-12-14T15:00:00>`. Expected: one line in `state/backfill.jsonl` with a search for each keyword, and posts in `data/backfill/`.
- [ ] **Step 7: Commit.** `git commit -m "Add the gap filler, which recovers missed posts through keyword search"`
