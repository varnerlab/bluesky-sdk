# =============================================================================
# Bluesky MCP server: the tools that reach every endpoint, and the download tool
# =============================================================================
# The handlers of list_endpoints, describe_endpoint, read_endpoint, and
# download_data, followed by _add_general_tools!(...), which lists each tool's
# name, description, input schema, and handler.
# =============================================================================

# the rows of a downloaded table that the result of download_data shows, and the characters of a text value
# that those rows show. A row of a table of posts holds values of thousands of characters -
const DOWNLOAD_FIRST_ROWS = 5;
const DOWNLOAD_VALUE_CHARACTERS = 200;

# the most pages that one download reads -
const DOWNLOAD_MAX_PAGES = 100;

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# The areas that hold at least one endpoint of the registry, in the order of ENDPOINT_AREAS, each with what its
# endpoints read. An area whose every method is private, e.g., notification, is left out -
function _areas(endpoints::AbstractDict)::Array{Tuple{String,String},1}

    areas = Array{Tuple{String,String},1}();
    for (area, abstract_type, reads) ∈ ENDPOINT_AREAS
        for (name, entry) ∈ endpoints
            if (entry["area"] == area)
                push!(areas, (area, reads));
                break;
            end
        end
    end
    return areas;
end

# The names of the areas that hold at least one endpoint -
function _area_names(endpoints::AbstractDict)::Array{String,1}

    area_names = Array{String,1}();
    for (area, reads) ∈ _areas(endpoints)
        push!(area_names, area);
    end
    return area_names;
end

# The rows of a table with each long value cut to its first DOWNLOAD_VALUE_CHARACTERS characters, followed by
# the mark "…". A value that is a list or an object is long when its JSON text is long, and the cut is made in
# that text -
function _short_rows(rows::Array{Dict{String,Any},1})::Array{Dict{String,Any},1}

    short_rows = Array{Dict{String,Any},1}();
    for row ∈ rows
        short_row = Dict{String,Any}();
        for (column, value) ∈ row
            text = "";
            if (isa(value, AbstractString) == true)
                text = value;
            elseif (isa(value, AbstractVector) == true || isa(value, AbstractDict) == true)
                text = JSON.json(value);
            end
            if (length(text) > DOWNLOAD_VALUE_CHARACTERS)
                short_row[column] = first(text, DOWNLOAD_VALUE_CHARACTERS) * "…";
            else
                short_row[column] = value;
            end
        end
        push!(short_rows, short_row);
    end
    return short_rows;
end

# list_endpoints: the endpoints of the SDK, with an optional filter -
function _list_endpoints(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    endpoints = configuration["endpoints"];
    _check_argument_names(arguments, ["area", "contains", "first_row"]);
    area = _choice_argument(arguments, "area", _area_names(endpoints));
    contains = _text_argument(arguments, "contains");
    first_row = _first_row_argument(arguments);

    # one row for each endpoint that passes the filter, sorted by name -
    rows = Array{Dict{String,Any},1}();
    for name ∈ sort(collect(keys(endpoints)))
        entry = endpoints[name];
        if (isnothing(area) == false && entry["area"] != area)
            continue;
        end
        if (isnothing(contains) == false)
            text = lowercase("$(entry["name"]) $(entry["method"]) $(entry["summary"])");
            if (occursin(lowercase(contains), text) == false)
                continue;
            end
        end
        push!(rows, _endpoint_row(entry));
    end
    return _block(rows, "endpoints", first_row);
end

# describe_endpoint: one endpoint, with each of its arguments -
function _describe_endpoint(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    _check_argument_names(arguments, ["endpoint"]);
    entry = _find_endpoint(configuration, _text_argument(arguments, "endpoint"; required = true));

    # the endpoint, and the tool that calls it -
    result = _endpoint_row(entry);
    result["call_with"] = "read_endpoint";

    # each argument: its name, its JSON type, whether it is required, and what it means -
    described = Array{Dict{String,Any},1}();
    for field ∈ entry["fields"]
        argument = copy(field["schema"]);
        argument["name"] = field["name"];
        argument["required"] = field["required"];
        argument["description"] = field["description"];
        push!(described, argument);
    end
    result["arguments"] = described;
    return result;
end

# read_endpoint: call any endpoint, and return one block of its table -
function _read_endpoint(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    _check_argument_names(arguments, ["endpoint", "arguments", "first_row", "columns"]);
    entry = _find_endpoint(configuration, _text_argument(arguments, "endpoint"; required = true));
    first_row = _first_row_argument(arguments);
    model = _endpoint_model(entry, _object_argument(arguments, "arguments"));

    result = _read_table(configuration, model, "rows", first_row, arguments; cursor_in_arguments = true);
    result["endpoint"] = entry["name"];
    return result;
end

# download_data: call any endpoint, and save the rows of its pages to a CSV file in the downloads folder -
function _download_data(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    _check_argument_names(arguments, ["endpoint", "arguments", "file_name", "max_pages"]);
    entry = _find_endpoint(configuration, _text_argument(arguments, "endpoint"; required = true));
    file_name = _text_argument(arguments, "file_name"; default = lowercase(entry["name"]));
    max_pages = _integer_argument(arguments, "max_pages", 1, DOWNLOAD_MAX_PAGES; default = 1);
    model = _endpoint_model(entry, _object_argument(arguments, "arguments"));

    # read the table, and save it. The name of the file cannot point out of the downloads folder -
    df = _table(configuration, model; max_pages = max_pages);
    (path, file) = _new_file(configuration["downloads"], file_name, "csv");
    try
        _write_csv(file, df);
    finally
        close(file);
    end

    # the file, a short look at the table, and the cursor of the page after the last page read -
    result = Dict{String,Any}();
    result["endpoint"] = entry["name"];
    result["path"] = path;
    result["rows"] = DataFrames.nrow(df);
    result["columns"] = names(df);
    result["first_rows"] = _short_rows(_rows(df, 1, min(DOWNLOAD_FIRST_ROWS, DataFrames.nrow(df)), names(df)));
    result["next_cursor"] = _next_cursor(df);
    return result;
end

# Add the general tools to the list of tools -
function _add_general_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    # the areas, each with what its endpoints read -
    glosses = Array{String,1}();
    for (area, reads) ∈ _areas(endpoints)
        push!(glosses, "$(area) ($(reads))");
    end

    properties = Dict{String,Any}();
    properties["area"] = _property("string", "Keep the endpoints of one area: $(join(glosses, ", ")).",
        allowed = _area_names(endpoints));
    properties["contains"] = _property("string", "Keep the endpoints whose name, method, or summary holds this " *
        "text, e.g., trend.");
    properties["first_row"] = _first_row_property();
    push!(tools, build(MyMCPToolModel, (name = "list_endpoints",
        description = "List the Bluesky endpoints that this server can call: the name, the method, and the area " *
            "of each, what it returns, and whether it needs the signed-in account (sign_in). Every read endpoint " *
            "of the Bluesky SDK is on the list, except those that read the account's private settings and lists. " *
            "Call an endpoint with read_endpoint.",
        inputschema = _input_schema(properties, String[]), handler = _list_endpoints)));

    properties = Dict{String,Any}();
    properties["endpoint"] = _property("string", "The name of the endpoint, from list_endpoints, e.g., " *
        "FeedSearchPosts. The name of its method, e.g., app.bsky.feed.searchPosts, works too.");
    push!(tools, build(MyMCPToolModel, (name = "describe_endpoint",
        description = "Describe one Bluesky endpoint: what it returns, whether it needs the signed-in account, " *
            "and the name, the type, and the meaning of each of its arguments. The description says which " *
            "arguments are required. Call describe_endpoint before read_endpoint or download_data.",
        inputschema = _input_schema(properties, ["endpoint"]), handler = _describe_endpoint)));

    properties = Dict{String,Any}();
    properties["endpoint"] = _property("string", "The name of an endpoint, from list_endpoints, e.g., FeedGetAuthorFeed.");
    properties["arguments"] = _property("object", "The arguments of the endpoint, as describe_endpoint lists them, " *
        "e.g., {\"actor\": \"bsky.app\", \"limit\": 50}.");
    properties["first_row"] = _first_row_property();
    properties["columns"] = _columns_property();
    push!(tools, build(MyMCPToolModel, (name = "read_endpoint",
        description = "Call any Bluesky endpoint, and return the rows of its table, with every column unless " *
            "columns names some. Bluesky returns a list in pages: the result holds next_cursor, which the " *
            "cursor argument of the endpoint takes for the next page. A long page comes in blocks of at most " *
            "300 rows: the next block of the same call asks Bluesky for nothing.",
        inputschema = _input_schema(properties, ["endpoint"]), handler = _read_endpoint)));

    properties = Dict{String,Any}();
    properties["endpoint"] = _property("string", "The name of an endpoint, from list_endpoints, e.g., FeedSearchPosts.");
    properties["arguments"] = _property("object", "The arguments of the endpoint, as describe_endpoint lists them, " *
        "e.g., {\"q\": \"inflation\", \"since\": \"2026-12-08\", \"limit\": 100}.");
    properties["file_name"] = _property("string", "The start of the name of the file. The server adds the time and " *
        ".csv. The default is the name of the endpoint.");
    properties["max_pages"] = _property("integer", "The most pages of the list to read and save, from 1 to " *
        "$(DOWNLOAD_MAX_PAGES). The default is 1.");
    push!(tools, build(MyMCPToolModel, (name = "download_data",
        description = "Call any Bluesky endpoint, read up to max_pages pages of its list, and save every row, " *
            "with every column, to a CSV file on the computer of the server. Returns the path of the file, the " *
            "number of rows, the columns, the first 5 rows, with each value cut to 200 characters, and " *
            "next_cursor, the cursor of the page after the last page read. A list or an object in the file is " *
            "its JSON text.",
        inputschema = _input_schema(properties, ["endpoint"]), handler = _download_data)));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
