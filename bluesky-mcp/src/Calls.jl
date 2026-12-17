# =============================================================================
# Bluesky MCP server: how every tool calls Bluesky
# =============================================================================
# Every tool reads Bluesky in the same way: the tool builds an endpoint model,
# the server asks the SDK for the table of the endpoint, unless the server
# already keeps that table from an earlier call, and the tool returns one block
# of the rows, with the cursor of the next page.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# Check that the server can call an endpoint before it asks Bluesky. An endpoint at the account's host needs a
# signed-in account, and a server that could not read the credentials file says why, and how to fix it -
function _check_sign_in(configuration::AbstractDict, model::BlueskySDK.AbstractBlueskyEndpointModel)::Nothing

    problem = get(configuration, "sign_in_problem", nothing);
    if (isnothing(problem) == true)
        return nothing;
    end
    if (BlueskySDK._host_kind(typeof(model)) == :account)
        throw(ArgumentError("The endpoint $(_endpoint_name(typeof(model))) needs a signed-in Bluesky account, and " *
            "$(problem). Copy config/credentials-template.toml to config/credentials.toml, fill in the handle and " *
            "the app password of the account, and start the server again."));
    end
    return nothing;
end

# One text of a link card, or missing when the card does not hold the text -
function _card_text(card::AbstractDict, name::String)::Union{Missing,String}

    value = get(card, name, nothing);
    if (isa(value, AbstractString) == true)
        return String(value);
    end
    return missing;
end

# The address and the title of the link card of a post's embed, or missing for both. The card is read by its
# shape, not by its type, so the view that Bluesky shows and the record that the author wrote are read alike:
# the card is embed["external"], or embed["media"]["external"] for a quote post with a link card -
function _link_card(embed)::Tuple{Union{Missing,String},Union{Missing,String}}

    if (isa(embed, AbstractDict) == false)
        return (missing, missing);
    end

    # a link card, or a quote post whose media is a link card -
    card = get(embed, "external", nothing);
    if (isa(card, AbstractDict) == false)
        media = get(embed, "media", nothing);
        if (isa(media, AbstractDict) == true)
            card = get(media, "external", nothing);
        end
    end
    if (isa(card, AbstractDict) == false)
        return (missing, missing);
    end
    return (_card_text(card, "uri"), _card_text(card, "title"));
end

# Add the columns link_uri and link_title to a table of posts: the address and the title of each post's link
# card. A post that shares a news article holds the article's address and headline in its card. The card comes
# from the embed that Bluesky shows, or from the embed of the record when the first holds no card. A table without
# an embed column, e.g., a table of accounts, is left as it is -
function _link_columns!(table::DataFrames.DataFrame)::DataFrames.DataFrame

    columns = names(table);
    if (("embed" in columns) == false)
        return table;
    end
    has_record_embed = ("record_embed" in columns);

    # the card of each post -
    uris = Array{Union{Missing,String},1}();
    titles = Array{Union{Missing,String},1}();
    for i ∈ 1:DataFrames.nrow(table)
        (uri, title) = _link_card(table[i, "embed"]);
        if (ismissing(uri) == true && ismissing(title) == true && has_record_embed == true)
            (uri, title) = _link_card(table[i, "record_embed"]);
        end
        push!(uris, uri);
        push!(titles, title);
    end

    table[!, "link_uri"] = uris;
    table[!, "link_title"] = titles;
    return table;
end

# The table of an endpoint. The server keeps the tables of its last calls, each under the address of the request,
# the fields of the endpoint model, and the number of pages, so the next block of a page, and a download that
# follows a read, ask Bluesky for nothing -
function _table(configuration::AbstractDict, model::BlueskySDK.AbstractBlueskyEndpointModel;
    max_pages::Int64 = 1)::DataFrames.DataFrame

    # an endpoint that needs sign-in fails here, before any request, when the server has no credentials -
    _check_sign_in(configuration, model);

    client = _client(configuration);
    key = _table_key(client, model, max_pages);
    table = _kept_table(configuration, key);
    if (isnothing(table) == true)
        table = BlueskySDK.api(client, model; max_pages = max_pages);
        _link_columns!(table);
        _keep_table!(configuration, key, table);
    end
    return table;
end

# The cursor of the page after the table, from the metadata of the table, or nothing at the last page -
function _next_cursor(table::DataFrames.DataFrame)::Union{Nothing,String}

    if (("next_cursor" in DataFrames.metadatakeys(table)) == false)
        return nothing;
    end
    value = DataFrames.metadata(table, "next_cursor");
    if (isa(value, AbstractString) == true)
        return String(value);
    end
    return nothing;
end

# Call an endpoint, and return one block of its table, with the columns that the call asks for, or the default
# columns of the tool. The result also holds the cursor of the next page, the other values of the page, e.g.,
# hitsTotal, and, when the block ends the page, what to call for the next page. A profile is one object, so its
# table has one row that shows every value of the page, and the result shows each of those values once, in the
# row. A value of the page that the row does not show stays in the metadata, e.g., the uri of the quoted post in a
# page of get_quotes. The read_endpoint tool takes the cursor inside its arguments object, so
# cursor_in_arguments = true puts the cursor there in the advice of the next page -
function _read_table(configuration::AbstractDict, model::BlueskySDK.AbstractBlueskyEndpointModel, key::String,
    first_row::Int64, arguments::AbstractDict;
    default_columns::Union{Nothing,Array{String,1}} = nothing, cursor_in_arguments::Bool = false)::Dict{String,Any}

    table = _table(configuration, model);
    columns = _columns_argument(arguments, names(table); default = default_columns);
    result = _block(table, key, first_row; columns = columns);

    # the other values of the page, without a value that the only row of the table shows in its column of the
    # same name -
    table_columns = names(table);
    metadata = Dict{String,Any}();
    for name ∈ DataFrames.metadatakeys(table)
        value = _json_value(DataFrames.metadata(table, name));
        shown_in_row = false;
        if (DataFrames.nrow(table) == 1 && (name in table_columns) == true)
            shown_in_row = (_json_value(table[1, name]) == value);
        end
        if (name != "next_cursor" && shown_in_row == false)
            metadata[name] = value;
        end
    end
    result["metadata"] = metadata;

    # the cursor of the next page. A block that ends the page says how to read the next page. The next page
    # starts at its own first row, so the call leaves out first_row -
    next_cursor = _next_cursor(table);
    result["next_cursor"] = next_cursor;
    if (result["truncated"] == false && isnothing(next_cursor) == false)
        if (cursor_in_arguments == true)
            result["advice"] = "This block ends the page that Bluesky returned. For the next page, call the tool " *
                "again with the same endpoint and columns, without first_row, and with \"cursor\": " *
                "\"$(next_cursor)\" in arguments.";
        else
            result["advice"] = "This block ends the page that Bluesky returned. For the next page, call the tool " *
                "again with the same arguments, without first_row, and with cursor = \"$(next_cursor)\".";
        end
    end
    return result;
end

# Run a tool that reads one endpoint. The arguments of the tool are the fields of the endpoint, first_row, the
# row where the block starts, and columns, the columns of the rows -
function _endpoint_read(arguments::AbstractDict, configuration::AbstractDict, endpoint::String, key::String;
    default_columns::Union{Nothing,Array{String,1}} = nothing)::Dict{String,Any}

    entry = _find_endpoint(configuration, endpoint);

    # first_row and columns are arguments of the server. Every other argument is a field of the endpoint -
    first_row = _first_row_argument(arguments);
    fields = Dict{String,Any}();
    for (name, value) ∈ arguments
        if (name != "first_row" && name != "columns")
            fields[name] = value;
        end
    end

    model = _endpoint_model(entry, fields);
    return _read_table(configuration, model, key, first_row, arguments; default_columns = default_columns);
end

# Build a tool that reads one endpoint. The input schema of the tool lists the fields of the endpoint, with the
# descriptions from the SDK, first_row, and columns -
function _endpoint_tool(endpoints::AbstractDict, name::String, description::String, endpoint::String,
    handler::Function)::MyMCPToolModel

    (properties, required) = _endpoint_properties(endpoints[endpoint]);
    properties["first_row"] = _first_row_property();
    properties["columns"] = _columns_property();
    return build(MyMCPToolModel, (name = name, description = description,
        inputschema = _input_schema(properties, required), handler = handler));
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
