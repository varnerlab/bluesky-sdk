# =============================================================================
# BlueskySDK | the factory
# =============================================================================
# The keyword constructor of the client, which checks every value, and the
# shared helpers that the build(...) methods of src/factory/ use.
#
# Bluesky's own hosts have a floor under the pacing interval: 0.2 seconds at
# the account's host and the relay, and 0.1 seconds at the public AppView. A
# client that points a host somewhere else, e.g. at a server on this machine
# for the tests, takes any interval from 0.0.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the shortest interval allowed at each of Bluesky's hosts, in seconds -
const _PUBLIC_FLOOR_SECONDS = 0.1;
const _ACCOUNT_FLOOR_SECONDS = 0.2;
const _RELAY_FLOOR_SECONDS = 0.2;

"""
    _host_key(address::String) -> String

Return the scheme, the host, and the port of an address, in lowercase, e.g.
`"https://bsky.social:443"` for `"https://bsky.social/"`. An address without a
port gets the port of its scheme, so `"https://bsky.social"` and
`"https://bsky.social:443"` name one host. The scheme is part of the key, so
`"http://bsky.social:443"` names another host, to which no token is sent.

### Arguments
- `address::String`: an address with a scheme, e.g. `"https://bsky.social"`.

### Returns
- `String`: the scheme, `://`, the host, a colon, and the port.
"""
function _host_key(address::String)::String

    # read the address, and drop the dot that may end a host name -
    uri = HTTP.URI(address);
    host = rstrip(lowercase(uri.host), '.');

    # an address without a port uses the port of its scheme -
    scheme = lowercase(uri.scheme);
    port = uri.port;
    if (isempty(port) == true)
        if (scheme == "https" || scheme == "wss")
            port = "443";
        elseif (scheme == "http" || scheme == "ws")
            port = "80";
        end
    end

    return "$(scheme)://$(host):$(port)";
end

"""
    _assert_interval(value::Float64, address::String, bluesky_address::String,
        floor_seconds::Float64, field::String) -> Nothing

Check one pacing interval of a client: the interval is never negative, and is
at least `floor_seconds` when `address` names the same host as
`bluesky_address`.

### Arguments
- `value::Float64`: the interval, in seconds.
- `address::String`: the host the interval applies to.
- `bluesky_address::String`: Bluesky's own address for that host.
- `floor_seconds::Float64`: the shortest interval allowed at Bluesky's host.
- `field::String`: the name of the keyword, for the error message.

### Returns
- `Nothing`.

### Throws
- `ArgumentError`: when the interval is negative, or is below the floor at Bluesky's host.
"""
function _assert_interval(value::Float64, address::String, bluesky_address::String,
    floor_seconds::Float64, field::String)::Nothing

    # never negative -
    if ((value >= 0.0) == false)
        throw(ArgumentError("BlueskyClient: $(field) must not be negative, got $(value)"));
    end

    # at least the floor at Bluesky's own host -
    is_bluesky_host = (_host_key(address) == _host_key(bluesky_address));
    if (is_bluesky_host == true && value < floor_seconds)
        throw(ArgumentError("BlueskyClient: $(field) must be at least $(floor_seconds) for " *
            "$(bluesky_address), got $(value)"));
    end

    return nothing;
end

# === THE THREE FACTS OF EACH MODEL BELOW HERE =============================== #
# Each model file in src/factory/ adds one method of each of these functions
# for each of its models.

"""
    _method(model::Type{<:AbstractBlueskyEndpointModel}) -> String

The name of the Bluesky method of a model, e.g. `"app.bsky.feed.getAuthorFeed"`.
The address of a request is the host, `/xrpc/`, and this name.
"""
function _method end

"""
    _host_kind(model::Type{<:AbstractBlueskyEndpointModel}) -> Symbol

The host that a model's request goes to: `:public` for the public AppView,
`:account` for the account's host, where a request carries the token of the
signed-in account, and `:relay` for the relay.
"""
function _host_kind end

"""
    _default_handler(model::Type{<:AbstractBlueskyEndpointModel}) -> Function

The function that [`api`](@ref) uses to turn one page of a model's answer into
a table, when the call names no `handler`.
"""
function _default_handler end

"""
    _columns(model::Type{<:AbstractBlueskyEndpointModel}) -> Vector{String}

The columns of the one-row table of a model whose answer is a single object,
for [`process_object_response_dataframe`](@ref). A column `a_b` holds the
field `b` of the object `a` of the answer; a column without an underscore
holds a top-level field of the answer.
"""
function _columns end

"""
    _list_key(model::Type{<:AbstractBlueskyEndpointModel}) -> String

The name of the list in the answer of a model whose table is that list, for
[`process_list_response_dataframe`](@ref), e.g. `"relationships"` for
`app.bsky.graph.getRelationships`.
"""
function _list_key end

"""
    _file_extension(model::Type{<:AbstractBlueskyEndpointModel}) -> Union{Nothing,String}

The extension of the file that a model's method returns, e.g. `".car"` for
`com.atproto.sync.getRepo`, or `nothing` for a model whose method returns
JSON. [`download`](@ref) saves the answer of a model with an extension, and
[`api`](@ref) refuses that model.
"""
_file_extension(model::Type{<:AbstractBlueskyEndpointModel})::Union{Nothing,String} = nothing;

"""
    _binary_error(model::Type) -> ArgumentError

The error of [`api`](@ref) for a model whose method returns a file.
"""
function _binary_error(model::Type)::ArgumentError
    return ArgumentError("$(nameof(model)) returns a binary file. Use download(client, model, directory).");
end

# === THE THREE FACTS OF EACH MODEL ABOVE HERE =============================== #

# === READING THE DATA OF A build(...) CALL BELOW HERE ======================= #
"""
    _assert_keys(data::NamedTuple, model::Type, name::String) -> NamedTuple

Return `data` when every key of `data` is a field of `model`.

A `NamedTuple` takes any key. Without this check a misspelled key, such as
`limt` for `limit`, would be dropped, and the request would go out without the
value that the caller asked for.

### Throws
- `ArgumentError`: when `data` holds a key that is not a field of `model`. The message lists the keys that `model` takes.
"""
function _assert_keys(data::NamedTuple, model::Type, name::String)::NamedTuple

    known = fieldnames(model);
    for key ∈ keys(data)

        if (in(key, known) == true)
            continue;
        end

        # say what the model does take, so the typo is easy to see -
        takes = "It takes no keys.";
        if (isempty(known) == false)
            takes = "It takes: " * join(known, ", ") * ".";
        end
        throw(ArgumentError("$(name) does not have the key $(key). $(takes)"));
    end

    return data;
end

"""
    _typed_value(value, kind::Type, key::Symbol, name::String)

Return `value` as a `kind`, where `kind` is the type of the field that `value`
is for: `String`, `Int64`, `Bool`, or `Vector{String}`.

Any text is taken for a `String` field, any whole number for an `Int64` field,
and a vector of texts for a `Vector{String}` field. A `Bool` is not taken for a
number: `true` for a `limit` is a mistake, and Julia would otherwise read it as
`1`. A single text is not taken for a list: Bluesky would read `"ab"` as one
item, which is not what a caller who meant `["ab"]` or `["a", "b"]` asked for.

### Throws
- `ArgumentError`: when `value` is not of the kind that the field takes. The message names the key, the value, and the kind.
"""
function _typed_value(value, kind::Type, key::Symbol, name::String)

    if (kind === String && isa(value, AbstractString) == true)
        return String(value);
    end

    if (kind === Bool && isa(value, Bool) == true)
        return value;
    end

    if (kind === Int64 && isa(value, Integer) == true && isa(value, Bool) == false)
        return Int64(value);
    end

    if (kind === Vector{String} && isa(value, AbstractVector) == true)
        texts = String[];
        all_text = true;
        for item ∈ value
            if (isa(item, AbstractString) == true)
                push!(texts, String(item));
            else
                all_text = false;
            end
        end
        if (all_text == true)
            return texts;
        end
    end

    # the plain word for each kind, for the message -
    word = "text, a String";
    if (kind === Bool)
        word = "true or false";
    elseif (kind === Int64)
        word = "a whole number, an Int64";
    elseif (kind === Vector{String})
        word = "a list of texts, a Vector{String}, e.g. [\"a\", \"b\"]";
    end

    throw(ArgumentError("$(name) got $(key) = $(repr(value)), of type $(typeof(value)). " *
        "The $(key) key takes $(word)."));
end

"""
    _required_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

Return the value that `data` holds under the required key `key`, as a `kind`.

### Throws
- `ArgumentError`: when `data` does not have `key`, when the value is `nothing`, or when the value is not of the kind that the field takes.
"""
function _required_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

    if (haskey(data, key) == false || isnothing(data[key]) == true)
        throw(ArgumentError("$(name) needs the $(key) key: it is required, and the data does " *
            "not have it. Add $(key) = ... to the NamedTuple that you pass to build(...)."));
    end

    return _typed_value(data[key], kind, key, name);
end

"""
    _optional_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

Return the value that `data` holds under the optional key `key`, as a `kind`, or
`nothing` when `data` does not have the key. A key whose value is `nothing`
reads the same as a key that was left out.

### Throws
- `ArgumentError`: when the value is not of the kind that the field takes.
"""
function _optional_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

    if (haskey(data, key) == false || isnothing(data[key]) == true)
        return nothing;
    end

    return _typed_value(data[key], kind, key, name);
end

# === READING THE DATA OF A build(...) CALL ABOVE HERE ======================= #

# === THE CHECKS ON ONE VALUE BELOW HERE ===================================== #
# Each check takes the value, the name of its field, and the name of its model,
# and throws an ArgumentError that names all three. A check on an optional
# field returns at once when the value is nothing, because a field that was
# left out has nothing to check.

"""
    _assert_built(model, name::String)

Return `model` when every field of `model` was set, which is what the `build`
method of its type does.

A model made with the empty constructor, e.g. `MyBlueskyFeedGetAuthorFeedEndpointModel()`,
has fields that were never set. Julia can tell this for a field that holds
text, and those are the fields this function checks.

### Throws
- `ArgumentError`: when a field of `model` was never set.
"""
function _assert_built(model, name::String)

    for field ∈ fieldnames(typeof(model))
        if (isdefined(model, field) == false)
            throw(ArgumentError("this $(name) was never built: its $(field) field is not set. " *
                "Make the model with build($(name), data), not with $(name)()."));
        end
    end

    return model;
end

"""
    _assert_text(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it holds text that is not blank.

### Throws
- `ArgumentError`: when `value` is empty, or holds only spaces.
"""
function _assert_text(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (isempty(strip(value)) == true)
        throw(ArgumentError("$(name) got a blank $(field). Give $(field) some text."));
    end

    return value;
end

"""
    _assert_one_of(value::Vector{String}, allowed::Vector{String}, field::String, name::String)

Return `value` when each of its items is one of `allowed`.

### Throws
- `ArgumentError`: when an item is not in `allowed`.
"""
function _assert_one_of(value::Vector{String}, allowed::Vector{String}, field::String, name::String)::Vector{String}

    for item ∈ value
        _assert_one_of(item, allowed, field, name);
    end

    return value;
end

"""
    _assert_one_of(value::Union{Nothing,String}, allowed::Vector{String}, field::String, name::String)

Return `value` when it is one of `allowed`. Bluesky reads a value outside its
list as the default for some fields, so we catch the typo here, where we can
name the field and list what the field takes.

### Throws
- `ArgumentError`: when `value` is not in `allowed`.
"""
function _assert_one_of(value::Union{Nothing,String}, allowed::Vector{String}, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (in(value, allowed) == false)

        # write each allowed value the way it is typed in Julia -
        listed = Array{String,1}();
        for item ∈ allowed
            push!(listed, repr(item));
        end
        throw(ArgumentError("$(name) got $(field) = $(repr(value)), which is not one of " *
            join(listed, ", ") * "."));
    end

    return value;
end

"""
    _assert_between(value::Union{Nothing,Int64}, low::Int64, high::Int64, field::String, name::String)

Return `value` when it lies between `low` and `high`, both included.

### Throws
- `ArgumentError`: when `value` is less than `low` or greater than `high`.
"""
function _assert_between(value::Union{Nothing,Int64}, low::Int64, high::Int64, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (value < low || value > high)
        throw(ArgumentError("$(name) got $(field) = $(value). Bluesky takes a $(field) " *
            "between $(low) and $(high)."));
    end

    return value;
end

"""
    _assert_items(value::Union{Nothing,Vector{String}}, low::Int64, high::Int64, field::String, name::String)

Return `value` when the list holds between `low` and `high` items, both included.

### Throws
- `ArgumentError`: when the list holds fewer than `low` or more than `high` items.
"""
function _assert_items(value::Union{Nothing,Vector{String}}, low::Int64, high::Int64, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    count = length(value);
    if (count < low || count > high)
        allowed = "between $(low) and $(high)";
        if (high == typemax(Int64))
            allowed = "at least $(low)";
        end
        throw(ArgumentError("$(name) got $(count) items in $(field). Bluesky takes $(allowed) items."));
    end

    return value;
end

# a date without a time, e.g. 2026-12-08 -
const _DATE_PATTERN = r"^\d{4}-\d{2}-\d{2}$";

"""
    _assert_time(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is a date, e.g. `"2026-12-08"`, or a time with `Z` or
an offset, e.g. `"2026-12-08T14:00:00Z"`, and a real day of the calendar.

### Throws
- `ArgumentError`: when the value is neither, or names a day that does not exist, e.g. `"2026-13-40"`.
"""
function _assert_time(value::Union{Nothing,String}, field::String, name::String)::Union{Nothing,String}

    if (isnothing(value) == true)
        return value;
    end

    # a date: a time at midnight of that day must be valid -
    valid = false;
    if (occursin(_DATE_PATTERN, value) == true)
        valid = (ismissing(_bluesky_time("$(value)T00:00:00Z")) == false);
    else
        valid = (ismissing(_bluesky_time(value)) == false);
    end
    if (valid == false)
        throw(ArgumentError("$(name) got $(repr(value)) for $(field). Bluesky takes a date, such as " *
            "\"2026-12-08\", or a time, such as \"2026-12-08T14:00:00Z\"."));
    end

    return value;
end

# === THE CHECKS ON ONE VALUE ABOVE HERE ===================================== #

# === THE ADDRESS OF A REQUEST BELOW HERE ==================================== #
"""
    _query_string(pairs::Vector{<:Pair}) -> String

The query string of a request, from the parameter names and values in
`pairs`, in order. A value of `nothing` is left out. A list repeats its key
for each item, e.g. `uris=a&uris=b`, which is how Bluesky reads a list.
`true` and `false` are written in lowercase. Every value is percent-encoded,
so a quote, a colon, a space, or a letter outside ASCII reaches Bluesky as
typed.
"""
function _query_string(pairs::Vector{<:Pair})::String

    parts = String[];
    for (key, value) ∈ pairs
        if (isnothing(value) == true)
            continue;
        end
        if (isa(value, AbstractVector) == true)
            for item ∈ value
                push!(parts, "$(key)=$(HTTP.escapeuri(string(item)))");
            end
        else
            push!(parts, "$(key)=$(HTTP.escapeuri(string(value)))");
        end
    end

    return join(parts, "&");
end

"""
    _base_url(client::BlueskyClient, kind::Symbol) -> String

The host of a kind of request: the public AppView for `:public`, the account's
host for `:account`, and the relay for `:relay`.
"""
function _base_url(client::BlueskyClient, kind::Symbol)::String

    if (kind == :public)
        return client.public_base_url;
    elseif (kind == :account)
        return client.account_base_url;
    elseif (kind == :relay)
        return client.relay_base_url;
    end

    throw(ArgumentError("there is no host of the kind $(kind)"));
end

# === THE ADDRESS OF A REQUEST ABOVE HERE ==================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    BlueskyClient(; public_base_url::String = BLUESKY_PUBLIC_BASE_URL,
        account_base_url::String = BLUESKY_ACCOUNT_BASE_URL, relay_base_url::String = BLUESKY_RELAY_BASE_URL,
        plc_base_url::String = BLUESKY_PLC_BASE_URL, jetstream_url::String = BLUESKY_JETSTREAM_URL,
        handle::Union{Nothing,String} = nothing, app_password::Union{Nothing,String} = nothing,
        user_agent::String = "BlueskySDK.jl", timeout_seconds::Float64 = 60.0,
        public_interval_seconds::Float64 = 0.1, account_interval_seconds::Float64 = 0.2,
        relay_interval_seconds::Float64 = 0.2, retry_wait_seconds::Vector{Float64} = [1.0, 5.0, 15.0]) -> BlueskyClient

Build a [`BlueskyClient`](@ref), and check every value. The call
`BlueskyClient()` returns a client for public reads, with no credentials. Use
[`load_client`](@ref) for a client that can sign in.

### Arguments
- `public_base_url::String`: the public AppView.
- `account_base_url::String`: the account's host.
- `relay_base_url::String`: the relay.
- `plc_base_url::String`: the DID directory.
- `jetstream_url::String`: the live feed.
- `handle::Union{Nothing,String}`: the handle of the account that signs in, or `nothing`.
- `app_password::Union{Nothing,String}`: the app password of that account, or `nothing`.
- `user_agent::String`: the value of the `User-Agent` header of each request.
- `timeout_seconds::Float64`: the connection and read timeouts in seconds. HTTP.jl uses whole seconds, so the client rounds a positive fraction up.
- `public_interval_seconds::Float64`: the shortest time between two requests to the public AppView. At least `0.1` for [`BLUESKY_PUBLIC_BASE_URL`](@ref).
- `account_interval_seconds::Float64`: the shortest time between two requests to the account's host. At least `0.2` for [`BLUESKY_ACCOUNT_BASE_URL`](@ref), which allows 3000 requests per 5 minutes.
- `relay_interval_seconds::Float64`: the shortest time between two requests to the relay or the DID directory. At least `0.2` for [`BLUESKY_RELAY_BASE_URL`](@ref) and [`BLUESKY_PLC_BASE_URL`](@ref).
- `retry_wait_seconds::Vector{Float64}`: how long to wait before each retry. No entry is negative.

Any other host, e.g. a server on this machine, takes any interval from `0.0`.

### Returns
- `BlueskyClient`: the client, ready to pass to [`url`](@ref) and [`api`](@ref).

### Throws
- `ArgumentError`: when a host or the user agent is blank, when `timeout_seconds` cannot represent a positive HTTP timeout, when an interval is negative or is below the floor of Bluesky's host, or when `retry_wait_seconds` holds a negative entry.

### Example
```julia
client = BlueskyClient();
patient_client = BlueskyClient(public_interval_seconds = 1.0);
```
"""
function BlueskyClient(; public_base_url::String = BLUESKY_PUBLIC_BASE_URL,
    account_base_url::String = BLUESKY_ACCOUNT_BASE_URL,
    relay_base_url::String = BLUESKY_RELAY_BASE_URL,
    plc_base_url::String = BLUESKY_PLC_BASE_URL,
    jetstream_url::String = BLUESKY_JETSTREAM_URL,
    handle::Union{Nothing,String} = nothing, app_password::Union{Nothing,String} = nothing,
    user_agent::String = "BlueskySDK.jl", timeout_seconds::Float64 = 60.0,
    public_interval_seconds::Float64 = 0.1, account_interval_seconds::Float64 = 0.2,
    relay_interval_seconds::Float64 = 0.2,
    retry_wait_seconds::Vector{Float64} = [1.0, 5.0, 15.0])::BlueskyClient

    # the text values: none is blank -
    addresses = ["public_base_url" => public_base_url, "account_base_url" => account_base_url,
        "relay_base_url" => relay_base_url, "plc_base_url" => plc_base_url,
        "jetstream_url" => jetstream_url, "user_agent" => user_agent];
    for (name, value) ∈ addresses
        if (isempty(strip(value)) == true)
            throw(ArgumentError("BlueskyClient: $(name) is blank"));
        end
    end

    # the timeout: a request has to be given some time -
    if ((0.0 < timeout_seconds < Float64(typemax(Int))) == false)
        throw(ArgumentError("BlueskyClient: timeout_seconds must round to a positive finite Int, got $(timeout_seconds)"));
    end

    # the pacing: never negative, and at least the floor at Bluesky's own hosts -
    _assert_interval(public_interval_seconds, public_base_url, BLUESKY_PUBLIC_BASE_URL,
        _PUBLIC_FLOOR_SECONDS, "public_interval_seconds");
    _assert_interval(account_interval_seconds, account_base_url, BLUESKY_ACCOUNT_BASE_URL,
        _ACCOUNT_FLOOR_SECONDS, "account_interval_seconds");
    _assert_interval(relay_interval_seconds, relay_base_url, BLUESKY_RELAY_BASE_URL,
        _RELAY_FLOOR_SECONDS, "relay_interval_seconds");
    _assert_interval(relay_interval_seconds, plc_base_url, BLUESKY_PLC_BASE_URL,
        _RELAY_FLOOR_SECONDS, "relay_interval_seconds");

    # the waits before the retries: none is negative -
    for wait_seconds ∈ retry_wait_seconds
        if ((wait_seconds >= 0.0) == false)
            throw(ArgumentError("BlueskyClient: retry_wait_seconds must not hold a negative entry, got $(wait_seconds)"));
        end
    end

    # the hosts are stored without a trailing slash, so that url(...) can add a path -
    return BlueskyClient(String(rstrip(public_base_url, '/')), String(rstrip(account_base_url, '/')),
        String(rstrip(relay_base_url, '/')), String(rstrip(plc_base_url, '/')),
        String(rstrip(jetstream_url, '/')), handle, app_password, nothing, 0, user_agent,
        ceil(timeout_seconds), public_interval_seconds, account_interval_seconds,
        relay_interval_seconds, copy(retry_wait_seconds));
end

"""
    url(client::BlueskyClient, model::AbstractBlueskyEndpointModel;
        host::Union{Nothing,String} = nothing) -> String

Return the address of the request that `model` describes, without sending the
request. Every Bluesky read method has an address of one form: the host, then
`/xrpc/`, then the name of the method, then the query string of the model's
fields in their order. A field that is `nothing` is left out.

### Arguments
- `client::BlueskyClient`: the client, which holds the hosts.
- `model::AbstractBlueskyEndpointModel`: a model made with [`build`](@ref).
- `host::Union{Nothing,String}`: a host to send the request to, in place of the host of the model's method, e.g. the PDS of an account from [`resolve_pds`](@ref). The default, `nothing`, uses the client's host for the method.

### Returns
- `String`: the address, e.g. `"https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=bsky.app&limit=25"`.

### Throws
- `ArgumentError`: when `model` was made with its empty constructor and never built.

### Example
```julia
client = BlueskyClient();
model = build(MyBlueskyFeedGetAuthorFeedEndpointModel, (actor = "bsky.app", limit = 25));
address = url(client, model);
```
"""
function url(client::BlueskyClient, model::AbstractBlueskyEndpointModel;
    host::Union{Nothing,String} = nothing)::String

    # a model that was never built has no address -
    kind = typeof(model);
    _assert_built(model, string(nameof(kind)));

    # the host: the host of the method, unless the caller names another -
    base_url = _base_url(client, _host_kind(kind));
    if (isnothing(host) == false)
        base_url = String(rstrip(host, '/'));
    end

    # the parameters, in the order of the fields -
    pairs = Pair{String,Any}[];
    for field ∈ fieldnames(kind)
        push!(pairs, String(field) => getfield(model, field));
    end

    address = "$(base_url)/xrpc/$(_method(kind))";
    query = _query_string(pairs);
    if (isempty(query) == false)
        address = "$(address)?$(query)";
    end

    return address;
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
