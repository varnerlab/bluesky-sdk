# =============================================================================
# BlueskySDK | the tests of the client and the error
# =============================================================================
using BlueskySDK

@testset "the client" begin
    client = BlueskyClient();
    @test client.public_base_url == "https://public.api.bsky.app"
    @test client.account_base_url == "https://bsky.social"
    @test client.relay_base_url == "https://bsky.network"
    @test client.account_interval_seconds == 0.2
    @test client.public_interval_seconds == 0.1
    @test client.session === nothing
    @test client.sign_ins == 0
    @test_throws ArgumentError BlueskyClient(account_interval_seconds = 0.1)   # Bluesky's own hosts have a floor
    @test_throws ArgumentError BlueskyClient(public_interval_seconds = 0.05)
    @test_throws ArgumentError BlueskyClient(account_base_url = "https://bsky.social/", account_interval_seconds = 0.0)
    local_client = BlueskyClient(account_base_url = "http://127.0.0.1:8080", account_interval_seconds = 0.0);
    @test local_client.account_interval_seconds == 0.0                       # any other host takes any interval
    @test_throws ArgumentError BlueskyClient(timeout_seconds = 0.0)
    @test_throws ArgumentError BlueskyClient(retry_wait_seconds = [-1.0])
    secret = BlueskyClient(handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
    @test occursin("account.test", sprint(show, secret))
    @test occursin("abcd", sprint(show, secret)) == false
    @test sprint(showerror, BlueskyError(400, "InvalidRequest", "https://x/xrpc/m", "Bad")) == "BlueskyError: HTTP 400 InvalidRequest from https://x/xrpc/m: Bad"
    @test sprint(showerror, BlueskyError(404, "", "https://x/xrpc/m", "Not Found")) == "BlueskyError: HTTP 404 from https://x/xrpc/m: Not Found"
    @test sprint(showerror, BlueskyError(nothing, "", "https://x/xrpc/m", "connection refused")) == "BlueskyError: no response from https://x/xrpc/m: connection refused"
    @test AbstractBlueskyFeedEndpointModel <: AbstractBlueskyEndpointModel
    @test AbstractBlueskySyncEndpointModel <: AbstractBlueskyEndpointModel
end

# a server that counts its requests and answers each with `answer(count, request)` -
mutable struct Counter
    count::Int
end

function counting_server(answer::Function)::Tuple{HTTP.Server,String,Counter}
    counter = Counter(0);
    respond = function (request::HTTP.Request)
        counter.count += 1;
        return answer(counter.count, request);
    end
    server, base_url = start_server(respond);
    return (server, base_url, counter);
end

@testset "a 200 returns the body" begin
    agent = Ref("");
    server, base_url, counter = counting_server(function (n, request)
        agent[] = HTTP.header(request, "User-Agent");
        return HTTP.Response(200, "hello");
    end);
    try
        body = BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m");
        @test body == Vector{UInt8}("hello")
        @test agent[] == "BlueskySDK.jl"
    finally
        close(server);
    end
end

@testset "a 429 waits for ratelimit-reset" begin
    server, base_url, counter = counting_server(function (n, request)
        if (n == 1)
            return HTTP.Response(429, ["ratelimit-reset" => string(ceil(Int, time()) + 2)], "slow down");
        end
        return HTTP.Response(200, "hello");
    end);
    try
        started = time();
        body = quietly(() -> BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m"));
        @test body == Vector{UInt8}("hello")
        @test time() - started >= 1.0
        @test counter.count == 2
    finally
        close(server);
    end
end

@testset "a far ratelimit-reset is raised" begin
    server, base_url, counter = counting_server(function (n, request)
        return HTTP.Response(429, ["ratelimit-reset" => string(ceil(Int, time()) + 3600)], "slow down");
    end);
    try
        started = time();
        failure = try
            BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m");
            nothing
        catch exception
            exception
        end
        @test failure isa BlueskyError
        @test failure.status == 429
        @test counter.count == 1
        @test time() - started < 1.0
    finally
        close(server);
    end
end

@testset "a 500 is retried, then raised" begin
    server, base_url, counter = counting_server((n, request) -> HTTP.Response(503, "busy"));
    try
        failure = try
            quietly(() -> BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m"));
            nothing
        catch exception
            exception
        end
        @test failure isa BlueskyError
        @test failure.status == 503
        @test counter.count == 4
    finally
        close(server);
    end
end

@testset "a 501 is raised at once" begin
    server, base_url, counter = counting_server(function (n, request)
        return HTTP.Response(501, ["Content-Type" => "application/json"],
            JSON.json(Dict("error" => "MethodNotImplemented", "message" => "Method Not Implemented")));
    end);
    try
        failure = try
            quietly(() -> BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m"));
            nothing
        catch exception
            exception
        end
        @test failure isa BlueskyError
        @test failure.status == 501
        @test failure.error == "MethodNotImplemented"
        @test counter.count == 1
    finally
        close(server);
    end
end

@testset "a 400 is raised at once, with Bluesky's error name" begin
    message = "Params must have the property \"actor\"";
    server, base_url, counter = counting_server(function (n, request)
        return HTTP.Response(400, ["Content-Type" => "application/json"],
            JSON.json(Dict("error" => "InvalidRequest", "message" => message)));
    end);
    try
        failure = try
            BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m");
            nothing
        catch exception
            exception
        end
        @test failure isa BlueskyError
        @test failure.status == 400
        @test failure.error == "InvalidRequest"
        @test failure.message == message
        @test counter.count == 1
    finally
        close(server);
    end
end

@testset "a transport failure has no status" begin
    base_url = "http://127.0.0.1:$(free_port())";
    failure = try
        quietly(() -> BlueskySDK._http_get(test_client(base_url), "$(base_url)/xrpc/m"));
        nothing
    catch exception
        exception
    end
    @test failure isa BlueskyError
    @test failure.status === nothing
end

@testset "requests to one host are paced" begin
    server, base_url, counter = counting_server((n, request) -> HTTP.Response(200, "ok"));
    try
        client = BlueskyClient(account_base_url = base_url, account_interval_seconds = 0.3);
        started = time();
        for _ ∈ 1:3
            BlueskySDK._http_get(client, "$(base_url)/xrpc/m");
        end
        @test time() - started >= 0.6
        second_client = BlueskyClient(account_base_url = base_url, account_interval_seconds = 0.3);
        started = time();
        BlueskySDK._http_get(second_client, "$(base_url)/xrpc/m");
        @test time() - started >= 0.25
    finally
        close(server);
    end
end

@testset "two hosts have two clocks" begin
    account_server, account_url, account_counter = counting_server((n, request) -> HTTP.Response(200, "ok"));
    public_server, public_url, public_counter = counting_server((n, request) -> HTTP.Response(200, "ok"));
    try
        client = BlueskyClient(account_base_url = account_url, public_base_url = public_url,
            account_interval_seconds = 0.3, public_interval_seconds = 0.0);
        BlueskySDK._http_get(client, "$(account_url)/xrpc/m");
        started = time();
        for _ ∈ 1:3
            BlueskySDK._http_get(client, "$(public_url)/xrpc/m");
        end
        @test time() - started < 0.3
    finally
        close(account_server);
        close(public_server);
    end
end

@testset "a redirect to another host drops the token" begin
    seen = Ref("unset");
    target_server, target_url, target_counter = counting_server(function (n, request)
        seen[] = HTTP.header(request, "Authorization");
        return HTTP.Response(200, "moved here");
    end);
    origin_server, origin_url, origin_counter = counting_server(function (n, request)
        return HTTP.Response(302, ["Location" => "$(target_url)/xrpc/m"], "");
    end);
    try
        client = test_client(origin_url);
        body = BlueskySDK._http_get(client, "$(origin_url)/xrpc/m"; headers = ["Authorization" => "Bearer eyJsecret"]);
        @test body == Vector{UInt8}("moved here")
        @test seen[] == ""
    finally
        close(origin_server);
        close(target_server);
    end
end

@testset "a POST sends its body as JSON" begin
    received = Ref("");
    kind = Ref("");
    server, base_url, counter = counting_server(function (n, request)
        received[] = String(copy(request.body));
        kind[] = HTTP.header(request, "Content-Type");
        return HTTP.Response(200, "{}");
    end);
    try
        body = BlueskySDK._http_post(test_client(base_url), "$(base_url)/xrpc/m", "{\"a\":1}");
        @test body == Vector{UInt8}("{}")
        @test received[] == "{\"a\":1}"
        @test kind[] == "application/json"
    finally
        close(server);
    end
end

@testset "a POST that is redirected to another host is refused" begin
    received = Ref(0);
    target_server, target_url, target_counter = counting_server(function (n, request)
        received[] += 1;
        return HTTP.Response(200, "{}");
    end);
    origin_server, origin_url, origin_counter = counting_server(function (n, request)
        return HTTP.Response(307, ["Location" => "$(target_url)/xrpc/com.atproto.server.createSession"], "");
    end);
    try
        client = test_client(origin_url);
        request_url = "$(origin_url)/xrpc/com.atproto.server.createSession";
        @test_throws BlueskyError BlueskySDK._http_post(client, request_url, "{\"password\":\"abcd-efgh-ijkl-mnop\"}")
        @test received[] == 0
        @test origin_counter.count == 1
    finally
        close(origin_server);
        close(target_server);
    end
end

@testset "the scheme is part of a host" begin
    @test BlueskySDK._host_key("https://bsky.social") == BlueskySDK._host_key("https://BSKY.social:443/xrpc/m")
    @test BlueskySDK._host_key("http://bsky.social:443") != BlueskySDK._host_key("https://bsky.social")
    client = BlueskyClient(; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
    @test BlueskySDK._needs_token(client, MyBlueskyFeedGetTimelineEndpointModel, "https://bsky.social") == true
    @test BlueskySDK._needs_token(client, MyBlueskyFeedGetTimelineEndpointModel, "http://bsky.social:443") == false
end

@testset "an error and a retry warning never hold the app password or a token" begin
    secret = "abcd-efgh-ijkl-mnop";
    token = "eyJhbGciOi.eyJzdWIi.c2lnbmF0dXJl";
    echo = JSON.json(Dict("error" => "Echo$(secret)", "message" => "you sent $(secret) and Bearer $(token)"));
    server, base_url, counter = counting_server(function (n, request)
        return HTTP.Response(503, ["Content-Type" => "application/json"], echo);
    end);
    try
        client = test_client(base_url; handle = "account.test", app_password = secret, retry_wait_seconds = [0.0]);
        logger = Test.TestLogger();
        failure = Logging.with_logger(logger) do
            try
                BlueskySDK._sign_in!(client);
            catch exception
                return exception;
            end
            return nothing;
        end
        @test failure isa BlueskyError
        @test counter.count == 2
        for text ∈ [failure.error, failure.message, sprint(showerror, failure), string(logger.logs)]
            @test occursin(secret, text) == false
            @test occursin("eyJhbGciOi", text) == false
        end
        @test occursin("[redacted]", failure.message)
    finally
        close(server);
    end
end
