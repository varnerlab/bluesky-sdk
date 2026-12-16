# =============================================================================
# BlueskySDK | the tests of the live feed
# =============================================================================
# Each test serves made-up Jetstream messages from a FakeJetstream on this
# machine, and replaces the wait between connections with a function that
# records the seconds and returns at once.
# =============================================================================
using Test
using BlueskySDK
import JSON

const INFO_PAYLOAD = Dict("\$type" => "network.bsky.jetstream.subscribeEvents#info",
    "name" => "OutdatedCursor", "message" => "The cursor is old.");

"""
    run_stream(plans; cursor = nothing, kinds = String[], silence_seconds = 60.0,
        setup = stream -> nothing, seconds = 10.0) -> NamedTuple

Run a stream against a FakeJetstream that serves `plans`, until the stream
stops or `seconds` pass. The fake server stops the stream when a connection
arrives after the last plan. Returns `(stream, urls, waits)`.
"""
function run_stream(plans; cursor = nothing, kinds = String[], silence_seconds = 60.0,
    setup = stream -> nothing, seconds = 10.0)

    waits = Float64[];
    holder = Ref{Any}(nothing);
    fake = FakeJetstream(plans; after_last = () -> stop!(holder[]));
    server, address = start_jetstream(fake);
    client = test_client("http://127.0.0.1:1"; jetstream_url = address);
    stream = connect_stream(client; collections = ["app.bsky.feed.post"], kinds = kinds,
        cursor = cursor, silence_seconds = silence_seconds,
        pause = (stream, wait_seconds) -> push!(waits, wait_seconds));
    holder[] = stream;
    setup(stream);
    quietly() do
        start!(stream);
        wait_until(() -> isrunning(stream) == false; seconds = seconds);
    end
    close(server);

    return (stream = stream, urls = fake.urls, waits = waits);
end

@testset "the address of the live feed" begin
    client = BlueskyClient(; jetstream_url = "wss://jetstream.test/");
    stream = connect_stream(client; collections = ["app.bsky.feed.post"], kinds = ["commit"]);
    @test BlueskySDK._subscribe_url(stream) ==
        "wss://jetstream.test/xrpc/network.bsky.jetstream.subscribeEvents?collections=app.bsky.feed.post&kinds=commit"
    stream.cursor = 123;
    @test endswith(BlueskySDK._subscribe_url(stream), "&cursor=123")
    @test BlueskySDK._subscribe_url(connect_stream(client)) ==
        "wss://jetstream.test/xrpc/network.bsky.jetstream.subscribeEvents"

    refusals = [
        ("kinds", () -> connect_stream(client; kinds = ["bogus"])),
        ("collections", () -> connect_stream(client; collections = ["c$(i)" for i in 1:101])),
        ("cursor", () -> connect_stream(client; cursor = -1)),
        ("silence_seconds", () -> connect_stream(client; silence_seconds = 0.0)),
        ("first_wait_seconds", () -> connect_stream(client; first_wait_seconds = -1.0)),
        ("longest_wait_seconds", () -> connect_stream(client; longest_wait_seconds = -1.0)),
    ];
    for (key, attempt) in refusals
        error = try
            attempt();
            nothing
        catch caught
            caught
        end
        @test error isa ArgumentError
        @test occursin(key, sprint(showerror, error))
    end
end

@testset "reading one message" begin
    read_message = BlueskySDK._read_message;

    commit = read_message(jetstream_message(10));
    @test commit.kind == :commit
    @test commit.seq === Int64(10)
    @test read_message(jetstream_payload_message(INFO_PAYLOAD)).kind == :info
    error = read_message("{\"\$type\":\"error\",\"error\":\"ConsumerTooSlow\",\"message\":\"slow\"}");
    @test error.kind == :error
    @test occursin("ConsumerTooSlow", error.note)
    sync = read_message(jetstream_payload_message(Dict("\$type" => "network.bsky.jetstream.subscribeEvents#sync",
        "did" => "did:plc:test", "seq" => 5, "time" => "2026-11-30T12:00:00Z")));
    @test sync.kind == :sync
    @test sync.seq === Int64(5)

    # what the stream does not understand (Codex 2 and 3) -
    no_record = jetstream_event(102);
    delete!(no_record, "record");
    no_rev = jetstream_event(103);
    delete!(no_rev, "rev");
    strange = [
        "not json",
        "[1, 2]",
        jetstream_message(101; operation = "mystery"),
        jetstream_payload_message(merge(jetstream_event(1), Dict("seq" => true))),
        jetstream_payload_message(merge(jetstream_event(1), Dict("seq" => -1))),
        jetstream_payload_message(no_record),
        jetstream_payload_message(no_rev),
    ];
    for text in strange
        found = read_message(text);
        @test found.kind == :unrecognized
        @test found.seq === nothing
        @test isempty(found.note) == false
        @test occursin("NFL tonight", found.note) == false
    end
end

@testset "events reach their callbacks in order" begin
    identity = Dict("\$type" => "network.bsky.jetstream.subscribeEvents#identity",
        "did" => "did:plc:test", "seq" => 11, "time" => "2026-11-30T12:00:00Z",
        "identity" => Dict("did" => "did:plc:test", "handle" => "someone.test"));
    account = Dict("\$type" => "network.bsky.jetstream.subscribeEvents#account",
        "did" => "did:plc:test", "seq" => 12, "time" => "2026-11-30T12:00:00Z",
        "account" => Dict("did" => "did:plc:test", "active" => true));
    calls = Any[];
    setup = function (stream)
        on_commit(stream, payload -> push!(calls, (:commit, payload["seq"])));
        on_identity(stream, payload -> push!(calls, (:identity, payload["seq"])));
        on_account(stream, payload -> push!(calls, (:account, payload["seq"])));
        on_info(stream, payload -> push!(calls, (:info, payload["name"])));
    end
    plan = [jetstream_message(10), jetstream_payload_message(identity),
        jetstream_payload_message(account), jetstream_payload_message(INFO_PAYLOAD)];
    result = run_stream(Any[plan]; setup = setup);
    @test calls == [(:commit, 10), (:identity, 11), (:account, 12), (:info, "OutdatedCursor")]
    @test result.stream.cursor == 12
end

@testset "an older replay does not move the cursor back" begin
    seen = Int[];
    cursors = Any[];
    setup = function (stream)
        on_commit(stream, function (payload)
            push!(seen, payload["seq"]);
            push!(cursors, stream.cursor);
        end);
    end
    plans = Any[[jetstream_message(100)],
        [jetstream_message(99), jetstream_message(100), jetstream_message(101)]];
    result = run_stream(plans; setup = setup);
    @test cursor_of(result.urls[2]) == 100
    @test 99 in seen
    @test all(cursor -> cursor >= 100, cursors[2:end])
    @test result.stream.cursor == 101
end

@testset "a callback that throws stops the stream, and the cursor stays" begin
    setup = function (stream)
        on_commit(stream, function (payload)
            if (payload["seq"] == 11)
                error("the save failed");
            end
        end);
    end
    plan = [jetstream_message(10), jetstream_message(11), jetstream_message(12)];
    result = run_stream(Any[plan]; setup = setup);
    @test isrunning(result.stream) == false
    @test result.stream.failure isa ErrorException
    @test result.stream.cursor == 10
    @test_throws TaskFailedException wait(result.stream)
end

@testset "a message the stream does not understand" begin
    calls = Any[];
    setup = function (stream)
        on_commit(stream, payload -> push!(calls, (:commit, payload["seq"], stream.cursor)));
        on_unrecognized(stream, message -> push!(calls, (:unrecognized, message.note, stream.cursor)));
    end
    no_record = jetstream_event(102);
    delete!(no_record, "record");
    plan = [jetstream_message(100), jetstream_message(101; operation = "mystery"),
        jetstream_payload_message(no_record), jetstream_message(103)];
    result = run_stream(Any[plan]; setup = setup);
    @test [call[1] for call in calls] == [:commit, :unrecognized, :unrecognized, :commit]
    @test calls[2][3] == 100
    @test calls[3][3] == 100
    @test calls[4][2] == 103
    @test calls[4][3] == 100
    @test result.stream.cursor == 103
end

@testset "waits grow while the cursor does not move" begin
    plans = Any[[jetstream_message(10), jetstream_message(11)],
        [jetstream_message(11), jetstream_message(12)], String[], String[]];
    @test run_stream(plans).waits == [1.0, 1.0, 2.0, 4.0]

    plans = Any[[jetstream_message(77)] for _ in 1:5];
    @test run_stream(plans; cursor = 77).waits == [1.0, 2.0, 4.0, 8.0, 16.0]
end

@testset "three refusals in a row give up the cursor" begin
    gaps = Any[];
    setup = stream -> on_gap(stream, gap -> push!(gaps, gap));
    result = run_stream(Any[400, 400, 400, [jetstream_message(900)]]; cursor = 77, setup = setup);
    @test [cursor_of(url) for url in result.urls[1:3]] == [77, 77, 77]
    @test cursor_of(result.urls[4]) === nothing
    @test result.waits == [1.0, 2.0, 1.0]
    @test length(gaps) == 1
    @test gaps[1].reason == "refused resume"
    @test gaps[1].last_position == 77
    @test gaps[1].next_position == 900
    @test gaps[1].next_feed_time == "2026-11-30T12:00:00.000000Z"
end

@testset "any other outcome breaks a refusal streak" begin
    gaps = Any[];
    setup = stream -> on_gap(stream, gap -> push!(gaps, gap));
    result = run_stream(Any[400, :drop, 400, :drop, 400, :drop]; cursor = 77, setup = setup);
    @test length(result.urls) == 7
    @test all(url -> cursor_of(url) == 77, result.urls)
    @test isempty(gaps)
end

@testset "a possible gap" begin
    gaps = Any[];
    setup = stream -> on_gap(stream, gap -> push!(gaps, gap));
    run_stream(Any[[jetstream_message(10)], [jetstream_message(500)]]; setup = setup);
    @test length(gaps) == 1
    @test gaps[1].reason == "possible gap"
    @test gaps[1].last_position == 10
    @test gaps[1].next_position == 500

    empty!(gaps);
    run_stream(Any[[jetstream_message(10)], [jetstream_message(10), jetstream_message(11)]]; setup = setup);
    @test isempty(gaps)
end

@testset "a silent connection is closed and opened again" begin
    reasons = String[];
    setup = stream -> on_disconnect(stream, reason -> push!(reasons, reason));
    started = time();
    result = run_stream(Any[:pings, :pings]; silence_seconds = 0.5, setup = setup, seconds = 5.0);
    @test time() - started < 3.0
    @test result.stream.connections >= 2
    @test any(reason -> occursin("no message", reason), reasons)
end

@testset "stop! ends a wait between connections" begin
    client = test_client("http://127.0.0.1:1"; jetstream_url = "ws://127.0.0.1:$(free_port())");
    stream = connect_stream(client; first_wait_seconds = 30.0);
    quietly() do
        start!(stream);
        sleep(0.3);
        started = time();
        stop!(stream);
        @test time() - started < 1.0
    end
    @test isrunning(stream) == false
end

@testset "a refusal without a cursor stops the stream" begin
    result = run_stream(Any[400]);
    @test result.stream.failure isa BlueskyError
    @test result.stream.failure.status == 400
    @test result.stream.connections == 1
end

@testset "a connection that opens after stop! calls no callback" begin
    # finding 3 of the review of 2026-12-16: the server answers the handshake 1.5 s late -
    fake = FakeJetstream(Any[1.5 => [jetstream_message(5)]])
    server, address = start_jetstream(fake)
    client = test_client("http://127.0.0.1:1"; jetstream_url = address)
    stream = connect_stream(client; collections = ["app.bsky.feed.post"], pause = (stream, seconds) -> nothing)
    connects = Ref(0)
    commits = Ref(0)
    on_connect(stream, address -> connects[] += 1)
    on_commit(stream, payload -> commits[] += 1)
    start!(stream)
    @test wait_until(() -> length(fake.urls) == 1)
    quietly(() -> stop!(stream))
    @test wait_until(() -> istaskdone(stream.task))
    @test connects[] == 0
    @test commits[] == 0
    close(server)
end
