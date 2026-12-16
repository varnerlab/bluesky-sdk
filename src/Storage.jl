# =============================================================================
# BlueskySDK | the recorder's files, and the lock of its data folder
# =============================================================================
# Every file the recorder replaces is written under a temporary name, synced,
# and renamed, so a reader sees the old content or the new content and never
# half of either. Every file it adds to is synced after each line. The lock
# keeps a second copy of the recorder, or of the gap filler, out of the data
# folder.
# =============================================================================

"""
    _RecorderLock

The lock of a data folder: the open file that carries the operating system's
lock, and the file that names the process that holds it. The second file is
removed before the first is closed.

### Fields
- `guard::Base.Filesystem.File`: the open file `state/<name>.lock`, locked with `flock`.
- `pidfile::Pidfile.LockMonitor`: the file `state/<name>.pid`, which names the process.
"""
struct _RecorderLock
    guard::Base.Filesystem.File
    pidfile::Pidfile.LockMonitor
end

"""
    _utc_text(time::DateTime) -> String

A time as the recorder writes a time in its files, e.g. `"2026-11-30T06:20:34.495Z"`.
"""
function _utc_text(time::DateTime)::String
    return format(time, dateformat"yyyy-mm-ddTHH:MM:SS.sss") * "Z";
end

"""
    _sync_file(io)

Ask the operating system to write the file `io` to the disk now. Not done on
Windows.

### Throws
- `SystemError`: when the operating system reports a failure.
"""
function _sync_file(io)

    if (Sys.iswindows() == true)
        return nothing;
    end
    status = ccall(:fsync, Cint, (Cint,), fd(io));
    if (status != 0)
        Base.systemerror("writing the file to disk", true);
    end

    return nothing;
end

"""
    _sync_directory(path::AbstractString) -> Nothing

Ask the operating system to write the folder `path` to the disk now, so that a
file that was added, renamed, or removed in the folder stays that way after a
power cut. Not done on Windows.
"""
function _sync_directory(path::AbstractString)::Nothing

    if (Sys.iswindows() == true)
        return nothing;
    end
    handle = ccall(:open, Cint, (Cstring, Cint), path, 0);
    if (handle < 0)
        Base.systemerror("opening the folder $(path)", true);
    end
    try
        status = ccall(:fsync, Cint, (Cint,), handle);
        if (status != 0)
            Base.systemerror("writing the folder $(path) to disk", true);
        end
    finally
        ccall(:close, Cint, (Cint,), handle);
    end

    return nothing;
end

"""
    _write_atomic(path::AbstractString, content::Union{Vector{UInt8},AbstractString}; sync::Bool = true) -> Nothing

Replace the file `path` with `content`: write the content to `path * ".part"`
in the same folder, check that every byte was written, sync the file, rename the
file to `path`, and sync the folder. A reader of `path` sees the old content or
the new content. Makes the folder when it does not exist. With `sync = false`,
nothing is synced; the heartbeat is written so.

### Throws
- `BlueskyRecorderHalt`: when a folder sits at `path`. The folder is left as it was.
- `ErrorException`: when fewer bytes were written than `content` holds. The old file is left as it was.
"""
function _write_atomic(path::AbstractString, content::Union{Vector{UInt8},AbstractString};
    sync::Bool = true)::Nothing

    if (isdir(path) == true)
        throw(BlueskyRecorderHalt("A folder sits at $(path), where the recorder keeps a file. Move the folder away, then start the recorder again."));
    end
    folder = dirname(path);
    mkpath(folder);

    # write and check the temporary file -
    temporary = path * ".part";
    try
        file = open(temporary, "w");
        try
            written = write(file, content);
            flush(file);
            if (written != sizeof(content))
                error("Only $(written) of $(sizeof(content)) bytes of $(path) were written. The disk may be full.");
            end
            if (sync == true)
                _sync_file(file);
            end
        finally
            close(file);
        end
        if (filesize(temporary) != sizeof(content))
            error("Only $(filesize(temporary)) of $(sizeof(content)) bytes of $(path) were written. The disk may be full.");
        end
    catch
        rm(temporary; force = true);
        rethrow();
    end

    # replace the file in one step -
    Base.Filesystem.rename(temporary, path);
    if (sync == true)
        _sync_directory(folder);
    end

    return nothing;
end

"""
    _ends_cleanly(path::AbstractString) -> Bool

Whether the file `path` is missing, is empty, or ends with a newline.
"""
function _ends_cleanly(path::AbstractString)::Bool

    if (isfile(path) == false || filesize(path) == 0)
        return true;
    end
    io = open(path, "r");
    last_byte = UInt8(0);
    try
        seek(io, filesize(path) - 1);
        last_byte = read(io, UInt8);
    finally
        close(io);
    end

    return last_byte == UInt8('\n');
end

"""
    _append_line(path::AbstractString, line::AbstractString) -> Nothing

Add `line` and a newline to the end of the file `path`, and sync the file.
After a half-written last line, the line starts on a new line, so that the half
line cannot damage it. Makes the file and its folder when they do not exist,
and then syncs the folder too.
"""
function _append_line(path::AbstractString, line::AbstractString)::Nothing

    folder = dirname(path);
    mkpath(folder);
    is_new = (isfile(path) == false);
    clean = _ends_cleanly(path);

    io = open(path, "a");
    try
        if (clean == false)
            write(io, "\n");
        end
        write(io, line, "\n");
        flush(io);
        _sync_file(io);
    finally
        close(io);
    end
    if (is_new == true)
        _sync_directory(folder);
    end

    return nothing;
end

"""
    _log_line(data_dir::AbstractString, level::String, message::AbstractString) -> Nothing

Print one line, and add the line to `logs/recorder.log`. The line holds the
time in UTC, the level (`INFO`, `WARN`, or `ERROR`), and `message`. When the log
file cannot be written, e.g. on a full disk, the line is still printed.
"""
function _log_line(data_dir::AbstractString, level::String, message::AbstractString)::Nothing

    line = "$(_utc_text(now(UTC))) $(level) $(message)";
    println(line);
    try
        _append_line(joinpath(data_dir, "logs", "recorder.log"), line);
    catch exception
        println("Could not write to the log file: ", sprint(showerror, exception));
    end

    return nothing;
end

"""
    _position_path(data_dir::AbstractString) -> String

The path of the saved position, `state/position.txt`.
"""
function _position_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "position.txt");
end

"""
    _pending_start_path(data_dir::AbstractString) -> String

The path of the pending start, `state/pending_start.txt`: the position of the
first event of a run that has no saved position yet.
"""
function _pending_start_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "pending_start.txt");
end

"""
    _read_number_file(path::AbstractString) -> Union{Nothing,Int64}

The whole number in the file `path`, or `nothing` when the file does not exist.

### Throws
- `BlueskyRecorderHalt`: when a folder sits at `path`, or the file does not hold one whole number of `0` or more. A damaged file stops the recorder, because starting over would leave a hidden gap.
"""
function _read_number_file(path::AbstractString)::Union{Nothing,Int64}

    if (isdir(path) == true)
        throw(BlueskyRecorderHalt("A folder sits at $(path), where the recorder keeps a position. Move the folder away, then start the recorder again."));
    end
    if (isfile(path) == false)
        return nothing;
    end
    text = strip(read(path, String));
    if (occursin(r"^[0-9]{1,18}$", text) == false)
        throw(BlueskyRecorderHalt("$(path) is damaged: it holds $(repr(first(text, 40))), not a whole number. Check it before running again."));
    end

    return parse(Int64, text);
end

"""
    _load_position(data_dir::AbstractString) -> Union{Nothing,Int64}

The saved position, or `nothing` when no position was saved.

### Throws
- `BlueskyRecorderHalt`: when `state/position.txt` is damaged or is a folder.
"""
function _load_position(data_dir::AbstractString)::Union{Nothing,Int64}
    return _read_number_file(_position_path(data_dir));
end

"""
    _save_position!(data_dir::AbstractString, position::Int64) -> Nothing

Replace the saved position with `position`.
"""
function _save_position!(data_dir::AbstractString, position::Int64)::Nothing
    return _write_atomic(_position_path(data_dir), "$(position)\n");
end

"""
    _load_pending_start(data_dir::AbstractString) -> Union{Nothing,Int64}

The pending start, or `nothing` when there is none.
"""
function _load_pending_start(data_dir::AbstractString)::Union{Nothing,Int64}
    return _read_number_file(_pending_start_path(data_dir));
end

"""
    _save_pending_start!(data_dir::AbstractString, seq::Int64) -> Nothing

Save `seq` as the pending start.
"""
function _save_pending_start!(data_dir::AbstractString, seq::Int64)::Nothing
    return _write_atomic(_pending_start_path(data_dir), "$(seq)\n");
end

"""
    _clear_pending_start!(data_dir::AbstractString) -> Nothing

Remove the pending start, once a position is saved.
"""
function _clear_pending_start!(data_dir::AbstractString)::Nothing

    path = _pending_start_path(data_dir);
    if (isfile(path) == true)
        rm(path);
        _sync_directory(dirname(path));
    end

    return nothing;
end

"""
    _save_unrecognized!(data_dir::AbstractString, text::AbstractString, note::AbstractString, received_at::DateTime) -> Nothing

Add a message that the live feed sent and the recorder does not understand to
`unrecognized/messages-YYYY-MM-DD.jsonl`, by the UTC date of arrival. The line
holds `received_at`, `note`, and `message`, the message as received.
"""
function _save_unrecognized!(data_dir::AbstractString, text::AbstractString, note::AbstractString,
    received_at::DateTime)::Nothing

    day = format(received_at, dateformat"yyyy-mm-dd");
    path = joinpath(data_dir, "unrecognized", "messages-$(day).jsonl");
    entry = (received_at = _utc_text(received_at), note = String(note), message = String(text));

    return _append_line(path, JSON.json(entry));
end

"""
    _note_gap!(data_dir::AbstractString, fields::Dict{String,Any}) -> Nothing

Add one gap to `state/gaps.jsonl`. The line holds, in order, `recorded_at`,
`reason`, `last_position`, `last_collection`, `next_position`, and
`next_feed_time`, from `fields`; a missing field is written as `null`.
"""
function _note_gap!(data_dir::AbstractString, fields::Dict{String,Any})::Nothing

    entry = (recorded_at = get(fields, "recorded_at", nothing), reason = get(fields, "reason", nothing),
        last_position = get(fields, "last_position", nothing), last_collection = get(fields, "last_collection", nothing),
        next_position = get(fields, "next_position", nothing), next_feed_time = get(fields, "next_feed_time", nothing));

    return _append_line(joinpath(data_dir, "state", "gaps.jsonl"), JSON.json(entry));
end

"""
    _save_filters_copy!(data_dir::AbstractString, filters::BlueskyFilters) -> Nothing

Keep a copy of the filter file as `filters/<version>.toml`, written from the
bytes that the version was made from. A copy with other bytes is written again.

### Throws
- `BlueskyRecorderHalt`: when a folder sits at the copy's path.
"""
function _save_filters_copy!(data_dir::AbstractString, filters::BlueskyFilters)::Nothing

    path = joinpath(data_dir, "filters", "$(filters.version).toml");
    if (isfile(path) == true && read(path) == filters.source)
        return nothing;
    end

    return _write_atomic(path, filters.source);
end

"""
    _lock_holder(path::AbstractString) -> Tuple{Int,Bool}

Read the lock file `path`: the process id that the file names, and whether a
process with that id runs on this computer. A file that cannot be read gives
`(0, false)`.
"""
function _lock_holder(path::AbstractString)::Tuple{Int,Bool}

    try
        pid, hostname, _ = Pidfile.parse_pidfile(path);
        return (Int(pid), Pidfile.isvalidpid(hostname, pid));
    catch
        return (0, false);
    end
end

"""
    _names_a_computer(path::AbstractString) -> Bool

Whether the lock file `path` holds a computer name after the process id, as a
lock file of this version does. The lock file of the old recorder holds the
process id alone. A file that cannot be read gives `false`.
"""
function _names_a_computer(path::AbstractString)::Bool

    try
        return length(split(strip(read(path, String)))) >= 2;
    catch
        return false;
    end
end

"""
    _try_guard(guard::Base.Filesystem.File) -> Bool

Lock the open file without waiting. Returns `false` when another process holds
the lock, and throws on any other error, so that a file system that cannot lock
fails closed. Closing the file releases the lock, also when its process dies.
"""
function _try_guard(guard::Base.Filesystem.File)::Bool

    if (Sys.iswindows() == true)
        result = ccall(:LockFile, stdcall, Cint, (Ptr{Cvoid}, UInt32, UInt32, UInt32, UInt32),
            fd(guard), 0, 0, 1, 0);
        if (result != 0)
            return true;
        end
        code = Base.Libc.GetLastError();
        if (code == 33) # ERROR_LOCK_VIOLATION -
            return false;
        end
        Base.windowserror("locking the data folder", code);
    end

    # flock with LOCK_EX (2) and LOCK_NB (4): an exclusive lock, without waiting -
    result = ccall(:flock, Cint, (Cint, Cint), fd(guard), 2 | 4);
    if (result == 0)
        return true;
    end
    code = Base.Libc.errno();
    if (code == Base.Libc.EAGAIN)
        return false;
    end
    Base.systemerror("locking the data folder", code);
end

"""
    _held_folder(data_dir::AbstractString, pid::Int, name::String) -> BlueskyRecorderHalt

The halt, with `retry`, for a data folder that another process holds.
"""
function _held_folder(data_dir::AbstractString, pid::Int, name::String)::BlueskyRecorderHalt

    owner = "";
    if (pid > 0)
        owner = " (process $(pid))";
    end
    program = "recorder";
    if (name == "backfill")
        program = "gap filler";
    end

    return BlueskyRecorderHalt("Another $(program) already holds the data folder $(data_dir)$(owner). " *
        "Stop that $(program) first.", true);
end

"""
    _claim_lock!(data_dir::AbstractString; name::String = "recorder") -> _RecorderLock

Lock the data folder for this process: lock `state/<name>.lock` with the
operating system, then write `state/<name>.pid`, which names this process. The
recorder uses the name `"recorder"`, and the gap filler `"backfill"`, so that the
two can run at once. A `state/<name>.pid` of the old recorder, which holds a
process id alone, also keeps the folder while that process runs, because the old
recorder's lock was that file alone. A `state/<name>.pid` of this version is
removed once the lock of the operating system is held, also when it holds
another computer name.

### Throws
- `BlueskyRecorderHalt`: with `retry` set to `true`, when another process holds the folder.
"""
function _claim_lock!(data_dir::AbstractString; name::String = "recorder")::_RecorderLock

    state = joinpath(data_dir, "state");
    mkpath(state);
    path = joinpath(state, "$(name).pid");
    flags = Base.Filesystem.JL_O_RDWR | Base.Filesystem.JL_O_CREAT | Base.Filesystem.JL_O_CLOEXEC;
    guard = Base.Filesystem.open(joinpath(state, "$(name).lock"), flags, 0o600);
    try
        if (_try_guard(guard) == false)
            pid, _ = _lock_holder(path);
            throw(_held_folder(data_dir, pid, name));
        end

        # a lock file of an earlier version, which holds a process id alone, still
        # keeps out a running owner. A lock file of this version, which also holds
        # a computer name, names a process that no longer holds the lock of the
        # operating system, whatever the name -
        marker = Pidfile.trymkpidlock(path);
        if (marker === false)
            pid, alive = _lock_holder(path);
            if (alive == true && _names_a_computer(path) == false)
                throw(_held_folder(data_dir, pid, name));
            end
            rm(path; force = true);
            marker = Pidfile.trymkpidlock(path);
            if (marker === false)
                pid, _ = _lock_holder(path);
                throw(_held_folder(data_dir, pid, name));
            end
        end
        return _RecorderLock(guard, marker);
    catch
        close(guard);
        rethrow();
    end
end

"""
    _release_lock!(lock::_RecorderLock) -> Nothing

Remove the file that names this process, then close the locked file. Can be
called twice.
"""
function _release_lock!(lock::_RecorderLock)::Nothing

    try
        close(lock.pidfile);
    finally
        close(lock.guard);
    end

    return nothing;
end

# the collection of a post -
const _POST_COLLECTION = "app.bsky.feed.post";

# the lines read between two yields, so that the heartbeat task runs while a large folder is read -
const _LINES_BETWEEN_YIELDS = 1000;

"""
    _SavedPosts

What the recorder knows of the posts already saved, rebuilt at each start from
the saved files, which are the only record.

### Fields
- `first_seq::Dict{String,Int64}`: for each post's address (`uri`), the lowest position (`seq`) saved for it in `matched/`, or `0` for a post that the gap filler saved in `backfill/`. A change of a post that matches no keyword is kept only at or after that position, so that a replay of an earlier change is not kept.
- `changes::Set{String}`: the `change_id` of each saved change, to skip a repeat.
- `damaged_lines::Int64`: the number of lines that could not be read.
- `backfill_offsets::Dict{String,Int64}`: for each file of `backfill/`, the number of bytes already read.
"""
mutable struct _SavedPosts
    first_seq::Dict{String,Int64}
    changes::Set{String}
    damaged_lines::Int64
    backfill_offsets::Dict{String,Int64}
end

"""
    _remember!(saved::_SavedPosts, uri::String, seq::Int64) -> Bool

Keep the lowest position of the address `uri`. Returns whether the address was new.
"""
function _remember!(saved::_SavedPosts, uri::String, seq::Int64)::Bool

    known = get(saved.first_seq, uri, nothing);
    if (isnothing(known) == true)
        saved.first_seq[uri] = seq;
        return true;
    end
    if (seq < known)
        saved.first_seq[uri] = seq;
    end

    return false;
end

"""
    _jsonl_files(folder::AbstractString) -> Vector{String}

The `.jsonl` files of `folder`, sorted, or none when the folder does not exist.
"""
function _jsonl_files(folder::AbstractString)::Vector{String}

    files = String[];
    if (isdir(folder) == false)
        return files;
    end
    for name ∈ sort(readdir(folder))
        if (endswith(name, ".jsonl") == true && isfile(joinpath(folder, name)) == true)
            push!(files, joinpath(folder, name));
        end
    end

    return files;
end

"""
    _open_saved_posts(data_dir::AbstractString) -> _SavedPosts

Read every line of `matched/*.jsonl`, keeping the lowest position of each
address and the `change_id` of each change, then read `backfill/` with
[`_read_backfill!`](@ref). A line without text `uri` and `change_id` is counted
as damaged and left in place. A line without a whole-number `seq` keeps its
address from position `0`.
"""
function _open_saved_posts(data_dir::AbstractString)::_SavedPosts

    saved = _SavedPosts(Dict{String,Int64}(), Set{String}(), 0, Dict{String,Int64}());
    count = 0;
    for path ∈ _jsonl_files(joinpath(data_dir, "matched"))
        for line ∈ eachline(path)

            # let the heartbeat task run while a large folder is read -
            count += 1;
            if (count % _LINES_BETWEEN_YIELDS == 0)
                yield();
            end
            if (isempty(strip(line)) == true)
                continue;
            end
            entry = nothing;
            try
                entry = JSON.parse(line);
            catch
                entry = nothing;
            end
            uri = _field(entry, "uri");
            change = _field(entry, "change_id");
            if (isa(uri, AbstractString) == false || isa(change, AbstractString) == false)
                saved.damaged_lines += 1;
                continue;
            end
            seq = _valid_seq(_field(entry, "seq"));
            if (isnothing(seq) == true)
                seq = Int64(0);
            end
            _remember!(saved, String(uri), seq);
            push!(saved.changes, String(change));
        end
    end
    _read_backfill!(saved, data_dir);

    return saved;
end

"""
    _read_backfill!(saved::_SavedPosts, data_dir::AbstractString) -> Int64

Read the lines of `backfill/*.jsonl` added since the last read, up to the last
newline of each file, and keep the address of each post from position `0`. A
half-written last line is read once the gap filler finishes it. Returns the
number of new addresses. Mutates `saved`.
"""
function _read_backfill!(saved::_SavedPosts, data_dir::AbstractString)::Int64

    added = 0;
    for path ∈ _jsonl_files(joinpath(data_dir, "backfill"))

        # the bytes not read yet, up to the last newline -
        offset = get(saved.backfill_offsets, path, 0);
        size = filesize(path);
        if (size < offset)
            offset = 0;
        end
        if (size == offset)
            continue;
        end
        io = open(path, "r");
        fresh = UInt8[];
        try
            seek(io, offset);
            fresh = read(io, size - offset);
        finally
            close(io);
        end
        last_newline = findlast(==(UInt8('\n')), fresh);
        if (isnothing(last_newline) == true)
            continue;
        end

        # the complete lines -
        count = 0;
        for line ∈ split(String(fresh[1:last_newline]), '\n')
            count += 1;
            if (count % _LINES_BETWEEN_YIELDS == 0)
                yield();
            end
            if (isempty(strip(line)) == true)
                continue;
            end
            entry = nothing;
            try
                entry = JSON.parse(line);
            catch
                entry = nothing;
            end
            uri = _field(entry, "uri");
            if (isa(uri, AbstractString) == false)
                saved.damaged_lines += 1;
                continue;
            end
            if (_remember!(saved, String(uri), Int64(0)) == true)
                added += 1;
            end
        end
        saved.backfill_offsets[path] = offset + last_newline;
    end

    return added;
end

"""
    _process_event!(saved::_SavedPosts, data_dir::AbstractString, filters::BlueskyFilters,
        event::Dict{String,Any}, received_at::DateTime) -> Symbol

Decide what to do with one commit, and save it when the recorder keeps it. A
commit is kept when its record matches a keyword, or when its post was saved
before, at or before the commit's position (an edit or a deletion of a saved
post). Before an edit or a deletion of a post that is not known is passed over,
`backfill/` is read again with [`_read_backfill!`](@ref), because the gap filler
may have saved the post since the last read. A kept commit is added to
`matched/posts-YYYY-MM-DD.jsonl`, by the UTC date of `received_at`.

### Returns
- `:saved`, `:duplicate` (the same change was saved before), `:not_matched`, or `:unrecognized` for a commit of a collection other than posts.
"""
function _process_event!(saved::_SavedPosts, data_dir::AbstractString, filters::BlueskyFilters,
    event::Dict{String,Any}, received_at::DateTime)::Symbol

    collection = event["collection"];
    if (collection != _POST_COLLECTION)
        return :unrecognized;
    end

    # a post's address stays the same when it is edited or deleted, so the
    # operation and the version tell a repeat apart from a new change -
    operation = event["operation"];
    uri = "at://$(event["did"])/$(collection)/$(event["rkey"])";
    change_id = "$(uri)|$(operation)|$(event["rev"])";
    if ((change_id ∈ saved.changes) == true)
        return :duplicate;
    end

    # a delete holds no record, so it matches nothing -
    seq = Int64(event["seq"]);
    record = get(event, "record", nothing);
    matches = _find_matches(record, filters);
    first_seq = get(saved.first_seq, uri, nothing);

    # an edit or a deletion of a post that the gap filler saved since the last
    # read of backfill/ would otherwise be passed over for good -
    if (isempty(matches.keywords) == true && isnothing(first_seq) == true && operation != "create")
        _read_backfill!(saved, data_dir);
        first_seq = get(saved.first_seq, uri, nothing);
    end
    keep = (isempty(matches.keywords) == false) || (isnothing(first_seq) == false && first_seq <= seq);
    if (keep == false)
        return :not_matched;
    end

    entry = (
        received_at = _utc_text(received_at),
        feed_time = get(event, "time", nothing),
        witnessed_at = get(event, "witnessedAt", nothing),
        created_at = _field(record, "createdAt"),
        operation = operation,
        uri = uri,
        change_id = change_id,
        seq = seq,
        filter_version = filters.version,
        matched_keywords = matches.keywords,
        matched_in = matches.places,
        event = event,
    );
    day = format(received_at, dateformat"yyyy-mm-dd");
    _append_line(joinpath(data_dir, "matched", "posts-$(day).jsonl"), JSON.json(entry));

    # remember the change only after its line is written -
    _remember!(saved, uri, seq);
    push!(saved.changes, change_id);

    return :saved;
end
