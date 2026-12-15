# Codex review of the recorder, 2026-12-15

Codex reviewed commit `a5ab4ca` read-only, in a copy of the repository that held only committed files. Every file and line reference is to that commit. The design in `docs/superpowers/specs/2026-12-15-bluesky-sdk-design.md` refers to the findings by the numbers used here.

## Summary of what Codex ran

I reviewed commit `a5ab4ca` and ran `julia --project=. test/runtests.jl` on macOS with Julia 1.13.5. **All 141 assertions in 18 test sets passed.** I also ran temporary feed, filesystem, concurrency and signal probes, checked the shell syntax, linted both generated plists, and exercised the installer with a mocked `launchctl`. The repository remained clean. I could not verify the live feed, an actual LaunchAgent installation, recovery from physical power loss, or behavior specific to the manifest’s Julia 1.12.7 runtime.

## High

1. **Two starts can both acquire the PID lock and save the same change.**  
   Reproduced with two Julia processes. Both read the same stale PID before either wrote its own. Both then claimed ownership and appended the identical `change_id`. By inspection, even sequential starts can bypass the check if the owner was launched as `run.jl` from `bin/`, because the process command must contain the literal `bin/run.jl`. Hold an OS-backed exclusive lock for the entire run and use the PID only to identify its owner. [BlueskyRecorder.jl:492](src/BlueskyRecorder.jl:492), [BlueskyRecorder.jl:499](src/BlueskyRecorder.jl:499), [BlueskyRecorder.jl:505](src/BlueskyRecorder.jl:505)

2. **A later commit moves the checkpoint past an unhandled post.**  
   Reproduced with cursor 100, an unknown operation at 101 and a valid commit at 102. The recorder saved 102 as its resume position. In a separate probe, a create at 101 with no `record` was counted as `not_matched` and checkpointed immediately. Validate operation-specific fields before matching. For an undecodable data event, retain the last safe cursor and halt or durably quarantine the message before continuing. Handle known control messages separately. [BlueskyRecorder.jl:246](src/BlueskyRecorder.jl:246), [BlueskyRecorder.jl:258](src/BlueskyRecorder.jl:258), [BlueskyRecorder.jl:566](src/BlueskyRecorder.jl:566), [BlueskyRecorder.jl:593](src/BlueskyRecorder.jl:593)

3. **An older or malformed sequence can rewind the saved position.**  
   Reproduced by resuming at 100 and receiving 99. The next checkpoint was 99. A JSON `seq` of `true` also passed Julia’s `Integer` check and produced cursor 1. Validate incoming and persisted cursors as nonnegative, in-range integers, excluding booleans. Handle older replays without lowering the highest safely handled position. [BlueskyRecorder.jl:303](src/BlueskyRecorder.jl:303), [BlueskyRecorder.jl:328](src/BlueskyRecorder.jl:328), [BlueskyRecorder.jl:593](src/BlueskyRecorder.jl:593)

4. **The recorder can abandon a usable cursor or retry an explicitly refused cursor indefinitely.**  
   Reproduced with cursor 77 and the sequence `HTTP 400, network failure, HTTP 400, network failure, HTTP 400`. The sixth connection omitted the cursor. Conversely, four `TooOld` error envelopes followed by disconnects all retried 77. Classify refusals from the handshake or protocol error, reset the streak on any other outcome, and abandon a cursor only after three consecutive refusals of that cursor. [BlueskyRecorder.jl:305](src/BlueskyRecorder.jl:305), [BlueskyRecorder.jl:583](src/BlueskyRecorder.jl:583), [BlueskyRecorder.jl:625](src/BlueskyRecorder.jl:625), [BlueskyRecorder.jl:637](src/BlueskyRecorder.jl:637)

5. **A failed checkpoint replacement can erase the last good cursor.**  
   Reproduced by injecting a rename failure and interrupting the forced `mv` fallback. Cursor 77 disappeared, 78 remained in `.part`, and `load_position` returned `nothing`, which starts the next run from new posts. A directory at `position.txt` was also replaced along with its contents. Separately, by inspection, only file contents are synced, so power loss can lose a new daily file’s directory entry even if a later checkpoint survives. Reject unexpected state-file types, use a same-directory rename that leaves the old file intact on failure, and sync the affected parent directories before treating a checkpoint as durable. [BlueskyRecorder.jl:173](src/BlueskyRecorder.jl:173), [BlueskyRecorder.jl:190](src/BlueskyRecorder.jl:190), [BlueskyRecorder.jl:327](src/BlueskyRecorder.jl:327), [BlueskyRecorder.jl:419](src/BlueskyRecorder.jl:419)

6. **A failed first save loses the position needed to retry it.**  
   Reproduced by blocking the first matching append at sequence 10 in a fresh store. After repairing the destination, the next run connected without a cursor and saved only the new post at 15. The existing write-failure test seeds a previous cursor. Persist the first received sequence as a pending inclusive retry point, separate from the completed checkpoint, and report an incomplete initial run if recovery is impossible. [BlueskyRecorder.jl:279](src/BlueskyRecorder.jl:279), [BlueskyRecorder.jl:552](src/BlueskyRecorder.jl:552), [BlueskyRecorder.jl:631](src/BlueskyRecorder.jl:631), [runtests.jl:241](test/runtests.jl:241)

7. **A startup halt can leave launchd idle and the watchdog reporting healthy.**  
   Reproduced by finishing a timed run, removing `settings.toml` and starting again. The second run exited 0 before acquiring the lock. Its predecessor’s `finished` heartbeat remained, so the watchdog returned healthy and launchd’s exit policy would leave the recorder stopped. Malformed settings can also make the watchdog throw before notifying. Record startup failures at a path the watchdog can locate independently of the settings file, and route configuration-read failures through its unhealthy reporting path. [BlueskyRecorder.jl:684](src/BlueskyRecorder.jl:684), [BlueskyRecorder.jl:700](src/BlueskyRecorder.jl:700), [watchdog.jl:33](bin/watchdog.jl:33), [watchdog.jl:99](bin/watchdog.jl:99), [launchd.sh:66](bin/launchd.sh:66)

## Medium

8. **Restarting can save an earlier post that correctly failed the filter.**  
   Reproduced with a nonmatching create at 11 and its first matching update at 12. On restart with checkpoint 10, the rebuilt store already considered the URI saved. Replay appended the create after the update, leaving sequences `[12, 11]`. Rebuild the earliest retained sequence for each URI and apply the rule for later edits and deletions only from that point onward. [BlueskyRecorder.jl:226](src/BlueskyRecorder.jl:226), [BlueskyRecorder.jl:255](src/BlueskyRecorder.jl:255), [BlueskyRecorder.jl:260](src/BlueskyRecorder.jl:260)

9. **Control+C and SIGTERM bypass the shutdown code in the actual script.**  
   Reproduced by sending each signal to `bin/run.jl` with an idle test transport. Both subprocesses died by signal, left `recorder.pid` behind and left the heartbeat at `connecting`. The exit-code test calls `end_run!` directly. Enable catchable SIGINT in the entry point and arrange for SIGTERM to request shutdown. Close the receive loop, checkpoint the last completed event, publish `stopped` and release ownership before exiting successfully. [run.jl:14](bin/run.jl:14), [BlueskyRecorder.jl:619](src/BlueskyRecorder.jl:619), [BlueskyRecorder.jl:676](src/BlueskyRecorder.jl:676), [runtests.jl:290](test/runtests.jl:290)

10. **WebSocket control traffic can defeat the silence timeout, and retry sleeps can overrun a timed run.**  
    Found by reading the pinned HTTP.jl reader. A ping every ten seconds rearms the socket’s 30-second idle timeout without delivering a message to `receive`. Both the recorder and the feed checker can stay blocked indefinitely. I also reproduced a 0.15-second run taking 1.01 seconds after a failed connection because it slept the full back-off. Enforce a monotonic message deadline that can cancel a blocked read, and cap connection and retry waits by the remaining run time. [BlueskyRecorder.jl:386](src/BlueskyRecorder.jl:386), [BlueskyRecorder.jl:610](src/BlueskyRecorder.jl:610), [BlueskyRecorder.jl:657](src/BlueskyRecorder.jl:657), [check_feed.jl:36](bin/check_feed.jl:36)

11. **Errors and repeats can keep the watchdog green while recording makes no progress.**  
    Reproduced a healthy watchdog result for a run receiving only malformed messages. Five reconnects that each replayed only the saved event also left the cursor unchanged and requested waits of `[1, 1, 1, 1, 1]`. Every message refreshes `last_event_unix`, and every understood replay resets the back-off. Track the last understood event and the last cursor advance separately. Use forward progress to detect a stalled feed and to reset repeated failed reconnects. [BlueskyRecorder.jl:565](src/BlueskyRecorder.jl:565), [BlueskyRecorder.jl:595](src/BlueskyRecorder.jl:595), [watchdog.jl:111](bin/watchdog.jl:111)

12. **Free-space enforcement stops during outages and can run after the write it should prevent.**  
    Reproduced nine failed connections with the disk probe dropping to zero after startup. Heartbeats reported `free_gb = 0` while the recorder continued reconnecting and writing logs. On startup the PID and filter archive are written before the check. On the message path a matching append precedes the periodic check. Check space before startup writes and before the first append when a check is due. Continue checking during outages so low space takes the intended halt path. [BlueskyRecorder.jl:505](src/BlueskyRecorder.jl:505), [BlueskyRecorder.jl:531](src/BlueskyRecorder.jl:531), [BlueskyRecorder.jl:563](src/BlueskyRecorder.jl:563), [BlueskyRecorder.jl:598](src/BlueskyRecorder.jl:598), [BlueskyRecorder.jl:655](src/BlueskyRecorder.jl:655)

13. **Valid TOML can disable the disk guard or trigger a launchd crash loop.**  
    Reproduced with `stop_free_gb = nan`, which passed validation and makes the stop comparison false. An empty settings file silently selected defaults. A quoted threshold, a scalar keyword string and a mixed keyword array raised `MethodError`, which maps to crash exit 1. Validate required settings, the directory string, finite thresholds satisfying `0 ≤ stop ≤ warn`, and an array of keyword strings. Report configuration errors as a deliberate halt with the offending key. [BlueskyRecorder.jl:94](src/BlueskyRecorder.jl:94), [BlueskyRecorder.jl:345](src/BlueskyRecorder.jl:345), [BlueskyRecorder.jl:372](src/BlueskyRecorder.jl:372), [BlueskyRecorder.jl:678](src/BlueskyRecorder.jl:678)

14. **A filter-version archive can contain different or incomplete bytes.**  
    Reproduced by changing the filter file between parsing and copying. The archive was named `ae69c544c69e.toml`, but its contents hashed to `6a2eedd29d09`. Under a file-size limit, `write_atomic` also returned success after writing 8,192 of 200,000 bytes. Read the filter once, hash and archive those same bytes, verify existing archives, and check write counts before publishing a replacement. [BlueskyRecorder.jl:88](src/BlueskyRecorder.jl:88), [BlueskyRecorder.jl:97](src/BlueskyRecorder.jl:97), [BlueskyRecorder.jl:186](src/BlueskyRecorder.jl:186), [BlueskyRecorder.jl:531](src/BlueskyRecorder.jl:531)

15. **An exiting recorder can overwrite its successor’s heartbeat.**  
    Reproduced by scheduling a second run immediately after the first released its lock on an error. The second run published `finished`, then the first replaced it with `halted`. Write the terminal heartbeat while the process still owns the lock, and release the lock as the final cleanup step. [BlueskyRecorder.jl:688](src/BlueskyRecorder.jl:688), [BlueskyRecorder.jl:709](src/BlueskyRecorder.jl:709), [BlueskyRecorder.jl:713](src/BlueskyRecorder.jl:713)

16. **A long startup or reconnect wait can leave the watchdog reading an obsolete heartbeat.**  
    Found by reading. The recorder rebuilds its entire saved-post index before publishing `starting`. During a long rebuild the watchdog can report the previous run’s `finished` state or declare the process dead from a stale heartbeat. A 60-second back-off also exceeds the promised 15-second heartbeat interval. Publish `starting` once ownership is acquired and refresh health during indexing and waits, with a separate timestamp for actual progress. [BlueskyRecorder.jl:217](src/BlueskyRecorder.jl:217), [BlueskyRecorder.jl:534](src/BlueskyRecorder.jl:534), [BlueskyRecorder.jl:545](src/BlueskyRecorder.jl:545), [BlueskyRecorder.jl:657](src/BlueskyRecorder.jl:657)

17. **LaunchAgent logs ignore the configured data disk.**  
    Reproduced by setting `data_dir = "elsewhere"` and rendering both jobs. Recorder stdout, stderr and watchdog output still pointed into the checkout’s `data/logs`. With an external collection volume, these logs can fill a different disk from the one the recorder monitors. Resolve `data_dir` with the recorder’s settings rules before creating the log directory and writing the plists. [settings.toml:1](config/settings.toml:1), [launchd.sh:31](bin/launchd.sh:31), [launchd.sh:72](bin/launchd.sh:72), [launchd.sh:104](bin/launchd.sh:104)

18. **A failed installation can leave the recorder running without its watchdog.**  
    Reproduced with a mocked `launchctl` that accepted the recorder and rejected the watchdog. The installer issued both bootouts before either bootstrap, then exited with only the recorder marked as loaded. It also writes directly to both final plist paths before linting. Stage and lint both files before replacement, preserve the prior definitions, and roll back a partial bootstrap. [launchd.sh:116](bin/launchd.sh:116), [launchd.sh:119](bin/launchd.sh:119), [launchd.sh:122](bin/launchd.sh:122)

## Low

19. **A keyword present only in a rich-text tag is missed.**  
    Reproduced with visible text `Football` and a `facets[].features[]` tag of `nfl`. The recorder searched the top-level `tags` array and returned no match. Include the `tag` value of `app.bsky.richtext.facet#tag` features among the searchable tags. [BlueskyRecorder.jl:112](src/BlueskyRecorder.jl:112), [BlueskyRecorder.jl:115](src/BlueskyRecorder.jl:115)

20. **Equivalent Unicode spellings produce different keyword matches.**  
    Reproduced with keywords `café` and `cafe`. A post spelling `café` with a combining acute accent matched only `cafe`, because the accent became a word boundary. Normalize keywords and post text consistently and preserve combining marks within words. [BlueskyRecorder.jl:79](src/BlueskyRecorder.jl:79), [BlueskyRecorder.jl:94](src/BlueskyRecorder.jl:94), [BlueskyRecorder.jl:133](src/BlueskyRecorder.jl:133)

21. **Malformed heartbeat fields can produce a healthy verdict or suppress notification.**  
    Reproduced with a fresh heartbeat containing `state = "bogus"`, which returned healthy. A string-valued `unix` threw `MethodError` before notification. Validate the heartbeat object, state, timestamps and counters before computing ages. Return an unhealthy diagnostic through the usual notification path for invalid fields. [watchdog.jl:73](bin/watchdog.jl:73), [watchdog.jl:78](bin/watchdog.jl:78), [watchdog.jl:127](bin/watchdog.jl:127), [watchdog.jl:141](bin/watchdog.jl:141)

22. **The status command exits successfully when both jobs are absent and the watchdog fails.**  
    Reproduced with both job lookups failing and a missing heartbeat. `launchd.sh status` printed `UNHEALTHY` and exited 0. Print both job checks and the watchdog report, then return nonzero if a required job is absent or the watchdog fails. [launchd.sh:132](bin/launchd.sh:132), [launchd.sh:137](bin/launchd.sh:137)

23. **The feed checker can misreport a successful inclusive resume.**  
    Reproduced with an informational envelope followed by the requested sequence 77. The checker recorded `[nothing, 77]` and reported that the first position differed. Compare the first valid commit sequence, report protocol errors separately, and report an inconclusive check if no commit arrives. [check_feed.jl:116](bin/check_feed.jl:116), [check_feed.jl:119](bin/check_feed.jl:119), [check_feed.jl:122](bin/check_feed.jl:122)

24. **The watchdog loads the entire log to display five warnings.**  
    Found by reading. Each scheduled check materializes every line of the continuously growing recorder log before examining the newest entries. A sufficiently large log can exhaust the watchdog’s memory before it reports or notifies. Read backwards in bounded chunks and stop after finding five relevant lines. [watchdog.jl:55](bin/watchdog.jl:55), [watchdog.jl:121](bin/watchdog.jl:121), [launchd.sh:102](bin/launchd.sh:102)