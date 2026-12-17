# =============================================================================
# BlueskySDK | the tests of sign-in and the session
# =============================================================================
using BlueskySDK
using DataFrames
import HTTP

const SECRET = "abcd-efgh-ijkl-mnop";

# a model of a method that needs sign-in, for these tests only -
mutable struct TestAccountModel <: AbstractBlueskyEndpointModel end
BlueskySDK._method(::Type{TestAccountModel}) = "app.bsky.test.getThing";
BlueskySDK._host_kind(::Type{TestAccountModel}) = :account;
the_body(model::Type, body::String) = DataFrame(body = [body]);
BlueskySDK._default_handler(::Type{TestAccountModel}) = the_body;

"""
    DataRoute

The route of the test method: how many requests it saw, the `Authorization`
header of each, and how many of the first requests it answers with an
expired-token error.
"""
mutable struct DataRoute
    requests::Int
    authorizations::Vector{String}
    expired_answers::Int
end

function data_route(route::DataRoute)::Function
    function respond(request::HTTP.Request)::HTTP.Response
        route.requests += 1;
        push!(route.authorizations, HTTP.header(request, "Authorization"));
        if (route.requests <= route.expired_answers)
            return HTTP.Response(400, ["Content-Type" => "application/json"],
                JSON.json(Dict("error" => "ExpiredToken", "message" => "Token has expired")));
        end
        return HTTP.Response(200, ["Content-Type" => "application/json"], "{}");
    end
    return respond;
end

"""
    signed_in_server(; counts, route, kwargs...) -> Tuple{HTTP.Server,String}

A server that answers the fake sign-in routes and the test method.
"""
function signed_in_server(counts::SessionCounts, route::DataRoute; kwargs...)::Tuple{HTTP.Server,String}
    routes = fake_session_routes(; counts = counts, kwargs...);
    routes["app.bsky.test.getThing"] = data_route(route);
    return start_server(xrpc_responder(routes = routes));
end

signed_in_client(base_url::String) = test_client(base_url; handle = "account.test", app_password = SECRET);

@testset "load_client reads the file" begin
    directory = mktempdir();
    path = joinpath(directory, "credentials.toml");
    write(path, "[Credentials]\nbase_url = \"http://127.0.0.1:1\"\nhandle = \"account.test\"\napp_password = \"$(SECRET)\"\n");
    client = load_client(path);
    @test client.handle == "account.test"
    @test client.app_password == SECRET
    @test client.account_base_url == "http://127.0.0.1:1"
    @test client.public_base_url == "https://public.api.bsky.app"
    @test client.session === nothing
    @test client.sign_ins == 0

    write(path, "[Credentials]\nbase_url = \"http://127.0.0.1:1\"\nhandle = \"account.test\"\napp_password = \"\"\n");
    failure = thrown(() -> load_client(path));
    @test failure isa ArgumentError
    @test occursin("app_password", failure.msg)

    write(path, "[Credentials]\nbase_url = \"http://127.0.0.1:1\"\nhandle = \"\"\napp_password = \"$(SECRET)\"\n");
    failure = thrown(() -> load_client(path));
    @test failure isa ArgumentError
    @test occursin("handle", failure.msg)
    @test occursin(SECRET, failure.msg) == false

    failure = thrown(() -> load_client(path; section = "Other"));
    @test failure isa ArgumentError
    @test occursin("Other", failure.msg)

    write(path, "[Credentials]\nhandle = \"account.test\"\napp_password = \"$(SECRET)\n");
    failure = thrown(() -> load_client(path));
    @test failure isa ArgumentError
    @test occursin(SECRET, failure.msg) == false

    failure = thrown(() -> load_client(joinpath(directory, "nothing-here.toml")));
    @test failure isa ArgumentError
    @test occursin("credentials-template.toml", failure.msg)
end

@testset "the expiry of a token" begin
    token = fake_token(100.0, "at+jwt");
    @test abs(BlueskySDK._token_expiry(token) - (time() + 100.0)) < 2.0
end

@testset "sign in once" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route);
    try
        client = signed_in_client(base_url);
        for _ ∈ 1:3
            api(client, TestAccountModel());
        end
        @test counts.sign_ins == 1
        @test client.sign_ins == 1
        @test route.requests == 3
        @test all(startswith.(route.authorizations, "Bearer eyJ"))
        @test occursin("eyJ", sprint(show, client)) == false
        @test occursin("eyJ", sprint(show, client.session)) == false
        @test occursin("account.test", sprint(show, client.session))
    finally
        close(server);
    end
end

@testset "refresh before expiry" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route; lifetime_seconds = 100.0);
    try
        client = signed_in_client(base_url);
        api(client, TestAccountModel());
        api(client, TestAccountModel());
        @test counts.sign_ins == 1
        @test counts.refreshes == 1
    finally
        close(server);
    end
end

@testset "refresh after an expired token" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 1);
    server, base_url = signed_in_server(counts, route);
    try
        client = signed_in_client(base_url);
        table = api(client, TestAccountModel());
        @test nrow(table) == 1
        @test counts.sign_ins == 1
        @test counts.refreshes == 1
        @test route.requests == 2
    finally
        close(server);
    end
end

@testset "a failed refresh signs in again" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route; lifetime_seconds = 100.0, refresh_status = 400);
    try
        client = signed_in_client(base_url);
        api(client, TestAccountModel());
        api(client, TestAccountModel());
        @test counts.refreshes == 1
        @test client.sign_ins == 2
        @test counts.sign_ins == 2
    finally
        close(server);
    end
end

@testset "a wrong app password" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route; sign_in_status = 401);
    try
        client = signed_in_client(base_url);
        failure = thrown(() -> api(client, TestAccountModel()));
        @test failure isa BlueskyError
        @test failure.status == 401
        @test occursin("config/credentials.toml", failure.message)
        @test occursin(SECRET, sprint(showerror, failure)) == false
        @test occursin(SECRET, sprint(show, client)) == false
        @test route.requests == 0
    finally
        close(server);
    end
end

@testset "a sign-in answer that cannot be read is an error that does not quote it" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    routes = fake_session_routes(counts = counts);
    routes["app.bsky.test.getThing"] = data_route(route);

    # a sign-in answer cut off after the access token -
    cut_answer = "{\"did\": \"did:plc:x\", \"accessJwt\": \"eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ4In0.c2lnbmF0dXJl\"";
    routes["com.atproto.server.createSession"] = (request::HTTP.Request) -> HTTP.Response(200,
        ["Content-Type" => "application/json"], cut_answer);
    server, base_url = start_server(xrpc_responder(routes = routes));
    try
        failure = thrown(() -> api(signed_in_client(base_url), TestAccountModel()));
        @test failure isa BlueskyError
        @test occursin("sign-in", failure.message)
        @test occursin("c2lnbmF0dXJl", sprint(showerror, failure)) == false
        @test occursin("bmF0dXJl", sprint(showerror, failure)) == false
        @test route.requests == 0
    finally
        close(server);
    end
end

@testset "no handle" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route);
    try
        failure = thrown(() -> api(test_client(base_url), TestAccountModel()));
        @test failure isa ArgumentError
        @test failure.msg == "This method needs sign-in. Make the client with load_client(), which reads config/credentials.toml."
        @test counts.sign_ins == 0
        @test route.requests == 0
    finally
        close(server);
    end
end

@testset "two tasks sign in once" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    routes = fake_session_routes(; counts = counts);
    quick_sign_in = routes["com.atproto.server.createSession"];
    function slow_sign_in(request::HTTP.Request)::HTTP.Response
        sleep(0.3);
        return quick_sign_in(request);
    end
    routes["com.atproto.server.createSession"] = slow_sign_in;
    routes["app.bsky.test.getThing"] = data_route(route);
    server, base_url = start_server(xrpc_responder(routes = routes));
    try
        client = signed_in_client(base_url);
        first_task = @async api(client, TestAccountModel());
        second_task = @async api(client, TestAccountModel());
        fetch(first_task);
        fetch(second_task);
        @test counts.sign_ins == 1
        @test client.sign_ins == 1
        @test route.requests == 2
    finally
        close(server);
    end
end

@testset "a refresh that the server cannot answer is raised, not a new sign-in" begin
    counts = SessionCounts();
    route = DataRoute(0, String[], 0);
    server, base_url = signed_in_server(counts, route; lifetime_seconds = 100.0, refresh_status = 503);
    try
        client = signed_in_client(base_url);
        api(client, TestAccountModel());
        failure = nothing;
        try
            api(client, TestAccountModel());
        catch exception
            failure = exception;
        end
        @test failure isa BlueskyError
        @test failure isa BlueskyError && failure.status == 503
        @test counts.sign_ins == 1
        @test client.sign_ins == 1
    finally
        close(server);
    end
end
