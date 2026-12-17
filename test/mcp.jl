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
        @test rows[1]["when"] == "2026-12-12T20:15:00"
        @test JSON.parse(JSON.json(rows))[2]["name"] == "b"
    end
end
