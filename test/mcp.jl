# =============================================================================
# BlueskySDK | tests of the Bluesky MCP server, the code in bluesky-mcp/
# =============================================================================
# The test/runtests.jl file includes this file. Every test runs offline: a
# tool that calls Bluesky calls a server on this machine in its place. The
# helpers fixture(...), start_server(...), test_client(...), xrpc_responder(...),
# and fake_session_routes(...) come from test/server.jl.
# =============================================================================
using BlueskySDK
import JSON
import HTTP
import DataFrames
import Dates
import TOML

# load the server code. The module is not a package, so we include its file -
include(joinpath(@__DIR__, "..", "bluesky-mcp", "src", "BlueskyMCP.jl"));
using .BlueskyMCP

# --- HELPERS BELOW HERE ---------------------------------------------------------------------------------------- #
"""
    mcp_server(client::BlueskyClient; sign_in_problem::Union{Nothing,String} = nothing) -> MyMCPServerModel

A server whose tools call Bluesky through `client`, and whose downloaded files
go to a temporary folder. The `sign_in_problem` is what the server says when a
tool needs sign-in, as when the server found no credentials file.
"""
function mcp_server(client::BlueskyClient; sign_in_problem::Union{Nothing,String} = nothing)::MyMCPServerModel

    configuration = BlueskyMCP.server_configuration(client; downloads = mktempdir(),
        sign_in_problem = sign_in_problem);
    return build_bluesky_server(configuration);
end

"""
    mcp_request(server::MyMCPServerModel, method::String, params::Dict{String,Any} = Dict{String,Any}()) -> Dict{String,Any}

Send one JSON-RPC request to the server, and return the response message.
"""
function mcp_request(server::MyMCPServerModel, method::String,
    params::Dict{String,Any} = Dict{String,Any}())::Dict{String,Any}

    message = Dict{String,Any}("jsonrpc" => "2.0", "id" => 1, "method" => method, "params" => params);
    return process_message(server, JSON.json(message));
end

"""
    mcp_call(server::MyMCPServerModel, name::String, arguments::Dict{String,Any} = Dict{String,Any}()) -> Tuple{Bool,Any}

Call one tool. Returns whether the call failed, and what the tool returned:
the result of the tool, or the text of the error of a call that failed.
"""
function mcp_call(server::MyMCPServerModel, name::String,
    arguments::Dict{String,Any} = Dict{String,Any}())::Tuple{Bool,Any}

    params = Dict{String,Any}("name" => name, "arguments" => arguments);
    response = mcp_request(server, "tools/call", params);
    result = response["result"];
    if (result["isError"] == true)
        return (true, result["content"][1]["text"]);
    end

    return (false, result["structuredContent"]);
end

"""
    numbered_rows(count::Int) -> Vector{Dict{String,Any}}

A list of `count` rows, each with its number under `"n"`.
"""
function numbered_rows(count::Int)::Vector{Dict{String,Any}}

    rows = Vector{Dict{String,Any}}();
    for i ∈ 1:count
        push!(rows, Dict{String,Any}("n" => i));
    end

    return rows;
end

"""
    error_message(action::Function) -> String

The message of the error that `action()` throws, or `""` when it throws none.
"""
function error_message(action::Function)::String

    message = "";
    try
        action();
    catch exception
        message = sprint(showerror, exception);
    end

    return message;
end

"""
    mcp_bluesky(; routes::Dict{String,Function} = Dict{String,Function}(), signed_in::Bool = true,
        sign_in_status::Int = 200, sign_in_problem::Union{Nothing,String} = nothing)
        -> Tuple{HTTP.Server,MyMCPServerModel,Vector{String},SessionCounts}

Start a server on this machine that stands in for Bluesky, and build an MCP
server whose tools call it. The stand-in answers with the fixtures, signs in
the account `account.test` with the routes of `fake_session_routes(...)`, and
answers a method of `routes` with its function. With `signed_in = false`, the
client has no handle and no app password.

### Returns
- `Tuple{HTTP.Server,MyMCPServerModel,Vector{String},SessionCounts}`: the stand-in, which the caller closes with `close(...)`, the MCP server, the targets that the stand-in was asked for, which grow with each request, and the counts of the sign-ins.
"""
function mcp_bluesky(; routes::Dict{String,Function} = Dict{String,Function}(), signed_in::Bool = true,
    sign_in_status::Int = 200, sign_in_problem::Union{Nothing,String} = nothing)

    # the routes of the sign-in, and the routes of the test -
    counts = SessionCounts();
    all_routes = fake_session_routes(counts = counts, sign_in_status = sign_in_status);
    for (method, route) ∈ routes
        all_routes[method] = route;
    end
    answer = xrpc_responder(routes = all_routes);

    # the stand-in writes down each target it is asked for -
    asked = String[];
    function respond(request::HTTP.Request)::HTTP.Response
        push!(asked, String(request.target));
        return answer(request);
    end
    (stand_in, base_url) = start_server(respond);

    # the client, with or without the credentials of the account -
    client = test_client(base_url);
    if (signed_in == true)
        client = test_client(base_url; handle = "account.test", app_password = "fake-app-password");
    end

    return (stand_in, mcp_server(client; sign_in_problem = sign_in_problem), asked, counts);
end

"""
    read_call(endpoint::String, arguments::Dict{String,Any}; kwargs...) -> Dict{String,Any}

The arguments of a call of `read_endpoint` to `endpoint`. Each keyword becomes
an argument of the tool, e.g. `first_row = 2`.
"""
function read_call(endpoint::String, arguments::Dict{String,Any}; kwargs...)::Dict{String,Any}

    call = Dict{String,Any}("endpoint" => endpoint, "arguments" => arguments);
    for (name, value) ∈ kwargs
        call[string(name)] = value;
    end

    return call;
end

"""
    search_with_cards(request::HTTP.Request) -> HTTP.Response

An answer to `app.bsky.feed.searchPosts`: the first three posts of the
fixture, the first with a link card, the second a quote post with a link card
as its media, and the third with no embed.
"""
function search_with_cards(request::HTTP.Request)::HTTP.Response

    body = JSON.parse(String(fixture("app.bsky.feed.searchPosts.json")));
    posts = body["posts"][1:3];
    card = Dict{String,Any}("uri" => "https://www.reuters.com/markets/fed", "title" => "Fed holds rates",
        "description" => "The Federal Reserve held rates.");
    posts[1]["embed"] = Dict{String,Any}("\$type" => "app.bsky.embed.external#view", "external" => card);
    media_card = Dict{String,Any}("uri" => "https://www.bls.gov/cpi", "title" => "CPI for November");
    posts[2]["embed"] = Dict{String,Any}("\$type" => "app.bsky.embed.recordWithMedia#view",
        "record" => Dict{String,Any}("record" => Dict{String,Any}("uri" => "at://did:plc:x/app.bsky.feed.post/1")),
        "media" => Dict{String,Any}("\$type" => "app.bsky.embed.external#view", "external" => media_card));
    delete!(posts[3], "embed");
    body["posts"] = posts;

    return HTTP.Response(200, ["Content-Type" => "application/json"], JSON.json(body));
end
# --- HELPERS ABOVE HERE ---------------------------------------------------------------------------------------- #

@testset "The Bluesky MCP server" begin

    # no test of the protocol calls a tool, so the address of the client is never asked -
    nowhere = test_client("http://127.0.0.1:9");

    # ----------------------------------------------------------------- the protocol
    @testset "the server answers the handshake of both protocol versions" begin
        server = mcp_server(nowhere);

        # the older version: initialize names the version, the tools capability, and the server -
        response = mcp_request(server, "initialize");
        @test response["result"]["protocolVersion"] == "2025-06-18"
        @test haskey(response["result"]["capabilities"], "tools") == true
        @test response["result"]["serverInfo"]["name"] == "bluesky"
        @test occursin("Bluesky", response["result"]["instructions"]) == true

        # the newer version: server/discover lists the versions -
        response = mcp_request(server, "server/discover");
        @test response["result"]["supportedVersions"] == ["2026-07-28"]
        @test response["result"]["resultType"] == "complete"

        # a request that names a version the server does not have is refused -
        meta = Dict{String,Any}("io.modelcontextprotocol/protocolVersion" => "1999-01-01");
        response = mcp_request(server, "tools/list", Dict{String,Any}("_meta" => meta));
        @test response["error"]["code"] == -32022
    end

    @testset "the server answers a ping, and stays silent on a notification" begin
        server = mcp_server(nowhere);
        @test mcp_request(server, "ping")["result"]["resultType"] == "complete"
        notification = """{"jsonrpc":"2.0","method":"notifications/initialized"}""";
        @test isnothing(process_message(server, notification)) == true
    end

    @testset "a message the server cannot read gets a protocol error" begin
        server = mcp_server(nowhere);
        @test process_message(server, "not json")["error"]["code"] == -32700
        @test process_message(server, "[1, 2]")["error"]["code"] == -32600
        @test process_message(server, """{"id":1,"method":"ping"}""")["error"]["code"] == -32600
        @test process_message(server, """{"jsonrpc":"2.0","id":true,"method":"ping"}""")["error"]["code"] == -32600
        @test mcp_request(server, "no/such/method")["error"]["code"] == -32601
        @test mcp_request(server, "tools/call", Dict{String,Any}("name" => "no_such_tool"))["error"]["code"] == -32602
        @test mcp_request(server, "tools/call")["error"]["code"] == -32602
    end

    @testset "serve reads one message per line and writes one response per line" begin
        server = mcp_server(nowhere);
        input = IOBuffer("""{"jsonrpc":"2.0","id":1,"method":"ping"}\n\n{"jsonrpc":"2.0","method":"notifications/initialized"}\nnot json\n{"jsonrpc":"2.0","id":"b","method":"tools/list"}\n""");
        output = IOBuffer();
        serve(server; input = input, output = output);
        lines = split(strip(String(take!(output))), "\n");

        # the line that is not JSON gets an error, and the server reads the line after it -
        @test length(lines) == 3
        @test JSON.parse(lines[1])["id"] == 1
        @test JSON.parse(lines[2])["error"]["code"] == -32700
        @test JSON.parse(lines[3])["id"] == "b"
    end

    # ----------------------------------------------------------------- what every tool needs
    @testset "a long list of rows comes back in blocks" begin

        # 700 rows: the first block holds 300 rows, and says where the next block starts -
        rows = numbered_rows(700);
        block = BlueskyMCP._block(rows, "rows", 1);
        @test block["count"] == 300
        @test block["total_rows"] == 700
        @test block["truncated"] == true
        @test block["next_first_row"] == 301
        @test occursin("first_row = 301", block["advice"]) == true
        @test block["rows"][1]["n"] == 1

        # the last block is not truncated -
        block = BlueskyMCP._block(rows, "rows", 601);
        @test block["count"] == 100
        @test block["truncated"] == false
        @test haskey(block, "next_first_row") == false
        @test block["rows"][100]["n"] == 700

        # a block that would start after the last row is an error that names first_row -
        @test_throws ArgumentError BlueskyMCP._block(rows, "rows", 701)
        message = error_message(() -> BlueskyMCP._block(rows, "rows", 701));
        @test occursin("first_row is 701", message) == true

        # rows with long text: the block ends before 50,000 characters of JSON text, and holds at least one row -
        long_rows = Vector{Dict{String,Any}}();
        for i ∈ 1:10
            push!(long_rows, Dict{String,Any}("text" => repeat("x", 20000)));
        end
        block = BlueskyMCP._block(long_rows, "rows", 1);
        @test block["count"] == 2
        @test block["next_first_row"] == 3
        huge_rows = [Dict{String,Any}("text" => repeat("x", 60000))];
        @test BlueskyMCP._block(huge_rows, "rows", 1)["count"] == 1

        # an empty table is one empty block -
        block = BlueskyMCP._block(Vector{Dict{String,Any}}(), "rows", 1);
        @test block["count"] == 0
        @test block["truncated"] == false
    end

    @testset "an argument of the wrong kind is refused by name" begin

        # a whole number, inside its limits -
        arguments = Dict{String,Any}("limit" => 10, "first_row" => 0, "word" => "ten", "half" => 2.5);
        @test BlueskyMCP._integer_argument(arguments, "limit", 1, 100) == 10
        @test isnothing(BlueskyMCP._integer_argument(arguments, "absent", 1, 100)) == true
        @test BlueskyMCP._integer_argument(arguments, "absent", 1, 100; default = 7) == 7
        for name ∈ ["first_row", "word", "half"]
            message = error_message(() -> BlueskyMCP._integer_argument(arguments, name, 1, 100));
            @test occursin(name, message) == true
        end
        @test_throws ArgumentError BlueskyMCP._integer_argument(arguments, "absent", 1, 100; required = true)

        # the first row of a block is 1 or more -
        @test BlueskyMCP._first_row_argument(Dict{String,Any}()) == 1
        @test BlueskyMCP._first_row_argument(Dict{String,Any}("first_row" => 301)) == 301
        @test_throws ArgumentError BlueskyMCP._first_row_argument(Dict{String,Any}("first_row" => 0))

        # text, a yes-or-no value, and a choice -
        @test BlueskyMCP._text_argument(Dict{String,Any}("q" => "inflation"), "q"; required = true) == "inflation"
        @test_throws ArgumentError BlueskyMCP._text_argument(Dict{String,Any}("q" => 5), "q")
        @test_throws ArgumentError BlueskyMCP._text_argument(Dict{String,Any}(), "q"; required = true)
        @test BlueskyMCP._boolean_argument(Dict{String,Any}("includePins" => true), "includePins") == true
        @test_throws ArgumentError BlueskyMCP._boolean_argument(Dict{String,Any}("includePins" => "yes"), "includePins")
        @test BlueskyMCP._choice_argument(Dict{String,Any}("area" => "feed"), "area", ["feed", "graph"]) == "feed"
        @test_throws ArgumentError BlueskyMCP._choice_argument(Dict{String,Any}("area" => "tv"), "area", ["feed", "graph"])

        # a name that the tool does not have -
        @test isnothing(BlueskyMCP._check_argument_names(Dict{String,Any}("q" => "x"), ["q", "first_row"])) == true
        message = error_message(() -> BlueskyMCP._check_argument_names(Dict{String,Any}("colour" => "red"), ["q", "first_row"]));
        @test occursin("colour", message) == true
    end

    @testset "the columns argument picks columns of the table" begin
        table_columns = ["did", "handle", "displayName"];

        # without the argument: the default, else every column -
        @test BlueskyMCP._columns_argument(Dict{String,Any}(), table_columns) == table_columns
        @test BlueskyMCP._columns_argument(Dict{String,Any}(), table_columns; default = ["handle"]) == ["handle"]

        # a default column that the table lacks is left out -
        @test BlueskyMCP._columns_argument(Dict{String,Any}(), table_columns; default = ["handle", "postsCount"]) == ["handle"]

        # a list of column names -
        arguments = Dict{String,Any}("columns" => ["handle"]);
        @test BlueskyMCP._columns_argument(arguments, table_columns; default = ["did"]) == ["handle"]

        # a name that is not a column: the message names it and lists the columns -
        arguments = Dict{String,Any}("columns" => ["nope"]);
        @test_throws ArgumentError BlueskyMCP._columns_argument(arguments, table_columns)
        message = error_message(() -> BlueskyMCP._columns_argument(arguments, table_columns));
        @test occursin("nope", message) == true
        @test occursin("displayName", message) == true

        # text where a list goes -
        @test_throws ArgumentError BlueskyMCP._columns_argument(Dict{String,Any}("columns" => "handle"), table_columns)
    end

    @testset "a table becomes rows that JSON can hold" begin
        df = DataFrames.DataFrame(name = ["a", "b"], value = Union{Missing,Float64}[1.5, missing],
            when = [Dates.DateTime(2026, 12, 12, 20, 15), Dates.DateTime(2026, 12, 12, 20, 30)]);
        rows = BlueskyMCP._rows(df);
        @test length(rows) == 2
        @test rows[1]["name"] == "a"
        @test rows[1]["value"] == 1.5
        @test isnothing(rows[2]["value"]) == true
        @test rows[1]["when"] == "2026-12-12T20:15:00Z"
        @test JSON.parse(JSON.json(rows))[2]["name"] == "b"
    end

    # ----------------------------------------------------------------- the endpoints of the SDK
    @testset "the server lists every read endpoint of the SDK, without the private ones" begin
        registry = BlueskyMCP.endpoint_registry();
        @test length(registry) == 70
        signed_in = 0;
        for (name, entry) ∈ registry
            if (entry["sign_in"] == true)
                signed_in = signed_in + 1;
            end
            @test isempty(entry["method"]) == false
            @test startswith(entry["summary"], "Returns") == true
            @test entry["area"] in ["actor", "feed", "graph", "notification", "account", "unspecced", "label",
                "identity", "repo", "sync"]
            @test (entry["method"] in BlueskyMCP.PRIVATE_METHODS) == false
            @test isnothing(BlueskySDK._file_extension(entry["type"])) == true
            for field ∈ entry["fields"]
                @test occursin("Optional; `nothing`", field["description"]) == false
            end
        end
        @test signed_in == 19

        # every private method is the method of an exported model, so that a misspelled name fails -
        methods = String[];
        for name ∈ names(BlueskySDK)
            value = getfield(BlueskySDK, name);
            if (isa(value, Type) == true && isabstracttype(value) == false && value <: BlueskySDK.AbstractBlueskyEndpointModel)
                push!(methods, BlueskySDK._method(value));
            end
        end
        @test length(BlueskyMCP.PRIVATE_METHODS) == 16
        for method ∈ BlueskyMCP.PRIVATE_METHODS
            @test method in methods
        end
    end

    @testset "list_endpoints and describe_endpoint" begin
        server = mcp_server(nowhere);

        # describe_endpoint names the arguments, their types, and which ones are required -
        (failed, result) = mcp_call(server, "describe_endpoint", Dict{String,Any}("endpoint" => "FeedSearchPosts"));
        @test failed == false
        @test result["sign_in"] == true
        @test result["method"] == "app.bsky.feed.searchPosts"
        @test result["call_with"] == "read_endpoint"
        arguments = Dict{String,Any}();
        for argument ∈ result["arguments"]
            arguments[argument["name"]] = argument;
        end
        @test arguments["q"]["required"] == true
        @test arguments["q"]["type"] == "string"
        @test arguments["limit"]["required"] == false
        @test arguments["limit"]["type"] == "integer"
        @test arguments["tag"]["required"] == false
        @test arguments["tag"]["type"] == "array"
        @test arguments["tag"]["items"]["type"] == "string"

        # list_endpoints keeps one area, or the endpoints whose text holds a word -
        (failed, result) = mcp_call(server, "list_endpoints", Dict{String,Any}("area" => "graph"));
        @test failed == false
        names_listed = [row["name"] for row ∈ result["endpoints"]];
        @test "GraphGetFollowers" in names_listed
        @test ("GraphGetMutes" in names_listed) == false
        (failed, result) = mcp_call(server, "list_endpoints", Dict{String,Any}("contains" => "searchPosts"));
        @test sort([row["name"] for row ∈ result["endpoints"]]) == ["FeedSearchPosts", "FeedSearchPostsV2"]

        # an endpoint is found by its name, the name of its model, or its method -
        for name ∈ ["FeedSearchPosts", "MyBlueskyFeedSearchPostsEndpointModel", "app.bsky.feed.searchPosts"]
            (failed, result) = mcp_call(server, "describe_endpoint", Dict{String,Any}("endpoint" => name));
            @test failed == false
            @test result["name"] == "FeedSearchPosts"
        end

        # a private method is not found by either name -
        for name ∈ ["GraphGetMutes", "app.bsky.graph.getMutes"]
            (failed, text) = mcp_call(server, "read_endpoint", read_call(name, Dict{String,Any}()));
            @test failed == true
            @test occursin("there is no endpoint named", text) == true
        end
    end

    @testset "read_endpoint calls an endpoint, and returns its rows" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            # every column of the table, then one column -
            (failed, result) = mcp_call(server, "read_endpoint", read_call("ActorGetProfile",
                Dict{String,Any}("actor" => "bsky.app")));
            @test failed == false
            @test result["endpoint"] == "ActorGetProfile"
            @test result["count"] == 1
            @test sort(collect(keys(result["rows"][1]))) == sort(BLUESKY_ACTOR_COLUMNS)

            # the metadata of a profile holds no value that a column of the row already holds -
            @test isempty(intersect(collect(keys(result["metadata"])), BLUESKY_ACTOR_COLUMNS)) == true
            (failed, result) = mcp_call(server, "read_endpoint", read_call("ActorGetProfile",
                Dict{String,Any}("actor" => "bsky.app"); columns = ["handle"]));
            @test failed == false
            @test collect(keys(result["rows"][1])) == ["handle"]

            # the second call read the table that the server keeps -
            @test length(asked) == 1
            @test counts.sign_ins == 0

            # an argument of the wrong kind, a first row before the first, a name that the tool or the endpoint
            # does not have, and a column that the table does not have are each refused by name -
            cases = [(read_call("FeedGetAuthorFeed", Dict{String,Any}("actor" => "bsky.app", "limit" => 1000)), "limit"),
                (read_call("FeedGetPosts", Dict{String,Any}("uris" => "at://x")), "uris"),
                (read_call("ActorGetProfile", Dict{String,Any}("actor" => "bsky.app"); first_row = 0), "first_row"),
                (read_call("ActorGetProfile", Dict{String,Any}("actor" => "bsky.app", "colour" => "red")), "colour"),
                (read_call("ActorGetProfile", Dict{String,Any}("actor" => "bsky.app"); colour = "red"), "colour"),
                (read_call("ActorGetProfile", Dict{String,Any}("actor" => "bsky.app"); columns = ["nope"]), "nope")];
            for (call, word) ∈ cases
                (failed, text) = mcp_call(server, "read_endpoint", call);
                @test failed == true
                @test occursin(word, text) == true
            end
            @test length(asked) == 1
        finally
            close(stand_in);
        end
    end

    @testset "a tool that needs sign-in says how to sign in, and the other tools still work" begin
        problem = "the server found no file config/credentials.toml";
        (stand_in, server, asked, counts) = mcp_bluesky(signed_in = false, sign_in_problem = problem);
        try
            (failed, text) = mcp_call(server, "read_endpoint", read_call("FeedSearchPosts",
                Dict{String,Any}("q" => "inflation")));
            @test failed == true
            @test occursin("needs a signed-in Bluesky account", text) == true
            @test occursin(problem, text) == true
            @test occursin("config/credentials-template.toml", text) == true
            @test isempty(asked) == true

            # the server keeps running, and a public endpoint returns its row -
            (failed, result) = mcp_call(server, "read_endpoint", read_call("ActorGetProfile",
                Dict{String,Any}("actor" => "bsky.app")));
            @test failed == false
            @test result["count"] == 1
        finally
            close(stand_in);
        end
    end

    @testset "the server signs in once, and no reply holds a secret" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            texts = String[];
            for q ∈ ["inflation", "rate cut"]
                response = mcp_request(server, "tools/call", Dict{String,Any}("name" => "read_endpoint",
                    "arguments" => read_call("FeedSearchPosts", Dict{String,Any}("q" => q))));
                @test response["result"]["isError"] == false
                push!(texts, JSON.json(response));
            end
            @test counts.sign_ins == 1
            session = server.configuration["client"].session;
            for text ∈ texts
                @test occursin("fake-app-password", text) == false
                @test occursin(session.access_jwt, text) == false
                @test occursin(session.refresh_jwt, text) == false
            end
        finally
            close(stand_in);
        end

        # a refused sign-in is a tool error without the app password -
        (stand_in, server, asked, counts) = mcp_bluesky(sign_in_status = 401);
        try
            response = quietly(() -> mcp_request(server, "tools/call", Dict{String,Any}("name" => "read_endpoint",
                "arguments" => read_call("FeedSearchPosts", Dict{String,Any}("q" => "inflation")))));
            @test response["result"]["isError"] == true
            @test occursin("fake-app-password", JSON.json(response)) == false
        finally
            close(stand_in);
        end
    end

    @testset "no reply holds the app password or a token, even from a tool that returns one" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            # a search signs in, so that the client holds both tokens -
            (failed, result) = mcp_call(server, "search_posts", Dict{String,Any}("q" => "inflation"));
            @test failed == false
            session = server.configuration["client"].session;
            secrets = ["fake-app-password", session.access_jwt, session.refresh_jwt];

            # a tool whose result holds each secret, and a tool whose error holds each secret -
            server.tools["echo_secrets"] = BlueskyMCP.build(MyMCPToolModel, (name = "echo_secrets",
                description = "Returns the secrets.", inputschema = Dict{String,Any}("type" => "object"),
                handler = (arguments, configuration) -> Dict{String,Any}("values" => secrets)));
            server.tools["fail_with_secrets"] = BlueskyMCP.build(MyMCPToolModel, (name = "fail_with_secrets",
                description = "Fails with the secrets.", inputschema = Dict{String,Any}("type" => "object"),
                handler = (arguments, configuration) -> error(join(secrets, " "))));
            for name ∈ ["echo_secrets", "fail_with_secrets"]
                response = mcp_request(server, "tools/call", Dict{String,Any}("name" => name,
                    "arguments" => Dict{String,Any}()));
                text = JSON.json(response);
                for secret ∈ secrets
                    @test occursin(secret, text) == false
                end
                @test occursin("[redacted]", text) == true
            end
        finally
            close(stand_in);
        end
    end

    @testset "a time is written in UTC, with a Z, in a reply and in a CSV file" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            post = JSON.parse(String(fixture("app.bsky.feed.searchPosts.json")))["posts"][1];
            (failed, result) = mcp_call(server, "search_posts", Dict{String,Any}("q" => "inflation"));
            @test failed == false
            @test result["posts"][1]["indexedAt"] == post["indexedAt"]
            @test result["posts"][1]["record_createdAt"] == post["record"]["createdAt"]

            (failed, result) = mcp_call(server, "download_data", Dict{String,Any}("endpoint" => "FeedSearchPosts",
                "arguments" => Dict{String,Any}("q" => "inflation"), "file_name" => "times"));
            @test failed == false
            @test occursin(post["indexedAt"], read(result["path"], String)) == true
        finally
            close(stand_in);
        end
    end

    @testset "get_quotes keeps the address of the quoted post in the metadata" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            page = JSON.parse(String(fixture("app.bsky.feed.getQuotes.json")));
            (failed, result) = mcp_call(server, "get_quotes", Dict{String,Any}("uri" => page["uri"]));
            @test failed == false
            @test result["count"] == length(page["posts"])
            @test result["metadata"]["uri"] == page["uri"]
        finally
            close(stand_in);
        end
    end

    @testset "a table cut at a page carries the cursor of the next page" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            cursor = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.json")))["cursor"];
            (failed, result) = mcp_call(server, "read_endpoint", read_call("FeedGetAuthorFeed",
                Dict{String,Any}("actor" => "bsky.app")));
            @test failed == false
            @test result["next_cursor"] == cursor
            @test occursin("\"cursor\": \"$(cursor)\"", result["advice"]) == true
            @test occursin("in arguments", result["advice"]) == true
            @test occursin("without first_row", result["advice"]) == true

            # a tool named for a task takes the cursor as its own argument -
            (failed, result) = mcp_call(server, "get_author_feed", Dict{String,Any}("actor" => "bsky.app"));
            @test failed == false
            @test occursin("cursor = \"$(cursor)\"", result["advice"]) == true
            @test occursin("without first_row", result["advice"]) == true

            # the same call with the cursor returns the second page -
            second_page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.page2.json")));
            (failed, result) = mcp_call(server, "read_endpoint", read_call("FeedGetAuthorFeed",
                Dict{String,Any}("actor" => "bsky.app", "cursor" => cursor)));
            @test failed == false
            @test result["rows"][1]["uri"] == second_page["feed"][1]["post"]["uri"]

            # the other values of the first page are in the metadata of the result -
            (failed, result) = mcp_call(server, "read_endpoint", read_call("FeedSearchPosts",
                Dict{String,Any}("q" => "inflation")));
            @test failed == false
            @test result["metadata"]["hitsTotal"] == JSON.parse(String(fixture("app.bsky.feed.searchPosts.json")))["hitsTotal"]
        finally
            close(stand_in);
        end
    end

    @testset "a post's link card becomes the columns link_uri and link_title" begin
        routes = Dict{String,Function}("app.bsky.feed.searchPosts" => search_with_cards);
        (stand_in, server, asked, counts) = mcp_bluesky(routes = routes);
        try
            (failed, result) = mcp_call(server, "read_endpoint", read_call("FeedSearchPosts",
                Dict{String,Any}("q" => "inflation"); columns = ["uri", "link_uri", "link_title"]));
            @test failed == false
            rows = result["rows"];
            @test rows[1]["link_uri"] == "https://www.reuters.com/markets/fed"
            @test rows[1]["link_title"] == "Fed holds rates"
            @test rows[2]["link_uri"] == "https://www.bls.gov/cpi"
            @test rows[2]["link_title"] == "CPI for November"
            @test isnothing(rows[3]["link_uri"]) == true
            @test isnothing(rows[3]["link_title"]) == true
        finally
            close(stand_in);
        end

        # a card that only the record holds, and a table without an embed column -
        card = Dict{String,Any}("\$type" => "app.bsky.embed.external",
            "external" => Dict{String,Any}("uri" => "https://example.com/a", "title" => "A"));
        table = DataFrames.DataFrame(uri = ["at://1", "at://2"], embed = Any[missing, missing],
            record_embed = Any[card, missing]);
        BlueskyMCP._link_columns!(table);
        @test isequal(table.link_uri, ["https://example.com/a", missing])
        @test isequal(table.link_title, ["A", missing])
        accounts = DataFrames.DataFrame(did = ["did:plc:a"], handle = ["a.test"]);
        BlueskyMCP._link_columns!(accounts);
        @test names(accounts) == ["did", "handle"]
    end

    @testset "Bluesky limits requests: the tool error says to call again later" begin
        function limited(request::HTTP.Request)::HTTP.Response
            return HTTP.Response(429, ["Content-Type" => "application/json"],
                JSON.json(Dict("error" => "RateLimitExceeded", "message" => "Rate Limit Exceeded")));
        end
        routes = Dict{String,Function}("app.bsky.actor.getProfile" => limited);
        (stand_in, server, asked, counts) = mcp_bluesky(routes = routes);
        try
            (failed, text) = quietly(() -> mcp_call(server, "read_endpoint", read_call("ActorGetProfile",
                Dict{String,Any}("actor" => "bsky.app"))));
            @test failed == true
            @test text == "Bluesky is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes."

            # the server keeps running -
            @test mcp_request(server, "ping")["result"]["resultType"] == "complete"
        finally
            close(stand_in);
        end
    end

    @testset "download_data saves the pages of a table to a CSV file in the downloads folder" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            downloads = server.configuration["downloads"];
            call = Dict{String,Any}("endpoint" => "FeedGetAuthorFeed", "arguments" => Dict{String,Any}("actor" => "bsky.app"),
                "file_name" => "../../x", "max_pages" => 2);
            (failed, result) = mcp_call(server, "download_data", call);
            @test failed == false
            @test result["endpoint"] == "FeedGetAuthorFeed"
            @test dirname(result["path"]) == downloads
            @test occursin(r"^______x-\d{8}-\d{6}\.csv$", basename(result["path"])) == true
            @test readdir(downloads) == [basename(result["path"])]

            # the rows of both pages, and the cursor after the second page -
            first_page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.json")));
            second_page = JSON.parse(String(fixture("app.bsky.feed.getAuthorFeed.page2.json")));
            @test result["rows"] == length(first_page["feed"]) + length(second_page["feed"])
            @test result["next_cursor"] == second_page["cursor"]
            @test length(result["first_rows"]) == 5
            @test "link_uri" in result["columns"]
            @test startswith(readlines(result["path"])[1], "uri,") == true

            # a second download of the same table writes a second file, and asks Bluesky for nothing -
            requests = length(asked);
            (failed, second) = mcp_call(server, "download_data", call);
            @test failed == false
            @test second["path"] != result["path"]
            @test length(readdir(downloads)) == 2
            @test read(second["path"]) == read(result["path"])
            @test length(asked) == requests

            # the number of pages is a whole number from 1 to 100 -
            for pages ∈ [0, 101]
                call["max_pages"] = pages;
                (failed, text) = mcp_call(server, "download_data", call);
                @test failed == true
                @test occursin("max_pages", text) == true
            end
        finally
            close(stand_in);
        end
    end

    @testset "two calls that differ in the number of pages get their own tables" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            (failed, one_page) = mcp_call(server, "read_endpoint", read_call("FeedGetAuthorFeed",
                Dict{String,Any}("actor" => "bsky.app")));
            @test failed == false
            (failed, download) = mcp_call(server, "download_data", Dict{String,Any}("endpoint" => "FeedGetAuthorFeed",
                "arguments" => Dict{String,Any}("actor" => "bsky.app"), "max_pages" => 2));
            @test failed == false
            @test download["rows"] > one_page["total_rows"]

            # the same call again reads the table that the server keeps -
            requests = length(asked);
            (failed, again) = mcp_call(server, "read_endpoint", read_call("FeedGetAuthorFeed",
                Dict{String,Any}("actor" => "bsky.app")));
            @test again["rows"] == one_page["rows"]
            @test length(asked) == requests
        finally
            close(stand_in);
        end
    end

    @testset "a table that was just read is not the next table to go" begin
        configuration = BlueskyMCP.server_configuration(nowhere; downloads = mktempdir());
        for i ∈ 1:8
            BlueskyMCP._keep_table!(configuration, "address $(i)", DataFrames.DataFrame(number = [i]));
        end
        @test BlueskyMCP._kept_table(configuration, "address 1").number == [1]
        BlueskyMCP._keep_table!(configuration, "address 9", DataFrames.DataFrame(number = [9]));
        @test isnothing(BlueskyMCP._kept_table(configuration, "address 1")) == false
        @test isnothing(BlueskyMCP._kept_table(configuration, "address 2")) == true

        # a table that is read is still dropped 900 seconds after it was made -
        (address, kept_time, table) = configuration["tables"][end];
        @test address == "address 1"
        configuration["tables"][end] = (address, kept_time - 901.0, table);
        @test isnothing(BlueskyMCP._kept_table(configuration, "address 1")) == true
    end

    @testset "a new file is made only where no file and no link is" begin
        folder = mktempdir();
        outside = joinpath(mktempdir(), "target.csv");

        # a free path: the file is made, and holds what is written to it -
        path = joinpath(folder, "a.csv");
        file = BlueskyMCP._open_new_file(path);
        @test isnothing(file) == false
        write(file, "x");
        close(file);
        @test read(path, String) == "x"

        # a path that a file has: nothing is opened, and the file keeps its text -
        @test isnothing(BlueskyMCP._open_new_file(path)) == true
        @test read(path, String) == "x"

        # a path that a link has: nothing is opened, and nothing is written where the link points -
        link = joinpath(folder, "b.csv");
        symlink(outside, link);
        @test isnothing(BlueskyMCP._open_new_file(link)) == true
        @test ispath(outside) == false
    end

    @testset "download_data returns a short look at a table whose values are lists" begin
        long_list = [Dict{String,Any}("name" => "facet $(i)", "text" => repeat("x", 500)) for i ∈ 1:400];
        rows = [Dict{String,Any}("record_facets" => long_list, "uri" => "at://did:plc:a/app.bsky.feed.post/1",
            "likeCount" => 5, "empty" => nothing, "record_langs" => ["en", "de"])];
        short = BlueskyMCP._short_rows(rows);
        @test length(JSON.json(short)) < 1000
        @test isa(short[1]["record_facets"], String) == true
        @test startswith(short[1]["record_facets"], "[{") == true
        @test endswith(short[1]["record_facets"], "…") == true
        @test length(short[1]["record_facets"]) == 201
        @test short[1]["uri"] == "at://did:plc:a/app.bsky.feed.post/1"
        @test short[1]["likeCount"] == 5
        @test isnothing(short[1]["empty"]) == true
        @test short[1]["record_langs"] == ["en", "de"]
    end

    @testset "a list or an object in a CSV file is JSON text" begin
        @test BlueskyMCP._csv_field(["en"]) == "\"[\"\"en\"\"]\""
        @test BlueskyMCP._csv_field(Dict{String,Any}("a" => 1)) == "\"{\"\"a\"\":1}\""
        @test BlueskyMCP._csv_field(missing) == ""
        @test BlueskyMCP._csv_field("plain") == "plain"
    end

    @testset "the server reads the credentials file, or says why it cannot" begin
        folder = mktempdir();

        # no file: a client without credentials, and the problem names the file -
        missing_path = joinpath(folder, "credentials.toml");
        (client, problem) = BlueskyMCP.server_client(missing_path);
        @test isnothing(client.handle) == true
        @test problem == "the server found no file $(missing_path)"

        # a file without the app password: the problem says so, and holds no secret -
        write(missing_path, "[Credentials]\nbase_url = \"https://bsky.social\"\nhandle = \"account.test\"\n");
        (client, problem) = BlueskyMCP.server_client(missing_path);
        @test isnothing(client.handle) == true
        @test startswith(problem, "the server could not read $(missing_path): ") == true
        @test occursin("app_password", problem) == true

        # a file in a folder that the server cannot open: a client without credentials, and the problem says why -
        locked = joinpath(folder, "locked");
        mkdir(locked);
        chmod(locked, 0o000);
        try
            locked_path = joinpath(locked, "credentials.toml");
            (client, problem) = BlueskyMCP.server_client(locked_path);
            @test isnothing(client.handle) == true
            @test startswith(problem, "the server could not read $(locked_path): ") == true
        finally
            chmod(locked, 0o700);
        end

        # a file with both entries: a client with the credentials, and no problem -
        write(missing_path, "[Credentials]\nbase_url = \"https://bsky.social\"\nhandle = \"account.test\"\n" *
            "app_password = \"fake-app-password\"\n");
        (client, problem) = BlueskyMCP.server_client(missing_path);
        @test client.handle == "account.test"
        @test isnothing(problem) == true
    end

    # ----------------------------------------------------------------- the tools named for a task
    @testset "tools/list names every tool with a description and an object schema" begin
        server = mcp_server(nowhere);
        tools = mcp_request(server, "tools/list")["result"]["tools"];
        tool_names = String[];
        for tool ∈ tools
            push!(tool_names, tool["name"]);
            @test isempty(tool["description"]) == false
            @test tool["inputSchema"]["type"] == "object"
            @test tool["inputSchema"]["additionalProperties"] == false
            @test occursin(r"^[a-z_]+$", tool["name"]) == true
            for (name, property) ∈ tool["inputSchema"]["properties"]
                @test isempty(property["description"]) == false
            end
        end
        @test tool_names == ["describe_endpoint", "download_data", "get_author_feed", "get_followers", "get_follows",
            "get_post_thread", "get_posts", "get_profile", "get_quotes", "get_trending_topics", "get_trends",
            "list_endpoints", "read_endpoint", "search_accounts", "search_posts"]

        # a tool that reads one endpoint takes the fields of the endpoint, first_row, and columns -
        schemas = Dict{String,Any}();
        for tool ∈ tools
            schemas[tool["name"]] = tool["inputSchema"];
        end
        @test schemas["search_posts"]["required"] == ["q"]
        @test schemas["get_posts"]["required"] == ["uris"]
        @test schemas["get_posts"]["properties"]["uris"]["type"] == "array"
        @test schemas["search_posts"]["properties"]["columns"]["items"]["type"] == "string"
        endpoints = server.configuration["endpoints"];
        for (tool, endpoint) ∈ [("search_posts", "FeedSearchPosts"), ("get_author_feed", "FeedGetAuthorFeed"),
            ("get_post_thread", "FeedGetPostThread"), ("get_posts", "FeedGetPosts"), ("get_quotes", "FeedGetQuotes"),
            ("get_profile", "ActorGetProfile"), ("search_accounts", "ActorSearchActors"),
            ("get_followers", "GraphGetFollowers"), ("get_follows", "GraphGetFollows"),
            ("get_trends", "UnspeccedGetTrends"), ("get_trending_topics", "UnspeccedGetTrendingTopics")]
            fields = ["first_row", "columns"];
            for field ∈ endpoints[endpoint]["fields"]
                push!(fields, field["name"]);
            end
            @test sort(collect(keys(schemas[tool]["properties"]))) == sort(fields)
        end

        # the instructions name the tools and the arguments that a language model starts with -
        instructions = mcp_request(server, "initialize")["result"]["instructions"];
        for word ∈ ["search_posts", "cursor", "first_row", "columns", "download_data", "domain", "link_uri", "indexedAt"]
            @test occursin(word, instructions) == true
        end

        # the instructions say that a search can miss posts, and which time since and until compare with -
        @test occursin("every post", instructions) == false
        @test occursin("not all", instructions) == true
        @test occursin("sortAt", instructions) == true
    end

    @testset "the post, account, and trend tools return the default columns of their endpoint" begin
        (stand_in, server, asked, counts) = mcp_bluesky();
        try
            post = "at://did:plc:user1/app.bsky.feed.post/1";
            post_columns = BlueskyMCP.POST_TOOL_COLUMNS;
            account_columns = BlueskyMCP.ACCOUNT_TOOL_COLUMNS;
            cases = [("search_posts", Dict{String,Any}("q" => "inflation"), "posts", post_columns),
                ("get_author_feed", Dict{String,Any}("actor" => "bsky.app"), "posts", vcat(post_columns, ["reply_parent_uri", "reason"])),
                ("get_post_thread", Dict{String,Any}("uri" => post), "posts", vcat(["depth", "parent_uri"], post_columns)),
                ("get_posts", Dict{String,Any}("uris" => [post]), "posts", post_columns),
                ("get_quotes", Dict{String,Any}("uri" => post), "posts", post_columns),
                ("get_profile", Dict{String,Any}("actor" => "bsky.app"), "accounts", BLUESKY_ACTOR_COLUMNS),
                ("search_accounts", Dict{String,Any}("q" => "news"), "accounts", account_columns),
                ("get_followers", Dict{String,Any}("actor" => "bsky.app"), "accounts", account_columns),
                ("get_follows", Dict{String,Any}("actor" => "bsky.app"), "accounts", account_columns),
                ("get_trends", Dict{String,Any}(), "trends", nothing),
                ("get_trending_topics", Dict{String,Any}(), "trends", nothing)];
            for (tool, arguments, key, columns) ∈ cases
                (failed, result) = mcp_call(server, tool, arguments);
                @test failed == false
                @test result["count"] > 0
                if (isnothing(columns) == false)
                    @test sort(collect(keys(result[key][1]))) == sort(columns)
                end
            end
            @test counts.sign_ins == 1

            # the trend tools return every column, as read_endpoint does -
            (failed, trends) = mcp_call(server, "get_trends");
            (failed, rows) = mcp_call(server, "read_endpoint", read_call("UnspeccedGetTrends", Dict{String,Any}()));
            @test sort(collect(keys(trends["trends"][1]))) == sort(collect(keys(rows["rows"][1])))

            # the result of search_posts holds the estimate of the matches, and columns picks other columns -
            (failed, result) = mcp_call(server, "search_posts", Dict{String,Any}("q" => "inflation",
                "columns" => ["uri", "embed"]));
            @test failed == false
            @test sort(collect(keys(result["posts"][1]))) == ["embed", "uri"]
            @test result["metadata"]["hitsTotal"] == JSON.parse(String(fixture("app.bsky.feed.searchPosts.json")))["hitsTotal"]

            # a field goes into the request, and a name that the endpoint does not have is refused by name -
            (failed, result) = mcp_call(server, "search_posts", Dict{String,Any}("q" => "inflation",
                "domain" => "reuters.com", "since" => "2026-12-08"));
            @test failed == false
            @test occursin("domain=reuters.com", asked[end]) == true
            @test occursin("since=2026-12-08", asked[end]) == true
            (failed, text) = mcp_call(server, "search_posts", Dict{String,Any}("q" => "inflation", "colour" => "red"));
            @test failed == true
            @test occursin("colour", text) == true
            (failed, text) = mcp_call(server, "search_posts");
            @test failed == true
            @test occursin("q", text) == true
        finally
            close(stand_in);
        end
    end
    # ----------------------------------------------------------------- the program that a host starts
    @testset "the downloads folder and the credentials file follow their environment variables" begin
        root = mktempdir();
        other = mktempdir();

        # the downloads folder: bluesky-mcp/downloads, or the folder that BLUESKY_MCP_DOWNLOADS names -
        withenv("BLUESKY_MCP_DOWNLOADS" => nothing) do
            @test downloads_path(root) == joinpath(root, "downloads")
        end
        withenv("BLUESKY_MCP_DOWNLOADS" => "") do
            @test downloads_path(root) == joinpath(root, "downloads")
        end
        withenv("BLUESKY_MCP_DOWNLOADS" => other) do
            @test downloads_path(root) == other
        end

        # the credentials file: config/credentials.toml of the repository, or the file that BLUESKY_MCP_CREDENTIALS names -
        file = joinpath(other, "credentials.toml");
        withenv("BLUESKY_MCP_CREDENTIALS" => nothing) do
            @test credentials_path(root) == normpath(joinpath(root, "..", "config", "credentials.toml"))
        end
        withenv("BLUESKY_MCP_CREDENTIALS" => "") do
            @test credentials_path(root) == normpath(joinpath(root, "..", "config", "credentials.toml"))
        end
        withenv("BLUESKY_MCP_CREDENTIALS" => file) do
            @test credentials_path(root) == file
        end
    end

    @testset "server.jl speaks MCP on its standard output, and says on its standard error why it cannot sign in" begin

        # start the server as a host does, from another folder, with a credentials file that does not exist, so that
        # the test never reads the credentials of the repository -
        script = joinpath(@__DIR__, "..", "bluesky-mcp", "server.jl");
        project = joinpath(@__DIR__, "..");
        no_file = joinpath(mktempdir(), "credentials.toml");
        input = """{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}
            {"jsonrpc":"2.0","method":"notifications/initialized"}
            {"jsonrpc":"2.0","id":2,"method":"tools/list"}
            {"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"list_endpoints","arguments":{"contains":"searchPosts"}}}
            {"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"search_posts","arguments":{"q":"inflation"}}}
            """;
        command = Cmd(`$(Base.julia_cmd()) --startup-file=no --project=$(project) $(script)`; dir = tempdir());

        # Pkg.test() runs this file with a load path that holds the test environment only, and a child process
        # inherits it. A host starts the server with the load path of the user, so we take the two settings away -
        command = addenv(command, "JULIA_LOAD_PATH" => nothing, "JULIA_PROJECT" => nothing,
            "BLUESKY_MCP_DOWNLOADS" => mktempdir(), "BLUESKY_MCP_CREDENTIALS" => no_file);
        output = IOBuffer();
        errors = IOBuffer();
        process = run(pipeline(command; stdin = IOBuffer(input), stdout = output, stderr = errors));

        # the end of the input ends the server -
        @test process.exitcode == 0

        # one line for each request that has an id, and every line is a JSON-RPC message -
        lines = split(strip(String(take!(output))), "\n");
        @test length(lines) == 4
        answers = [JSON.parse(line) for line ∈ lines];
        @test [answer["id"] for answer ∈ answers] == [1, 2, 3, 4]
        @test answers[1]["result"]["serverInfo"]["name"] == "bluesky"
        @test length(answers[2]["result"]["tools"]) == 15
        @test answers[3]["result"]["isError"] == false
        @test answers[3]["result"]["structuredContent"]["count"] == 2

        # search_posts needs sign-in, and the server found no credentials file: an error before any request -
        @test answers[4]["result"]["isError"] == true
        @test occursin("needs a signed-in Bluesky account", answers[4]["result"]["content"][1]["text"]) == true
        line = "bluesky-mcp: the server found no file $(no_file). The tools that need sign-in answer with an error.";
        @test occursin(line, String(take!(errors))) == true
    end

    @testset "the registration files name the start command of the server" begin
        root = joinpath(@__DIR__, "..");
        start = ["--startup-file=no", "--project=.", "bluesky-mcp/server.jl"];
        variables = ["BLUESKY_MCP_CREDENTIALS", "BLUESKY_MCP_DOWNLOADS"];

        # Claude Code reads .mcp.json -
        registration = JSON.parsefile(joinpath(root, ".mcp.json"));
        @test registration["mcpServers"]["bluesky"]["command"] == "julia"
        @test registration["mcpServers"]["bluesky"]["args"] == start
        @test sort(collect(keys(registration["mcpServers"]["bluesky"]["env"]))) == variables

        # Codex reads .codex/config.toml -
        registration = TOML.parsefile(joinpath(root, ".codex", "config.toml"));
        @test registration["mcp_servers"]["bluesky"]["command"] == "julia"
        @test registration["mcp_servers"]["bluesky"]["args"] == start
        @test registration["mcp_servers"]["bluesky"]["startup_timeout_sec"] >= 60
        @test registration["mcp_servers"]["bluesky"]["tool_timeout_sec"] == 300
        @test sort(registration["mcp_servers"]["bluesky"]["env_vars"]) == variables

        # Git ignores the downloaded files -
        @test ("bluesky-mcp/downloads/" in readlines(joinpath(root, ".gitignore"))) == true
    end
end
