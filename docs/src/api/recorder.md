# Recorder API

The call `connect_recorder(root)` reads `config/settings.toml` and `config/filters.toml` under the folder `root`. The call `record!(recorder)` records until the recorder is stopped, and the call `stop!(recorder)` stops the recorder from another Julia task. The [recorder guide](../recorder.md) gives the commands of the recorder and the files that the recorder writes.

```@docs
connect_recorder
record!
stop!(::BlueskyRecorder)
```

## Check a run

The call `check_recorder(data_dir)` reads the heartbeat and the end of the log in the recorder's data folder, and returns whether the recorder is healthy and the lines of its report.

```@docs
check_recorder
BlueskyRecorderHalt
```

## Fill gaps

The gap filler needs a client with the account, because the search of posts needs sign-in.

```@docs
backfill!
backfill_gaps!
```

## Recorder types

```@docs
BlueskyRecorder
BlueskyRecorderSettings
BlueskyFilters
```
