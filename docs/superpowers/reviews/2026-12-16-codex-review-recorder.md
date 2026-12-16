# Codex review of the live feed, the recorder, and the gap filler, 2026-12-16

Codex reviewed the commits `9608604..166d093` of the branch `feature/bluesky-sdk` read-only, in a copy of the repository that held only committed files. Every file and line reference is to commit `166d093`. The last section, written after the review, says what was done with each finding.

## Strengths

I reviewed all nine commits after `9608604` through `166d093` in passes and compared the implementation with the old recorder. **All 3,604 tests passed on both Julia 1.10.14 and 1.13.5 on macOS**, including the loopback servers, subprocess signals, and mocked launchd installation. I ran the tests and additional probes in temporary copies. The checkout is clean and HEAD remains at `166d093`.

The migration tests cover an old-format PID file, saved changes, and a legacy heartbeat. The stream advances its cursor after event callbacks return, and the saved-post index retains the earliest saved sequence for each URI. The filter handles malformed facets and canonically equivalent Unicode spellings. The backfill tests verify recovery after a failed keyword search and use an offset timestamp that crosses a UTC date boundary.

## Issues

### Critical (must fix)

1. **A deletion of a recovered post can be lost permanently.** With the default 60-second index refresh, I published a complete backfill row between fake feed connections, then sent its deletion at sequence 101 and another post at 102. The recorder saved `[100, 102]` and checkpointed 102. Search cannot recover the deletion. Reconcile newly published URIs before discarding an unknown edit or deletion, or retain those events until reconciliation completes. [Recorder.jl:548](src/Recorder.jl:548), [Recorder.jl:853](src/Recorder.jl:853)

2. **A refused resume can erase the only restart point before its replacement is safe.** The gap callback moves `position.txt` to `.rejected` before writing either the gap or the pending position of the first new event. I made the gap append fail after three refusals of 77 and receipt of 900. Both restart files were absent. The next run connected without a cursor and saved 950. Make this transition recoverable after each write, including a gap record safe to retry and a durable inclusive retry point for 900. [Recorder.jl:646](src/Recorder.jl:646), [Recorder.jl:654](src/Recorder.jl:654)

### Important (should fix)

3. **A delayed WebSocket handshake can overwrite a successor’s heartbeat.** The socket and silence timer become available only after the HTTP upgrade. With a one-second client timeout and a server withholding the upgrade, shutdown took 5.09 seconds and returned with the stream task alive. I acquired the released folder lock and wrote a later heartbeat. When I let the upgrade finish, the old recorder changed that heartbeat to `connected`. Bound and cancel the upgrade itself, and prevent callbacks after the run releases ownership. [Streaming.jl:456](src/Streaming.jl:456), [Streaming.jl:593](src/Streaming.jl:593), [Streaming.jl:817](src/Streaming.jl:817)

4. **A gap can have the wrong start time or no start time.** I processed a 06:00 feed event at noon, checkpointed, then delivered a gap ending at 07:00. The recorded range ran from noon to 07:00, which `backfill_gaps!` skips. A disconnect before the first periodic checkpoint also produced `last_collection: null` despite a known preceding event. Track the feed time corresponding to the last handled cursor and use it for the gap, with a fallback for legacy folders. [Recorder.jl:514](src/Recorder.jl:514), [Recorder.jl:635](src/Recorder.jl:635)

5. **An unfinished UTC hour is marked filled.** At 06:20, my `backfill_gaps!` run recorded coverage through 07:00. After the clock passed 07:00, I added a second gap covering 06:45–06:50. The next run issued zero searches. Defer completion until the hour closes, or persist the exact interval searched and revisit the remainder. [Backfill.jl:47](src/Backfill.jl:47), [Backfill.jl:336](src/Backfill.jl:336), [Backfill.jl:482](src/Backfill.jl:482)

6. **The gap filler can duplicate a live create written during its search.** It builds the set of created URIs once for the entire run. During a fake search request, I saved a matching create through the recorder’s storage path before returning the same URI and CID. Both folders contained the post. Refresh the live index and coordinate the final check and append with the recorder using a short shared lock. [Backfill.jl:219](src/Backfill.jl:219), [Backfill.jl:327](src/Backfill.jl:327)

7. **A restart can turn one backfill result into two complete rows.** I removed only the final newline from a saved row and retried the same URI and CID. The index ignored the row, then the append helper supplied its missing newline and wrote the result again. The retry succeeded with two complete rows. Under the backfill writer lock, complete a valid trailing row before indexing it. Concurrent readers can keep their newline rule. [Backfill.jl:149](src/Backfill.jl:149), [Storage.jl:180](src/Storage.jl:180)

8. **An invalid search can be recorded as complete.** I returned HTTP 200 with an error object and no required `posts` array. The handler produced an empty table and the run recorded a completed hour with zero posts. Validate the required page shape. Also retain visited cursors across the one-page `api` calls. By inspection, a cycle such as A → B → A can otherwise consume the cap and produce a completion record. [Backfill.jl:30](src/Backfill.jl:30), [Backfill.jl:285](src/Backfill.jl:285)

9. **The free-space guard can lose the first received event’s retry position.** When the first commit arrives after a disk check is due, the callback checks space before persisting its sequence. I made that check halt and found both `position.txt` and `pending_start.txt` absent. Persist the inclusive retry point before the space check, while keeping the check ahead of the post append. [Recorder.jl:537](src/Recorder.jl:537)

10. **Cursor validation accepts wrapped integers and rejects valid saved ones.** The wire value `18446744073709551617` parsed as sequence 1 because JSON.jl overflowed before validation. Conversely, the stream accepted `9223372036854775807` and the writer saved it, but the 18-digit limit declared it damaged on restart. Parse wire integers without loss before range checking, and use checked `Int64` parsing for the full persisted range. [Streaming.jl:263](src/Streaming.jl:263), [Storage.jl:252](src/Storage.jl:252)

11. **SIGTERM can report a stop without checkpointing completed work.** With the periodic save interval set to 60 seconds, I sent SIGTERM after five saved commits. The subprocess exited with a `stopped` heartbeat at position 5, no `position.txt`, and a pending start of 1. Inclusive replay usually recovers the difference, but expiry of the older cursor can leave an avoidable gap. Route signals through normal shutdown or safely publish the last completed cursor before reporting the stop. [Recorder.jl:944](src/Recorder.jl:944)

12. **New data subdirectories are missing a durability step.** By inspection, the first append creates `matched/` or `unrecognized/`, syncs the file, and syncs its immediate directory. It never syncs the data directory containing the newly created subdirectory entry. After power loss, a checkpoint in an existing `state/` can survive while the first saved file is unreachable. Sync the parent of each newly created directory before committing dependent state. [Storage.jl:174](src/Storage.jl:174), [Storage.jl:189](src/Storage.jl:189)

13. **The watchdog can stay green after a startup halt.** I blocked heartbeat replacement and started with invalid filters and a previous `finished` heartbeat. The recorder printed the write failure, exited 0, and `check_recorder` still returned healthy. launchd then has no reason to retry. Require successful publication of the halt before returning exit 0, and make a failed publication visible to the watchdog. [Watchdog.jl:58](src/Watchdog.jl:58), [Recorder.jl:325](src/Recorder.jl:325)

14. **Unreadable settings or logs can suppress the watchdog notification.** An unreadable `settings.toml` and an unreadable `recorder.log` each raised `SystemError` past the script’s `ArgumentError` handler. A missing settings file with an old `finished` heartbeat also returned exit 0. Report settings failures through the unhealthy path and deliver the heartbeat verdict even when the optional log tail cannot be read. [scripts/watchdog.jl:93](scripts/watchdog.jl:93), [Watchdog.jl:127](src/Watchdog.jl:127), [Recorder.jl:211](src/Recorder.jl:211)

15. **Malformed heartbeat timestamps can produce a healthy verdict.** I got healthy results for a stopped heartbeat with `unix = "x"` and a connected heartbeat with JSON `1e400` in both timestamp fields. The terminal-state return precedes validation, and nonfinite numbers pass the age checks. Validate required finite timestamps before returning healthy, preserving the fallback for a genuinely absent legacy field. [Watchdog.jl:84](src/Watchdog.jl:84), [Watchdog.jl:272](src/Watchdog.jl:272)

16. **A healthy index rebuild can look like a dead or stalled recorder.** A 93.6 MB index scan produced zero ticks from a 10 ms Julia timer. The heartbeat task shares that scheduler. Even with a fresh heartbeat, I verified that a recorder in `starting` at 181 seconds was reported unhealthy for lack of feed progress, before the feed had opened. Yield during large scans and judge startup by indexing progress until connection begins. [Storage.jl:575](src/Storage.jl:575), [Watchdog.jl:295](src/Watchdog.jl:295)

17. **Backfill startup holds the entire parsed archive in memory.** By inspection, `_parsed_lines` accumulates full post dictionaries across all daily files before the caller extracts URIs or CIDs. Even a second `--gaps` run with zero outstanding hours performs both scans. This can exhaust memory on a long-running collection. Stream complete JSONL rows into the compact sets and return early when there are no windows. [Backfill.jl:102](src/Backfill.jl:102), [Backfill.jl:327](src/Backfill.jl:327)

18. **A stale new-format PID file can keep a free folder locked indefinitely.** With the OS lock free, I supplied a marker from a former hostname naming PID 99999999. The claim returned a retryable “another recorder” halt. Julia treats a foreign hostname as potentially live, so moving a disk or renaming the Mac after a crash can leave launchd retrying every 30 seconds. Use the acquired OS lock as authority for new-format markers and retain the separate check for legacy PID-only owners. [Storage.jl:464](src/Storage.jl:464)

19. **launchd rollback can leave the recorder running alone and report that it stopped.** By inspection, after watchdog bootstrap fails, `stop_job "$RECORDER_LABEL" || true` discards a failed or timed-out bootout, restores the files, and announces that neither job is loaded. The preceding two-file `mv` also has no rollback if only its first move succeeds. Verify the unloaded state and handle partial file installation before claiming rollback succeeded. [scripts/launchd.sh:232](scripts/launchd.sh:232), [scripts/launchd.sh:241](scripts/launchd.sh:241)

20. **A busy backfill hour can exhaust the recorder’s disk reserve.** By inspection, space is checked once per hour, before all keywords and pages. A run starting just above the stop threshold can continue for thousands of writes after the live recorder has halted. Recheck space during page processing. The shared check also writes low-space warnings to `recorder.log`, contrary to the stated ruling, which I confirmed with a 5 GB probe. Direct those warnings to the gap filler’s output. [Backfill.jl:331](src/Backfill.jl:331), [Recorder.jl:363](src/Recorder.jl:363)

21. **An older replay that fails to save has no retry point.** I started at checkpoint 100, received a previously unseen matching post at 99, and forced its append to fail. The only restart point was still 100. A server honoring that cursor need never send 99 again. Keep the completed checkpoint monotonic and persist a separate retry cursor for an older event whose save can fail. [Recorder.jl:543](src/Recorder.jl:543), [Recorder.jl:792](src/Recorder.jl:792)

22. **A dangling checkpoint link silently starts a fresh collection.** My probe left a directory entry for `position.txt` whose target was unavailable. The loader returned `nothing`, the same result as a first run. Distinguish a genuinely absent checkpoint from an existing entry that cannot be read, and halt with the path in the latter case. [Storage.jl:248](src/Storage.jl:248)

### Minor (nice to have)

23. **A backfill-only filter version has no archive.** My standalone backfill saved a post and completion record bearing the filter hash, but created no `filters/<version>.toml`. A later filter edit can leave the original configuration unavailable for audit. Archive the exact filter bytes before the first result, using a temporary file safe for concurrent recorder startup. [Backfill.jl:330](src/Backfill.jl:330), [Storage.jl:356](src/Storage.jl:356)

24. **Finished recorder objects remain in memory until Julia exits.** Each new recorder registers an exit closure that strongly references its URI and change indexes. A weak-reference probe after a finished run and garbage collection confirmed retention. Repeated runs with newly constructed recorders in a REPL retain each archive index. Keep only active recorders in an exit-hook registry or use a weak reference. [Recorder.jl:1070](src/Recorder.jl:1070)

25. **Quarantine drops the envelope for a commit from another collection.** The callback stores `JSON.json(payload)`, losing the outer envelope and original wire text. Keeping such a commit is a reasonable ruling, but the line format promises the message as received. Pass the original message to quarantine as for other unrecognized input. [Recorder.jl:551](src/Recorder.jl:551)

26. **The feed checker can call a fresh connection a resume.** By inspection, after three HTTP 400 responses the stream reconnects without the requested cursor. The checker can take a commit from that connection and report it as the first position “after resuming.” End the diagnostic when the requested cursor is abandoned and report the refusal. [scripts/check_feed.jl:215](scripts/check_feed.jl:215), [Streaming.jl:640](src/Streaming.jl:640)

27. **An explicit `CursorTooOld` error frame retries the same cursor indefinitely.** I sent three named error envelopes followed by disconnects and observed four requests for cursor 77 and zero gaps. The plan’s handshake-only rule matches the checked live host, but the spec also names this frame and the SDK accepts other Jetstream hosts. Count this specific refusal alongside HTTP 400, keeping advisories and other disconnects out of the streak. [Streaming.jl:433](src/Streaming.jl:433), [Streaming.jl:638](src/Streaming.jl:638)

## Declined to judge

- Recovering posts already deleted before search. The spec says search cannot return them.
- Recovering every search hit. The spec documents incomplete pagination and permits a reported page cap.
- MCP server behavior. It belongs to plan 3.
- The full README rewrite, Documenter site, and CI rollout. They belong to plan 4.

## Assessment

**Ready to merge? No.** A live deletion can be checkpointed and lost, and a failed refused-resume transition can restart collection beyond an unsaved event. I reproduced both failures against temporary data folders despite the passing suite.
## What was done with each finding

Each fix has a test that failed before the fix and passes after it. After the fixes, all 3645 tests pass on Julia 1.13.5 and on Julia 1.10.14.

| Finding | Outcome | Test |
|---|---|---|
| Critical 1 | Fixed. Before the recorder passes over an edit or a deletion of a post it does not know, it reads `backfill/` again. | "a deletion of a post that the gap filler saved since the last read" |
| Critical 2 | Fixed. The gap is written first, then the first event after the gap becomes the pending start, and then `position.txt` is renamed. | "a refused resume keeps the saved position until the gap is written" |
| Important 3 | Fixed in part. A connection that opens after `stop!` closes at once, with no callback. The `stop!` method still returns after 5 seconds while a late handshake runs. | "a connection that opens after stop! calls no callback" |
| Important 4 | Fixed. A gap starts at the feed time of the last event of the run, or else at `state/last_collection.txt`, which now holds the feed time of the event at the saved position. | "a gap starts at the feed time of the last event before it" |
| Important 5 | Fixed. An hour that had not ended when its searches began is searched, but not recorded as filled. | "an hour that has not ended is searched but not recorded as filled" |
| Important 6 | Fixed. The gap filler reads the lines that the recorder added to `matched/` before it saves each page. A post saved between that read and the save can still appear twice. | "a post that the live feed saves during a search is not saved again" |
| Important 7 | Fixed. The gap filler adds the line break to a whole last line that has none before it reads `backfill/`. | "a line that a crash left without its line break is not saved twice" |
| Important 8 | Fixed. A page without a list of posts, and a cursor that comes back, end the run with an error, and the hour gets no line. | "a search answer without posts, and a cursor that comes back, end the run" |
| Important 9 | Fixed. The first event's position is saved before the space check. | "the first event keeps its retry point when the space check halts" |
| Important 10 | Deferred as minor. Jetstream positions have 16 digits. | |
| Important 11 | Fixed. The exit function saves the position before it writes the heartbeat. | "the exit function saves the position" |
| Important 12 | Deferred as minor. The loss needs a power cut seconds after a new folder is made. | |
| Important 13 | Deferred as minor. The case needs an unwritable `state/` folder and a finished heartbeat left from a timed run. | |
| Important 14 | Fixed. The watchdog reports an unreadable settings file or log as unhealthy, with the notification. A missing settings file with an old finished heartbeat is not changed: a recorder that starts without settings writes a halted heartbeat. | "a log that cannot be read does not hide the heartbeat", "scripts: watchdog.jl" |
| Important 15 | Deferred as minor. Only a hand edit makes such a heartbeat. | |
| Important 16 | Fixed. The reads of saved posts yield every 1,000 lines, and the watchdog judges a recorder in `starting` by the age of its heartbeat alone. | "a recorder that is still reading its saved posts is not quiet" |
| Important 17 | Fixed. The gap filler keeps only the addresses and the `cid`s, and reads nothing when no hour needs a search. | "the gap filler reads the saved files only when an hour needs a search" |
| Important 18 | Fixed. A lock file of this version is removed once the lock of the operating system is held. A lock file of the old recorder still keeps the folder while its process runs. | "a lock file from an earlier name of this computer does not keep a free folder" |
| Important 19 | Deferred as minor. The case needs two failures in a row. | |
| Important 20 | Deferred as minor. One hour adds tens of MB at most. The gap filler's low-space warning is also written to `logs/recorder.log`. | |
| Important 21 | Deferred as minor. Jetstream positions grow, and a failed save stops the run. | |
| Important 22 | Deferred as minor. The case needs a symbolic link in place of `position.txt`. | |
| Minor 23 to 27 | Deferred. | |
