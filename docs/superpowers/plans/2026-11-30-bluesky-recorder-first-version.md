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
