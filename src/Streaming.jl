# =============================================================================
# BlueskySDK | the live feed
# =============================================================================
# Jetstream sends each post, edit, deletion, and account change on Bluesky as a
# JSON message over a websocket. A BlueskyStream connects to Jetstream in a
# background task, hands each message to the callbacks of its kind, and keeps a
# cursor: the position of the last event whose callbacks returned. After a
# disconnect, the stream connects again from the cursor, so no event is lost
# when Jetstream can resume. The stream needs no account.
# =============================================================================

# where the live feed is, and the names in its messages -
const _JETSTREAM_PATH = "/xrpc/network.bsky.jetstream.subscribeEvents";
const _JETSTREAM_TYPE_PREFIX = "network.bsky.jetstream.subscribeEvents#";
const _JETSTREAM_KINDS = ["commit", "identity", "account"];
const _JETSTREAM_OPERATIONS = ["create", "update", "delete"];
const _JETSTREAM_MAX_COLLECTIONS = 100;

# the text fields that every commit must hold, from Jetstream's definition of
# the stream. The seq field is checked on its own, because it is a number -
const _COMMIT_TEXT_FIELDS = ["did", "time", "rev", "operation", "collection", "rkey"];

# a cursor that Jetstream refuses this many times in a row is given up -
const _REFUSALS_BEFORE_GIVING_UP = 3;

# how long stop! waits for the background task to end -
const _STREAM_STOP_WAIT_SECONDS = 5.0;

"""
    BlueskyStream

The live feed of Bluesky, read from Jetstream. Make one with
[`connect_stream`](@ref), register callbacks with [`on_commit`](@ref) and its
siblings, then call [`start!`](@ref). Mutable: the background task updates the
cursor, the counters, and the times as messages arrive.

### Fields
- `client::BlueskyClient`: the client whose `jetstream_url` and `user_agent` the stream uses.
- `collections::Vector{String}`: the collections to receive, e.g. `["app.bsky.feed.post"]`. Empty means every collection.
- `dids::Vector{String}`: the accounts to receive. Empty means every account.
- `kinds::Vector{String}`: the kinds of event to receive, from `"commit"`, `"identity"`, and `"account"`. Empty means every kind.
- `cursor::Union{Nothing,Int64}`: the position (`seq`) of the last event whose callbacks returned, and the position that the next connection resumes from. `nothing` means the next connection starts with new events.
- `silence_seconds::Union{Nothing,Float64}`: the longest time a connection may go without a text message before the stream closes the connection and connects again. `nothing` turns the limit off.
- `first_wait_seconds::Float64`: the first wait before connecting again.
- `longest_wait_seconds::Float64`: the longest wait before connecting again.
- `pause::Function`: the function that waits between connections, called as `pause(stream, seconds)`.
- `commit_callbacks`, `identity_callbacks`, `account_callbacks`, `info_callbacks`, `unrecognized_callbacks`, `gap_callbacks`, `connect_callbacks`, `disconnect_callbacks`: the callbacks of each kind, each a `Vector{Any}`.
- `connections::Int64`: the number of connection attempts.
- `refusals::Int64`: the number of handshakes in a row that refused the cursor.
- `message_count::Int64`: the number of text messages received.
- `last_message_unix::Union{Nothing,Float64}`: when the last text message arrived, in seconds since 1970.
- `last_advance_unix::Union{Nothing,Float64}`: when the cursor last moved forward, in seconds since 1970.
- `failure::Union{Nothing,Exception}`: the error that stopped the stream, or `nothing`.
- `task::Union{Nothing,Task}`: the background task.
- `running::Bool`: `true` from [`start!`](@ref) until [`stop!`](@ref) or a failure.
- `ws::Any`: the open websocket, or `nothing` between connections.
"""
mutable struct BlueskyStream
    client::BlueskyClient
    collections::Vector{String}
    dids::Vector{String}
    kinds::Vector{String}
    cursor::Union{Nothing,Int64}
    silence_seconds::Union{Nothing,Float64}
    first_wait_seconds::Float64
    longest_wait_seconds::Float64
    pause::Function
    commit_callbacks::Vector{Any}
    identity_callbacks::Vector{Any}
    account_callbacks::Vector{Any}
    info_callbacks::Vector{Any}
    unrecognized_callbacks::Vector{Any}
    gap_callbacks::Vector{Any}
    connect_callbacks::Vector{Any}
    disconnect_callbacks::Vector{Any}
    connections::Int64
    refusals::Int64
    message_count::Int64
    last_message_unix::Union{Nothing,Float64}
    last_advance_unix::Union{Nothing,Float64}
    failure::Union{Nothing,Exception}
    task::Union{Nothing,Task}
    running::Bool
    ws::Any
end

"""
    _StreamConnection

The bookkeeping of one connection.

### Fields
- `address::String`: the address of the connection.
- `sent_cursor::Union{Nothing,Int64}`: the cursor that the connection asked for.
- `gap_check::Union{Nothing,Tuple{String,Int64}}`: the reason and the last position of a gap to report at the first event, or `nothing`.
- `moved::Bool`: whether this connection moved the cursor.
- `reason::String`: the error message that Jetstream sent, or `""`.
- `last_text_unix::Float64`: when the last text message arrived, or when the connection opened.
- `silent::Bool`: whether the connection was closed for silence.
- `callback_failure::Union{Nothing,Exception}`: the error of a callback, which stops the stream.
"""
mutable struct _StreamConnection
    address::String
    sent_cursor::Union{Nothing,Int64}
    gap_check::Union{Nothing,Tuple{String,Int64}}
    moved::Bool
    reason::String
    last_text_unix::Float64
    silent::Bool
    callback_failure::Union{Nothing,Exception}
end

"""
    connect_stream(client::BlueskyClient; collections = String[], dids = String[],
        kinds = String[], cursor = nothing, silence_seconds = 60.0,
        first_wait_seconds = 1.0, longest_wait_seconds = 60.0,
        pause = _wait_before_reconnect) -> BlueskyStream

Make a stream of the live feed. The stream has not connected yet: register its
callbacks, then call [`start!`](@ref).

### Arguments
- `client::BlueskyClient`: the client whose `jetstream_url` and `user_agent` the stream uses. The stream needs no account.
- `collections::Vector{String}`: the collections to receive, e.g. `["app.bsky.feed.post"]`, at most 100. Empty means every collection.
- `dids::Vector{String}`: the accounts to receive. Empty means every account.
- `kinds::Vector{String}`: the kinds of event to receive, from `"commit"`, `"identity"`, and `"account"`. Empty means every kind.
- `cursor::Union{Nothing,Int64}`: the position to resume from, `0` or more. `nothing` starts with new events.
- `silence_seconds::Union{Nothing,Float64}`: the longest time a connection may go without a text message, above `0`. `nothing` turns the limit off.
- `first_wait_seconds::Float64`: the first wait before connecting again, `0` or more.
- `longest_wait_seconds::Float64`: the longest wait before connecting again, `0` or more.
- `pause::Function`: the function that waits between connections, called as `pause(stream, seconds)`.

### Returns
- `BlueskyStream`: the stream, not started.

### Throws
- `ArgumentError`: for a kind outside the three, more than 100 collections, a negative cursor, a `silence_seconds` of `0` or less, or a negative wait. The message names the keyword.
"""
function connect_stream(client::BlueskyClient; collections::Vector{String} = String[],
    dids::Vector{String} = String[], kinds::Vector{String} = String[],
    cursor::Union{Nothing,Integer} = nothing, silence_seconds::Union{Nothing,Real} = 60.0,
    first_wait_seconds::Real = 1.0, longest_wait_seconds::Real = 60.0,
    pause::Function = _wait_before_reconnect)::BlueskyStream

    # check each keyword -
    for kind ∈ kinds
        if ((kind ∈ _JETSTREAM_KINDS) == false)
            throw(ArgumentError("kinds: \"$(kind)\" is not one of \"commit\", \"identity\", and \"account\"."));
        end
    end
    if (length(collections) > _JETSTREAM_MAX_COLLECTIONS)
        throw(ArgumentError("collections: Jetstream takes at most $(_JETSTREAM_MAX_COLLECTIONS) collections, and $(length(collections)) were given."));
    end
    if (isnothing(cursor) == false && (isa(cursor, Bool) == true || cursor < 0))
        throw(ArgumentError("cursor: the position must be a whole number of 0 or more, and $(cursor) was given."));
    end
    if (isnothing(silence_seconds) == false && (isfinite(silence_seconds) == false || silence_seconds <= 0))
        throw(ArgumentError("silence_seconds: the limit must be above 0 seconds, and $(silence_seconds) was given."));
    end
    if (isfinite(first_wait_seconds) == false || first_wait_seconds < 0)
        throw(ArgumentError("first_wait_seconds: the wait must be 0 seconds or more, and $(first_wait_seconds) was given."));
    end
    if (isfinite(longest_wait_seconds) == false || longest_wait_seconds < 0)
        throw(ArgumentError("longest_wait_seconds: the wait must be 0 seconds or more, and $(longest_wait_seconds) was given."));
    end

    silence = nothing;
    if (isnothing(silence_seconds) == false)
        silence = Float64(silence_seconds);
    end
    start_cursor = nothing;
    if (isnothing(cursor) == false)
        start_cursor = Int64(cursor);
    end

    return BlueskyStream(client, copy(collections), copy(dids), copy(kinds), start_cursor,
        silence, Float64(first_wait_seconds), Float64(longest_wait_seconds), pause,
        Any[], Any[], Any[], Any[], Any[], Any[], Any[], Any[],
        0, 0, 0, nothing, nothing, nothing, nothing, false, nothing);
end

"""
    _subscribe_url(stream::BlueskyStream) -> String

The address that the next connection of `stream` opens: the `jetstream_url` of
the client, the path of Jetstream's subscribe method, and the collections, the
accounts, the kinds, and the cursor of the stream.
"""
function _subscribe_url(stream::BlueskyStream)::String

    address = rstrip(stream.client.jetstream_url, '/') * _JETSTREAM_PATH;
    query = _query_string(["collections" => stream.collections, "dids" => stream.dids,
        "kinds" => stream.kinds, "cursor" => stream.cursor]);
    if (isempty(query) == false)
        address = "$(address)?$(query)";
    end

    return address;
end

"""
    _message_note(problem::String, envelope, payload) -> String

Describe a message that the stream does not understand: the problem, the
`\$type` of the envelope and of the payload, and the sorted names of their
fields. The note never holds the text of a post.
"""
function _message_note(problem::String, envelope, payload)::String

    parts = [problem];
    if (isa(envelope, AbstractDict) == true)
        push!(parts, "envelope type: $(repr(get(envelope, "\$type", nothing)))");
        push!(parts, "envelope fields: $(join(sort(collect(String.(keys(envelope)))), ", "))");
    end
    if (isa(payload, AbstractDict) == true)
        push!(parts, "payload type: $(repr(get(payload, "\$type", nothing)))");
        push!(parts, "payload fields: $(join(sort(collect(String.(keys(payload)))), ", "))");
    end

    return join(parts, "; ");
end

"""
    _valid_seq(value) -> Union{Nothing,Int64}

The position of an event, when `value` is a whole number of `0` or more that is
not `true` or `false`. Otherwise `nothing`.
"""
function _valid_seq(value)::Union{Nothing,Int64}

    if (isa(value, Integer) == false || isa(value, Bool) == true)
        return nothing;
    end
    if (value < 0 || value > typemax(Int64))
        return nothing;
    end

    return Int64(value);
end

"""
    _read_message(text::AbstractString) -> NamedTuple

Read one message of the live feed.

### Returns
- `NamedTuple` with these fields:
  - `kind::Symbol`: `:commit`, `:identity`, `:account`, `:sync`, `:info`, `:error`, or `:unrecognized`.
  - `payload::Union{Nothing,Dict{String,Any}}`: the payload of an event or an info message, or `nothing`.
  - `seq::Union{Nothing,Int64}`: the position of an event, or `nothing`.
  - `note::String`: for an error, Jetstream's error and message; for a message the stream does not understand, what is wrong with it. Empty otherwise. The note never holds the text of a post.

A commit is not understood when its operation is not `create`, `update`, or
`delete`, when one of `seq`, `did`, `time`, `rev`, `operation`, `collection`,
and `rkey` is missing or of the wrong type, or when a `create` or an `update`
holds no `record` object.
"""
function _read_message(text::AbstractString)::NamedTuple

    # the message must be a JSON object -
    message = nothing;
    try
        message = JSON.parse(text);
    catch
        return (kind = :unrecognized, payload = nothing, seq = nothing, note = "the message is not JSON");
    end
    if (isa(message, AbstractDict) == false)
        return (kind = :unrecognized, payload = nothing, seq = nothing, note = "the message is not a JSON object");
    end

    # an error that Jetstream sends before it closes the connection -
    envelope_type = get(message, "\$type", nothing);
    if (envelope_type == "error")
        note = "Jetstream sent the error $(get(message, "error", "")): $(get(message, "message", ""))";
        return (kind = :error, payload = nothing, seq = nothing, note = note);
    end

    # an event or an advisory, inside an envelope of type "message" -
    payload = get(message, "payload", nothing);
    if (envelope_type != "message" || isa(payload, AbstractDict) == false)
        return (kind = :unrecognized, payload = nothing, seq = nothing,
            note = _message_note("the envelope is not a message with a payload", message, payload));
    end
    payload_type = get(payload, "\$type", nothing);
    if (isa(payload_type, AbstractString) == false || startswith(payload_type, _JETSTREAM_TYPE_PREFIX) == false)
        return (kind = :unrecognized, payload = nothing, seq = nothing,
            note = _message_note("the payload has an unknown type", message, payload));
    end
    name = payload_type[(length(_JETSTREAM_TYPE_PREFIX) + 1):end];

    # an advisory, e.g. OutdatedCursor, has no position -
    if (name == "info")
        return (kind = :info, payload = Dict{String,Any}(payload), seq = nothing, note = "");
    end
    if ((name ∈ ["commit", "identity", "account", "sync"]) == false)
        return (kind = :unrecognized, payload = nothing, seq = nothing,
            note = _message_note("the payload has an unknown type", message, payload));
    end

    # every event has a position and an account -
    seq = _valid_seq(get(payload, "seq", nothing));
    if (isnothing(seq) == true)
        return (kind = :unrecognized, payload = nothing, seq = nothing,
            note = _message_note("the field seq is not a whole number of 0 or more", message, payload));
    end
    if (isa(get(payload, "did", nothing), AbstractString) == false)
        return (kind = :unrecognized, payload = nothing, seq = nothing,
            note = _message_note("the field did is missing or is not text", message, payload));
    end

    # a commit holds more -
    if (name == "commit")
        for field ∈ _COMMIT_TEXT_FIELDS
            if (isa(get(payload, field, nothing), AbstractString) == false)
                return (kind = :unrecognized, payload = nothing, seq = nothing,
                    note = _message_note("the field $(field) is missing or is not text", message, payload));
            end
        end
        operation = payload["operation"];
        if ((operation ∈ _JETSTREAM_OPERATIONS) == false)
            return (kind = :unrecognized, payload = nothing, seq = nothing,
                note = _message_note("the operation $(repr(operation)) is not create, update, or delete", message, payload));
        end
        if (operation != "delete" && isa(get(payload, "record", nothing), AbstractDict) == false)
            return (kind = :unrecognized, payload = nothing, seq = nothing,
                note = _message_note("a $(operation) holds no record object", message, payload));
        end
    end

    return (kind = Symbol(name), payload = Dict{String,Any}(payload), seq = seq, note = "");
end

"""
    _drop_socket(ws)

Close the TCP connection under `ws` at once. A blocked `receive` then throws.
The websocket is marked closed first, so that HTTP.jl does not wait for a
closing reply: HTTP.jl 1 waits for that reply without a limit on the client
side, and a server that sends only pings never sends one.
"""
function _drop_socket(ws)

    try
        ws.readclosed = true;
        ws.writeclosed = true;
        close(ws.io);
    catch
        # already closed, which is fine -
    end

    return nothing;
end

"""
    _call!(connection::_StreamConnection, ws, callbacks::Vector{Any}, argument)

Call each callback with `argument`, in order. A callback that throws stops the
stream: the error is kept in `connection`, the socket is closed, and the error
is thrown again, which ends the connection.
"""
function _call!(connection::_StreamConnection, ws, callbacks::Vector{Any}, argument)

    for callback ∈ callbacks
        try
            callback(argument);
        catch exception
            connection.callback_failure = exception;
            _drop_socket(ws);
            rethrow();
        end
    end

    return nothing;
end

"""
    _handle_event!(stream::BlueskyStream, connection::_StreamConnection, ws, found::NamedTuple)

Handle one event: report a gap when one is due, call the callbacks of the
event's kind, then move the cursor forward when the event is past it. Mutates
`stream` and `connection`.
"""
function _handle_event!(stream::BlueskyStream, connection::_StreamConnection, ws, found::NamedTuple)

    # a gap is due at the first event of a connection -
    check = connection.gap_check;
    if (isnothing(check) == false)
        connection.gap_check = nothing;
        reason, last_position = check;
        if (reason == "refused resume" || found.seq > last_position)
            feed_time = get(found.payload, "time", nothing);
            if (isa(feed_time, AbstractString) == false)
                feed_time = nothing;
            end
            gap = (reason = reason, last_position = last_position, next_position = found.seq,
                next_feed_time = feed_time);
            _call!(connection, ws, stream.gap_callbacks, gap);
        end
    end

    # the callbacks of the event's kind. A sync event has none -
    if (found.kind == :commit)
        _call!(connection, ws, stream.commit_callbacks, found.payload);
    elseif (found.kind == :identity)
        _call!(connection, ws, stream.identity_callbacks, found.payload);
    elseif (found.kind == :account)
        _call!(connection, ws, stream.account_callbacks, found.payload);
    end

    # the callbacks returned, so the cursor may move. It never moves back -
    if (isnothing(stream.cursor) == true || found.seq > stream.cursor)
        stream.cursor = found.seq;
        stream.last_advance_unix = time();
        connection.moved = true;
    end

    return nothing;
end

"""
    _handle_text!(stream::BlueskyStream, connection::_StreamConnection, ws, text::String)

Read one text message and hand it on. Mutates `stream` and `connection`.
"""
function _handle_text!(stream::BlueskyStream, connection::_StreamConnection, ws, text::String)

    found = _read_message(text);
    if (found.kind ∈ (:commit, :identity, :account, :sync))
        _handle_event!(stream, connection, ws, found);
    elseif (found.kind == :info)
        _call!(connection, ws, stream.info_callbacks, found.payload);
    elseif (found.kind == :error)
        connection.reason = found.note;
    else
        _call!(connection, ws, stream.unrecognized_callbacks, (text = text, note = found.note));
    end

    return nothing;
end

"""
    _receive_messages!(stream::BlueskyStream, connection::_StreamConnection, ws)

Receive and hand on messages until the connection ends or [`stop!`](@ref) is
called. A connection that opens after [`stop!`](@ref) was called, because the
server answered the handshake late, is closed at once, with no callback. A
timer closes the connection when no text message has arrived for
`stream.silence_seconds`: HTTP.jl answers pings inside `receive` and keeps
waiting, so a connection that sends only pings would otherwise never end.
Mutates `stream` and `connection`.
"""
function _receive_messages!(stream::BlueskyStream, connection::_StreamConnection, ws)

    # a stream that was stopped during the handshake calls no callback -
    if (stream.running == false)
        return nothing;
    end
    stream.ws = ws;
    connection.last_text_unix = time();
    timer = nothing;
    try
        _call!(connection, ws, stream.connect_callbacks, connection.address);

        # watch for silence -
        limit = stream.silence_seconds;
        if (isnothing(limit) == false)
            period = min(limit / 4, 1.0);
            timer = Timer(period; interval = period) do t
                if (time() - connection.last_text_unix > limit)
                    connection.silent = true;
                    _drop_socket(ws);
                    close(t);
                end
            end
        end

        while (stream.running == true)
            data = HTTP.WebSockets.receive(ws);
            connection.last_text_unix = time();
            stream.message_count += 1;
            stream.last_message_unix = connection.last_text_unix;
            text = "";
            if (isa(data, AbstractString) == true)
                text = String(data);
            else
                text = String(copy(data));
            end
            _handle_text!(stream, connection, ws, text);
        end
    finally
        if (isnothing(timer) == false)
            close(timer);
        end
        stream.ws = nothing;
    end

    return nothing;
end

"""
    _handshake_status(failure) -> Union{Nothing,Int}

The HTTP status that answered the handshake, when `failure` is a handshake that
Jetstream refused. Returns `nothing` for every other failure.
"""
function _handshake_status(failure)::Union{Nothing,Int}

    if (isa(failure, HTTP.Exceptions.StatusError) == true)
        return Int(failure.status);
    end
    if (isa(failure, HTTP.Exceptions.RequestError) == false)
        return nothing;
    end

    # a connection that never reached Jetstream has no response, and HTTP.jl
    # then reports a status of 0 -
    status = failure.request.response.status;
    if (status == 0 || status == 101)
        return nothing;
    end

    return Int(status);
end

"""
    _wait_before_reconnect(stream::BlueskyStream, seconds::Float64)

Wait `seconds` before the next connection, and return within 0.1 seconds of
[`stop!`](@ref).
"""
function _wait_before_reconnect(stream::BlueskyStream, seconds::Float64)

    deadline = time() + seconds;
    while (stream.running == true && time() < deadline)
        sleep(0.1);
    end

    return nothing;
end

"""
    _stop_on_failure!(stream::BlueskyStream, failure::Exception)

Record the error that stopped the stream. Mutates `stream`.
"""
function _stop_on_failure!(stream::BlueskyStream, failure::Exception)

    stream.failure = failure;
    stream.running = false;
    if (isa(failure, InterruptException) == true)
        @info "The live feed was interrupted";
        return nothing;
    end
    @error "The live feed stopped and will not connect again: " * sprint(showerror, failure);

    return nothing;
end

"""
    _connection_loop!(stream::BlueskyStream)

Connect, receive, and connect again, until [`stop!`](@ref) is called or an
error stops the stream. Mutates `stream`.

One connection goes like this:

1. Open the address of [`_subscribe_url`](@ref) with the headers `Sec-WebSocket-Protocol: xrpc.v1.json` and `User-Agent`, add `1` to `connections`, and call the connect callbacks. A timer closes the socket when no text message has arrived for `silence_seconds`.
2. For each event (commit, identity, account, or sync): report a gap when one is due, call the callbacks of the event's kind, then move the cursor to the event's `seq` when the event is past the cursor. An `#info` message goes to the info callbacks, a message the stream does not understand goes to the unrecognized callbacks, and an error message from Jetstream becomes the reason of the disconnect.
3. A callback that throws stops the stream: `failure` holds the error, `running` becomes `false`, the cursor stays where it was, and `wait(stream)` throws `TaskFailedException`.
4. A gap is due at the first event of a connection that sent a cursor, when the event is past the cursor (reason `"possible gap"`), and at the first event after the stream gave up a cursor (reason `"refused resume"`).
5. When the connection ends and the stream still runs, the disconnect callbacks get the reason. A handshake answered with `400` on a connection without a cursor stops the stream with a `BlueskyError`, because the request itself is wrong. A handshake answered with `400` on a connection that sent a cursor is a refusal; at the third refusal in a row, the stream gives up the cursor and connects again at once. Any other end breaks a run of refusals. Otherwise the stream waits: the first wait, and every wait after a connection that moved the cursor, is `first_wait_seconds`; every other wait is twice the wait before, up to `longest_wait_seconds`.

### Throws
- `BlueskyError`: when Jetstream refuses a request without a cursor.
- The error of a callback that threw.
"""
function _connection_loop!(stream::BlueskyStream)

    last_wait = nothing;
    given_up = nothing;
    while (stream.running == true)

        # the gap to check at the first event of this connection -
        gap_check = nothing;
        if (isnothing(given_up) == false)
            gap_check = ("refused resume", given_up);
        elseif (isnothing(stream.cursor) == false)
            gap_check = ("possible gap", stream.cursor);
        end
        address = _subscribe_url(stream);
        connection = _StreamConnection(address, stream.cursor, gap_check, false, "", time(), false, nothing);

        # run one connection until it ends -
        failure = nothing;
        stream.connections += 1;
        try
            @debug "Connecting to $(address)";
            headers = ["Sec-WebSocket-Protocol" => "xrpc.v1.json", "User-Agent" => stream.client.user_agent];
            HTTP.WebSockets.open(address; headers = headers, suppress_close_error = true,
                retry = false, connect_timeout = max(1, ceil(Int, stream.client.timeout_seconds))) do ws
                _receive_messages!(stream, connection, ws);
            end
        catch exception
            failure = exception;
        end

        # a callback threw: the stream stops -
        if (isnothing(connection.callback_failure) == false)
            throw(connection.callback_failure);
        end

        # stop! closed the socket -
        if (stream.running == false)
            return nothing;
        end

        # the gap check ran at an event of this connection, so a cursor that
        # was given up has been reported -
        if (isnothing(connection.gap_check) == true)
            given_up = nothing;
        end

        # say why the connection ended -
        status = _handshake_status(failure);
        reason = "Jetstream closed the connection";
        if (connection.silent == true)
            reason = "no message arrived for $(stream.silence_seconds) seconds";
        elseif (isempty(connection.reason) == false)
            reason = connection.reason;
        elseif (isnothing(status) == false)
            reason = "Jetstream answered the handshake with HTTP $(status)";
        elseif (isnothing(failure) == false)
            reason = first(sprint(showerror, failure), 300);
        end
        _call!(connection, nothing, stream.disconnect_callbacks, reason);

        # a request without a cursor that Jetstream refuses would be refused again -
        if (status == 400 && isnothing(connection.sent_cursor) == true)
            throw(BlueskyError(400, "", address,
                "Jetstream refused the request. Check the collections, dids, and kinds."));
        end

        # a refused cursor -
        if (status == 400)
            stream.refusals += 1;
            if (stream.refusals >= _REFUSALS_BEFORE_GIVING_UP)
                given_up = connection.sent_cursor;
                stream.cursor = nothing;
                stream.refusals = 0;
                continue;
            end
        else
            stream.refusals = 0;
        end

        # wait, then connect again -
        wait_seconds = stream.first_wait_seconds;
        if (connection.moved == false && isnothing(last_wait) == false)
            wait_seconds = min(2 * last_wait, stream.longest_wait_seconds);
        end
        last_wait = wait_seconds;
        @debug "The live feed disconnected ($(reason)); connecting again in $(wait_seconds) s";
        stream.pause(stream, wait_seconds);
    end

    return nothing;
end

"""
    _run_stream!(stream::BlueskyStream)

The body of the background task: run [`_connection_loop!`](@ref), and record
the error that ends it. Mutates `stream`.
"""
function _run_stream!(stream::BlueskyStream)

    try
        _connection_loop!(stream);
    catch exception
        _stop_on_failure!(stream, exception);
        rethrow();
    end

    return nothing;
end

"""
    on_commit(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(payload)` for each commit: a post, an edit, or a deletion. The
payload is the commit as Jetstream sent it, a `Dict{String,Any}`. A callback
that throws stops the stream.
"""
function on_commit(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.commit_callbacks, callback);
    return stream;
end

"""
    on_identity(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(payload)` for each identity event, e.g. a new handle.
"""
function on_identity(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.identity_callbacks, callback);
    return stream;
end

"""
    on_account(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(payload)` for each account event, e.g. an account that was
taken down.
"""
function on_account(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.account_callbacks, callback);
    return stream;
end

"""
    on_info(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(payload)` for each advisory from Jetstream, e.g. `OutdatedCursor`.
The payload holds `name` and `message`.
"""
function on_info(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.info_callbacks, callback);
    return stream;
end

"""
    on_unrecognized(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(message)` for each message that the stream does not understand.
The argument is a `NamedTuple` with `text`, the message as received, and
`note`, what is wrong with it. The cursor moves past such a message only after
the callback returns and a later event arrives.
"""
function on_unrecognized(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.unrecognized_callbacks, callback);
    return stream;
end

"""
    on_gap(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(gap)` when events may have been missed, before the callbacks of
the first event after the gap. The argument is a `NamedTuple` with `reason`
(`"refused resume"` or `"possible gap"`), `last_position` (the cursor before
the gap), `next_position` (the position of the first event after the gap), and
`next_feed_time` (that event's `time`, or `nothing`).
"""
function on_gap(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.gap_callbacks, callback);
    return stream;
end

"""
    on_connect(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(address)` each time a connection opens.
"""
function on_connect(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.connect_callbacks, callback);
    return stream;
end

"""
    on_disconnect(stream::BlueskyStream, callback) -> BlueskyStream

Call `callback(reason)` each time a connection ends while the stream runs. The
reason is a `String`.
"""
function on_disconnect(stream::BlueskyStream, callback)::BlueskyStream
    push!(stream.disconnect_callbacks, callback);
    return stream;
end

"""
    start!(stream::BlueskyStream) -> BlueskyStream

Start the background task that connects to Jetstream and calls the callbacks.
Returns at once.
"""
function start!(stream::BlueskyStream)::BlueskyStream

    if (stream.running == true)
        @warn "The live feed is already running";
        return stream;
    end

    # the task of an earlier start! is still ending -
    if (isnothing(stream.task) == false && istaskdone(stream.task) == false)
        @warn "The live feed is still stopping. Call start! again once it has stopped.";
        return stream;
    end

    stream.failure = nothing;
    stream.running = true;
    stream.task = @async _run_stream!(stream);

    return stream;
end

"""
    stop!(stream::BlueskyStream) -> BlueskyStream

Close the connection and stop the background task. Waits at most 5 seconds for
the task to end. Can be called from inside a callback; the stream then stops
when the callback returns.
"""
function stop!(stream::BlueskyStream)::BlueskyStream

    stream.running = false;
    ws = stream.ws;
    if (isnothing(ws) == false)
        _drop_socket(ws);
    end

    # wait for the task, unless this is the task -
    task = stream.task;
    if (isnothing(task) == false && task !== current_task() && istaskdone(task) == false)
        deadline = time() + _STREAM_STOP_WAIT_SECONDS;
        while (istaskdone(task) == false && time() < deadline)
            sleep(0.05);
        end
        if (istaskdone(task) == false)
            @warn "The live feed task has not ended after $(_STREAM_STOP_WAIT_SECONDS) s. It is inside a connection attempt, and ends when that attempt does.";
        end
    end

    return stream;
end

"""
    Base.wait(stream::BlueskyStream)

Wait until the background task ends, through [`stop!`](@ref) or an error.

### Throws
- `TaskFailedException`: when an error stopped the stream. The error is also in `stream.failure`.
"""
function Base.wait(stream::BlueskyStream)

    if (isnothing(stream.task) == true)
        return nothing;
    end

    return wait(stream.task);
end

"""
    isrunning(stream::BlueskyStream) -> Bool

Whether the background task of the stream is alive. This reports the task, not
the data: a recorder watches the time of the last message as well.
"""
function isrunning(stream::BlueskyStream)::Bool

    if (stream.running == false || isnothing(stream.task) == true)
        return false;
    end

    return istaskdone(stream.task) == false;
end
