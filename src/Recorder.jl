# =============================================================================
# BlueskySDK | the recorder
# =============================================================================
# The recorder reads the live feed of posts, saves each post that matches a
# keyword of config/filters.toml in data/matched/, and saves each later edit
# and deletion of a saved post. It keeps its position in state/position.txt,
# so a restart resumes where the last run stopped, and writes a heartbeat that
# the watchdog reads.
# =============================================================================

# the keys of config/settings.toml -
const _RECORDER_SETTINGS_KEYS = ["data_dir", "warn_free_gb", "stop_free_gb"];

# how often the free space is checked, and the most "Message not understood"
# lines that one run writes to the log -
const _SPACE_CHECK_SECONDS = 5.0;
const _UNRECOGNIZED_LOG_LIMIT = 20;

"""
    BlueskyRecorderSettings

The settings of the recorder, read from `config/settings.toml`.

### Fields
- `data_dir::String`: the data folder, as an absolute path. A relative `data_dir` in the file starts at the root folder.
- `warn_free_gb::Float64`: the free space, in GB, under which the log warns.
- `stop_free_gb::Float64`: the free space, in GB, under which the recorder halts.
"""
struct BlueskyRecorderSettings
    data_dir::String
    warn_free_gb::Float64
    stop_free_gb::Float64
end

"""
    BlueskyRecorder

The recorder of matching Bluesky posts. Make one with
[`connect_recorder`](@ref), and run it with [`record!`](@ref).

### Fields
- `client::BlueskyClient`: the client whose `jetstream_url` the live feed uses.
- `root::String`: the root folder, which holds `config/`.
- `settings::BlueskyRecorderSettings`: the settings.
- `filters::BlueskyFilters`: the keywords.
- `saved`: the index of the saved posts, or `nothing` before a run.
- `stream`: the live feed of the run, or `nothing` before a run.
- `received`, `saved_count`, `not_matched`, `duplicates`, `unrecognized`, `gaps`: the counters of the run. The heartbeat writes `saved_count` under the key `saved`, and `duplicates` under `repeats`.
- `seen::Dict{String,Int64}`: the commits of the run, by operation.
- `state::String`: the state that the heartbeat shows.
- `started_at::DateTime`, `started_unix::Float64`: when the run started.
- `last_event_unix`: when the last commit that the recorder understood arrived, or `nothing`.
- `feed_time`: the `time` of that commit, or `nothing`.
- `saved_position`: the position in `state/position.txt`, or `nothing`.
- `pending_start`: the position in `state/pending_start.txt`, or `nothing`.
- `free_gb`: the free space, in GB, at the last check, or `nothing` before the first check. The heartbeat shows this value, so that the heartbeat itself never reads the disk.
- `last_save_unix`, `last_report_unix`, `last_space_unix`, `last_warning_unix`, `last_backfill_unix`: when the position was last saved, the progress last logged, the free space last checked, low space last logged, and `backfill/` last read, in seconds of `clock`.
- `running`, `stop_requested`, `exiting`, `exit_process`, `exit_hook_set`: the state of the run.
- `lock`: the lock of the data folder while a run goes on.
- `beat_timer`, `beat_task`, `beat_lock`: the task that rewrites the heartbeat, its timer, and the lock that keeps two heartbeats from being written at once.
- `state_lock::ReentrantLock`: the lock that the callbacks of the live feed and the main loop hold while they change the index or the counters.
- `pause::Function`: the wait of the main loop, called as `pause(recorder, seconds)`. It returns early on [`stop!`](@ref).
- `stream_pause::Function`: the wait between two connections of the live feed, called as `stream_pause(stream, seconds)`.
- `clock::Function`: the time in UTC, as a `DateTime`.
- `free_space::Function`: the free bytes of the disk that holds a path.
- `heartbeat_seconds`, `save_seconds`, `report_seconds`, `backfill_seconds`, `silence_seconds`: how often the heartbeat is rewritten (`15.0`), the position saved (`5.0`), the progress logged (`60.0`), and `backfill/` read (`60.0`), and how long the live feed may be silent before the recorder connects again (`60.0`).
"""
mutable struct BlueskyRecorder
    client::BlueskyClient
    root::String
    settings::BlueskyRecorderSettings
    filters::BlueskyFilters
    saved::Union{Nothing,_SavedPosts}
    stream::Union{Nothing,BlueskyStream}
    received::Int64
    saved_count::Int64
    not_matched::Int64
    duplicates::Int64
    unrecognized::Int64
    gaps::Int64
    seen::Dict{String,Int64}
    state::String
    started_at::DateTime
    started_unix::Float64
    last_event_unix::Union{Nothing,Float64}
    feed_time::Any
    saved_position::Union{Nothing,Int64}
    pending_start::Union{Nothing,Int64}
    free_gb::Union{Nothing,Float64}
    last_save_unix::Float64
    last_report_unix::Float64
    last_space_unix::Float64
    last_warning_unix::Float64
    last_backfill_unix::Float64
    running::Bool
    stop_requested::Bool
    exiting::Bool
    exit_process::Bool
    exit_hook_set::Bool
    lock::Union{Nothing,_RecorderLock}
    beat_timer::Union{Nothing,Timer}
    beat_task::Union{Nothing,Task}
    beat_lock::ReentrantLock
    state_lock::ReentrantLock
    pause::Function
    stream_pause::Function
    clock::Function
    free_space::Function
    heartbeat_seconds::Float64
    save_seconds::Float64
    report_seconds::Float64
    backfill_seconds::Float64
    silence_seconds::Float64
end

"""
    BlueskyRecorder(client::BlueskyClient, root::String, settings::BlueskyRecorderSettings,
        filters::BlueskyFilters) -> BlueskyRecorder

A recorder that has not run, with the default waits, clock, disk probe, and intervals.
"""
function BlueskyRecorder(client::BlueskyClient, root::String, settings::BlueskyRecorderSettings,
    filters::BlueskyFilters)::BlueskyRecorder

    return BlueskyRecorder(client, root, settings, filters, nothing, nothing,
        0, 0, 0, 0, 0, 0, Dict{String,Int64}(), "starting", now(UTC), time(), nothing, nothing,
        nothing, nothing, nothing, 0.0, 0.0, 0.0, -Inf, 0.0,
        false, false, false, false, false, nothing, nothing, nothing, ReentrantLock(), ReentrantLock(),
        _recorder_wait, _wait_before_reconnect, _utc_now, _free_bytes,
        15.0, 5.0, 60.0, 60.0, 60.0);
end

"""
    Base.show(io::IO, recorder::BlueskyRecorder)

Print the root folder, the data folder, and the state of the recorder.
"""
function Base.show(io::IO, recorder::BlueskyRecorder)
    print(io, "BlueskyRecorder(root = $(repr(recorder.root)), data_dir = $(repr(recorder.settings.data_dir)), " *
        "state = $(repr(recorder.state)), saved = $(recorder.saved_count))");
end

"""
    _utc_now() -> DateTime

The time now, in UTC.
"""
function _utc_now()::DateTime
    return now(UTC);
end

"""
    _free_bytes(path::AbstractString) -> Float64

The free space of the disk that holds `path`, in bytes.
"""
function _free_bytes(path::AbstractString)::Float64
    return Float64(Base.Filesystem.diskstat(path).available);
end

"""
    _clock_unix(recorder::BlueskyRecorder) -> Float64

The time of the recorder's clock, in seconds since 1970.
"""
function _clock_unix(recorder::BlueskyRecorder)::Float64
    return datetime2unix(recorder.clock());
end

"""
    _recorder_wait(recorder::BlueskyRecorder, seconds::Real) -> Nothing

The wait of the main loop: `seconds`, in steps of 0.1 seconds, ending early on
[`stop!`](@ref).
"""
function _recorder_wait(recorder::BlueskyRecorder, seconds::Real)::Nothing

    deadline = time() + seconds;
    while (recorder.stop_requested == false && recorder.running == true && time() < deadline)
        sleep(min(0.1, max(deadline - time(), 0.001)));
    end

    return nothing;
end

"""
    _default_data_dir(root::AbstractString) -> String

The data folder of a root folder whose settings do not name one: `data` under `root`.
"""
function _default_data_dir(root::AbstractString)::String
    return joinpath(root, "data");
end

"""
    _settings_data_dir(root::AbstractString) -> String

The data folder of the root folder `root`: the `data_dir` of
`config/settings.toml` under `root`, or `data` under `root` when there is no
settings file or the file holds no `data_dir`. A relative `data_dir` starts at
`root`. Only `data_dir` is read, so this function also gives the data folder of
a settings file whose other keys cannot be used: the recorder writes the
heartbeat of a halt there, and the watchdog reads it there.

### Throws
- `ArgumentError`: when the settings file is not TOML, or its `data_dir` is not the path of a folder.
"""
function _settings_data_dir(root::AbstractString)::String

    path = joinpath(root, "config", "settings.toml");
    if (isfile(path) == false)
        return _default_data_dir(root);
    end
    settings = TOML.tryparsefile(path);
    if (isa(settings, TOML.ParserError) == true)
        throw(ArgumentError("The settings file $(path) is not valid TOML. " * sprint(showerror, settings)));
    end
    folder = get(settings, "data_dir", "data");
    if (isa(folder, AbstractString) == false || isempty(strip(folder)) == true)
        throw(ArgumentError("The settings file $(path) holds $(repr(folder)) under data_dir, and data_dir must be the path of a folder."));
    end

    return abspath(root, folder);
end

"""
    _halt_data_dir(root::AbstractString) -> String

Where the heartbeat of a halt goes when the settings file of `root` cannot be
used: the data folder that the settings file names, or `data` under `root`.
"""
function _halt_data_dir(root::AbstractString)::String

    try
        return _settings_data_dir(root);
    catch exception
        if (isa(exception, ArgumentError) == false)
            rethrow();
        end
    end

    return _default_data_dir(root);
end

"""
    _settings_number(config::AbstractDict, key::String, path::AbstractString) -> Float64

The number under `key` in the settings file `path`.

### Throws
- `BlueskyRecorderHalt`: when the key is missing, or its value is not a finite number of `0` or more.
"""
function _settings_number(config::AbstractDict, key::String, path::AbstractString)::Float64

    if (haskey(config, key) == false)
        throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the key `$(key)` is missing."));
    end
    value = config[key];
    if (isa(value, Real) == false || isa(value, Bool) == true || isfinite(value) == false || value < 0)
        throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the key `$(key)` holds " *
            "$(repr(value)), and must be a number of 0 or more."));
    end

    return Float64(value);
end

"""
    _load_settings(path::AbstractString, root::AbstractString) -> BlueskyRecorderSettings

Read the settings file `path`. The file holds exactly the keys `data_dir` (the
path of a folder), `warn_free_gb`, and `stop_free_gb` (numbers of `0` or more,
with `stop_free_gb` at most `warn_free_gb`). A key that is not a setting halts,
because a misspelled key would leave its setting unset without a word.

### Throws
- `BlueskyRecorderHalt`: when the file is missing or is not TOML, or a key is missing, unknown, or of the wrong value. The reason names `path` and the key.
"""
function _load_settings(path::AbstractString, root::AbstractString)::BlueskyRecorderSettings

    if (isfile(path) == false)
        throw(BlueskyRecorderHalt("The settings file $(path) was not found."));
    end
    config = TOML.tryparsefile(path);
    if (isa(config, TOML.ParserError) == true)
        throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the file is not valid TOML. " *
            sprint(showerror, config)));
    end
    for key ∈ keys(config)
        if ((key ∈ _RECORDER_SETTINGS_KEYS) == false)
            throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the file holds the key " *
                "`$(key)`, which is not a setting. The settings are $(join(_RECORDER_SETTINGS_KEYS, ", "))."));
        end
    end

    data_dir = get(config, "data_dir", nothing);
    if (isa(data_dir, AbstractString) == false || isempty(strip(data_dir)) == true)
        throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the key `data_dir` holds " *
            "$(repr(data_dir)), and must be the path of a folder."));
    end
    warn_free_gb = _settings_number(config, "warn_free_gb", path);
    stop_free_gb = _settings_number(config, "stop_free_gb", path);
    if (stop_free_gb > warn_free_gb)
        throw(BlueskyRecorderHalt("The settings file $(path) cannot be used: the key `stop_free_gb` is " *
            "$(stop_free_gb), above `warn_free_gb`, $(warn_free_gb)."));
    end

    return BlueskyRecorderSettings(abspath(root, data_dir), warn_free_gb, stop_free_gb);
end

"""
    _halt_before_start!(data_dir::AbstractString, reason::AbstractString) -> Union{}

Halt a recorder that could not be made, and leave the halt where the watchdog
finds it: the `halted` heartbeat is written to `data_dir`, unless another
recorder holds `data_dir`.

### Throws
- `BlueskyRecorderHalt`: always, with `reason`.
"""
function _halt_before_start!(data_dir::AbstractString, reason::AbstractString)::Union{}

    try
        owner = _claim_lock!(data_dir);
        try
            _write_heartbeat!(data_dir, Dict{String,Any}("state" => "halted", "reason" => _halt_message(reason)));
        finally
            _release_lock!(owner);
        end
    catch exception
        if (isa(exception, Base.IOError) == true || isa(exception, SystemError) == true)
            println("Could not write the halt heartbeat: ", sprint(showerror, exception));
        elseif (isa(exception, BlueskyRecorderHalt) == false || exception.retry == false)
            rethrow();
        end
    end

    throw(BlueskyRecorderHalt(String(reason)));
end

"""
    _check_space!(recorder::BlueskyRecorder; warn::Bool) -> Nothing

Compare the free space of the disk of the data folder with the two limits of the
settings. With `warn = true`, free space under `warn_free_gb` is a warning in
the log, at most once each `report_seconds`. The recorder never deletes saved
posts to make room.

### Throws
- `BlueskyRecorderHalt`: when the free space is under `stop_free_gb`.
"""
function _check_space!(recorder::BlueskyRecorder; warn::Bool)::Nothing

    settings = recorder.settings;
    free_gb = recorder.free_space(settings.data_dir) / 1e9;
    clock_now = _clock_unix(recorder);
    recorder.last_space_unix = clock_now;
    recorder.free_gb = round(free_gb; digits = 1);
    if (free_gb < settings.stop_free_gb)
        throw(BlueskyRecorderHalt("Only $(round(free_gb; digits = 2)) GB are free on the disk of $(settings.data_dir), " *
            "under stop_free_gb = $(settings.stop_free_gb) of config/settings.toml. Free some space"));
    end
    if (warn == true && free_gb < settings.warn_free_gb && clock_now - recorder.last_warning_unix >= recorder.report_seconds)
        _log_line(settings.data_dir, "WARN", "Disk space is low: $(round(free_gb; digits = 2)) GB free");
        recorder.last_warning_unix = clock_now;
    end

    return nothing;
end

"""
    _report(recorder::BlueskyRecorder) -> String

The counters of the run, as the progress line of the log shows them.
"""
function _report(recorder::BlueskyRecorder)::String

    position = recorder.saved_position;
    if (isnothing(recorder.stream) == false && isnothing(recorder.stream.cursor) == false)
        position = recorder.stream.cursor;
    end

    return "received=$(recorder.received) saved=$(recorder.saved_count) " *
        "repeats=$(recorder.duplicates) unrecognized=$(recorder.unrecognized) " *
        "creates=$(get(recorder.seen, "create", 0)) updates=$(get(recorder.seen, "update", 0)) " *
        "deletes=$(get(recorder.seen, "delete", 0)) " *
        "position=$(position) feed_time=$(recorder.feed_time)";
end

"""
    _heartbeat_fields(recorder::BlueskyRecorder, state::String, reason::Union{Nothing,String}) -> Dict{String,Any}

The fields of the heartbeat of `recorder` in the state `state`.
"""
function _heartbeat_fields(recorder::BlueskyRecorder, state::String,
    reason::Union{Nothing,String})::Dict{String,Any}

    # the live feed's position, connections, and last advance -
    stream = recorder.stream;
    position = recorder.saved_position;
    connections = 0;
    last_advance_unix = nothing;
    if (isnothing(stream) == false)
        if (isnothing(stream.cursor) == false)
            position = stream.cursor;
        end
        connections = stream.connections;
        last_advance_unix = stream.last_advance_unix;
    end

    counters = Dict{String,Any}(
        "received" => recorder.received, "saved" => recorder.saved_count,
        "not_matched" => recorder.not_matched, "repeats" => recorder.duplicates,
        "unrecognized" => recorder.unrecognized, "gaps" => recorder.gaps,
        "connections" => connections);
    for (operation, count) ∈ recorder.seen
        counters["seen_$(operation)"] = count;
    end
    fields = Dict{String,Any}(
        "state" => state,
        "started" => _utc_text(recorder.started_at),
        "uptime_seconds" => round(time() - recorder.started_unix; digits = 1),
        "filter_version" => recorder.filters.version,
        "position" => position,
        "feed_time" => recorder.feed_time,
        "last_event_unix" => recorder.last_event_unix,
        "last_advance_unix" => last_advance_unix,
        "free_gb" => recorder.free_gb,
        "counters" => counters);
    if (isnothing(reason) == false)
        fields["reason"] = reason;
    end

    return fields;
end

"""
    _publish_heartbeat!(recorder::BlueskyRecorder, state::String; reason::Union{Nothing,String} = nothing) -> Nothing

Set the state of the recorder to `state`, and write the heartbeat, while
holding `recorder.beat_lock`. Does nothing once the Julia process is exiting.
"""
function _publish_heartbeat!(recorder::BlueskyRecorder, state::String;
    reason::Union{Nothing,String} = nothing)::Nothing

    if (recorder.exiting == true)
        return nothing;
    end
    lock(recorder.beat_lock);
    try
        if (recorder.exiting == true)
            return nothing;
        end
        recorder.state = state;
        _write_heartbeat!(recorder.settings.data_dir, _heartbeat_fields(recorder, state, reason));
    finally
        unlock(recorder.beat_lock);
    end

    return nothing;
end

"""
    _beat_loop(recorder::BlueskyRecorder, timer::Timer) -> Nothing

Rewrite the heartbeat each time `timer` fires, until `timer` is closed, so that
the heartbeat stays fresh while the live feed waits between connections. An
interrupt that arrives here asks the run to stop.
"""
function _beat_loop(recorder::BlueskyRecorder, timer::Timer)::Nothing

    while (true)
        try
            wait(timer);
            lock(recorder.beat_lock);
            try
                if (recorder.running == true)
                    _publish_heartbeat!(recorder, recorder.state);
                end
            finally
                unlock(recorder.beat_lock);
            end
        catch exception
            if (isa(exception, InterruptException) == true)
                recorder.stop_requested = true;
                continue;
            end
            if (isa(exception, EOFError) == true)
                return nothing;
            end
            rethrow();
        end
    end
end

"""
    _checkpoint!(recorder::BlueskyRecorder) -> Nothing

Save the position of the live feed when it moved: write `state/position.txt`
and `state/last_collection.txt`, then remove `state/pending_start.txt`. The file
`state/last_collection.txt` holds the time that the live feed gave the event at
the saved position, or the recorder's clock when that time is not known.
"""
function _checkpoint!(recorder::BlueskyRecorder)::Nothing

    stream = recorder.stream;
    if (isnothing(stream) == true)
        return nothing;
    end
    cursor = stream.cursor;
    data_dir = recorder.settings.data_dir;
    recorder.last_save_unix = _clock_unix(recorder);
    if (isnothing(cursor) == true || cursor == recorder.saved_position)
        return nothing;
    end
    _save_position!(data_dir, cursor);
    collected = _feed_time_text(recorder.feed_time);
    if (isnothing(collected) == true)
        collected = _utc_text(recorder.clock());
    end
    _write_atomic(joinpath(data_dir, "state", "last_collection.txt"), collected * "\n");
    recorder.saved_position = cursor;
    if (isnothing(recorder.pending_start) == false)
        _clear_pending_start!(data_dir);
        recorder.pending_start = nothing;
    end

    return nothing;
end

"""
    _handle_commit!(recorder::BlueskyRecorder, payload::Dict{String,Any}) -> Nothing

The commit callback of the live feed: keep the position of the first event of
a run that has no position yet, check the free space when a check is due, then
save the commit when it is kept. An error here stops the live feed with
the cursor before this commit.
"""
function _handle_commit!(recorder::BlueskyRecorder, payload::Dict{String,Any})::Nothing

    data_dir = recorder.settings.data_dir;
    lock(recorder.state_lock);
    try
        # a run with no position remembers where it started, until the first
        # checkpoint, before anything else can stop the run -
        seq = Int64(payload["seq"]);
        if (isnothing(recorder.saved_position) == true && isnothing(recorder.pending_start) == true)
            _save_pending_start!(data_dir, seq);
            recorder.pending_start = seq;
        end
        if (_clock_unix(recorder) - recorder.last_space_unix >= _SPACE_CHECK_SECONDS)
            _check_space!(recorder; warn = true);
        end

        status = _process_event!(recorder.saved, data_dir, recorder.filters, payload, recorder.clock());
        recorder.received += 1;
        if (status == :unrecognized)
            _note_unrecognized!(recorder, JSON.json(payload), "a commit of the collection $(repr(payload["collection"]))");
            return nothing;
        end
        if (status == :saved)
            recorder.saved_count += 1;
        elseif (status == :duplicate)
            recorder.duplicates += 1;
        else
            recorder.not_matched += 1;
        end
        operation = payload["operation"];
        recorder.seen[operation] = get(recorder.seen, operation, 0) + 1;
        recorder.last_event_unix = time();
        recorder.feed_time = get(payload, "time", nothing);
    finally
        unlock(recorder.state_lock);
    end

    return nothing;
end

"""
    _note_unrecognized!(recorder::BlueskyRecorder, text::AbstractString, note::AbstractString) -> Nothing

Keep a message that the recorder does not understand in `unrecognized/`, count
it, and log it, for the first 20 of a run.
"""
function _note_unrecognized!(recorder::BlueskyRecorder, text::AbstractString, note::AbstractString)::Nothing

    _save_unrecognized!(recorder.settings.data_dir, text, note, recorder.clock());
    recorder.unrecognized += 1;
    if (recorder.unrecognized <= _UNRECOGNIZED_LOG_LIMIT)
        _log_line(recorder.settings.data_dir, "WARN", "Message not understood: $(note)");
    end

    return nothing;
end

"""
    _handle_unrecognized!(recorder::BlueskyRecorder, message::NamedTuple) -> Nothing

The callback of the live feed for a message that the live feed does not understand.
"""
function _handle_unrecognized!(recorder::BlueskyRecorder, message::NamedTuple)::Nothing

    lock(recorder.state_lock);
    try
        recorder.received += 1;
        _note_unrecognized!(recorder, message.text, message.note);
    finally
        unlock(recorder.state_lock);
    end

    return nothing;
end

"""
    _last_collection(data_dir::AbstractString) -> Union{Nothing,String}

The text of `state/last_collection.txt`, or `nothing` when there is none.
"""
function _last_collection(data_dir::AbstractString)::Union{Nothing,String}

    path = joinpath(data_dir, "state", "last_collection.txt");
    if (isfile(path) == false)
        return nothing;
    end

    return String(strip(read(path, String)));
end

"""
    _feed_time_text(value) -> Union{Nothing,String}

The time `value` of an event of the live feed, as the recorder writes times, or
`nothing` when `value` is not a time.
"""
function _feed_time_text(value)::Union{Nothing,String}

    parsed = _bluesky_time(value);
    if (ismissing(parsed) == true)
        return nothing;
    end

    return _utc_text(parsed);
end

"""
    _handle_gap!(recorder::BlueskyRecorder, gap::NamedTuple) -> Nothing

The gap callback of the live feed: count the gap, add it to `state/gaps.jsonl`,
and log it. The gap starts at the time of the last event that this run handled,
or else at the time in `state/last_collection.txt`. For a refused resume, the
first event after the gap becomes the pending start, and then the saved
position is renamed `state/position.txt.rejected`, because the live feed will not
resume from it. In this order, a run that stops partway keeps a position to
start from, and at worst notes the same gap twice.
"""
function _handle_gap!(recorder::BlueskyRecorder, gap::NamedTuple)::Nothing

    data_dir = recorder.settings.data_dir;
    lock(recorder.state_lock);
    try
        recorder.gaps += 1;
        last_collection = _feed_time_text(recorder.feed_time);
        if (isnothing(last_collection) == true)
            last_collection = _last_collection(data_dir);
        end
        shown = last_collection;
        if (isnothing(shown) == true)
            shown = "unknown";
        end

        # the gap first, so that the gap filler can find the gap -
        _note_gap!(data_dir, Dict{String,Any}("recorded_at" => _utc_text(recorder.clock()), "reason" => gap.reason,
            "last_position" => gap.last_position, "last_collection" => last_collection,
            "next_position" => gap.next_position, "next_feed_time" => gap.next_feed_time));

        if (gap.reason == "refused resume")
            if (isnothing(gap.next_position) == false)
                _save_pending_start!(data_dir, Int64(gap.next_position));
                recorder.pending_start = Int64(gap.next_position);
            end
            path = _position_path(data_dir);
            if (isfile(path) == true)
                Base.Filesystem.rename(path, path * ".rejected");
                _sync_directory(dirname(path));
            end
            recorder.saved_position = nothing;
            _log_line(data_dir, "WARN", "The feed refused to resume from position $(gap.last_position) " *
                "$(_REFUSALS_BEFORE_GIVING_UP) times in a row. Starting from new posts. " *
                "Posts after the last collection ($(shown)) are missing from the saved data.");
        else
            _log_line(data_dir, "WARN", "Possible gap: asked to resume at $(gap.last_position), " *
                "but the feed started at $(gap.next_position) (feed_time=$(gap.next_feed_time))");
        end
    finally
        unlock(recorder.state_lock);
    end

    return nothing;
end

"""
    _handle_connect!(recorder::BlueskyRecorder, address::String) -> Nothing

The connect callback of the live feed.
"""
function _handle_connect!(recorder::BlueskyRecorder, address::String)::Nothing

    _log_line(recorder.settings.data_dir, "INFO", "Connected to the live feed at $(address)");
    _publish_heartbeat!(recorder, "connected");

    return nothing;
end

"""
    _handle_disconnect!(recorder::BlueskyRecorder, reason::String) -> Nothing

The disconnect callback of the live feed.
"""
function _handle_disconnect!(recorder::BlueskyRecorder, reason::String)::Nothing

    _log_line(recorder.settings.data_dir, "WARN", "Connection problem: $(first(reason, 500))");
    _publish_heartbeat!(recorder, "reconnecting");

    return nothing;
end

"""
    _handle_info!(recorder::BlueskyRecorder, payload::Dict{String,Any}) -> Nothing

The info callback of the live feed: log Jetstream's advisory.
"""
function _handle_info!(recorder::BlueskyRecorder, payload::Dict{String,Any})::Nothing

    _log_line(recorder.settings.data_dir, "INFO", "Jetstream says $(get(payload, "name", "")): $(get(payload, "message", ""))");

    return nothing;
end

"""
    _wait_between_connections(recorder::BlueskyRecorder, stream::BlueskyStream, seconds::Float64) -> Nothing

Log the wait before the next connection of the live feed, then wait with
`recorder.stream_pause`.
"""
function _wait_between_connections(recorder::BlueskyRecorder, stream::BlueskyStream, seconds::Float64)::Nothing

    _log_line(recorder.settings.data_dir, "INFO", "Reconnecting in $(seconds) second(s)");
    recorder.stream_pause(stream, seconds);

    return nothing;
end

"""
    _start_stream!(recorder::BlueskyRecorder, cursor::Union{Nothing,Int64}) -> Nothing

Make the live feed of posts, from `cursor`, register the recorder's callbacks,
and start it.
"""
function _start_stream!(recorder::BlueskyRecorder, cursor::Union{Nothing,Int64})::Nothing

    stream = connect_stream(recorder.client; collections = [_POST_COLLECTION], kinds = ["commit"],
        cursor = cursor, silence_seconds = recorder.silence_seconds,
        pause = (stream, seconds) -> _wait_between_connections(recorder, stream, seconds));
    on_commit(stream, payload -> _handle_commit!(recorder, payload));
    on_unrecognized(stream, message -> _handle_unrecognized!(recorder, message));
    on_gap(stream, gap -> _handle_gap!(recorder, gap));
    on_info(stream, payload -> _handle_info!(recorder, payload));
    on_connect(stream, address -> _handle_connect!(recorder, address));
    on_disconnect(stream, reason -> _handle_disconnect!(recorder, reason));
    recorder.stream = stream;
    _publish_heartbeat!(recorder, "connecting");
    start!(stream);

    return nothing;
end

"""
    _start_run!(recorder::BlueskyRecorder) -> Nothing

Start a run, in this order: the `starting` heartbeat and the heartbeat task;
the check of the free space, before any other write; the copy of the filter
file; the index of the saved posts; the start position; and the live feed.

### Throws
- `BlueskyRecorderHalt`: when the disk is nearly full, or a saved position is damaged.
"""
function _start_run!(recorder::BlueskyRecorder)::Nothing

    data_dir = recorder.settings.data_dir;

    # the counters of this run -
    recorder.received = 0;
    recorder.saved_count = 0;
    recorder.not_matched = 0;
    recorder.duplicates = 0;
    recorder.unrecognized = 0;
    recorder.gaps = 0;
    empty!(recorder.seen);
    recorder.started_at = recorder.clock();
    recorder.started_unix = time();
    recorder.last_event_unix = nothing;
    recorder.feed_time = nothing;
    recorder.stream = nothing;
    recorder.saved = nothing;
    recorder.saved_position = nothing;
    recorder.pending_start = nothing;
    recorder.free_gb = nothing;
    recorder.last_warning_unix = -Inf;

    # the heartbeat first, so that the watchdog sees this run at once -
    _publish_heartbeat!(recorder, "starting");
    recorder.beat_timer = Timer(recorder.heartbeat_seconds; interval = recorder.heartbeat_seconds);
    recorder.beat_task = errormonitor(@async _beat_loop(recorder, recorder.beat_timer));

    # the free space, before any other write -
    _check_space!(recorder; warn = false);
    _save_filters_copy!(data_dir, recorder.filters);
    _log_line(data_dir, "INFO", "Recorder started. filter_version=$(recorder.filters.version)");

    # what is saved, and where to start -
    recorder.saved = _open_saved_posts(data_dir);
    if (recorder.saved.damaged_lines > 0)
        _log_line(data_dir, "WARN", "$(recorder.saved.damaged_lines) saved line(s) could not be read; left unchanged");
    end
    position = _load_position(data_dir);
    pending = _load_pending_start(data_dir);
    recorder.saved_position = position;
    recorder.pending_start = pending;
    cursor = position;
    if (isnothing(position) == false)
        _log_line(data_dir, "INFO", "Resuming from position $(position)");
    elseif (isnothing(pending) == false)
        cursor = pending;
        _log_line(data_dir, "INFO", "Resuming from position $(pending), the first event of a run that saved no position");
    else
        _log_line(data_dir, "INFO", "No saved position: starting with new posts only");
    end

    clock_now = _clock_unix(recorder);
    recorder.last_save_unix = clock_now;
    recorder.last_report_unix = clock_now;
    recorder.last_backfill_unix = clock_now;
    _start_stream!(recorder, cursor);

    return nothing;
end

"""
    _run_loop!(recorder::BlueskyRecorder, deadline::Union{Nothing,Float64}) -> Nothing

The main loop of a run, until [`stop!`](@ref) or `deadline` (in seconds of the
recorder's clock): wait, throw the error that stopped the live feed, and at
their intervals check the free space, save the position, read `backfill/`, and
log the progress. The free space is checked between connections too.
"""
function _run_loop!(recorder::BlueskyRecorder, deadline::Union{Nothing,Float64})::Nothing

    data_dir = recorder.settings.data_dir;
    while (recorder.stop_requested == false && recorder.running == true)

        # wait, but not past the end of a timed run -
        seconds = 1.0;
        if (isnothing(deadline) == false)
            left = deadline - _clock_unix(recorder);
            if (left <= 0)
                return nothing;
            end
            seconds = min(seconds, left);
        end
        recorder.pause(recorder, seconds);

        # an error in a callback stopped the live feed -
        stream = recorder.stream;
        if (isnothing(stream.failure) == false)
            throw(stream.failure);
        end
        if (recorder.running == false || recorder.stop_requested == true)
            return nothing;
        end

        lock(recorder.state_lock);
        try
            clock_now = _clock_unix(recorder);
            if (clock_now - recorder.last_space_unix >= _SPACE_CHECK_SECONDS)
                _check_space!(recorder; warn = true);
            end
            if (clock_now - recorder.last_save_unix >= recorder.save_seconds)
                _checkpoint!(recorder);
            end
            if (clock_now - recorder.last_backfill_unix >= recorder.backfill_seconds)
                _read_backfill!(recorder.saved, data_dir);
                recorder.last_backfill_unix = clock_now;
            end
            if (clock_now - recorder.last_report_unix >= recorder.report_seconds)
                _log_line(data_dir, "INFO", "Progress: $(_report(recorder))");
                recorder.last_report_unix = clock_now;
            end
        finally
            unlock(recorder.state_lock);
        end
    end

    return nothing;
end

"""
    _stop_stream!(recorder::BlueskyRecorder) -> Nothing

Stop the live feed of the run, when there is one.
"""
function _stop_stream!(recorder::BlueskyRecorder)::Nothing

    stream = recorder.stream;
    if (isnothing(stream) == false)
        stop!(stream);
    end

    return nothing;
end

"""
    _end_run!(recorder::BlueskyRecorder, exception) -> Nothing

End a run: write the last line of the log and the last heartbeat. The state of
the last heartbeat says how the run ended: `finished` (a timed run reached its
end), `stopped` ([`stop!`](@ref), or Control+C in the REPL), `halted` (a
[`BlueskyRecorderHalt`](@ref)), or `crashed` (any other error).
"""
function _end_run!(recorder::BlueskyRecorder, exception)::Nothing

    data_dir = recorder.settings.data_dir;
    recorder.running = false;

    if (isnothing(exception) == true && recorder.stop_requested == false)
        _log_line(data_dir, "INFO", "Recorder finished. $(_report(recorder))");
        _publish_heartbeat!(recorder, "finished");
    elseif (isnothing(exception) == true || isa(exception, InterruptException) == true)
        _log_line(data_dir, "INFO", "Stopped. $(_report(recorder))");
        _publish_heartbeat!(recorder, "stopped");
    elseif (isa(exception, BlueskyRecorderHalt) == true)
        message = _halt_message(exception.reason);
        _log_line(data_dir, "ERROR", message);
        _publish_heartbeat!(recorder, "halted"; reason = message);
    else
        message = "Crashed: " * first(sprint(showerror, exception), 2000);
        _log_line(data_dir, "ERROR", message);
        _publish_heartbeat!(recorder, "crashed"; reason = message);
    end

    return nothing;
end

"""
    _stop_at_exit!(recorder::BlueskyRecorder) -> Nothing

End the run of a recorder whose Julia process is exiting: save the position,
then write the heartbeat of a stopped run and the last line of the log. The
position saved is the stream's cursor, which moves only after an event is
handled, so the function needs no lock. The [`record!`](@ref) method registers
this function with `atexit`, so that Control+C and `kill`, which end a Julia
script without an exception, end the run as a stopped run.

Nothing in this function may wait: Julia runs an `atexit` function on top of
whichever task the signal interrupted, and a wait would hand the process back
to the other tasks. For a run started with `exit_process = true`, as
`scripts/record.jl` starts it, the function then releases the data folder and
ends the process with the exit code `0`, because Julia 1.10 can wait forever in
its own exit after a signal. The function is compiled when it is registered,
because a signal can stop Julia while it compiles. Does nothing for a recorder
that does not run.
"""
function _stop_at_exit!(recorder::BlueskyRecorder)::Nothing

    if (recorder.running == false)
        return nothing;
    end
    recorder.exiting = true;
    recorder.running = false;
    recorder.stop_requested = true;
    recorder.state = "stopped";

    data_dir = recorder.settings.data_dir;
    try
        _checkpoint!(recorder);
    catch exception
        _append_line(joinpath(data_dir, "logs", "recorder.log"),
            "$(_utc_text(now(UTC))) ERROR The position could not be saved: $(first(sprint(showerror, exception), 500))");
    end
    _write_heartbeat!(data_dir, _heartbeat_fields(recorder, "stopped", nothing));
    _append_line(joinpath(data_dir, "logs", "recorder.log"),
        "$(_utc_text(now(UTC))) INFO Stopped: the Julia process is exiting. $(_report(recorder))");

    if (recorder.exit_process == true)
        try
            _release_lock!(recorder.lock);
        catch
        end
        ccall(:_exit, Cvoid, (Cint,), 0);
    end

    return nothing;
end

"""
    _wait_for_exit() -> Union{}

Stop the task that calls this function, for good. The main loop calls this
function when it wakes up in a Julia process that is exiting, after
`_stop_at_exit!` wrote the last heartbeat.
"""
function _wait_for_exit()::Union{}

    while (true)
        wait(Condition());
    end
end

"""
    connect_recorder(root::AbstractString; client::BlueskyClient = BlueskyClient()) -> BlueskyRecorder

Make the recorder of the root folder `root`: read and check
`config/settings.toml` and `config/filters.toml` under `root`. The recorder has
made no connection and written no file. A settings file or a filter file that
cannot be used halts, and the `halted` heartbeat is written to the data folder
where the watchdog reads it.

### Arguments
- `root::AbstractString`: the root folder, which holds `config/`.
- `client::BlueskyClient`: the client whose `jetstream_url` the live feed uses. The recorder needs no account.

### Returns
- `BlueskyRecorder`: the recorder, not started.

### Throws
- `BlueskyRecorderHalt`: when a settings file or a filter file cannot be used. The reason names the file and the key.
"""
function connect_recorder(root::AbstractString; client::BlueskyClient = BlueskyClient())::BlueskyRecorder

    root = abspath(root);
    settings = nothing;
    try
        settings = _load_settings(joinpath(root, "config", "settings.toml"), root);
    catch exception
        if (isa(exception, BlueskyRecorderHalt) == false)
            rethrow();
        end
        _halt_before_start!(_halt_data_dir(root), exception.reason);
    end

    filters = nothing;
    try
        filters = _load_filters(joinpath(root, "config", "filters.toml"));
    catch exception
        if (isa(exception, BlueskyRecorderHalt) == false)
            rethrow();
        end
        _halt_before_start!(settings.data_dir, exception.reason);
    end

    return BlueskyRecorder(client, String(root), settings, filters);
end

"""
    record!(recorder::BlueskyRecorder; duration_seconds::Union{Nothing,Real} = nothing,
        exit_process::Bool = false) -> BlueskyRecorder

Record matching posts until [`stop!`](@ref), an interrupt, or the end of
`duration_seconds`. This call blocks. The method takes the lock of the data
folder and gives it back when the run ends; while the run goes on, the
heartbeat is rewritten every 15 seconds.

A run ends in one of five ways, which the last heartbeat names:

- The time of a timed run is up: `finished`.
- [`stop!`](@ref) is called from another task, or Control+C in the REPL: `stopped`.
- The Julia process exits, which is what Control+C and `kill` do to a script: `stopped`, written by a function that the method registered with `atexit`. The method does not return. With `exit_process = true`, that function also releases the data folder and ends the process with the exit code `0`.
- The recorder halts, e.g. on a disk that is nearly full: `halted`, with the reason. The method throws the [`BlueskyRecorderHalt`](@ref).
- An unexpected error, e.g. a save that failed: `crashed`, with the error. The method throws the error. The saved position never passes a post that was not saved.

### Arguments
- `recorder::BlueskyRecorder`: the recorder, from [`connect_recorder`](@ref).
- `duration_seconds::Union{Nothing,Real}`: how long to record, in seconds. The default, `nothing`, records until the recorder is stopped.
- `exit_process::Bool`: `true` for a script whose only job is the recorder, as `scripts/record.jl`; see the third way a run ends.

### Returns
- `BlueskyRecorder`: the recorder, whose fields hold the counters of the run.

### Throws
- `BlueskyRecorderHalt`: when another recorder holds the data folder (no file is written then, and the `retry` field of the halt is `true`), when the disk is nearly full, or when a saved position is damaged.
- `ArgumentError`: when the recorder already runs, or `duration_seconds` is negative or not finite.
"""
function record!(recorder::BlueskyRecorder; duration_seconds::Union{Nothing,Real} = nothing,
    exit_process::Bool = false)::BlueskyRecorder

    if (recorder.running == true)
        throw(ArgumentError("record!: this recorder already runs"));
    end
    if (isnothing(duration_seconds) == false && (isfinite(duration_seconds) == false || duration_seconds < 0))
        throw(ArgumentError("record!: duration_seconds must be a number of seconds, zero or more, got $(duration_seconds)"));
    end

    data_dir = recorder.settings.data_dir;
    mkpath(data_dir);

    # the lock comes first. A halt here writes nothing: the data folder belongs
    # to the recorder that holds the lock -
    recorder.lock = _claim_lock!(data_dir);
    recorder.running = true;
    recorder.exiting = false;
    recorder.exit_process = exit_process;

    # Control+C and kill end a Julia script without an exception, and the exit
    # function then writes the heartbeat of a stopped run. It is compiled here -
    if (recorder.exit_hook_set == false)
        exit_function = () -> _stop_at_exit!(recorder);
        precompile(_stop_at_exit!, (BlueskyRecorder,));
        precompile(exit_function, ());
        atexit(exit_function);
        recorder.exit_hook_set = true;
    end

    try
        _start_run!(recorder);
        deadline = nothing;
        if (isnothing(duration_seconds) == false)
            deadline = _clock_unix(recorder) + Float64(duration_seconds);
        end
        _run_loop!(recorder, deadline);
        if (recorder.exiting == true)
            _wait_for_exit();
        end

        # end the live feed, then save where it stopped -
        _stop_stream!(recorder);
        stream = recorder.stream;
        if (isnothing(stream.failure) == false)
            throw(stream.failure);
        end
        lock(recorder.state_lock);
        try
            _checkpoint!(recorder);
        finally
            unlock(recorder.state_lock);
        end
        _end_run!(recorder, nothing);
    catch exception
        if (recorder.exiting == true)
            _wait_for_exit();
        end
        _stop_stream!(recorder);

        # the cursor passes only events whose saving returned, so saving it is safe -
        try
            lock(recorder.state_lock);
            try
                _checkpoint!(recorder);
            finally
                unlock(recorder.state_lock);
            end
        catch problem
            println("Could not save the position: ", sprint(showerror, problem));
        end
        _end_run!(recorder, exception);
        if (isa(exception, InterruptException) == false)
            rethrow();
        end
    finally

        # the last heartbeat is written; then the heartbeat task ends; then the lock is given back -
        recorder.running = false;
        recorder.exit_process = false;
        if (isnothing(recorder.beat_timer) == false)
            close(recorder.beat_timer);
            recorder.beat_timer = nothing;
        end
        task = recorder.beat_task;
        if (isnothing(task) == false)
            try
                wait(task);
            catch
            end
            recorder.beat_task = nothing;
        end
        if (isnothing(recorder.lock) == false)
            _release_lock!(recorder.lock);
            recorder.lock = nothing;
        end
        recorder.stop_requested = false;
    end

    return recorder;
end

"""
    stop!(recorder::BlueskyRecorder) -> BlueskyRecorder

Ask [`record!`](@ref) to end its run. The run ends within a second, after the
position is saved, and its last heartbeat says `stopped`.
"""
function stop!(recorder::BlueskyRecorder)::BlueskyRecorder

    recorder.stop_requested = true;

    return recorder;
end
