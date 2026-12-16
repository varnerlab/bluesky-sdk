# =============================================================================
# BlueskySDK | the recorder's heartbeat, and the health check that reads it
# =============================================================================
# The recorder rewrites state/heartbeat.json every 15 seconds. The health check
# reads the heartbeat and the end of the log, and says whether the recorder is
# healthy.
# =============================================================================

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
