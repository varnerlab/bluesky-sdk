module BlueskyMCP

    # load external packages -
    import BlueskySDK # the Bluesky SDK: one endpoint model for each endpoint, and api(...) for the calls
    import JSON # read and write JSON text: the MCP messages
    import Dates # the time in the name of a downloaded file, and the times of a result
    import DataFrames # the Bluesky SDK returns each table as a DataFrame

    # what do we want to export?
    export MyMCPToolModel, MyMCPServerModel
    export server_configuration, downloads_path, credentials_path, server_client
    export process_message, serve, build_bluesky_server

    # load my codes. The Bluesky calls go through the BlueskySDK package -
    include("Types.jl")     # the MCP tool and server models
    include("Factory.jl")   # build(...) for tools and servers
    include("Utility.jl")   # the configuration, the credentials, the tables that the server keeps, and the CSV file
    include("Tools.jl")     # what every tool needs: the arguments, the input schema, and the rows of a result
    include("Endpoints.jl") # the list of the endpoints, read from the SDK, and the step from JSON arguments to an endpoint model
    include("Calls.jl")     # how every tool calls Bluesky: one block of the table of an endpoint, and the cursor of the next page
    include(joinpath("catalog", "Posts.jl"))    # the tools that search and read posts
    include(joinpath("catalog", "Accounts.jl")) # the tools that read profiles, search accounts, and list followers and follows
    include(joinpath("catalog", "Trends.jl"))   # the tools that read the trends of Bluesky
    include(joinpath("catalog", "General.jl"))  # the tools that reach every endpoint, and the download tool
    include("Catalog.jl")   # the instructions of the server, and build_bluesky_server(...), which collects the tools
    include("Server.jl")    # the MCP server: process one message, and the server loop
end
