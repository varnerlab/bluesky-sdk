# =============================================================================
# BlueskySDK | the fake Jetstream server of the tests, and the made-up events
# =============================================================================
# No test reads the live feed. A test lists what each connection should get,
# its plans, starts a FakeJetstream with start_jetstream(...), and points a
# client at the server with test_client(...; jetstream_url = address). The
# server records the address of each connection in `urls`, so a test can check
# the cursor that the stream asked for.
# =============================================================================
using BlueskySDK
import HTTP
import JSON

const TEST_COMMIT_TYPE = "network.bsky.jetstream.subscribeEvents#commit";
const TEST_POST_COLLECTION = "app.bsky.feed.post";

"""
    FakeJetstream

A Jetstream server on this machine that serves one plan to each connection, in
order.

### Fields
- `plans::Vector{Any}`: what each connection gets. A plan is a list of messages, sent in order before the server closes the connection; `400`, which answers the handshake with that status; `:drop`, which closes the TCP connection without an answer; `:pings`, which sends a ping every 0.1 seconds and no text until the client closes; `:posts`, which sends `jetstream_message(n)` for `n = 1, 2, ...` every 0.05 seconds until the client closes; or `seconds => plan`, which waits `seconds` before it answers the handshake with `plan`. A connection after the last plan is held open, with nothing sent, until the client closes it.
- `urls::Vector{String}`: the request target of each connection, e.g. `"/xrpc/network.bsky.jetstream.subscribeEvents?cursor=77"`.
- `after_last::Function`: called once, with no argument, when a connection arrives after the last plan, so that every earlier connection and its wait are over.
"""
mutable struct FakeJetstream
    plans::Vector{Any}
    urls::Vector{String}
    after_last::Function
end

FakeJetstream(plans::AbstractVector; after_last::Function = () -> nothing) =
    FakeJetstream(Any[plans...], String[], after_last);

"""
    jetstream_event(seq; operation = "create", rkey = "post1", rev = "rev\$(seq)",
        text = "NFL tonight", extra = Dict()) -> Dict{String,Any}

The payload of a made-up commit of a post by `did:plc:test`. A create or an
update holds a record with `text` and the fields of `extra`; a delete holds no
record and no `cid`.
"""
function jetstream_event(seq; operation = "create", rkey = "post1", rev = "rev$(seq)",
    text = "NFL tonight", extra = Dict())::Dict{String,Any}

    payload = Dict{String,Any}(
        "\$type" => TEST_COMMIT_TYPE, "seq" => seq, "operation" => operation,
        "did" => "did:plc:test", "collection" => TEST_POST_COLLECTION,
        "rkey" => rkey, "rev" => rev,
        "time" => "2026-11-30T12:00:00.000000Z",
        "witnessedAt" => "2026-11-30T12:00:00.000000Z");
    if (operation != "delete")
        payload["cid"] = "cid$(seq)";
        payload["record"] = merge(Dict{String,Any}("text" => text, "createdAt" => "2026-11-30T11:59:59Z"), extra);
    end

    return payload;
end

"""
    jetstream_message(seq; kwargs...) -> String

The text of a made-up Jetstream message that carries `jetstream_event(seq; kwargs...)`.
"""
function jetstream_message(seq; kwargs...)::String

    return JSON.json(Dict("\$type" => "message", "payload" => jetstream_event(seq; kwargs...)));
end

"""
    jetstream_payload_message(payload::Dict) -> String

The text of a Jetstream message that carries `payload`, e.g. an `#info` or an
`#identity` payload.
"""
function jetstream_payload_message(payload::Dict)::String

    return JSON.json(Dict("\$type" => "message", "payload" => payload));
end

"""
    _hold_open(ws)

Read from `ws` until the client closes the connection.
"""
function _hold_open(ws)

    try
        while (true)
            HTTP.WebSockets.receive(ws);
        end
    catch
        # the client closed the connection -
    end

    return nothing;
end

"""
    _serve_plan(http::HTTP.Stream, plan)

Answer one connection with `plan`.
"""
function _serve_plan(http::HTTP.Stream, plan)

    # a plan `seconds => plan` waits before it answers the handshake -
    if (isa(plan, Pair) == true)
        sleep(plan.first);
        plan = plan.second;
    end

    if (plan === :drop)
        close(http.stream);
        return nothing;
    end

    if (isa(plan, Integer) == true)
        HTTP.setstatus(http, Int(plan));
        HTTP.startwrite(http);
        return nothing;
    end

    HTTP.WebSockets.upgrade(http; suppress_close_error = true) do ws
        try
            if (plan === :pings)
                while (true)
                    HTTP.WebSockets.ping(ws);
                    sleep(0.1);
                end
            elseif (plan === :posts)
                n = 1;
                while (true)
                    HTTP.WebSockets.send(ws, jetstream_message(n));
                    n += 1;
                    sleep(0.05);
                end
            elseif (plan === :hold)
                _hold_open(ws);
            else
                for text ∈ plan
                    HTTP.WebSockets.send(ws, text);
                end
            end
        catch
            # the client closed the connection -
        end
    end

    return nothing;
end

"""
    start_jetstream(fake::FakeJetstream) -> Tuple{HTTP.Server,String}

Start `fake` on a free port of this machine, and return the server and its
address, e.g. `"ws://127.0.0.1:18901"`. Close the server with `close(server)`.
"""
function start_jetstream(fake::FakeJetstream)::Tuple{HTTP.Server,String}

    port = free_port();
    server = quietly(() -> HTTP.listen!(_jetstream_handler(fake), "127.0.0.1", port; verbose = false));

    return (server, "ws://127.0.0.1:$(port)");
end

"""
    _jetstream_handler(fake::FakeJetstream) -> Function

The function that answers each connection to `fake`.
"""
function _jetstream_handler(fake::FakeJetstream)::Function

    return function (http::HTTP.Stream)
        push!(fake.urls, http.message.target);
        index = length(fake.urls);
        if (index <= length(fake.plans))
            _serve_plan(http, fake.plans[index]);
        else
            if (index == length(fake.plans) + 1)
                @async fake.after_last();
            end
            _serve_plan(http, :hold);
        end
    end
end

"""
    cursor_of(url::String) -> Union{Nothing,Int64}

The cursor that a request target asked for, or `nothing` when it asked for none.
"""
function cursor_of(url::String)::Union{Nothing,Int64}

    found = match(r"[?&]cursor=(\d+)", url);
    if (isnothing(found) == true)
        return nothing;
    end

    return parse(Int64, found.captures[1]);
end

"""
    wait_until(condition::Function; seconds = 10.0) -> Bool

Wait until `condition()` is `true`, for at most `seconds`. Returns the last value
of `condition()`.
"""
function wait_until(condition::Function; seconds = 10.0)::Bool

    deadline = time() + seconds;
    while (condition() == false && time() < deadline)
        sleep(0.02);
    end

    return condition();
end

"""
    package_julia() -> Cmd

The command that starts a Julia subprocess with the flags and the project of
this test process, so that the subprocess loads the compiled package and
compiles nothing.
"""
function package_julia()::Cmd

    return `$(Base.julia_cmd()) --project=$(Base.active_project()) --startup-file=no`;
end

"""
    hold_lock(data_dir::String; name::String = "recorder") -> Base.Process

Start a Julia subprocess that claims the lock `name` of `data_dir` and sleeps.
Returns once the subprocess holds the lock. Stop it with `kill(process, Base.SIGKILL); wait(process)`:
a SIGTERM that arrives while Julia still compiles the rest of the command can leave
the subprocess stuck in its exit, and `wait` would then never return.
"""
function hold_lock(data_dir::String; name::String = "recorder")::Base.Process

    code = "using BlueskySDK; held = BlueskySDK._claim_lock!(ARGS[1]; name = ARGS[2]); " *
        "println(\"held\"); flush(stdout); sleep(120)";
    process = open(`$(package_julia()) -e $(code) $(data_dir) $(name)`, "r");
    line = readline(process);
    if (line != "held")
        error("the subprocess did not take the lock: $(repr(line))");
    end

    return process;
end

"""
    recorder_root(; keywords = ["nfl"], settings = "data_dir = \\"data\\"\\nwarn_free_gb = 10\\nstop_free_gb = 2\\n") -> String

A new root folder with `config/settings.toml` and `config/filters.toml`. Pass
`settings = nothing` or `keywords = nothing` to leave that file out.
"""
function recorder_root(; keywords = ["nfl"],
    settings = "data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = 2\n")::String

    root = mktempdir();
    mkpath(joinpath(root, "config"));
    if (isnothing(settings) == false)
        write(joinpath(root, "config", "settings.toml"), settings);
    end
    if (isnothing(keywords) == false)
        write(joinpath(root, "config", "filters.toml"), "keywords = $(JSON.json(keywords))\n");
    end

    return root;
end

"""
    _quick_pause(recorder, seconds)

The wait of the main loop in the tests: at most 0.02 seconds.
"""
function _quick_pause(recorder, seconds)
    sleep(min(seconds, 0.02));
    return nothing;
end

"""
    run_recorder(root, plans; free_space = _ -> 100e9, stream_pause = nothing,
        duration_seconds = nothing, setup = recorder -> nothing, kwargs...) -> NamedTuple

Run the recorder of `root` against a FakeJetstream that serves `plans`. The
fake server calls `stop!` on the recorder when a connection arrives after the
last plan. The default `stream_pause` records the waits and returns at once,
and the default `pause` of the main loop waits at most 0.02 seconds. Any other
keyword sets that field of the recorder, e.g. `clock` or `backfill_seconds`.
`setup(recorder)` runs before the run. An error that ends the run is returned,
not thrown.

### Returns
- `NamedTuple` with `recorder`, `urls`, `waits`, `data_dir`, and `failure`.
"""
function run_recorder(root, plans; free_space = _ -> 100e9, stream_pause = nothing,
    duration_seconds = nothing, setup = recorder -> nothing, kwargs...)

    waits = Float64[];
    holder = Ref{Any}(nothing);
    fake = FakeJetstream(plans; after_last = () -> stop!(holder[]));
    server, address = start_jetstream(fake);
    client = test_client("http://127.0.0.1:1"; jetstream_url = address);
    recorder = connect_recorder(root; client = client);
    holder[] = recorder;
    recorder.free_space = free_space;
    recorder.pause = _quick_pause;
    if (isnothing(stream_pause) == true)
        recorder.stream_pause = (stream, seconds) -> push!(waits, seconds);
    else
        recorder.stream_pause = stream_pause;
    end
    for (key, value) in kwargs
        setproperty!(recorder, key, value);
    end
    setup(recorder);
    failure = nothing;
    try
        quietly(() -> record!(recorder; duration_seconds = duration_seconds));
    catch caught
        failure = caught;
    finally
        close(server);
    end

    return (recorder = recorder, urls = fake.urls, waits = waits,
        data_dir = recorder.settings.data_dir, failure = failure);
end

"""
    heartbeat(data_dir) -> Dict{String,Any}

The heartbeat of `data_dir`, parsed.
"""
function heartbeat(data_dir)::Dict{String,Any}
    return JSON.parse(read(joinpath(data_dir, "state", "heartbeat.json"), String));
end
