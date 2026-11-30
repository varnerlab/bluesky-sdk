# Bluesky Recorder

Julia code that listens to Bluesky's live feed and saves the posts that match our keywords.

**This is a first version.** The keywords are temporary, it does not restart itself after a crash or reboot, and it is not ready for real data collection.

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

If saving fails, or free space is below the stop limit, it **stops with an error**. It never deletes saved posts.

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
  state/last_collection.txt        when the saved position last advanced
  logs/recorder.log                starts, connections, problems, progress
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
julia --project=. bin/run.jl 120     # about 120 seconds
julia --project=. bin/run.jl         # until you press Control+C
```

**Run only one copy at a time.** Control+C ends it immediately. The next run resumes from the last saved position, and repeats are skipped. The computer must stay awake to keep collecting.

## Settings

- `config/filters.toml`: keywords. **The current ones are temporary test values.**
- `config/settings.toml`: data folder and free-space limits. The limits (warn below 10 GB, stop below 2 GB) are placeholders.

## Tests

```
julia --project=. test/runtests.jl
```

The tests use made-up events and a pretend feed. They do not connect to Bluesky, so they do not test the real connection. Warnings and errors printed during the tests are expected. Check the final summary.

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
julia --project=. bin/check_feed.jl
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
| `src/BlueskyRecorder.jl` | All recorder code |
| `bin/run.jl` | Starts the recorder |
| `bin/check_feed.jl` | Connection check |
| `config/` | Filters and settings |
| `test/runtests.jl` | Tests |
| `docs/superpowers/plans/` | Plan for the first version |

## Limits

- Posts can be **permanently missed** if the recorder is down longer than the feed's replay window (length not documented), or if the keywords do not match.
- We do not know what the feed does when the saved position is too old. The recorder logs a "possible gap" if the first event differs from the saved position. This has not been tested against the real feed, and it cannot detect every kind of gap.
- An unrecognized message is counted and not saved. The first 20 per run are logged. If a later event is understood, the position moves past the unrecognized one.
- Saved positions belong to the feed server in the code. Do not change the server address without resetting the position.
- A half-written line left by a crash is skipped and left in the file. Analysis code must allow for this.
- Memory use and startup time grow as saved data grows.

## Not built yet

- Automatic restart after a crash or reboot
- An outside alert if the machine is off
- Replay of missed history
- A command to filter saved data again (posts that did not match are not kept)

Sentiment scoring and analysis are not part of this recorder.

## Open items

- Choose final keywords and which fields to search
- Run a longer test, including a real disconnect
- Find the replay window and how too-old positions behave
- Check the Design Basis Memo for data format, package layout and retention rules
- Check Bluesky's terms for storing posts, handling deletions and publishing data. We currently keep the earlier text of deleted posts
- Confirm the deployment machine's operating system, storage and uptime

Do not commit collected data, logs, passwords or access tokens.
