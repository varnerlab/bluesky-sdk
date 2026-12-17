# =============================================================================
# Bluesky MCP server: the catalog of tools
# =============================================================================
# The tools are in src/catalog/, one file for each area of Bluesky. This file
# holds the instructions of the server and build_bluesky_server(...), which
# collects the tools of every file.
# =============================================================================

# the instructions that the server sends to the host, which can pass them to its language model -
const SERVER_INSTRUCTIONS = """
Tools for Bluesky, a social network whose posts, accounts, and follows are public. The server reads Bluesky. It
changes nothing.""";

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    build_bluesky_server(configuration::Dict{String,Any}) -> MyMCPServerModel

Build the Bluesky server: its identity, its instructions, and its tools.

### Arguments
- `configuration::Dict{String,Any}`: the configuration from `server_configuration(...)`.

### Returns
- `MyMCPServerModel`: the server, ready for `serve(...)`.
"""
function build_bluesky_server(configuration::Dict{String,Any})::MyMCPServerModel

    # collect the tools of each area -
    tools = Array{MyMCPToolModel,1}();

    # build the server -
    server = build(MyMCPServerModel, (name = "bluesky", version = "0.1.0", instructions = SERVER_INSTRUCTIONS,
        tools = tools, configuration = configuration));
    return server;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
