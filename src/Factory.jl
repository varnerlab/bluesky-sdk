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

Return the host and port of an address, in lowercase, e.g.
`"bsky.social:443"` for `"https://bsky.social/"`. An address without a port
gets the port of its scheme, so `"https://bsky.social"` and
`"https://bsky.social:443"` name one host.

### Arguments
- `address::String`: an address with a scheme, e.g. `"https://bsky.social"`.

### Returns
- `String`: the host and port, joined by a colon.
"""
function _host_key(address::String)::String

    # read the address, and drop the dot that may end a host name -
    uri = HTTP.URI(address);
    host = rstrip(lowercase(uri.host), '.');

    # an address without a port uses the port of its scheme -
    port = uri.port;
    if (isempty(port) == true)
        scheme = lowercase(uri.scheme);
        if (scheme == "https" || scheme == "wss")
            port = "443";
        elseif (scheme == "http" || scheme == "ws")
            port = "80";
        end
    end

    return "$(host):$(port)";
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

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
