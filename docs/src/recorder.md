# Recorder guide

The recorder saves the posts of Jetstream, Bluesky's live feed, that match the keywords of `config/filters.toml`, and saves every later edit and deletion of a saved post. The gap filler recovers, through Bluesky's search of posts, the posts that the recorder missed while it was down. The recorder needs no Bluesky account; the gap filler needs the credentials file, `config/credentials.toml`. Run every command of this guide from the repository folder.

## Record the posts around an event

1. Write the event's keywords in `config/filters.toml`. The file holds temporary test values.
2. Run the recorder for 120 seconds with `julia --project=. --startup-file=no scripts/record.jl 120`, to check that the packages and the settings work.
3. Start the recorder some days before the event with `bash scripts/launchd.sh install`, and let the recorder run past the event.
4. Check the recorder with `julia --project=. --startup-file=no scripts/watchdog.jl`, which exits with the code 0 when the recorder is healthy.
5. After the event, fill the gaps that the recorder noted with `julia --project=. --startup-file=no scripts/backfill.jl --gaps`, and fill the time before the recorder started with `julia --project=. --startup-file=no scripts/backfill.jl <start> <stop>`, two UTC times such as `2026-12-07T06:00:00Z`.

## Keywords

The filter file `config/filters.toml` holds one key, `keywords`, a list of text such as `keywords = ["federal reserve", "inflation"]`. The recorder reads the file only when it starts.

A new or edited post matches a keyword when the keyword appears as whole words in the post's text, its tags, its hashtags, or the title or description of its link card. Case, punctuation, and the way an accent is written do not matter, and the keyword `nfl` does not match `inflation`. Plurals and other forms of a word must be listed. The recorder does not search the descriptions of images, the addresses of links, the text of a quoted post, or the names of authors. Posts of every language are kept.

The version of the filters is the first 12 hex digits of the SHA-256 hash of the file, so any edit of the file, even of a comment, gives a new version. The recorder writes a copy of the file to `data/filters/<version>.toml`, and each saved line names the version in its `filter_version`. A change of the keywords does not check the posts saved before.

## Settings

The settings file `config/settings.toml` holds three keys. The key `data_dir` names the data folder, `data`. The recorder logs a warning when the free space of the data folder's disk falls below `warn_free_gb`, `10` GB, and halts below `stop_free_gb`, `2` GB.

## What the recorder does

A run reads the settings and the filters, checks the free space, and reads the saved files, so that the recorder knows which posts the data folder holds. The recorder then connects to the live feed at the position saved in `data/state/position.txt`. A first run, with no saved position, starts with the posts that arrive after the recorder connects.

The recorder saves each new post that matches a keyword. For a saved post, the recorder also saves each later edit and deletion, even when the edit matches no keyword, as a new line; earlier lines stay as they are. A deletion of a post that the recorder never saved is passed over. A change that arrives twice, with the same post address, operation, and version, is saved once. The recorder never deletes a saved post.

The recorder saves its position about every 5 seconds, and never past a post that the recorder has not saved. When no message arrives for 60 seconds, the recorder closes the connection and connects again. The first wait before connecting again is 1 second, and each later wait is twice the wait before, up to 60 seconds; a connection that moved the position resets the wait to 1 second.

Every 15 seconds and at each change of state, the recorder writes a heartbeat to `data/state/heartbeat.json`, with the state, the position, the counts of the run, and the free space. The state is `starting`, `connecting`, `connected`, `reconnecting`, `finished`, `stopped`, `halted`, or `crashed`.

Only one recorder can use a data folder at a time. The recorder locks `data/state/recorder.lock`, and writes its process ID to `data/state/recorder.pid`. A second recorder halts without writing a file.

The recorder adds a line to `data/state/gaps.jsonl` when posts may have been missed: when the first event after a resume comes after the saved position, and when the live feed refuses three times in a row to resume from the saved position. After three refusals, the recorder renames the saved position to `data/state/position.txt.rejected` and starts with new posts. The command `julia --project=. --startup-file=no scripts/backfill.jl --gaps` fills each gap in `data/state/gaps.jsonl`.

## Saved files

```
data/
  matched/posts-YYYY-MM-DD.jsonl      the recorder's saved lines, one JSON object per line
  backfill/posts-YYYY-MM-DD.jsonl     the gap filler's saved lines
  filters/<version>.toml              the copy of each version of the filters
  unrecognized/messages-YYYY-MM-DD.jsonl  the messages of the live feed that the recorder did not understand
  state/position.txt                  the position to resume from
  state/pending_start.txt             the first position of a run with no saved position, until the first save
  state/last_collection.txt           the feed time of the event at the saved position
  state/heartbeat.json                the recorder's state, which the watchdog reads
  state/gaps.jsonl                    the gaps that the recorder noted
  state/backfill.jsonl                the hours that the gap filler searched
  state/recorder.lock, recorder.pid   the lock of the recorder
  state/backfill.lock, backfill.pid   the lock of the gap filler
  logs/recorder.log                   the starts, connections, problems, and progress of the recorder
  logs/recorder.out.log, recorder.err.log, watchdog.log   the output of the background jobs
```

The date in the name of a file of `matched/` is the UTC day the event arrived. The table lists the fields of each line of `matched/`.

| Field | What it holds |
|---|---|
| `received_at` | The time the event reached this computer, in UTC. After a resume, the arrival time can be well after the feed time. |
| `feed_time`, `witnessed_at` | The `time` and `witnessedAt` values of the live feed. |
| `created_at` | The time of creation that the author's app wrote, which can be wrong. Empty for a deletion. |
| `operation` | `create`, `update`, or `delete`. |
| `uri` | The address of the post. |
| `change_id` | The address, the operation, and the version, which tell a repeat apart. |
| `seq` | The position of the event in the live feed. |
| `filter_version` | The version of the filters in use when the line was saved. |
| `matched_keywords`, `matched_in` | The keywords that matched and where. Empty for an edit or a deletion that the recorder kept because the post was saved before. |
| `event` | The event as the live feed sent it. |

## How a run ends

The command `julia --project=. --startup-file=no scripts/record.jl` exits with one of three codes, which the background job reads.

| End | Exit code | Started again by the background job? |
|---|---|---|
| Control+C, a stop, or the end of the given time | `0` | No |
| A halt: free space below `stop_free_gb`, a damaged position file, or a filter or settings file that is missing or cannot be used | `0` | No. The watchdog reports the halt. |
| Another recorder holds the data folder | `75` | Yes, at most once every 30 seconds |
| A crash: any other error, such as a save that failed | `1` | Yes, at most once every 30 seconds |

## Background jobs on macOS

The script `scripts/launchd.sh` sets up two background jobs of macOS for the user who is logged in.

```bash
bash scripts/launchd.sh install     # create both jobs and start them
bash scripts/launchd.sh status      # show whether the jobs are loaded, then check the recorder once
bash scripts/launchd.sh show        # print the job files without installing them
bash scripts/launchd.sh uninstall   # stop and remove both jobs; the saved posts stay
```

The recorder job starts the recorder at login, starts the recorder again after an exit code other than `0`, and runs the recorder under `caffeinate -i`, so that the Mac does not sleep while the Mac is idle. The watchdog job runs the watchdog every 10 minutes, and shows a macOS notification when the recorder needs attention.

The jobs start when the user logs in, not when the Mac powers on. A closed laptop lid, a shutdown, or a power cut stops the recording, and nothing reports a Mac that is off. A halted recorder is not started again: read the reason in `data/logs/recorder.log`, fix the cause, and run `bash scripts/launchd.sh install` again.

## Watchdog

The command `julia --project=. --startup-file=no scripts/watchdog.jl` reads `data/state/heartbeat.json` and the end of `data/logs/recorder.log`, prints a report, and exits with the code 0 when the recorder is healthy and 1 when the recorder is not. The recorder is not healthy when:

- the heartbeat is older than 120 seconds, so the recorder is dead or stuck;
- the state is `halted` or `crashed`;
- the recorder runs, but its position has not moved for 180 seconds, so the live feed or the internet is down.

The states `finished` and `stopped` count as healthy, because the run ended on purpose. The variables `STALE_SECONDS` and `QUIET_SECONDS` change the two limits, and `NOTIFY=1` turns on the macOS notification, which the watchdog job sets.

## Gap filler

The gap filler searches each keyword of `config/filters.toml` in each whole UTC hour of a range, newest posts first, 100 posts to a page, up to 50 pages for one keyword in one hour. Each post that search returns goes through the recorder's own matching. A post that matches, whose address has no `create` line in `matched/`, and that is not in `backfill/` yet, is saved in `data/backfill/`, in the file of the UTC day of its `indexedAt`. The gap filler records each hour that it searched in `data/state/backfill.jsonl`; an hour that had not ended when its search began is searched again by a later run.

```bash
# Fill every gap that the recorder noted in data/state/gaps.jsonl.
julia --project=. --startup-file=no scripts/backfill.jl --gaps

# Fill a range of times, in UTC.
julia --project=. --startup-file=no scripts/backfill.jl 2026-12-07T06:00:00Z 2026-12-07T18:00:00Z
```

The gap filler locks `data/state/backfill.lock`, not the recorder's lock, so the gap filler can run while the recorder runs. The recorder reads `backfill/` every 60 seconds, and saves the later edits and deletions of the posts that the gap filler saved.

Search cannot give three things that the live feed gives. A recovered post has no position in the live feed, the edits and deletions made before the gap filler saved the post are lost, and search misses some posts: in the checks of 2026-12-15, search returned about 95% of the posts that Bluesky counted.

The table lists the fields of each line of `backfill/`.

| Field | What it holds |
|---|---|
| `source` | `search`. |
| `searched_at` | The time of the search, in UTC. |
| `query`, `window_start`, `window_stop` | The search text and the hour that the gap filler searched. |
| `uri`, `cid` | The address of the post and the identifier of its version. |
| `created_at`, `indexed_at` | The time of creation that the author's app wrote, and the time Bluesky received the post. |
| `filter_version`, `matched_keywords`, `matched_in` | As in `matched/`. |
| `post` | The post as search returned it. |

The command `julia --project=. --startup-file=no scripts/backfill.jl` exits with `0` when the gap filler finished or halted, `1` on a search that still failed after its retries, `2` when the arguments could not be read, and `75` when another gap filler holds the data folder.
