# Bluesky recorder watchdog: reads the heartbeat file and complains if the
# recorder has died, gone quiet, halted or crashed.
#
#   julia --project=. bin/watchdog.jl           one check, using config/settings.toml
#   julia --project=. bin/watchdog.jl data      one check of a named data folder
#
# Exits 0 when healthy and 1 when not. bin/launchd.sh runs it every 10 minutes
# and turns on NOTIFY, which raises a macOS notification when it is unhealthy.
#
# A dead recorder leaves no message: its files simply stop growing, and posts
# that were not recorded may be gone for good. This check is how you find out.
#
# Settings, through the environment:
#   STALE_SECONDS=120    a heartbeat older than this means dead or stuck
#   QUIET_SECONDS=180    no events for this long while connected, connecting or
#                        reconnecting is suspicious
#                        (the live feed normally sends many events per second)
#   NOTIFY=1             also raise a macOS notification
using Dates
using JSON
using TOML

const STALE_SECONDS = parse(Float64, get(ENV, "STALE_SECONDS", "120"))
const QUIET_SECONDS = parse(Float64, get(ENV, "QUIET_SECONDS", "180"))
const NOTIFY = get(ENV, "NOTIFY", "0") == "1"
const ROOT = normpath(joinpath(@__DIR__, ".."))

# The data folder: the first argument, or the one named in config/settings.toml.
function data_directory(args)
    named = filter(a -> !startswith(a, "--"), args)
    isempty(named) || return abspath(named[1])
    settings = joinpath(ROOT, "config", "settings.toml")
    folder = isfile(settings) ? get(TOML.parsefile(settings), "data_dir", "data") : "data"
    return abspath(ROOT, folder)
end

# Raise a macOS notification. Best effort: a watchdog that fails because it
# could not draw a notification would be worse than none.
function notify(title, message)
    NOTIFY || return
    Sys.isapple() || return
    try
        script = "display notification \"$message\" with title \"$title\""
        run(pipeline(`osascript -e $script`; stdout = devnull, stderr = devnull))
    catch
        # The text is already printed.
    end
end

# The last few warnings and errors in the recorder's log, oldest first.
function recent_problems(directory)
    path = joinpath(directory, "logs", "recorder.log")
    isfile(path) || return String[]
    found = String[]
    for line in Iterators.reverse(collect(eachline(path)))
        length(found) >= 5 && break
        if occursin(" WARN ", line) || occursin(" ERROR ", line)
            push!(found, "  " * first(line, 300))
        end
    end
    return reverse(found)
end

# Inspect one data folder. Gives back (healthy, lines to print).
# `now_unix` is the current time, replaceable for testing.
function check(directory; now_unix = time())
    path = joinpath(directory, "state", "heartbeat.json")
    if !isfile(path)
        return (false, ["No heartbeat file at $path.",
                        "The recorder has not started, or it uses a different data folder."])
    end
    beat = try
        JSON.parse(read(path, String))
    catch e
        return (false, ["The heartbeat file could not be read: " * sprint(showerror, e)])
    end

    state = string(get(beat, "state", "unknown"))
    age = now_unix - get(beat, "unix", 0.0)
    counters = get(beat, "counters", Dict{String,Any}())
    last_event = get(beat, "last_event_unix", nothing)

    lines = String[]
    push!(lines, "state            $state")
    push!(lines, "process          $(get(beat, "pid", "?"))")
    push!(lines, "heartbeat age    $(round(age; digits = 1)) s")
    push!(lines, "uptime           $(get(beat, "uptime_seconds", "?")) s")
    push!(lines, "position         $(get(beat, "position", "?"))")
    push!(lines, "feed time        $(get(beat, "feed_time", "?"))")
    push!(lines, "free disk        $(get(beat, "free_gb", "?")) GB")
    for key in ["received", "saved", "not_matched", "repeats", "unrecognized", "gaps", "connections"]
        push!(lines, rpad(key, 17) * string(get(counters, key, "?")))
    end
    for key in sort!([String(k) for k in keys(counters) if startswith(String(k), "seen_")])
        push!(lines, rpad(key, 17) * string(counters[key]))
    end

    problems = String[]
    if state in ("stopped", "finished")
        push!(lines, "")
        push!(lines, "The recorder ended its run on purpose. Nothing is being recorded now.")
        return (true, lines)
    elseif state == "halted"
        push!(problems, string(get(beat, "reason", "The recorder halted.")))
    elseif state == "crashed"
        push!(problems, string(get(beat, "reason", "The recorder crashed.")))
        push!(problems, "If it was started by bin/launchd.sh it should restart by itself within a minute.")
    elseif age > STALE_SECONDS
        push!(problems, "The heartbeat is $(round(age; digits = 1)) s old (limit $(STALE_SECONDS) s). " *
                        "The recorder is dead or stuck.")
    elseif state in ("connected", "connecting", "reconnecting") && last_event isa Real &&
           now_unix - last_event > QUIET_SECONDS
        push!(problems, "No events for $(round(now_unix - last_event; digits = 1)) s " *
                        "(limit $(QUIET_SECONDS) s) while $state. The feed may be down.")
    elseif state in ("connected", "connecting", "reconnecting") && last_event === nothing &&
           get(beat, "uptime_seconds", 0.0) > QUIET_SECONDS
        push!(problems, "No events at all since the recorder started $(round(get(beat, "uptime_seconds", 0.0); digits = 1)) s ago " *
                        "(limit $(QUIET_SECONDS) s). The feed may be down.")
    end

    recent = recent_problems(directory)
    if !isempty(recent)
        push!(lines, "")
        push!(lines, "Recent warnings and errors in logs/recorder.log:")
        append!(lines, recent)
    end
    isempty(problems) && return (true, lines)
    return (false, vcat(lines, "", problems))
end

function report(directory)
    healthy, lines = check(directory)
    println("=" ^ 78)
    println("Bluesky recorder watchdog  ", now(UTC), " UTC")
    println("data folder                ", directory)
    println("=" ^ 78)
    foreach(println, lines)
    println("-" ^ 78)
    println(healthy ? "HEALTHY" : "UNHEALTHY")
    println("=" ^ 78)
    healthy || notify("Bluesky recorder", "The recorder needs attention. See the watchdog output.")
    flush(stdout)
    return healthy
end

# Only run when started as a script, so the tests can load this file.
if abspath(PROGRAM_FILE) == @__FILE__
    exit(report(data_directory(ARGS)) ? 0 : 1)
end
