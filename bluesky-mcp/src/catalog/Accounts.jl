# =============================================================================
# Bluesky MCP server: the tools that read accounts
# =============================================================================
# The handlers of the tools that read profiles, search accounts, and list the
# followers and the follows of an account, followed by _add_accounts_tools!(...),
# which lists each tool's name, description, input schema, and handler. Each
# tool reads one endpoint, and its arguments are the fields of that endpoint,
# first_row, and columns.
# =============================================================================

# the default columns of a list of accounts. A list of accounts holds no counts of followers, follows, or posts,
# which get_profile reads -
const ACCOUNT_TOOL_COLUMNS = ["did", "handle", "displayName", "description", "createdAt"];

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# get_profile: the profile of one account, with every column -
function _get_profile(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "ActorGetProfile", "accounts");
end

# search_accounts: the accounts that match a search -
function _search_accounts(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "ActorSearchActors", "accounts";
        default_columns = ACCOUNT_TOOL_COLUMNS);
end

# get_followers: the accounts that follow one account -
function _get_followers(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "GraphGetFollowers", "accounts";
        default_columns = ACCOUNT_TOOL_COLUMNS);
end

# get_follows: the accounts that one account follows -
function _get_follows(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "GraphGetFollows", "accounts";
        default_columns = ACCOUNT_TOOL_COLUMNS);
end

# Add the account tools to the list of tools -
function _add_accounts_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    # what each row of a list of accounts holds -
    account_row = "the DID, the handle, the display name, the description, and the time the account was made. " *
        "A row of a list holds no counts of followers, follows, or posts: get_profile reads them";

    push!(tools, _endpoint_tool(endpoints, "get_profile",
        "Read the profile of one account, named by its handle or its DID (actor). Returns one row with every " *
        "column, among them the counts of followers, follows, and posts, the time the account was made, and " *
        "its pinned post.",
        "ActorGetProfile", _get_profile));

    push!(tools, _endpoint_tool(endpoints, "search_accounts",
        "Search the accounts of Bluesky by handle, name, and description (q), e.g., to find the account of a " *
        "news outlet. Returns one row per account: $(account_row).",
        "ActorSearchActors", _search_accounts));

    push!(tools, _endpoint_tool(endpoints, "get_followers",
        "List the accounts that follow one account, named by its handle or its DID (actor). Returns one row " *
        "per account: $(account_row).",
        "GraphGetFollowers", _get_followers));

    push!(tools, _endpoint_tool(endpoints, "get_follows",
        "List the accounts that one account follows, named by its handle or its DID (actor). Returns one row " *
        "per account: $(account_row).",
        "GraphGetFollows", _get_follows));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
