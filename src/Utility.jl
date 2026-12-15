# =============================================================================
# BlueskySDK | the utilities
# =============================================================================
# The reading of the credentials file, the reading of a token's expiry, the
# reading of a Bluesky time stamp, and the flattening of a nested JSON object
# into the columns of a table.
#
# The credentials file holds the app password of the account. No error of
# this file names a value of the credentials file, and the text of a TOML
# error, which can quote a line of the file, is never passed on.
#
# Bluesky writes its own times as e.g. "2026-12-08T14:59:20.346Z", but the
# time stamps inside a record, e.g. the createdAt of a post, are written by
# the app that made the record, and come in other forms: without a fraction,
# with six digits of fraction, or with an offset from UTC. The time parser
# reads each of these forms to a DateTime in UTC, and reads anything else as
# missing, so that one odd record never stops a table.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# a time stamp: the date, the time, an optional fraction, and Z or an offset, in the digits 0 to 9 only -
const _TIME_PATTERN = r"^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})(?:\.([0-9]+))?([Zz]|[+-][0-9]{2}:[0-9]{2})$";

"""
    _bluesky_time(value) -> Union{Missing,DateTime}

Read a Bluesky time stamp as a `DateTime` in UTC. The function reads
`"2026-12-08T14:59:20.346Z"`, a stamp without a fraction such as
`"2024-03-12T12:59:07Z"`, a fraction of more than three digits, which is cut
to milliseconds, and an offset from UTC such as `"-05:00"`, which is taken
away.

### Arguments
- `value`: the value of a time field, as JSON.jl parsed it.

### Returns
- `Union{Missing,DateTime}`: the time in UTC, or `missing` for a value that is not text, for an empty text, and for a text that is not a time stamp of these forms, that is written with digits other than `0` to `9`, that names a date that does not exist, or whose offset has more than `23` hours or more than `59` minutes.
"""
function _bluesky_time(value)::Union{Missing,DateTime}

    # only text can be a time stamp -
    if (isa(value, AbstractString) == false)
        return missing;
    end
    parts = match(_TIME_PATTERN, value);
    if (isnothing(parts) == true)
        return missing;
    end

    # the fraction of a second, cut or padded to three digits -
    milliseconds = 0;
    if (isnothing(parts[7]) == false)
        milliseconds = parse(Int, rpad(first(parts[7], 3), 3, '0'));
    end

    # the date and the time, as written -
    numbers = Int[];
    for index ∈ 1:6
        push!(numbers, parse(Int, parts[index]));
    end
    written = nothing;
    try
        written = DateTime(numbers[1], numbers[2], numbers[3], numbers[4], numbers[5], numbers[6], milliseconds);
    catch exception
        if (isa(exception, ArgumentError) == true)
            return missing;
        end
        rethrow();
    end

    # an offset from UTC is taken away, so that the time is in UTC -
    zone = parts[8];
    if (uppercase(zone) == "Z")
        return written;
    end
    sign = 1;
    if (startswith(zone, "-") == true)
        sign = -1;
    end
    offset_hours = parse(Int, zone[2:3]);
    offset_minutes = parse(Int, zone[5:6]);
    if (offset_hours > 23 || offset_minutes > 59)
        return missing;
    end
    offset = Hour(offset_hours) + Minute(offset_minutes);
    if (sign == 1)
        return written - offset;
    end

    return written + offset;
end

"""
    _value(object::AbstractDict, key::String) -> Any

The value of `key` in a parsed JSON object, or `missing` when the object does
not have the key or the value is JSON `null`.
"""
function _value(object::AbstractDict, key::String)

    value = get(object, key, missing);
    if (isnothing(value) == true)
        return missing;
    end

    return value;
end

"""
    _flatten(object, prefix::String, fields::Vector{String}) -> Dict{String,Any}

The fields of a nested JSON object as columns of a table: the column
`prefix * "_" * field` for each field, with the field's value, or `missing`
when the object does not have the field. An object that is not a JSON object,
e.g. a missing author, gives `missing` in every column.
"""
function _flatten(object, prefix::String, fields::Vector{String})::Dict{String,Any}

    columns = Dict{String,Any}();
    for field ∈ fields
        column = "$(prefix)_$(field)";
        if (isa(object, AbstractDict) == true)
            columns[column] = _value(object, field);
        else
            columns[column] = missing;
        end
    end

    return columns;
end

"""
    _read_credentials(path::AbstractString, section::AbstractString) -> Dict{String,Any}

The table `section` of the credentials file at `path`.

### Throws
- `ArgumentError`: when the file does not exist, when the file is not valid TOML, or when the file has no table `section`. No message quotes a line of the file.
"""
function _read_credentials(path::AbstractString, section::AbstractString)::Dict{String,Any}

    if (isfile(path) == false)
        throw(ArgumentError("credentials file not found: $(path). Copy " *
            "config/credentials-template.toml to config/credentials.toml, and fill in the " *
            "handle and the app password of the account."));
    end

    # the error of the TOML parser can quote a line of the file, so it is not passed on -
    configuration = nothing;
    try
        configuration = TOML.parsefile(path);
    catch
        configuration = nothing;
    end
    if (isnothing(configuration) == true)
        throw(ArgumentError("We cannot read $(path). Check that each value is between the " *
            "quotes on its line, and compare the file with config/credentials-template.toml."));
    end

    credentials = get(configuration, section, nothing);
    if (isa(credentials, Dict) == false)
        throw(ArgumentError("missing [$(section)] table in $(path) " *
            "(available tables: $(join(collect(keys(configuration)), ", ")))"));
    end

    return credentials;
end

"""
    _credential_entry(credentials::Dict{String,Any}, key::String, path::AbstractString) -> String

The text of the entry `key` of the credentials table.

### Throws
- `ArgumentError`: when the entry is missing, is not text, or is blank. The message names the entry, and never its value.
"""
function _credential_entry(credentials::Dict{String,Any}, key::String, path::AbstractString)::String

    if (haskey(credentials, key) == false)
        throw(ArgumentError("the credentials table in $(path) has no $(key) entry. " *
            "Compare the file with config/credentials-template.toml."));
    end

    value = credentials[key];
    if (isa(value, String) == false)
        throw(ArgumentError("the $(key) entry in $(path) is not text. Put the value " *
            "between the quotes on its line."));
    end
    if (isempty(strip(value)) == true)
        throw(ArgumentError("the $(key) entry in $(path) is empty. Fill it in."));
    end

    return value;
end

"""
    _token_expiry(jwt::String) -> Float64

The time a JSON web token expires, in seconds since 1970: the `exp` claim of
the token's middle part, which is base64url-encoded JSON.

### Throws
- `ArgumentError`: when the token has no middle part, or the middle part has no `exp` number.
"""
function _token_expiry(jwt::String)::Float64

    parts = split(jwt, '.');
    if (length(parts) < 2)
        throw(ArgumentError("the token Bluesky sent has no claims"));
    end

    # base64url to base64, with the padding that base64url leaves out -
    standard = replace(String(parts[2]), '-' => '+', '_' => '/');
    padded = standard * repeat("=", mod(-length(standard), 4));
    claims = JSON.parse(String(base64decode(padded)));

    expiry = get(claims, "exp", nothing);
    if (isa(expiry, Number) == false)
        throw(ArgumentError("the token Bluesky sent has no expiry"));
    end

    return Float64(expiry);
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    load_client(path::AbstractString = joinpath("config", "credentials.toml");
        section::AbstractString = "Credentials") -> BlueskyClient

Build a client that can sign in, from the credentials file. The file holds a
table, `[Credentials]` by default, with three entries: `base_url`, the
account's host, `handle`, and `app_password`. Copy
`config/credentials-template.toml` to `config/credentials.toml` and fill it
in; `config/credentials.toml` stays out of git.

The function sends no request. The client signs in at the first call of a
method that needs sign-in, and keeps the tokens in memory only.

### Arguments
- `path::AbstractString`: the credentials file.
- `section::AbstractString`: the table of the file to read.

### Returns
- `BlueskyClient`: a client with the handle and the app password, and the default hosts and pacing.

### Throws
- `ArgumentError`: when the file is missing or cannot be read, when the table is missing, or when an entry is missing, not text, or blank. No message holds the app password.

### Example
```julia
client = load_client();
```
"""
function load_client(path::AbstractString = joinpath("config", "credentials.toml");
    section::AbstractString = "Credentials")::BlueskyClient

    credentials = _read_credentials(path, section);
    base_url = _credential_entry(credentials, "base_url", path);
    handle = _credential_entry(credentials, "handle", path);
    app_password = _credential_entry(credentials, "app_password", path);

    return BlueskyClient(account_base_url = base_url, handle = String(strip(handle)),
        app_password = String(strip(app_password)));
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
