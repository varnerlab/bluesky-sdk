# =============================================================================
# BlueskySDK | the local server of the tests, and the fixtures
# =============================================================================
# No test calls Bluesky. A test starts an HTTP server on this machine with
# start_server(...), points a client at the server with test_client(...), and
# answers each request with a saved Bluesky response, which fixture(...) reads
# from test/fixtures/. The xrpc_responder(...) function answers every
# /xrpc/<method> request with the fixture of that method.
# =============================================================================
using BlueskySDK
import HTTP
import JSON
import Logging

"""
    fixture(name::String) -> Vector{UInt8}

Read the saved Bluesky response `test/fixtures/<name>`, as bytes.
"""
function fixture(name::String)::Vector{UInt8}

    return read(joinpath(@__DIR__, "fixtures", name));
end

"""
    free_port() -> Int

A port on this machine that nothing is listening on.
"""
function free_port()::Int

    port, probe = HTTP.Sockets.listenany(HTTP.Sockets.localhost, 18900);
    close(probe);

    return Int(port);
end

"""
    start_server(respond::Function) -> Tuple{HTTP.Server,String}

Start an HTTP server on a free port of this machine. The server answers each
request with `respond(request::HTTP.Request)`, which returns an `HTTP.Response`.

### Returns
- `Tuple{HTTP.Server,String}`: the server, which the caller closes with `close(server)`, and the base URL of the server, e.g. `"http://127.0.0.1:18901"`.
"""
function start_server(respond::Function)::Tuple{HTTP.Server,String}

    port = free_port();
    server = HTTP.serve!(respond, "127.0.0.1", port; verbose = false);

    return (server, "http://127.0.0.1:$(port)");
end

"""
    test_client(base_url::String; kwargs...) -> BlueskyClient

A client whose hosts are all `base_url`, which does not pace its requests, and
which does not wait before a retry. Any keyword is passed on to the keyword
constructor of `BlueskyClient`, e.g. `handle = "account.test"`.
"""
function test_client(base_url::String; kwargs...)::BlueskyClient

    return BlueskyClient(; public_base_url = base_url, account_base_url = base_url,
        relay_base_url = base_url, plc_base_url = base_url, public_interval_seconds = 0.0,
        account_interval_seconds = 0.0, relay_interval_seconds = 0.0,
        retry_wait_seconds = [0.0, 0.0, 0.0], kwargs...);
end

"""
    quietly(action::Function) -> Any

Run `action()` with the log messages turned off, and return its result. The
tests of a retry use this function, so that the warning of each retry is not
printed.
"""
function quietly(action::Function)

    return Logging.with_logger(action, Logging.NullLogger());
end

"""
    xrpc_method(request::HTTP.Request) -> String

The name of the Bluesky method of a request to `/xrpc/<method>`, e.g.
`"app.bsky.feed.getAuthorFeed"`, or `""` for any other path.
"""
function xrpc_method(request::HTTP.Request)::String

    path = HTTP.URI(request.target).path;
    if (startswith(path, "/xrpc/") == false)
        return "";
    end

    return String(path[(length("/xrpc/") + 1):end]);
end

"""
    xrpc_responder(; routes::Dict{String,Function} = Dict{String,Function}()) -> Function

A function that answers a request to `/xrpc/<method>` the way Bluesky would,
for `start_server(...)`. A method named in `routes` is answered by its
function, which takes the `HTTP.Request` and returns an `HTTP.Response`. Any
other method is answered with the fixture `<method>.json`, or with the fixture
`<method>.page2.json` when the query holds the `cursor` of `<method>.json`. A
method without a fixture gets HTTP `501`, the answer of Bluesky to a method it
does not run.
"""
function xrpc_responder(; routes::Dict{String,Function} = Dict{String,Function}())::Function

    function respond(request::HTTP.Request)::HTTP.Response

        # a route replaces the fixture of its method -
        method = xrpc_method(request);
        if (haskey(routes, method) == true)
            return routes[method](request);
        end

        # a method without a fixture is a method that Bluesky does not run -
        first_page = joinpath(@__DIR__, "fixtures", "$(method).json");
        if (isempty(method) == true || isfile(first_page) == false)
            body = JSON.json(Dict("error" => "MethodNotImplemented", "message" => "Method Not Implemented"));
            return HTTP.Response(501, ["Content-Type" => "application/json"], body);
        end

        # the second page answers the cursor of the first page -
        name = "$(method).json";
        query = HTTP.queryparams(HTTP.URI(request.target));
        cursor = get(JSON.parse(String(read(first_page))), "cursor", nothing);
        if (isnothing(cursor) == false && get(query, "cursor", "") == cursor)
            name = "$(method).page2.json";
        end

        return HTTP.Response(200, ["Content-Type" => "application/json"], fixture(name));
    end

    return respond;
end

"""
    EndpointCase

One row of a table-driven test of an endpoint model.

### Fields
- `model::Type`: the model type.
- `data::NamedTuple`: data that `build` accepts, with every required key.
- `columns::Vector{String}`: the columns that `api` returns with the default handler.
- `rows::Int`: the number of rows that `api` returns from the fixture of the model's method.
"""
struct EndpointCase
    model::Type
    data::NamedTuple
    columns::Vector{String}
    rows::Int
end

"""
    required_fields(model::Type) -> Vector{Symbol}

The fields of a model that are typed directly, which `build` requires.
"""
function required_fields(model::Type)::Vector{Symbol}

    required = Symbol[];
    for (name, kind) ∈ zip(fieldnames(model), fieldtypes(model))
        if ((Nothing <: kind) == false)
            push!(required, name);
        end
    end

    return required;
end

"""
    check_endpoint(case::EndpointCase, client::BlueskyClient, base_url::String) -> Nothing

The checks that every endpoint model passes: `build` accepts the data and
refuses an unknown key and each missing required key, `url` starts with the
host and the method, and `api` returns the expected rows and columns from the
fixture of the method.
"""
function check_endpoint(case::EndpointCase, client::BlueskyClient, base_url::String)::Nothing

    name = string(nameof(case.model));
    @testset "$(name)" begin
        model = build(case.model, case.data);
        @test model isa case.model

        # an unknown key, and each missing required key -
        @test_throws ArgumentError build(case.model, merge(case.data, (notAKey = 1,)))
        for field ∈ required_fields(case.model)
            pairs = Pair{Symbol,Any}[];
            for key ∈ keys(case.data)
                if (key != field)
                    push!(pairs, key => case.data[key]);
                end
            end
            @test_throws ArgumentError build(case.model, NamedTuple(pairs))
        end

        # the address, and the table -
        @test startswith(url(client, model), "$(base_url)/xrpc/$(BlueskySDK._method(case.model))")
        table = api(client, model);
        @test nrow(table) == case.rows
        @test names(table) == case.columns
    end

    return nothing;
end
