# =============================================================================
# Bluesky MCP server: the tools that read trends
# =============================================================================
# The handlers of the tools that read the trends and the trending topics of
# Bluesky, followed by _add_trends_tools!(...), which lists each tool's name,
# description, input schema, and handler. Each tool reads one endpoint, and its
# arguments are the fields of that endpoint, first_row, and columns.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# get_trends: the current trends, with every column -
function _get_trends(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "UnspeccedGetTrends", "trends");
end

# get_trending_topics: the trending topics, with every column -
function _get_trending_topics(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "UnspeccedGetTrendingTopics", "trends");
end

# Add the trend tools to the list of tools -
function _add_trends_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    push!(tools, _endpoint_tool(endpoints, "get_trends",
        "Read the current trends on Bluesky. Returns one row per trend: its name, its link, the time it " *
        "started, the number of posts, its status, its category, and accounts that post about it. Bluesky " *
        "marks this method as unspecced, so Bluesky may change it without notice.",
        "UnspeccedGetTrends", _get_trends));

    push!(tools, _endpoint_tool(endpoints, "get_trending_topics",
        "Read the trending topics of Bluesky. Returns one row per topic: the column group holds topics for a " *
        "trending topic and suggested for a topic that Bluesky suggests, then the topic, its name, its " *
        "description, and its link. Bluesky marks this method as unspecced, so Bluesky may change it without " *
        "notice.",
        "UnspeccedGetTrendingTopics", _get_trending_topics));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
