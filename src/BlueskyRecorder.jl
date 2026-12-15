# Bluesky recorder: listens to Bluesky's live feed (Jetstream) and saves the
# posts that match our keywords.
#
# While it runs, for every event the feed sends:
#   1. Read the message. Each one says a post was created, updated or deleted.
#   2. Keep it if the post matches a keyword, or if we saved that post before
#      (so that later edits and deletions are recorded too).
#   3. Skip it if we already saved this exact change.
#   4. Add it to the end of today's file. Old lines are never rewritten.
#   5. Remember the feed's position number, so we can resume after a disconnect.
#
# To run unattended it also writes a heartbeat file every few seconds, keeps
# only one copy running, and ends with an exit code that says whether a restart
# would help (see `main` at the bottom). The macOS setup that restarts it lives
# in bin/launchd.sh, and bin/watchdog.jl checks the heartbeat.
#
# The functions appear in that order, from small helpers up to run_recorder
# and main at the bottom.
module BlueskyRecorder

# These come with Julia: dates and times, SHA-256 hashing and TOML files.
using Dates, SHA, TOML
# Installed packages: the live (WebSocket) connection and JSON reading/writing.
using HTTP, JSON

# The live feed's address. We ask for posts only. The feed documents no keyword
# filter, so keyword matching happens here in our code.
const FEED_ADDRESS = "wss://jetstream.us-east.bsky.network/xrpc/" *
    "network.bsky.jetstream.subscribeEvents"
const FEED_QUERY = "?collections=app.bsky.feed.post&kinds=commit"
const POST_COLLECTION = "app.bsky.feed.post"
const COMMIT_TYPE = "network.bsky.jetstream.subscribeEvents#commit"

# How often (in seconds) to save our position, and to report progress.
const SAVE_EVERY = 5
const REPORT_EVERY = 60
# How often to rewrite the heartbeat file (seconds).
const HEARTBEAT_EVERY = 15
# The longest we wait between attempts to reconnect.
const LONGEST_WAIT = 60
# If the feed refuses our saved position this many times in a row, we give
# it up and start from new posts.
const REJECTED_RESUME_LIMIT = 3

# An error that starting again cannot fix: a nearly full disk, a damaged
# position file, a missing or empty filter file, or another copy already
# running. `main` stops for good on these (exit code 0) instead of crashing, so
# the restart service does not keep retrying.
struct HaltRecorder <: Exception
    reason::String
end
Base.showerror(io::IO, halt::HaltRecorder) = print(io, halt.reason)

# The address to connect to. With a saved position, the feed starts from there.
function feed_url(position)
    url = FEED_ADDRESS * FEED_QUERY
    return position === nothing ? url : string(url, "&cursor=", position)
end

# ---------------------------------------------------------------- Filters

# The keyword settings after loading:
#   keywords: pairs of (keyword as written, keyword cleaned up for searching)
#   version:  short ID made from the filter file's contents
struct Filters
    keywords::Vector{Tuple{String,String}}
    version::String
end

# Some text may contain characters that are not valid. Replace them with spaces
# so that searching does not fail. This does not change what gets saved.
clean_text(text) = isvalid(text) ? String(text) : map(c -> isvalid(c) ? c : ' ', String(text))

# Turn text into lowercase words with one space between them and one space at
# each end. Punctuation becomes a space. Example:
#   "#NFL-Week 12!"  becomes  " nfl week 12 "
# The outer spaces make sure only whole words match, so " nfl " is not found
# inside "inflation". (Same rule as the GDELT recorder.)
function as_words(text)
    words = replace(lowercase(clean_text(text)), r"[^\p{L}\p{N}]+" => " ")
    return string(" ", strip(words), " ")
end

# Read the filter file. Empty keywords are dropped. Any edit to the file, even
# to a comment, gives a new version ID.
function load_filters(path)
    isfile(path) || throw(HaltRecorder("The filter file $path was not found."))
    content = read(path, String)
    config = try
        TOML.parse(content)
    catch e
        throw(HaltRecorder("The filter file $path could not be read: $(sprint(showerror, e))"))
    end
    keywords = [(String(k), as_words(k)) for k in get(config, "keywords", String[])]
    filter!(pair -> !isempty(strip(pair[2])), keywords)
    isempty(keywords) && throw(HaltRecorder("The filter file $path has no keywords."))
    return Filters(keywords, bytes2hex(sha256(content))[1:12])
end

# ---------------------------------------------------------------- Matching

# Look up `key` in a JSON object. Gives `nothing` if it is missing, or if
# `object` is not a JSON object at all.
field(object, key) = object isa AbstractDict ? get(object, key, nothing) : nothing

# The pieces of a post that we search, each with a label:
# the post text, its tags, and the title and description of a link card.
function searchable_texts(record)
    texts = Tuple{String,String}[]
    add(label, value) = value isa AbstractString && push!(texts, (label, String(value)))

    add("text", field(record, "text"))
    tags = field(record, "tags")
    if tags isa AbstractVector
        foreach(tag -> add("tags", tag), tags)
    end
    # A link card sits directly in "embed", or inside "embed.media" when the
    # post also quotes another post.
    embed = field(record, "embed")
    for holder in (embed, field(embed, "media"))
        card = field(holder, "external")
        add("link_title", field(card, "title"))
        add("link_description", field(card, "description"))
    end
    return texts
end

# Which keywords appear in the post, and in which pieces of it.
function find_matches(record, filters)
    keywords = String[]
    places = String[]
    for (label, text) in searchable_texts(record)
        words = as_words(text)
        for (keyword, search_form) in filters.keywords
            if occursin(search_form, words)
                keyword in keywords || push!(keywords, keyword)
                label in places || push!(places, label)
            end
        end
    end
    return (keywords = keywords, places = places)
end

# ---------------------------------------------------------------- Files

# A time written like 2026-11-30T06:20:34.495Z. All our times are UTC.
utc_text(time) = Dates.format(time, "yyyy-mm-ddTHH:MM:SS.sss") * "Z"

# Ask the operating system to write the file to disk now, instead of holding it
# in memory. This lowers the risk of losing data if the machine stops suddenly.
function sync_to_disk(io)
    Sys.iswindows() && return
    handle = fd(io)
    handle = handle isa RawFD ? handle : RawFD(handle)
    status = ccall(:fsync, Cint, (RawFD,), handle)
    status == 0 || error("Could not write the file to disk")
end

# True if the file is empty, missing, or its last line is complete.
function ends_cleanly(path)
    (!isfile(path) || filesize(path) == 0) && return true
    return open(path) do io
        seek(io, filesize(path) - 1)
        read(io, UInt8) == UInt8('\n')
    end
end

# Add one line to the end of a file. If a crash left half a line there, start on
# a new line so the half line cannot damage this one.
function append_line(path, line)
    mkpath(dirname(path))
    clean = ends_cleanly(path)
    open(path, "a") do io
        clean || write(io, "\n")
        write(io, line, "\n")
        flush(io)
        sync_to_disk(io)
    end
end

# Replace a whole file safely: write a temporary file, then rename it.
function write_atomic(path, content)
    mkpath(dirname(path))
    temporary = path * ".part"
    open(temporary, "w") do io
        write(io, content)
        flush(io)
        sync_to_disk(io)
    end
    mv(temporary, path; force = true)
end

# ---------------------------------------------------------------- Saved posts

# What we know about what is already saved:
#   saved_posts:   addresses of posts we have saved at least once
#   saved_changes: IDs of the exact changes we have saved (to skip repeats)
struct Store
    data_dir::String
    filters::Filters
    saved_posts::Set{String}
    saved_changes::Set{String}
    damaged_lines::Int
end

# Rebuild that knowledge by reading the files already saved. The saved files are
# the only record, so there is no separate index that could disagree with them.
# Lines that cannot be read are counted and left in place.
function open_store(data_dir, filters)
    saved_posts = Set{String}()
    saved_changes = Set{String}()
    damaged = 0
    folder = joinpath(data_dir, "matched")
    if isdir(folder)
        for path in readdir(folder; join = true)
            endswith(path, ".jsonl") || continue
            for line in eachline(path)
                isempty(strip(line)) && continue
                entry = try
                    JSON.parse(line)
                catch
                    nothing
                end
                uri = field(entry, "uri")
                change = field(entry, "change_id")
                if uri isa AbstractString && change isa AbstractString
                    push!(saved_posts, uri)
                    push!(saved_changes, change)
                else
                    damaged += 1
                end
            end
        end
    end
    return Store(data_dir, filters, saved_posts, saved_changes, damaged)
end

# Decide what to do with one event, and save it if we should keep it.
# Gives back :saved, :duplicate, :not_matched or :unrecognized.
function process_event!(store, event, received_at)
    operation = field(event, "operation")
    did = field(event, "did")           # the author's account ID
    rkey = field(event, "rkey")         # the post's ID within that account
    rev = field(event, "rev")           # the version of the change
    collection = field(event, "collection")
    known = operation in ("create", "update", "delete") &&
        collection == POST_COLLECTION &&
        all(v -> v isa AbstractString, (did, rkey, rev))
    known || return :unrecognized

    # A post's address stays the same when it is edited or deleted. Adding the
    # operation and version tells a repeat apart from a new change.
    uri = "at://$did/$collection/$rkey"
    change_id = "$uri|$operation|$rev"
    change_id in store.saved_changes && return :duplicate

    # A delete carries no post content, so there is nothing to search.
    record = field(event, "record")
    matches = find_matches(record, store.filters)
    keep = !isempty(matches.keywords) || uri in store.saved_posts
    keep || return :not_matched

    entry = (
        received_at = utc_text(received_at),      # our computer's clock
        feed_time = field(event, "time"),          # the feed's time
        witnessed_at = field(event, "witnessedAt"),
        created_at = field(record, "createdAt"),   # set by the author's app
        operation = operation,
        uri = uri,
        change_id = change_id,
        seq = field(event, "seq"),                 # the feed's position number
        filter_version = store.filters.version,
        matched_keywords = matches.keywords,       # empty for some edits/deletes
        matched_in = matches.places,
        event = event,                             # everything the feed sent
    )
    # One file per day (by arrival date, UTC), one JSON entry per line.
    day = Dates.format(received_at, "yyyy-mm-dd")
    append_line(joinpath(store.data_dir, "matched", "posts-$day.jsonl"), JSON.json(entry))

    # Remember it only after the line has been written.
    push!(store.saved_posts, uri)
    push!(store.saved_changes, change_id)
    return :saved
end

# Read one raw message. Gives back (what happened, position number, feed time,
# note, operation). The operation is "create", "update" or "delete" (or
# `nothing` when the message was not understood). The position is `nothing` when the message was not understood, so we
# never move our saved position past something we could not read. The note
# describes an unreadable message without including any post text.
function handle_message!(store, text, received_at)
    unknown(note) = (:unrecognized, nothing, nothing, note, nothing)
    message = try
        JSON.parse(text)
    catch
        return unknown("not valid JSON")
    end
    message isa AbstractDict || return unknown("not a JSON object")

    event = field(message, "payload")
    seq = field(event, "seq")
    if field(event, "\$type") != COMMIT_TYPE || !(seq isa Integer)
        names = join(sort!([String(k) for k in keys(message)]), ", ")
        note = "type=$(field(message, "\$type")) fields: $names"
        # Include the feed's own error name and explanation, if it sent them.
        for key in ("error", "message"), holder in (message, event)
            value = field(holder, key)
            value isa AbstractString && (note *= " $key=$value")
        end
        return unknown(note)
    end

    status = process_event!(store, event, received_at)
    status == :unrecognized && return unknown("a commit event with unexpected fields")
    return (status, seq, field(event, "time"), "", field(event, "operation"))
end

# ---------------------------------------------------------------- Position

position_path(data_dir) = joinpath(data_dir, "state", "position.txt")

# The last position we saved, or `nothing` on the very first run. A damaged file
# stops the recorder, because starting over silently would leave a hidden gap.
function load_position(data_dir)
    path = position_path(data_dir)
    isfile(path) || return nothing
    position = tryparse(Int, strip(read(path, String)))
    position === nothing && throw(HaltRecorder("$path is damaged. Check it before running again."))
    return position
end

save_position(data_dir, position) = write_atomic(position_path(data_dir), "$position\n")

# ---------------------------------------------------------------- Settings, log, space

# Where to save data, and the free-space limits (in GB).
function load_settings(path, root)
    isfile(path) || throw(HaltRecorder("The settings file $path was not found."))
    config = try
        TOML.parsefile(path)
    catch e
        throw(HaltRecorder("The settings file $path could not be read: $(sprint(showerror, e))"))
    end
    folder = get(config, "data_dir", "data")
    return (
        data_dir = abspath(root, folder),   # an absolute path is used as it is
        warn_free_gb = Float64(get(config, "warn_free_gb", 10)),
        stop_free_gb = Float64(get(config, "stop_free_gb", 2)),
    )
end

# Print a message and add it to the log file. If the log file cannot be written
# (for example, the disk is full), the message still appears on screen.
function log_line(data_dir, level, message)
    line = "$(utc_text(now(UTC))) $level $message"
    println(line)
    try
        append_line(joinpath(data_dir, "logs", "recorder.log"), line)
    catch e
        println("Could not write to the log file: ", sprint(showerror, e))
    end
end

# Free space, in bytes, on the disk that holds this folder.
free_bytes(path) = Base.Filesystem.diskstat(path).available

# Warn when space is getting low. Stop with an error when it is too low.
# The recorder never deletes saved posts to make room.
function check_space(settings, free_space)
    free_gb = free_space(settings.data_dir) / 1e9
    if free_gb < settings.stop_free_gb
        throw(HaltRecorder("Only $(round(free_gb; digits = 2)) GB free. Stopping so the disk does not fill up."))
    end
    if free_gb < settings.warn_free_gb
        log_line(settings.data_dir, "WARN", "Disk space is low: $(round(free_gb; digits = 2)) GB free")
    end
end

# ---------------------------------------------------------------- Running

# Open the live connection and pass each message to `on_message`, until
# `on_message` answers false. A connection that goes silent stays open: the
# read timeout of HTTP.jl 1 closes a WebSocket that is still receiving, so
# the connection is opened without one.
function connect_feed(on_message, url)
    HTTP.WebSockets.open(url; headers = ["Sec-WebSocket-Protocol" => "xrpc.v1.json"]) do socket
        while on_message(String(HTTP.WebSockets.receive(socket)))
        end
    end
end


# The things that change while the recorder runs.
Base.@kwdef mutable struct Progress
    position::Union{Int,Nothing} = nothing    # last event we fully handled
    saved_position::Union{Int,Nothing} = nothing
    feed_time::Any = nothing
    received::Int = 0
    saved::Int = 0
    not_matched::Int = 0
    duplicates::Int = 0
    unrecognized::Int = 0
    gaps::Int = 0
    connections::Int = 0
    seen::Dict{String,Int} = Dict{String,Int}()   # understood events, by operation
    state::String = "starting"
    started_at::DateTime = now(UTC)
    started_unix::Float64 = time()
    last_event_unix::Union{Float64,Nothing} = nothing
    last_save::Float64 = 0.0
    last_report::Float64 = 0.0
    last_heartbeat::Float64 = 0.0
end

# Write our position (and when we last collected) if it has changed.
function checkpoint!(progress, data_dir)
    progress.position == progress.saved_position && return
    save_position(data_dir, progress.position)
    write_atomic(joinpath(data_dir, "state", "last_collection.txt"),
                 utc_text(now(UTC)) * "\n")
    progress.saved_position = progress.position
end

report(progress) = "received=$(progress.received) saved=$(progress.saved) " *
    "repeats=$(progress.duplicates) unrecognized=$(progress.unrecognized) " *
    "creates=$(get(progress.seen, "create", 0)) updates=$(get(progress.seen, "update", 0)) " *
    "deletes=$(get(progress.seen, "delete", 0)) " *
    "position=$(progress.position) feed_time=$(progress.feed_time)"

# ---------------------------------------------------------------- Heartbeat

heartbeat_path(data_dir) = joinpath(data_dir, "state", "heartbeat.json")

# Overwrite the heartbeat file. The watchdog reads it at any moment, so it is
# written under a temporary name and then renamed: the watchdog sees either the
# old heartbeat or the new one, never half of one. A failure to write it is
# printed and otherwise ignored, because the heartbeat is not the data.
function write_heartbeat!(data_dir, fields)
    beat = Dict{String,Any}("time" => utc_text(now(UTC)), "unix" => time(), "pid" => getpid())
    merge!(beat, fields)
    try
        write_atomic(heartbeat_path(data_dir), JSON.json(beat) * "\n")
    catch e
        println("Could not write the heartbeat: ", sprint(showerror, e))
    end
end

# Write a heartbeat describing the recorder as it is now. `state` is one of
# starting, connecting, connected, reconnecting, finished, stopped, halted or
# crashed. The counters include every event by operation, also the skipped ones.
function heartbeat!(data_dir, progress, state, filters, free_space)
    progress.state = state
    free_gb = try
        free_space(data_dir) / 1e9
    catch
        nothing
    end
    counters = Dict{String,Any}(
        "received" => progress.received, "saved" => progress.saved,
        "not_matched" => progress.not_matched, "repeats" => progress.duplicates,
        "unrecognized" => progress.unrecognized, "gaps" => progress.gaps,
        "connections" => progress.connections)
    for (operation, count) in progress.seen
        counters["seen_$operation"] = count
    end
    write_heartbeat!(data_dir, Dict{String,Any}(
        "state" => state,
        "started" => utc_text(progress.started_at),
        "uptime_seconds" => round(time() - progress.started_unix; digits = 1),
        "filter_version" => filters.version,
        "position" => progress.position,
        "feed_time" => progress.feed_time,
        "last_event_unix" => progress.last_event_unix,
        "free_gb" => free_gb,
        "counters" => counters))
    progress.last_heartbeat = time()
end

# ---------------------------------------------------------------- One copy at a time

pid_path(data_dir) = joinpath(data_dir, "state", "recorder.pid")

# True if `pid` is a running copy of this recorder. A stale file left by a
# crash names a process that is gone, or one that is not our script.
function recorder_running(pid)
    command = try
        read(pipeline(`ps -p $pid -o command=`; stderr = devnull), String)
    catch
        return false
    end
    return occursin("bin/run.jl", command)
end

# Record this process as the running copy. Stops (by HaltRecorder) when another
# live copy is already recorded, so two copies never write the same files.
function claim_lock!(data_dir; is_running = recorder_running)
    path = pid_path(data_dir)
    if isfile(path)
        other = tryparse(Int, strip(read(path, String)))
        if other !== nothing && other != getpid() && is_running(other)
            throw(HaltRecorder("Another copy of the recorder is already running (process $other)."))
        end
    end
    write_atomic(path, "$(getpid())\n")
end

# Remove the file, but only if it still names this process.
function release_lock!(data_dir)
    path = pid_path(data_dir)
    if isfile(path) && strip(read(path, String)) == string(getpid())
        rm(path; force = true)
    end
end

# ---------------------------------------------------------------- Running

# Run the recorder until you stop it (Control+C), or for `seconds` if given.
# It reconnects by itself when the connection drops. It stops with an error if
# saving fails, and with a HaltRecorder if the disk is nearly full.
# `connect`, `pause`, `clock` and `free_space` exist so the tests can replace
# the real feed, waiting, time and disk.
function run_recorder(filters_path, settings; seconds = nothing,
                      connect = connect_feed, pause = sleep,
                      clock = () -> now(UTC), free_space = free_bytes)
    data_dir = settings.data_dir
    mkpath(data_dir)
    filters = load_filters(filters_path)
    # Keep a copy of the filters used for each version.
    copy_path = joinpath(data_dir, "filters", "$(filters.version).toml")
    isfile(copy_path) || write_atomic(copy_path, read(filters_path))

    check_space(settings, free_space)
    store = open_store(data_dir, filters)
    if store.damaged_lines > 0
        log_line(data_dir, "WARN", "$(store.damaged_lines) saved line(s) could not be read; left unchanged")
    end

    position = load_position(data_dir)
    progress = Progress(position = position, saved_position = position, last_report = time())
    log_line(data_dir, "INFO", "Recorder started. filter_version=$(filters.version)")
    if position === nothing
        log_line(data_dir, "INFO", "No saved position: starting with new posts only")
    end
    heartbeat!(data_dir, progress, "starting", filters, free_space)

    deadline = seconds === nothing ? Inf : time() + seconds
    wait_seconds = 1
    rejected_resumes = 0      # refusals of our saved position in a row

    while time() < deadline
        expected = progress.position
        awaiting_resume = expected !== nothing
        failure = Ref{Any}(nothing)     # an error from our own code, if any
        progress.connections += 1
        connected = false               # becomes true at the first event
        expected === nothing || log_line(data_dir, "INFO", "Resuming from position $expected")
        heartbeat!(data_dir, progress, "connecting", filters, free_space)

        try
            connect(feed_url(expected)) do text
                try
                    status, seq, feed_time, note, operation = handle_message!(store, text, clock())
                    progress.received += 1
                    progress.last_event_unix = time()
                    if status == :unrecognized
                        progress.unrecognized += 1
                        # Report the first few only, so the log cannot flood.
                        progress.unrecognized <= 20 &&
                            log_line(data_dir, "WARN", "Message not understood: $note")
                    else
                        # In our check, the feed re-sent the event we resumed
                        # from. If something else comes first, posts may be missing.
                        if awaiting_resume && seq != expected
                            progress.gaps += 1
                            log_line(data_dir, "WARN", "Possible gap: asked to resume at $expected, " *
                                     "but the feed started at $seq (feed_time=$feed_time)")
                        end
                        awaiting_resume = false
                        if !connected
                            log_line(data_dir, "INFO", "Connected and receiving events")
                            connected = true
                            rejected_resumes = 0
                            heartbeat!(data_dir, progress, "connected", filters, free_space)
                        end
                        status == :saved && (progress.saved += 1)
                        status == :not_matched && (progress.not_matched += 1)
                        status == :duplicate && (progress.duplicates += 1)
                        if operation isa AbstractString
                            progress.seen[operation] = get(progress.seen, operation, 0) + 1
                        end
                        # Move forward only after the event is fully handled.
                        progress.position = seq
                        progress.feed_time = feed_time
                        wait_seconds = 1
                    end

                    if time() - progress.last_save >= SAVE_EVERY
                        check_space(settings, free_space)
                        checkpoint!(progress, data_dir)
                        progress.last_save = time()
                    end
                    if time() - progress.last_heartbeat >= HEARTBEAT_EVERY
                        heartbeat!(data_dir, progress, progress.state, filters, free_space)
                    end
                    if time() - progress.last_report >= REPORT_EVERY
                        log_line(data_dir, "INFO", "Progress: $(report(progress))")
                        progress.last_report = time()
                    end
                    return time() < deadline
                catch e
                    # Our own failure (such as a disk error). Remember it and
                    # close the connection. Reconnecting would not fix it.
                    failure[] = e
                    return false
                end
            end
        catch e
            e isa InterruptException && rethrow()
            if failure[] === nothing && time() < deadline
                problem = sprint(showerror, e)
                log_line(data_dir, "WARN", "Connection problem: $(first(problem, 500))")
                # Status 400 while resuming means the feed refused the position
                # (seen when it was a week old). A dropped network looks different.
                if expected !== nothing && !connected && occursin("status 400", problem)
                    rejected_resumes += 1
                end
            end
        end

        if failure[] !== nothing
            log_line(data_dir, "ERROR", "Stopping: $(sprint(showerror, failure[]))")
            throw(failure[])
        end
        checkpoint!(progress, data_dir)

        if rejected_resumes >= REJECTED_RESUME_LIMIT && expected !== nothing
            last_file = joinpath(data_dir, "state", "last_collection.txt")
            last_time = isfile(last_file) ? strip(read(last_file, String)) : "unknown"
            log_line(data_dir, "WARN", "The feed refused to resume from position $expected " *
                     "$rejected_resumes times in a row. Starting from new posts. " *
                     "Posts after the last collection ($last_time) are missing from the saved data.")
            progress.gaps += 1
            if isfile(position_path(data_dir))
                mv(position_path(data_dir), position_path(data_dir) * ".rejected"; force = true)
            end
            progress.position = nothing
            progress.saved_position = nothing
            rejected_resumes = 0
            wait_seconds = 1
            continue
        end

        if time() < deadline
            log_line(data_dir, "INFO", "Reconnecting in $wait_seconds second(s)")
            heartbeat!(data_dir, progress, "reconnecting", filters, free_space)
            pause(wait_seconds)
            wait_seconds = min(2 * wait_seconds, LONGEST_WAIT)
        end
    end

    log_line(data_dir, "INFO", "Recorder finished. $(report(progress))")
    heartbeat!(data_dir, progress, "finished", filters, free_space)
    return (received = progress.received, saved = progress.saved,
            duplicates = progress.duplicates, unrecognized = progress.unrecognized,
            connections = progress.connections, position = progress.position)
end

# ---------------------------------------------------------------- Ending a run

# Say how a run ended, in the log and the heartbeat, and give back the exit
# code. 0 means do not restart: it was stopped on purpose (Control+C), or it
# halted because starting again cannot help. 1 means it crashed, so the restart
# service may try again. `data_dir` is `nothing` when no data folder is known.
function end_run!(data_dir, error)
    if error isa InterruptException
        state, code, message = "stopped", 0, "Stopped by Control+C."
    elseif error isa HaltRecorder
        state, code, message = "halted", 0, "Halted: $(error.reason) Fix this, then start the recorder again."
    else
        detail = first(sprint(showerror, error, catch_backtrace()), 2000)
        state, code, message = "crashed", 1, "Crashed: $detail"
    end
    if data_dir === nothing
        println(message)
    else
        log_line(data_dir, state == "stopped" ? "INFO" : "ERROR", message)
        write_heartbeat!(data_dir, Dict{String,Any}("state" => state, "reason" => message))
    end
    return code
end

# What bin/run.jl does: load the settings, claim the one-copy lock, run, and
# turn the outcome into an exit code (see `end_run!`). `args[1]`, if given, is
# the number of seconds to run.
function main(root, args)
    data_dir = nothing      # set only once this copy owns the data folder
    try
        seconds = isempty(args) ? nothing : parse(Float64, args[1])
        settings = load_settings(joinpath(root, "config", "settings.toml"), root)
        mkpath(settings.data_dir)
        claim_lock!(settings.data_dir)
        data_dir = settings.data_dir
        try
            result = run_recorder(joinpath(root, "config", "filters.toml"), settings;
                                  seconds = seconds)
            println(result)
        finally
            release_lock!(data_dir)
        end
        return 0
    catch e
        return end_run!(data_dir, e)
    end
end

end # module
