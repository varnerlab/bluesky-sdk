# Recorder guide

The recorder saves the posts of Jetstream, Bluesky's live feed, that match the keywords of `config/filters.toml`, and saves every later edit and deletion of a saved post. The gap filler recovers, through Bluesky's search of posts, the posts that the recorder missed while it was down. The recorder needs no Bluesky account; the gap filler needs the credentials file, `config/credentials.toml`. Run every command of this guide from the repository folder.

## Record the posts around an event

1. Write the event's keywords in `config/filters.toml`. The file holds temporary test values.
2. Run the recorder for 120 seconds with `julia --project=. --startup-file=no scripts/record.jl 120`, to check that the packages and the settings work. Stop any other recorder that you started by hand, so that the new recorder can lock the data folder.
3. Start the recorder some days before the event, and let the recorder run past the event. On a Mac, the command `bash scripts/launchd.sh install` runs the recorder as a background job. On another computer, run the command `julia --project=. --startup-file=no scripts/record.jl` in a terminal that stays open.
4. Run `julia --project=. --startup-file=no scripts/watchdog.jl` twice, a few minutes apart. Each report must show the state `connected`, and the position must move between the two reports. The watchdog also exits with the code 0 after a run that ended on purpose, which records nothing. The line `Recorder started. filter_version=<version>` in `data/logs/recorder.log` names the version of the filters in use.
5. After the event, fill the gaps that the recorder noted with `julia --project=. --startup-file=no scripts/backfill.jl --gaps`, and fill the time before the recorder started with `julia --project=. --startup-file=no scripts/backfill.jl <start> <stop>`, two UTC times such as `2026-12-07T06:00:00Z`.

## Keywords

The filter file `config/filters.toml` holds one key, `keywords`, a list of text such as `keywords = ["federal reserve", "inflation"]`. The recorder reads the file only when it starts.

A new or edited post matches a keyword when the keyword appears as whole words in the post's text, its tags, its hashtags, or the title or description of its link card. Case, punctuation, and the way an accent is written do not matter, and the keyword `nfl` does not match `inflation`. Plurals and other forms of a word must be listed. The recorder does not search the descriptions of images, the addresses of links, the text of a quoted post, or the names of authors. Posts of every language are kept.

The version of the filters is the first 12 hex digits of the SHA-256 hash of the file, so any edit of the file, even of a comment, gives a new version. Each time the recorder starts, the recorder writes a copy of the file to `data/filters/<version>.toml`. Each line of `data/matched/` and `data/backfill/` names the version of the filters in its `filter_version`. The gap filler writes no copy, so a version that only the gap filler has used has no copy in `data/filters/` until the recorder starts with that filter file. A change of the keywords does not check the posts saved before.

## Settings

The settings file `config/settings.toml` holds three keys. The key `data_dir` names the data folder, `data`. A relative folder is inside the repository folder, and a full path names a folder elsewhere. The recorder logs a warning when the free space of the data folder's disk falls below `warn_free_gb`, `10` GB, and halts below `stop_free_gb`, `2` GB.

## What the recorder does

A run reads the settings and the filters, checks the free space, and reads the saved files, so that the recorder knows which posts the data folder holds. The recorder then connects to the live feed at the position saved in `data/state/position.txt`. A first run, with no saved position, starts with the posts that arrive after the recorder connects.

The recorder saves each new post that matches a keyword. For a saved post, the recorder also saves each later edit and deletion, even when the edit matches no keyword, as a new line; earlier lines stay as they are. A deletion of a post that the recorder never saved is passed over. A change that arrives twice, with the same post address, operation, and version, is saved once. The recorder never deletes a saved post.

The recorder saves its position about every 5 seconds, and never past an event that the recorder has not yet saved or passed over. When no message arrives for 60 seconds, the recorder closes the connection and connects again. The first wait before connecting again is 1 second, and each later wait is twice the wait before, up to 60 seconds; a connection that moved the position resets the wait to 1 second.

Every 15 seconds and at each change of state, the recorder writes a heartbeat to `data/state/heartbeat.json`, with the state, the position, the counts of the run, and the free space. The state is `starting`, `connecting`, `connected`, `reconnecting`, `finished`, `stopped`, `halted`, or `crashed`.

Only one recorder can use a data folder at a time. The recorder locks `data/state/recorder.lock`, and writes its process ID to `data/state/recorder.pid`. A second recorder halts without writing a file.

The recorder adds a line to `data/state/gaps.jsonl` when posts may have been missed: when the first event after a resume comes after the saved position, and when the live feed has refused three times in a row to resume from the saved position. After three refusals, the recorder starts with new posts. At the first event that arrives after the refusals, the recorder notes the gap and renames the saved position to `data/state/position.txt.rejected`; until that event arrives, the files of `data/state/` do not show the refusal. The command `julia --project=. --startup-file=no scripts/backfill.jl --gaps` fills each gap in `data/state/gaps.jsonl`.

## Saved files

The paths of this guide start with `data/`, the data folder of `config/settings.toml`. With another `data_dir`, the same files sit in the folder that `data_dir` names.

```
data/
  matched/posts-YYYY-MM-DD.jsonl      the recorder's saved lines, one JSON object per line
  backfill/posts-YYYY-MM-DD.jsonl     the gap filler's saved lines
  filters/<version>.toml              the copy of each version of the filters that the recorder started with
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

The date in the name of a file of `matched/` is the UTC day the event arrived. An edit that adds a keyword to a post that the recorder never saved is saved as an `update` line, so a post can have no `create` line. The address of a post, `uri`, joins the lines of `matched/` and `backfill/`. A line of `unrecognized/` holds `received_at`, `note`, which says why the recorder did not understand the message, and `message`, the text of the message; the line has no `filter_version`. The table lists the fields of each line of `matched/`.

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
| `event` | The event that the live feed sent: the `payload` object of the message, read as JSON and written again. |

After a resume, the live feed replays the events that the recorder missed, and the `received_at` of a replayed event is the time of the replay. A line whose `received_at` is well after its `feed_time` came from a replay, so its `received_at` is not the time the post appeared.

## How a run ends

The command `julia --project=. --startup-file=no scripts/record.jl` exits with one of three codes, which the background job reads.

| End | Exit code | Started again by the background job? |
|---|---|---|
| Control+C, a stop, or the end of the given time | `0` | No |
| A halt: free space below `stop_free_gb`, a damaged position file, or a filter or settings file that is missing or holds a wrong value | `0` | No. The watchdog reports the halt. |
| Another recorder holds the data folder | `75` | Yes, at most once every 30 seconds |
| A crash: any other error, such as a save that failed or a filter file that cannot be opened | `1` | Yes, at most once every 30 seconds |

## Background jobs on macOS

The script `scripts/launchd.sh` sets up two background jobs of macOS for the user who is logged in.

```bash
bash scripts/launchd.sh install     # create both jobs and start them
bash scripts/launchd.sh status      # show whether the jobs are loaded, then check the recorder once
bash scripts/launchd.sh show        # print the job files without installing them
bash scripts/launchd.sh uninstall   # stop and remove both jobs; the saved posts stay
```

The recorder job starts the recorder at login, starts the recorder again after an exit code other than `0`, and runs the recorder under `caffeinate -i`, so that an idle Mac does not go to sleep. The watchdog job runs the watchdog every 10 minutes, and shows a macOS notification when the recorder needs attention.

The jobs start when the user logs in, not when the Mac powers on. A closed laptop lid, a shutdown, or a power cut stops the recording, and nothing reports a Mac that is off. A halted recorder is not started again: read the reason in the report of the watchdog, which takes the reason from the heartbeat, fix the cause, and run `bash scripts/launchd.sh install` again.

## Watchdog

The command `julia --project=. --startup-file=no scripts/watchdog.jl` reads `data/state/heartbeat.json` and the end of `data/logs/recorder.log`, prints a report, and exits with the code 0 when the recorder is healthy and 1 when the recorder is not. The recorder is not healthy when:

- the heartbeat is older than 120 seconds, so the recorder is dead or stuck;
- the state is `halted` or `crashed`;
- the recorder runs, but its position has not moved for 180 seconds, so the live feed or the internet is down.

The states `finished` and `stopped` count as healthy, because the run ended on purpose. The environment variables `STALE_SECONDS` and `QUIET_SECONDS` change the two limits, and `NOTIFY=1` turns on the macOS notification, which the watchdog job sets.

## Gap filler

The gap filler searches each keyword of `config/filters.toml` in each whole UTC hour of a range, newest posts first, 100 posts to a page, up to 50 pages for one keyword in one hour. Each post that search returns goes through the recorder's own matching. A post that matches, whose address has no `create` line in `matched/`, and that is not in `backfill/` yet, is saved in `data/backfill/`, in the file of the UTC day of its `indexedAt`. The gap filler records each hour that it searched in `data/state/backfill.jsonl`; an hour that had not ended when its search began is searched again by a later run.

The gap filler searches whole UTC hours, so it can save posts from before the start or after the stop of a range; keep the posts of a time window by their `indexed_at`. The gap filler saves a post once for each version, so a post that was edited between two searches can have two lines, with two values of `cid`.

The command `julia --project=. --startup-file=no scripts/backfill.jl --gaps` skips a gap whose `last_collection` is not a time, and prints the time the gap was noted and the command that fills a range of times; run that command with the times of the gap. A keyword that reached 50 pages in one hour gets `capped = true` in the hour's line of `data/state/backfill.jsonl`, and a later run of that command does not search that hour again. To search such an hour deeper, call `backfill!(recorder, client; start = ..., stop = ..., max_pages = 200)` in Julia, with the recorder from `connect_recorder(pwd())` and the client from `load_client("config/credentials.toml")`.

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

The gap filler's command exits with `0` when the gap filler finished or halted, `1` on a search that still failed after its retries, `2` when the arguments could not be read, and `75` when another gap filler holds the data folder.

## Limits

- The live feed replays past events for a time whose length Bluesky does not document. On 2026-12-07, the live feed refused every resume from a position a week old. A recorder that is down for longer than that time misses the posts of the time it was down, and the gap filler recovers most of those posts through search.
- On 2026-12-16 the matching changed: since then, the recorder also searches the hashtags of a post's tag facets, and compares the keywords and the text in the Unicode form NFC. Lines saved before 2026-12-16 were matched by the older rule, so the same filter version can have matched different posts before and after that date.
- A crash can leave a half-written last line in a saved file. The recorder starts its next line on a new line and leaves the half line in place, so analysis code must skip a line that is not valid JSON.
- The recorder keeps the earlier lines of a post that its author later deleted, with the post's text. Check Bluesky's terms before you publish such text.
- The command `julia --project=. --startup-file=no scripts/check_feed.jl` listens to the live feed for about 15 seconds, saves nothing, and prints what arrived and whether the live feed sent the event at the last position again when the script resumed. The recorder relies on that repeat to resume without a gap.
