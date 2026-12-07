# Bluesky Recorder: First Version Plan

**Goal:** A recorder that reads the Jetstream live feed, saves posts matching our keywords, and resumes after disconnects.

**Spec:** [DSAI-1 Bluesky and GDELT Recorders: Initial Design](https://claude.ai/artifact/9zukvyZMvduXYZDDoYKHe1)

**Tech stack:** Julia 1.12, HTTP.jl 2.16.0, JSON.jl 1.13.4.

## Decisions

| Topic | Decision |
|---|---|
| Fields searched | Post text, tags, link card title and description |
| Storage | One JSON line per saved change, in a file per arrival day, never rewritten |
| Repeat detection | Post address + operation + `rev` |
| Knowledge of saved posts | Rebuilt from the saved files at startup |
| Resume position | Saved about every 5 seconds, only after events are handled |
| Reconnect waits | 1 second, doubling to at most 60 |
| Disk limits | Warn below 10 GB, stop below 2 GB (placeholders) |

## What the connection check showed (2026-11-30, one run of about 15 seconds)

- Connected without an API key.
- 403 events: 381 creates, 22 deletes, no updates.
- Events had `$type`, `collection`, `did`, `operation`, `rev`, `rkey`, `seq`, `time`, `witnessedAt`; creates also had `cid` and `record`.
- Feed time to the Mac's clock: 0.011 to 0.682 seconds, middle 0.081.
- Resuming from a position sent that event again.

## Review focus

1. Position older than the feed's replay window: behavior unknown. A different first position is logged as a possible gap; an error message is logged.
2. Power loss during a write: a half line is left in place and skipped.
3. Only one update has been saved from the real feed. An update can belong to an old post that is new to us.
   Also unexplained: a burst of tens of thousands of events during the first resume run (see the README).
4. Memory and startup time grow with the number of saved posts.
5. Two copies running at once would write to the same files. Nothing prevents this.

## Later

Automatic restart after a crash or reboot, an outside check for a powered-off machine, replay of missed history, and the Design Basis Memo review.

---

# Version 2: running by itself (2026-12-07)

**Goal:** The recorder starts at login, restarts after a crash, reports its health, and never runs twice.

**Based on:** the heartbeat, watchdog and clean-shutdown approach in `kalshi-sdk` (`scripts/record.jl`, `scripts/watchdog.jl`, `src/Recorder.jl`). It does not restart a dead recorder; the restart part is new here.

**Target machine:** a Mac (confirmed by Samaa on 2026-12-07).

## Decisions

| Topic | Decision |
|---|---|
| Restart | launchd `KeepAlive` with `SuccessfulExit = false`, 30 second throttle |
| Exit codes | 0 = stopped or halted (no restart), 1 = crashed (restart) |
| Halting errors | `HaltRecorder`: disk below stop limit, damaged position file, missing or empty filters, missing settings, another copy running |
| Heartbeat | `data/state/heartbeat.json`, every 15 seconds, atomic rename |
| One copy | `data/state/recorder.pid`; stale files are told apart with `ps -p <pid> -o command=` containing `bin/run.jl` |
| Watchdog | Reads the heartbeat; stale limit 120 s, quiet limit 180 s; launchd runs it every 10 minutes with notifications |
| Sleep | `caffeinate -i` around the recorder |
| Not copied from Kalshi | Hourly files and gzip (saved matches are small); direct-to-disk raw stream |
| Style | Kept the existing style of this repository rather than the Kalshi style |

## Review focus

1. A halted recorder is not restarted. The watchdog is the only thing that reports it.
2. launchd starts at login, not power-on.
3. Julia's behavior on the termination signal has not been checked.
4. A crash loop restarts every 30 seconds with no limit.
5. The log file grows without a limit (about one progress line per minute).
6. Whole-Mac outages are not detected by anything.
