# Bluesky Recorder

Julia code that listens to Bluesky's live feed and saves the posts that match our keywords.

**This is an early version.** The keywords are temporary, the setup that restarts it by itself (version 2, for macOS) has been written but **not yet run on a Mac**, and it is not ready for real data collection.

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

## Background

[Jetstream](https://bsky.network/docs/jetstream) is Bluesky's live feed. The recorder opens one connection, and events keep arriving. Each event says that a post was created, updated or deleted, and has a position number (`seq`). The recorder asks for post events only. The documented feed filters do not include keywords, so the code matches keywords itself.

## What it does

1. **Loads the filters** from `config/filters.toml` and keeps a copy for that filter version.
2. **Checks free disk space.**
3. **Reads the files already saved**, so it knows which posts and changes it has.
4. **Connects to the feed**, from the saved position if there is one. The first run starts with new posts only.
5. **Handles each event:** keeps it or skips it, and adds kept events to the day's file.
6. **Saves its position** about every 5 seconds while events arrive, and when a connection ends. The position only moves past events that have been handled.
7. **Reconnects** if the connection drops or is silent for 30 seconds. It waits 1 second, then doubles the wait up to 60 seconds. An understood event resets the wait.

It runs until you stop it, or for a number of seconds if you give one.

While it runs it also:

- **Writes a heartbeat** to `data/state/heartbeat.json` every 15 seconds and whenever its state changes. The state is `starting`, `connecting`, `connected`, `reconnecting`, `finished`, `stopped`, `halted` or `crashed`. The heartbeat also has the position, the counts so far and the free disk space.
- **Counts every event it receives by type** (creations, updates and deletions), including the ones it skips. The counts are in the heartbeat and the progress lines.
- **Allows one copy at a time.** `data/state/recorder.pid` holds the running copy's process ID. A second copy that finds a live recorder there halts without changing anything.

**How a run ends** (the exit code is what the restart setup uses):

| Ending | Exit code | Restarted by launchd? |
|---|---|---|
| Control+C, or the time given ran out | 0 | No |
| **Halted**: free space below the stop limit, damaged position file, missing or empty filter or settings file, or another copy running | 0 | No. The watchdog reports it |
| **Crashed**: any other error, such as a failure to save | 1 | Yes, after at least 30 seconds |

The recorder never deletes saved posts.

## What is kept

A new or updated post matches if a keyword appears in:
- the post text
- its tags
- the title or description of a link card

Image descriptions, link addresses, quoted post text and author names are **not** searched. All languages are included.

Matching ignores case, treats punctuation as spaces, and matches whole words or phrases only (`nfl` does not match `inflation`). Plurals and other word forms must be listed. A match can be a passing mention.

For a post already saved, **later updates and deletions are also saved**, even without a keyword. They are added as new lines, and earlier lines stay unchanged. Deletions of posts we never saved are skipped.

A repeated event is not saved twice. A repeat has the same post address, operation and version (`rev`).

## Saved files

```
data/
  matched/posts-YYYY-MM-DD.jsonl   saved events, one JSON entry per line
  filters/<version>.toml           the filters used
  state/position.txt               where to resume
  state/last_collection.txt        the feed time of the event at the saved position
  state/heartbeat.json             the recorder's current state, read by the watchdog
  state/recorder.pid               process ID of the running copy
  logs/recorder.log                starts, connections, problems, progress
  logs/recorder.out.log            what the recorder printed (launchd setup only)
  logs/recorder.err.log            its error output (launchd setup only)
  logs/watchdog.log                watchdog results (launchd setup only)
```

The date in a file name is the day the event **arrived** (UTC).

| Field | Meaning |
|---|---|
| `received_at` | Arrival time from our computer's clock (UTC). After a resume, it can be well after the feed time |
| `feed_time`, `witnessed_at` | The feed's `time` and `witnessedAt` values. We have not confirmed how they differ |
| `created_at` | Creation time written by the author's app. Do not assume it is accurate. Empty for deletions |
| `operation` | `create`, `update` or `delete` |
| `uri` | The post's address |
| `change_id` | Address, operation and version, used to spot repeats |
| `seq` | The feed's position number |
| `filter_version` | Filters in use when the line was saved |
| `matched_keywords`, `matched_in` | What matched and where. Empty if kept only because the post was saved before |
| `event` | The event's content as sent by the feed |

A filter version is a short ID made from the filter file. Any edit, including to a comment, creates a new one. Changing filters does not recheck earlier posts, and the saved position carries over.

## Setup

Requires [Julia](https://julialang.org/downloads/) (developed with 1.12). Run all commands from this folder. Install the packages:

```
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

The packages are [HTTP.jl](https://github.com/JuliaWeb/HTTP.jl) and [JSON.jl](https://github.com/JuliaIO/JSON.jl), listed in `Project.toml`.

## Run

Needs an internet connection. No account or API key was needed in our November 30, 2026 check.

```
julia --project=. --startup-file=no scripts/record.jl 120     # about 120 seconds
julia --project=. --startup-file=no scripts/record.jl         # until you press Control+C
```

A second copy halts if the first is still running. Control+C ends it immediately. The next run resumes from the last saved position, and repeats are skipped. The computer must stay awake to keep collecting.

## Running by itself (macOS)

`scripts/launchd.sh` sets up two background jobs for the logged-in user, using macOS's built-in launchd. Run it from anywhere, with `bash`:

```
bash scripts/launchd.sh install     # create both jobs and start them
bash scripts/launchd.sh status      # are they loaded? then one health check
bash scripts/launchd.sh show        # print the job files without installing anything
bash scripts/launchd.sh uninstall   # stop and remove both jobs (saved data stays)
```

| Job | What it does |
|---|---|
| Recorder | Starts at login. Restarts after a crash (exit code 1), at most once every 30 seconds. Runs under `caffeinate -i` so the Mac does not go to sleep from being idle |
| Watchdog | Runs every 10 minutes and raises a macOS notification if the recorder needs attention (see below) |

Before installing:
- Stop any copy you started by hand.
- Run it by hand once for a short time first (`scripts/record.jl 120`) to confirm that the packages and settings work.

Things to know:
- These are per-user jobs. They start **when the user logs in**, not at power-on. After a reboot, the Mac must log in (automatic login, or a person) before recording resumes.
- Closing a laptop's lid, a full shutdown, or a power cut stops recording. Nothing alerts anyone when the whole Mac is off.
- A notification only helps if someone sees that Mac's screen. The watchdog's text is also in `data/logs/watchdog.log`.
- A **halted** recorder is not restarted. Read the reason in the watchdog output or `data/logs/recorder.log`, fix it, then run `bash scripts/launchd.sh install` again.
- **Stopping the job** with `uninstall` sends a termination signal. We have not checked whether Julia finishes cleanly on it. At most about 5 seconds of position progress can be lost, and the next start resumes from the saved position.

## Watchdog

```
julia --project=. --startup-file=no scripts/watchdog.jl        # one check; exit code 0 means healthy
```

It reads `data/state/heartbeat.json` and reports as **unhealthy** when:
- the heartbeat is older than 120 seconds (dead or stuck)
- the state is `halted` or `crashed`
- the state is `connected`, `connecting` or `reconnecting` but no event has arrived for 180 seconds (the live feed normally sends many per second). This also catches a recorder that keeps retrying while the feed is down. On 2026-12-07 the feed returned "status 503" and went silent for several minutes, and the recorder kept retrying, so the first version of the watchdog would have called that healthy.

It also shows the last few warnings and errors from the log. It treats `stopped` and `finished` as healthy, because the recorder ended on purpose. The limits can be changed with `STALE_SECONDS` and `QUIET_SECONDS`. `NOTIFY=1` turns on the macOS notification (the launchd job sets it).

## Settings

- `config/filters.toml`: keywords. **The current ones are temporary test values.**
- `config/settings.toml`: data folder and free-space limits. The limits (warn below 10 GB, stop below 2 GB) are placeholders.

## Tests

```
julia --project=. test/runtests.jl
```

The tests use made-up events and a pretend feed. They also cover the heartbeat, the one-copy lock, exit codes and the watchdog's checks. They do not connect to Bluesky, do not test launchd, and do not run the recorder as a separate process. Warnings and errors printed during the tests are expected. Check the final summary.

## Testing so far

All on a Mac on November 30, 2026, with the temporary keywords.

- **Tests:** all passed.
- **First live run (120 seconds):** one connection, 3,182 events, 4 saved (3 creations, 1 update), none unrecognized. A separate script confirmed that each saved post contains its reported keyword. It did not check skipped posts for missed matches.
- **Resume run (120 seconds, started about 93 seconds after the first ended):** it resumed from the saved position with no "possible gap" warning. Some saved posts had feed times from while the recorder was stopped, so the feed replayed them. It received 69,366 events and saved 15, none unrecognized.
- **Saved file after both runs:** 19 lines, no repeated changes, positions in increasing order.

**Unexplained burst:** the resume run received 67,642 events in its first minute and 1,724 in its second. The first run received about 1,600 per minute. Positions in the saved file suggest much of the extra arrived around 06:30:12 to 06:30:14 UTC (feed time). Skipped events are not stored or counted by type, so we do not know what they were.

A network drop during a run has not been tested against the real feed, and these runs do not show that nothing was missed.

## Connection check

```
julia --project=. --startup-file=no scripts/check_feed.jl
```

It listens briefly, tests resuming, and prints a summary without saving feed data. On November 30, 2026, one run of about 15 seconds on a Mac:
- received 403 events (381 creations, 22 deletions, no updates)
- showed 0.011 to 0.682 seconds (middle value 0.081) between feed time and the Mac's clock, which also includes any clock error
- re-sent the last event after resuming
- received data at a rate of about 2.4 GB per day, for all post events before keyword filtering

This short sample does not show typical traffic or delay. The 2.4 GB is download traffic, not the size of saved matches.

## Code layout

| File | Contents |
|---|---|
| `src/Recorder.jl` | The recorder |
| `scripts/record.jl` | Starts the recorder |
| `scripts/check_feed.jl` | Connection check |
| `scripts/watchdog.jl` | Health check that reads the heartbeat |
| `scripts/launchd.sh` | Installs the macOS background jobs |
| `config/` | Filters and settings |
| `test/runtests.jl` | Tests |
| `docs/superpowers/plans/` | Plans for version 1 and version 2 |

## Limits

- Posts can be **permanently missed** if the recorder is down longer than the feed's replay window (length not documented), or if the keywords do not match.
- **Tested 2026-12-07:** when the saved position was a week old, the feed refused every resume with "status 400" and the recorder never connected. The recorder now gives up on a refused position after 3 refusals in a row, starts from new posts, logs a loud "refused to resume" warning, counts a gap in `state/heartbeat.json`, and keeps the old position in `data/state/position.txt.rejected`. Posts from the stopped period are lost. A dropped network does not trigger this, and the recorder keeps waiting for its saved position. We still do not know exactly how old a position can be before the feed refuses it, and the recorder cannot detect every other kind of gap.
- An unrecognized message is counted and not saved. The first 20 per run are logged. If a later event is understood, the position moves past the unrecognized one.
- Saved positions belong to the feed server in the code. Do not change the server address without resetting the position.
- A half-written line left by a crash is skipped and left in the file. Analysis code must allow for this.
- Memory use and startup time grow as saved data grows.

## Not built yet

- A real-Mac test of the launchd setup (written, not yet run)
- Starting at power-on instead of at login (this needs an administrator-level service)
- An outside alert if the machine is off
- Replay of missed history
- A command to filter saved data again (posts that did not match are not kept)

Sentiment scoring and analysis are not part of this recorder.

## Open items

- Choose final keywords and which fields to search
- Run a longer test, including a real disconnect
- Find the exact replay window (a week-old position is refused; the cutoff is unknown)
- Decide with the professor whether the recorder should start at login (as now) or at power-on, and whether the Mac can have automatic login
- Check the Design Basis Memo for data format, package layout and retention rules
- Check Bluesky's terms for storing posts, handling deletions and publishing data. We currently keep the earlier text of deleted posts
- Confirm the deployment machine's operating system, storage and uptime

Do not commit collected data, logs, passwords or access tokens.
