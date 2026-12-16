# =============================================================================
# BlueskySDK | the recorder's heartbeat, and the health check that reads it
# =============================================================================
# A recorder that dies leaves no message: its files stop growing. So the
# recorder rewrites one small file, state/heartbeat.json, every 15 seconds for
# as long as the recorder runs, and a second program, the watchdog, reads that
# file and reports a recorder that has died, halted, or crashed, or whose
# position in the live feed has not moved for too long.
#
# The heartbeat holds the state of the recorder, one of:
#
#   starting      the run has started, and the live feed is not open yet
#   connecting    the recorder is opening a connection to the live feed
#   connected     the connection is open
#   reconnecting  the connection closed, and the recorder waits to open another
#   finished      a timed run reached its end
#   stopped       the run was stopped on purpose, by Control+C, kill, or stop!
#   halted        the run ended on a problem that a restart cannot fix
#   crashed       the run ended on an error that nobody expected
#
# The first four states are of a recorder that runs. The last four states are
# of a recorder that has ended, and the heartbeat is then never rewritten.
# =============================================================================

# the states of a recorder that runs, and the states of a recorder that has ended on purpose -
const _RUNNING_STATES = ["starting", "connecting", "connected", "reconnecting"];
const _ENDED_ON_PURPOSE_STATES = ["finished", "stopped"];

# the health check reads this many bytes from the end of the log, and shows this many warnings and errors -
const _LOG_TAIL_BYTES = 64 * 1024;
const _LOG_PROBLEM_LINES = 5;

# the counters of a heartbeat, in the order the health check prints them -
const _COUNTER_KEYS = ["received", "saved", "not_matched", "repeats", "unrecognized", "gaps", "connections"];

"""
    _heartbeat_path(data_dir::AbstractString) -> String

The path of the heartbeat, `state/heartbeat.json`.
"""
function _heartbeat_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "heartbeat.json");
end

"""
    _write_heartbeat!(data_dir::AbstractString, fields::Dict{String,Any}) -> Nothing

Replace the heartbeat with `fields`, plus `time` (the time in UTC), `unix` (the
same time in seconds since 1970), and `pid` (this process). The heartbeat is
replaced in one step, without a sync. A failure to write the heartbeat is
printed and otherwise ignored, because the heartbeat is not the data.
"""
function _write_heartbeat!(data_dir::AbstractString, fields::Dict{String,Any})::Nothing

    beat = Dict{String,Any}("time" => _utc_text(now(UTC)), "unix" => time(), "pid" => getpid());
    merge!(beat, fields);
    try
        _write_atomic(_heartbeat_path(data_dir), JSON.json(beat) * "\n"; sync = false);
    catch exception
        println("Could not write the heartbeat: ", sprint(showerror, exception));
    end

    return nothing;
end

"""
    _halt_message(reason::AbstractString) -> String

The line that the log and the heartbeat hold for a halt: the reason, and what to do.
"""
function _halt_message(reason::AbstractString)::String
    return "Halted: $(rstrip(reason, '.')). Fix this, then start the recorder again.";
end

"""
    _heartbeat_number(beat::AbstractDict, key::String) -> Union{Nothing,Float64}

The number under `key` in the heartbeat `beat`, or `nothing` when the heartbeat
holds no number there. A heartbeat is a file, and a file can hold anything.
"""
function _heartbeat_number(beat::AbstractDict, key::String)::Union{Nothing,Float64}

    value = get(beat, key, nothing);
    if (isa(value, Real) == false || isa(value, Bool) == true)
        return nothing;
    end

    return Float64(value);
end

"""
    _heartbeat_text(beat::AbstractDict, key::String) -> String

The value under `key` in the heartbeat `beat`, as text, or `"?"` when the
heartbeat does not hold `key`.
"""
function _heartbeat_text(beat::AbstractDict, key::String)::String

    if (haskey(beat, key) == false)
        return "?";
    end

    return string(beat[key]);
end

"""
    _recent_problems(data_dir::AbstractString) -> Vector{String}

The last five warnings and errors of `logs/recorder.log`, oldest first, each
indented by two spaces and cut to 300 characters.

Only the last 64 KB of the log are read, because the log grows for as long as
the recorder runs, and the watchdog reads the log every few minutes. A line
that begins before the last 64 KB is not shown.
"""
function _recent_problems(data_dir::AbstractString)::Vector{String}

    path = joinpath(data_dir, "logs", "recorder.log");
    if (isfile(path) == false)
        return String[];
    end

    # the end of the log. One byte more than the 64 KB is read: the text up to
    # the first line break is then the rest of a line that began earlier. A log
    # that cannot be read is reported, so that the verdict of the heartbeat
    # still reaches the person -
    tail = UInt8[];
    cut = false;
    try
        io = open(path, "r");
        try
            bytes = filesize(io);
            if (bytes > _LOG_TAIL_BYTES)
                seek(io, bytes - _LOG_TAIL_BYTES - 1);
                cut = true;
            end
            tail = read(io);
        finally
            close(io);
        end
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        return ["  The log $(path) could not be read: " * first(sprint(showerror, exception), 300)];
    end
    lines = split(String(tail), '\n');
    if (cut == true)
        popfirst!(lines);
    end

    # walk back from the newest line -
    found = String[];
    for index ∈ length(lines):-1:1
        if (length(found) >= _LOG_PROBLEM_LINES)
            break;
        end
        line = lines[index];
        if (occursin(" WARN ", line) == true || occursin(" ERROR ", line) == true)
            push!(found, "  " * first(line, 300));
        end
    end

    return reverse(found);
end

"""
    check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 120.0,
        quiet_seconds::Float64 = 180.0) -> Tuple{Bool,Vector{String}}

Say whether the recorder of the data folder `data_dir` is healthy, from the
heartbeat that the recorder writes, `state/heartbeat.json`, and from the end of
its log, `logs/recorder.log`. The function reads the two files and changes nothing.

The recorder is healthy in two cases:

- The recorder runs: the state of the heartbeat is `starting`, `connecting`, `connected`, or `reconnecting`, the heartbeat is at most `stale_seconds` old, and the position in the live feed moved at most `quiet_seconds` ago. In the state `starting`, the recorder reads its saved posts and has not opened the live feed yet, so only the age of the heartbeat counts.
- The run ended on purpose: the state is `finished` or `stopped`. Nothing is recorded then, and the report says so.

In every other case the recorder is not healthy: no heartbeat, a heartbeat that
cannot be read or is not a JSON object, a heartbeat with the state `halted` or
`crashed` or with a state that the recorder never writes, a heartbeat that is
too old (the recorder is dead or stuck), and a position that has not moved for
too long (the live feed is down, or the internet is).

The time the position last moved is the `last_advance_unix` of the heartbeat.
Messages that are not events do not move the position, so a feed that sends
only such messages is reported. A heartbeat with no `last_advance_unix`, from
the recorder before this package, is judged by its `last_event_unix`. A run
whose position never moved is judged by its `uptime_seconds`.

### Arguments
- `data_dir::AbstractString`: the data folder of the recorder.
- `now_unix::Float64`: the time of the check, in seconds since 1970. The default is now.
- `stale_seconds::Float64`: the oldest heartbeat of a recorder that runs. The default is `120`; the recorder writes a heartbeat every 15 seconds.
- `quiet_seconds::Float64`: the longest time without a move of the position. The default is `180`; the live feed sends many posts each second.

### Returns
- `Tuple{Bool,Vector{String}}`: whether the recorder is healthy, and the lines of the report: what the heartbeat says, the last warnings and errors of the log, and, for a recorder that is not healthy, what is wrong.

### Example
```julia
healthy, lines = check_recorder(joinpath(pwd(), "data"));
```
"""
function check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 120.0,
    quiet_seconds::Float64 = 180.0)::Tuple{Bool,Vector{String}}

    # the heartbeat -
    path = _heartbeat_path(data_dir);
    if (isfile(path) == false)
        return (false, ["No heartbeat file at $(path).",
            "The recorder has not started, or the recorder uses a different data folder."]);
    end
    beat = nothing;
    try
        beat = JSON.parse(read(path, String));
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        return (false, ["The heartbeat file $(path) could not be read: " * first(sprint(showerror, exception), 300)]);
    end
    if (isa(beat, AbstractDict) == false)
        return (false, ["The heartbeat file $(path) does not hold a JSON object."]);
    end

    state = _heartbeat_text(beat, "state");
    beat_unix = _heartbeat_number(beat, "unix");
    uptime = _heartbeat_number(beat, "uptime_seconds");

    # the time the position last moved. A heartbeat of the recorder before this
    # package has no last_advance_unix, and is judged by its last event -
    advance_unix = _heartbeat_number(beat, "last_advance_unix");
    if (isnothing(advance_unix) == true && haskey(beat, "last_advance_unix") == false)
        advance_unix = _heartbeat_number(beat, "last_event_unix");
    end

    # the counters, when the heartbeat holds a table of them -
    counters = get(beat, "counters", nothing);
    if (isa(counters, AbstractDict) == false)
        counters = Dict{String,Any}();
    end

    # what the heartbeat says -
    lines = String[];
    push!(lines, "state            $(state)");
    push!(lines, "process          $(_heartbeat_text(beat, "pid"))");
    if (isnothing(beat_unix) == false)
        push!(lines, "heartbeat age    $(round(now_unix - beat_unix; digits = 1)) s");
    end
    push!(lines, "uptime           $(_heartbeat_text(beat, "uptime_seconds")) s");
    push!(lines, "position         $(_heartbeat_text(beat, "position"))");
    if (isnothing(advance_unix) == false)
        push!(lines, "position moved   $(round(now_unix - advance_unix; digits = 1)) s ago");
    end
    push!(lines, "feed time        $(_heartbeat_text(beat, "feed_time"))");
    push!(lines, "free disk        $(_heartbeat_text(beat, "free_gb")) GB");
    for key ∈ _COUNTER_KEYS
        push!(lines, rpad(key, 17) * _heartbeat_text(counters, key));
    end
    seen_keys = String[];
    for key ∈ keys(counters)
        if (startswith(String(key), "seen_") == true)
            push!(seen_keys, String(key));
        end
    end
    for key ∈ sort(seen_keys)
        push!(lines, rpad(key, 17) * _heartbeat_text(counters, key));
    end

    # the last warnings and errors of the log -
    recent = _recent_problems(data_dir);
    if (isempty(recent) == false)
        push!(lines, "");
        push!(lines, "Recent warnings and errors in logs/recorder.log:");
        append!(lines, recent);
    end

    # a run that ended on purpose -
    if (in(state, _ENDED_ON_PURPOSE_STATES) == true)
        push!(lines, "");
        push!(lines, "The recorder ended its run on purpose. Nothing is being recorded now.");
        return (true, lines);
    end

    # what is wrong, if anything -
    problems = String[];
    if (state == "halted")
        push!(problems, string(get(beat, "reason", "The recorder halted.")));
    elseif (state == "crashed")
        push!(problems, string(get(beat, "reason", "The recorder crashed.")));
        push!(problems, "A recorder that scripts/launchd.sh started restarts by itself within a minute.");
    elseif (in(state, _RUNNING_STATES) == false)
        push!(problems, "The heartbeat holds the state $(repr(state)), which the recorder never writes.");
    elseif (isnothing(beat_unix) == true)
        push!(problems, "The heartbeat holds no number under `unix`, the time the heartbeat was written.");
    elseif (now_unix - beat_unix > stale_seconds)
        push!(problems, "The heartbeat is $(round(now_unix - beat_unix; digits = 1)) s old " *
            "(limit $(stale_seconds) s). The recorder is dead or stuck.");
    elseif (state == "starting")
        # the recorder reads its saved posts, and the live feed is not open yet -
    elseif (isnothing(advance_unix) == false && now_unix - advance_unix > quiet_seconds)
        push!(problems, "The position in the live feed has not moved for $(round(now_unix - advance_unix; digits = 1)) s " *
            "(limit $(quiet_seconds) s) while $(state). The live feed may be down, or the internet may be.");
    elseif (isnothing(advance_unix) == true && isnothing(uptime) == false && uptime > quiet_seconds)
        push!(problems, "The position in the live feed has not moved since the recorder started, $(round(uptime; digits = 1)) s ago " *
            "(limit $(quiet_seconds) s). The live feed may be down, or the internet may be.");
    end

    if (isempty(problems) == true)
        return (true, lines);
    end

    return (false, vcat(lines, "", problems));
end
