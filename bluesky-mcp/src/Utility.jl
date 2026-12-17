# =============================================================================
# Bluesky MCP server: the configuration, the tables that the server keeps, and the files
# =============================================================================
# The functions that build the configuration of the server, keep the tables of
# the last requests, so that the next block of a long table needs no second
# request to Bluesky, turn an error into the text of a tool error, and write a
# table to a CSV file.
# =============================================================================

# the server keeps the tables of its last requests: this many tables, each for this many seconds. The next block
# of a page comes from the kept table, so the blocks of one page come from one answer of Bluesky -
const MAX_KEPT_TABLES = 8;
const KEPT_TABLE_SECONDS = 900.0;

# the CSV text that download_data collects in memory before it writes the text to the file -
const CSV_WRITE_BYTES = 1_000_000;

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# Reduce the name of a file to letters, digits, the hyphen, and the underscore. Any other character becomes an
# underscore, so the name cannot point to another folder -
function _safe_file_name(name::String)::String

    safe = replace(name, r"[^A-Za-z0-9_-]" => "_");
    if (isempty(safe) == true)
        safe = "file";
    end
    return safe;
end

# Make a new file at a path, open for writing, or return nothing when the path is taken. The file is made in one
# step that fails when a file or a link is already at the path, so two servers that pick the same name in the
# same second do not write to one file, and a link at the path does not send the rows to another place -
function _open_new_file(path::String)::Union{Nothing,IO}

    flags = Base.Filesystem.JL_O_WRONLY | Base.Filesystem.JL_O_CREAT | Base.Filesystem.JL_O_EXCL;
    try
        return Base.Filesystem.open(path, flags, 0o644);
    catch exception
        if (isa(exception, Base.IOError) == true && exception.code == Base.UV_EEXIST)
            return nothing;
        end
        rethrow();
    end
end

# A new file in a folder, open for writing: its path and the file. The name of the file is the name, the time
# now, and the extension, e.g., searchposts-20261212-153000.csv. The folder is made when it is absent. A name that is
# taken gets a number added, so a file is never overwritten -
function _new_file(folder::String, name::String, extension::String)::Tuple{String,IO}

    # the folder itself must not be a link to another place -
    if (islink(folder) == true)
        throw(ArgumentError("the folder $(folder) is a link to another folder. Name a real folder."));
    end
    mkpath(folder);

    # the first free path -
    stamp = Dates.format(Dates.now(), "yyyymmdd-HHMMSS");
    base = "$(_safe_file_name(name))-$(stamp)";
    path = joinpath(folder, "$(base).$(extension)");
    file = _open_new_file(path);
    counter = 1;
    while (isnothing(file) == true)
        counter = counter + 1;
        path = joinpath(folder, "$(base)-$(counter).$(extension)");
        file = _open_new_file(path);
    end
    return (path, file);
end

# One value of a table as a CSV field. A missing value is an empty field. A list or an object, e.g., the labels of
# an account, is its JSON text, which another program can read. A time ends with Z, which marks UTC. A field that
# holds a comma, a double quote, or a line break goes inside double quotes, with each double quote written twice -
function _csv_field(value)::String

    if (ismissing(value) == true || isnothing(value) == true)
        return "";
    end
    text = "";
    if (isa(value, AbstractDict) == true || isa(value, AbstractVector) == true)
        text = JSON.json(value);
    elseif (isa(value, Dates.DateTime) == true)
        text = _time_text(value);
    else
        text = string(value);
    end
    if (occursin(',', text) == true || occursin('"', text) == true || occursin('\n', text) == true ||
        occursin('\r', text) == true)
        return "\"" * replace(text, "\"" => "\"\"") * "\"";
    end
    return text;
end

# Write a table to an open file as CSV: one line of column names, and one line for each row. The lines are
# collected in memory and written about a megabyte at a time -
function _write_csv(file::IO, df::DataFrames.DataFrame)::Nothing

    columns = names(df);
    buffer = IOBuffer();

    # the line of column names -
    fields = Array{String,1}();
    for column ∈ columns
        push!(fields, _csv_field(column));
    end
    println(buffer, join(fields, ","));

    # one line for each row -
    for i ∈ 1:DataFrames.nrow(df)
        fields = Array{String,1}();
        for column ∈ columns
            push!(fields, _csv_field(df[i, column]));
        end
        println(buffer, join(fields, ","));
        if (position(buffer) >= CSV_WRITE_BYTES)
            write(file, take!(buffer));
        end
    end
    write(file, take!(buffer));
    return nothing;
end

# What the server keeps a table under: the address of the request, the type of the endpoint model, the value of
# each field of the model, and the number of pages. A call that reads two pages has a longer table than a call
# with the same address that reads one page -
function _table_key(client::BlueskySDK.BlueskyClient, model::BlueskySDK.AbstractBlueskyEndpointModel,
    max_pages::Int64)::String

    parts = Array{String,1}();
    for name ∈ fieldnames(typeof(model))
        push!(parts, "$(name)=$(repr(getfield(model, name)))");
    end
    return "$(BlueskySDK.url(client, model)) $(nameof(typeof(model)))($(join(parts, ", "))) pages=$(max_pages)";
end

# The table that the server keeps under a key, or nothing when the server keeps no table under the key, or keeps
# one that was made more than seconds ago. A table that is read moves to the end of the list, so that it is the
# last of the kept tables to go. The table keeps the time it was made -
function _kept_table(configuration::AbstractDict, key::String;
    seconds::Float64 = KEPT_TABLE_SECONDS)::Union{Nothing,DataFrames.DataFrame}

    tables = configuration["tables"];
    for i ∈ eachindex(tables)
        (kept_key, kept_time, table) = tables[i];
        if (kept_key == key)
            deleteat!(tables, i);
            if (time() - kept_time > seconds)
                return nothing;
            end
            push!(tables, (kept_key, kept_time, table));
            return table;
        end
    end
    return nothing;
end

# Keep a table under a key. The table goes to the end of the list, and the first table of the list goes when the
# list holds more than MAX_KEPT_TABLES tables -
function _keep_table!(configuration::AbstractDict, key::String, table::DataFrames.DataFrame)::Nothing

    tables = configuration["tables"];
    for i ∈ eachindex(tables)
        if (tables[i][1] == key)
            deleteat!(tables, i);
            break;
        end
    end
    push!(tables, (key, time(), table));
    while (length(tables) > MAX_KEPT_TABLES)
        popfirst!(tables);
    end
    return nothing;
end

# The text of a tool error. Bluesky limits the requests of one computer, and answers a request over the limit
# with HTTP 429: the text says what to do. Any other error is its own message, without the app password and the
# tokens of the client, and without any text that has the form of a token, because an error can quote a part of
# an answer from Bluesky -
function _error_text(exception, configuration::AbstractDict)::String

    if (isa(exception, BlueskySDK.BlueskyError) == true && exception.status == 429)
        return "Bluesky is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes.";
    end
    secrets = BlueskySDK._secrets(_client(configuration));
    return BlueskySDK._redact(sprint(showerror, exception), secrets);
end

# The JSON text of a tool result, without the app password and the tokens of the client. A result is data from
# Bluesky, so only those three values are taken out: a cursor or a post can hold text that has the form of a token -
function _result_text(data, configuration::AbstractDict)::String

    text = JSON.json(data);
    for secret ∈ BlueskySDK._secrets(_client(configuration))
        text = replace(text, secret => "[redacted]");
    end
    return text;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    credentials_path(root::String) -> String

The credentials file of the server: the file that the environment variable `BLUESKY_MCP_CREDENTIALS` names, or
`config/credentials.toml` in the repository, the folder above `root`, when the variable is not set or is empty.

### Arguments
- `root::String`: the folder of the server, `bluesky-mcp` in the repository.

### Returns
- `String`: the path of the credentials file. The file need not exist.
"""
function credentials_path(root::String)::String

    path = get(ENV, "BLUESKY_MCP_CREDENTIALS", "");
    if (isempty(path) == true)
        return normpath(joinpath(root, "..", "config", "credentials.toml"));
    end
    return path;
end

"""
    server_client(path::String) -> Tuple{BlueskySDK.BlueskyClient,Union{Nothing,String}}

The client of the server, read from the credentials file at `path` with `BlueskySDK.load_client(...)`, and why
the client cannot sign in. A server without a usable file still runs: its client reads the public endpoints, and
a call to an endpoint that needs sign-in returns an error that holds the reason.

### Arguments
- `path::String`: the path of the credentials file, from `credentials_path(...)`.

### Returns
- `Tuple{BlueskySDK.BlueskyClient,Union{Nothing,String}}`: the client and `nothing` when the file loads; a client
  without credentials and `"the server found no file <path>"` when the file is missing; and a client without
  credentials and `"the server could not read <path>: <message>"` when `load_client(...)` refuses the file, or
  when the server cannot look for the file, e.g., in a folder that the server cannot open. The messages of
  `load_client(...)` never quote the file, so the reason holds no secret.
"""
function server_client(path::String)::Tuple{BlueskySDK.BlueskyClient,Union{Nothing,String}}

    # no file: a client without credentials. A file that load_client refuses, or a path that the server cannot
    # look in: a client without credentials, and the message without its last period -
    try
        if (isfile(path) == false)
            return (BlueskySDK.BlueskyClient(), "the server found no file $(path)");
        end
        return (BlueskySDK.load_client(path), nothing);
    catch exception
        message = sprint(showerror, exception);
        if (isa(exception, ArgumentError) == true)
            message = exception.msg;
        end
        return (BlueskySDK.BlueskyClient(), "the server could not read $(path): $(rstrip(message, '.'))");
    end
end

"""
    downloads_path(root::String) -> String

The folder where the `download_data` tool writes its CSV files: the folder that the environment variable
`BLUESKY_MCP_DOWNLOADS` names, or the `downloads` folder under `root` when the variable is not set or is empty.

### Arguments
- `root::String`: the folder of the server, `bluesky-mcp` in the repository.

### Returns
- `String`: the path of the downloads folder. The folder is made at the first download.
"""
function downloads_path(root::String)::String

    folder = get(ENV, "BLUESKY_MCP_DOWNLOADS", "");
    if (isempty(folder) == true)
        return joinpath(root, "downloads");
    end
    return folder;
end

"""
    server_configuration(client::BlueskySDK.BlueskyClient; downloads::String,
        sign_in_problem::Union{Nothing,String} = nothing) -> Dict{String,Any}

Build the configuration of the server: the settings that the tool handlers need. The server passes the
configuration to each handler, and never sends the configuration to a client.

### Arguments
- `client::BlueskySDK.BlueskyClient`: the client that makes every request of the server. One client for the whole
  server keeps one sign-in and one pacing clock across tool calls.
- `downloads::String`: the folder where `download_data` writes its CSV files. The folder is made at the first download.
- `sign_in_problem::Union{Nothing,String}`: why the client cannot sign in, e.g.
  `"the server found no file config/credentials.toml"`, or `nothing` when the server read the credentials file. A
  call to an endpoint that needs sign-in returns an error that holds this text.

### Returns
- `Dict{String,Any}`: the configuration, with the keys `"client"`, `"downloads"`, `"tables"`, the tables of the
  last requests, and `"sign_in_problem"`. The `build_bluesky_server(...)` function adds the key `"endpoints"`.
"""
function server_configuration(client::BlueskySDK.BlueskyClient; downloads::String,
    sign_in_problem::Union{Nothing,String} = nothing)::Dict{String,Any}

    configuration = Dict{String,Any}();
    configuration["client"] = client;
    configuration["downloads"] = downloads;
    configuration["tables"] = Array{Tuple{String,Float64,DataFrames.DataFrame},1}();
    configuration["sign_in_problem"] = sign_in_problem;
    return configuration;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
