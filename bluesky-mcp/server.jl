# =============================================================================
# Bluesky MCP server: the program that a host starts
# =============================================================================
# A host, e.g., Claude Code or the Codex command-line tool, starts this file as
# a subprocess, e.g.,
#
#   julia --startup-file=no --project=. bluesky-mcp/server.jl
#
# and then talks to it over the standard input and output of the subprocess.
# The standard output is reserved for MCP messages. Julia, Pkg, and the server
# write their own messages, e.g., "Activating project ...", to the standard
# error stream.
# =============================================================================

# activate the environment of the repository, and load the server code -
include(joinpath(@__DIR__, "Include.jl"));

# one client for the whole server, so that one sign-in and one pacing clock hold across tool calls. The client
# reads config/credentials.toml, or the file that BLUESKY_MCP_CREDENTIALS names. Without a usable file the server
# still runs, and a tool that needs sign-in answers with an error that says why -
(client, sign_in_problem) = server_client(credentials_path(BLUESKY_MCP_ROOT));
if (isnothing(sign_in_problem) == false)
    println(stderr, "bluesky-mcp: $(sign_in_problem). The tools that need sign-in answer with an error.");
end

# the download_data tool writes its CSV files to bluesky-mcp/downloads, or to the folder that BLUESKY_MCP_DOWNLOADS
# names -
configuration = server_configuration(client; downloads = downloads_path(BLUESKY_MCP_ROOT),
    sign_in_problem = sign_in_problem);

# build the server, and run its loop until the client closes the connection -
server = build_bluesky_server(configuration);
serve(server; input = stdin, output = stdout);
