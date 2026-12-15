# =============================================================================
# BlueskySDK | the network
# =============================================================================
# The HTTP calls of the package: a GET and a POST, each paced, each retried
# when a later try can succeed.
#
# Bluesky limits the number of requests from one IP address, e.g. 3000 per 5
# minutes at the account's host. So every request waits its turn: the package
# keeps the time of the last request to each host, and a request sleeps until
# the client's interval for that host has passed since that time. The clock is
# kept in this module and not in the client, so two clients in one Julia
# session share the clock. Two Julia processes on one machine do not share the
# clock; the retry of a 429 covers a collision between two processes.
#
# A 429 says, in its ratelimit-reset header, when the limit resets. The call
# sleeps until that time, unless the time is more than 300 seconds away, in
# which case the call raises the error at once.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the time of the last request to each host, in seconds on the monotonic clock -
const _LAST_REQUEST_TIME = Dict{String,Float64}();

# one request at a time reads and sets the time of the last request -
const _PACE_LOCK = ReentrantLock();

# how much of a response body, or of a transport error, a BlueskyError keeps -
const _MESSAGE_LENGTH = 300;

# the longest wait for a rate limit to reset, in seconds. A longer wait is not made -
const _LONGEST_RESET_WAIT_SECONDS = 300.0;

# the most redirects that one request follows -
const _MOST_REDIRECTS = 3;

"""
    _interval_seconds(client::BlueskyClient, request_url::String) -> Float64

The pacing interval of the host of `request_url`: `public_interval_seconds`
for the public AppView, `relay_interval_seconds` for the relay and the DID
directory, and `account_interval_seconds` for the account's host and for any
host the client does not name, such as an account's PDS. The hosts are
compared in the order account, public, relay, directory, so a client whose
hosts are all one address uses the account's interval.
"""
function _interval_seconds(client::BlueskyClient, request_url::String)::Float64

    host = _host_key(request_url);
    if (host == _host_key(client.account_base_url))
        return client.account_interval_seconds;
    end
    if (host == _host_key(client.public_base_url))
        return client.public_interval_seconds;
    end
    if (host == _host_key(client.relay_base_url) || host == _host_key(client.plc_base_url))
        return client.relay_interval_seconds;
    end

    return client.account_interval_seconds;
end

"""
    _pace!(client::BlueskyClient, request_url::String) -> Nothing

Wait until the interval of the host of `request_url` has passed since the last
request to that host, then mark this request as the last one.

A task that waits holds the lock, so that two tasks in one Julia session send
their requests one interval apart and not at the same moment.
"""
function _pace!(client::BlueskyClient, request_url::String)::Nothing

    host = _host_key(request_url);
    interval = _interval_seconds(client, request_url);

    lock(_PACE_LOCK);
    try

        # sleep for what is left of the interval -
        last_request_time = get(_LAST_REQUEST_TIME, host, -Inf);
        wait_seconds = last_request_time + interval - time_ns() / 1.0e9;
        if (wait_seconds > 0.0)
            sleep(wait_seconds);
        end

        # this request is now the last request to the host -
        _LAST_REQUEST_TIME[host] = time_ns() / 1.0e9;
    finally
        unlock(_PACE_LOCK);
    end

    return nothing;
end

"""
    _root_cause(exception) -> Any

The error at the bottom of an error of the HTTP library. The HTTP library wraps
the error that stopped a request in its own error types, each of which holds
the wrapped error in a field named `error`.
"""
function _root_cause(exception)

    cause = exception;
    while (hasproperty(cause, :error) == true)
        cause = getproperty(cause, :error);
    end

    return cause;
end

"""
    _valid_text(bytes::Vector{UInt8}) -> String

The bytes as text, with each byte that is not valid UTF-8 replaced by `?`, so
that the message of an error always prints.
"""
function _valid_text(bytes::Vector{UInt8})::String

    text = String(copy(bytes));
    if (isvalid(text) == true)
        return text;
    end

    characters = Char[];
    for character ∈ text
        if (isvalid(character) == true)
            push!(characters, character);
        else
            push!(characters, '?');
        end
    end

    return String(characters);
end

"""
    _failure(status::Int64, request_url::String, body::Vector{UInt8}) -> BlueskyError

The error of a response that failed. Bluesky answers a failed request with the
body `{"error": ..., "message": ...}`; the error takes its name and its
message from that body. For any other body, the message is the first 300
characters of the body.
"""
function _failure(status::Int64, request_url::String, body::Vector{UInt8})::BlueskyError

    text = _valid_text(body);
    parsed = nothing;
    try
        parsed = JSON.parse(text);
    catch
        parsed = nothing;
    end

    # an XRPC error names itself, and may carry a message -
    if (isa(parsed, AbstractDict) == true && isa(get(parsed, "error", nothing), String) == true)
        message = get(parsed, "message", "");
        if (isa(message, String) == false)
            message = "";
        end
        return BlueskyError(status, parsed["error"], request_url, first(message, _MESSAGE_LENGTH));
    end

    return BlueskyError(status, "", request_url, first(text, _MESSAGE_LENGTH));
end

"""
    _reset_wait_seconds(response::HTTP.Response) -> Union{Nothing,Float64}

The seconds until the rate limit resets, read from the `ratelimit-reset`
header, a Unix time in seconds. A time in the past gives `0.0`. A response
without the header, or with a value that is not a number, gives `nothing`.
"""
function _reset_wait_seconds(response::HTTP.Response)::Union{Nothing,Float64}

    value = tryparse(Float64, HTTP.header(response, "ratelimit-reset"));
    if (isnothing(value) == true)
        return nothing;
    end

    return max(0.0, value - time());
end

"""
    _send(client::BlueskyClient, method::String, request_url::String,
        request_headers::Vector{Pair{String,String}}, body::String) -> HTTP.Response

Send one request, and follow up to three redirects. Each hop waits its turn on
the pacing clock of its host. A hop to another host drops the `Authorization`
header, so that a token never reaches a server the account did not sign in to.
"""
function _send(client::BlueskyClient, method::String, request_url::String,
    request_headers::Vector{Pair{String,String}}, body::String)::HTTP.Response

    timeout = ceil(Int, client.timeout_seconds);
    address = request_url;
    headers = copy(request_headers);
    for hop ∈ 0:_MOST_REDIRECTS

        # send this hop -
        _pace!(client, address);
        response = HTTP.request(method, address, headers, body; status_exception = false,
            retry = false, redirect = false, connect_timeout = timeout, readtimeout = timeout);

        # an answer that is not a redirect is the answer -
        location = HTTP.header(response, "Location");
        if (HTTP.isredirect(response) == false || isempty(location) == true || hop == _MOST_REDIRECTS)
            return response;
        end

        # a hop to another host goes without the token -
        next_address = string(HTTP.resolvereference(HTTP.URI(address), location));
        if (_host_key(next_address) != _host_key(address))
            kept = Pair{String,String}[];
            for header ∈ headers
                if (lowercase(first(header)) != "authorization")
                    push!(kept, header);
                end
            end
            headers = kept;
        end
        address = next_address;
    end

    throw(BlueskyError(nothing, "", request_url, "the request was never sent"));
end

"""
    _request(client::BlueskyClient, method::String, request_url::String,
        request_headers::Vector{Pair{String,String}}, body::String) -> Vector{UInt8}

Send a request, retry it when a later try can succeed, and return the body of
the HTTP `200` answer. The rules of the retries are those of
[`_http_get`](@ref).
"""
function _request(client::BlueskyClient, method::String, request_url::String,
    request_headers::Vector{Pair{String,String}}, body::String)::Vector{UInt8}

    headers = vcat(["User-Agent" => client.user_agent], request_headers);
    number_of_retries = length(client.retry_wait_seconds);

    for attempt ∈ 1:(number_of_retries + 1)

        # send the request -
        response = nothing;
        failure = nothing;
        try
            response = _send(client, method, request_url, headers, body);
        catch exception

            # an interrupt is the user stopping the call, not a network failure -
            cause = _root_cause(exception);
            if (isa(cause, InterruptException) == true)
                throw(cause);
            end

            # a local error cannot be fixed by sending the request again -
            if (isa(exception, Union{HTTP.ConnectError,HTTP.RequestError,HTTP.TimeoutError}) == false)
                rethrow();
            end

            # no response came back, so the error has no status -
            failure = BlueskyError(nothing, "", request_url, first(sprint(showerror, cause), _MESSAGE_LENGTH));
        end

        # wait before the next try: the next entry of retry_wait_seconds, unless Bluesky said how long -
        wait_seconds = nothing;
        if (isnothing(response) == false)

            # a 200 is the answer -
            if (response.status == 200)
                return response.body;
            end

            # Bluesky answered with an error. Only a 429 and a server error are worth another try -
            failure = _failure(Int64(response.status), request_url, response.body);
            if (response.status != 429 && response.status < 500)
                throw(failure);
            end

            # a 429 says when the limit resets. A reset far away is raised now -
            if (response.status == 429)
                wait_seconds = _reset_wait_seconds(response);
                if (isnothing(wait_seconds) == false && wait_seconds > _LONGEST_RESET_WAIT_SECONDS)
                    throw(failure);
                end
            end
        end

        # out of retries: raise the failure of the last try -
        if (attempt > number_of_retries)
            throw(failure);
        end

        # wait, and try again -
        if (isnothing(wait_seconds) == true)
            wait_seconds = client.retry_wait_seconds[attempt];
        end
        @warn "The request failed, retrying in $(round(wait_seconds; digits = 1)) seconds (retry $(attempt) of $(number_of_retries))" error = sprint(showerror, failure);
        sleep(wait_seconds);
    end

    # the loop always returns or throws -
    throw(BlueskyError(nothing, "", request_url, "the request was never sent"));
end

"""
    _http_get(client::BlueskyClient, request_url::String;
        headers::Vector{Pair{String,String}} = Pair{String,String}[]) -> Vector{UInt8}

Send an HTTP GET to `request_url`, and return the response body. The call
paces the request, follows a redirect, and retries a request that failed in a
way that a later try can fix.

A request is retried when Bluesky answers HTTP `429` (too many requests), when
Bluesky answers an HTTP status of `500` or above, and when no response comes
back. The wait before a retry of a `429` is the time until the
`ratelimit-reset` header of the answer; a `429` whose reset is more than 300
seconds away is raised at once. The wait before any other retry is the next
entry of `client.retry_wait_seconds`. Any other status, e.g. `400`, is not
retried.

### Arguments
- `client::BlueskyClient`: the client, which holds the user agent, the timeout, the pacing intervals, and the waits before the retries.
- `request_url::String`: the complete address of the request.
- `headers::Vector{Pair{String,String}}`: headers to send besides the `User-Agent` header, e.g. the `Authorization` header of a signed-in request.

### Returns
- `Vector{UInt8}`: the body of the HTTP `200` response.

### Throws
- `BlueskyError`: when the last try fails. The `status` field holds the HTTP status, or `nothing` when no response came back.
- `InterruptException`: when the user stops the call.
"""
function _http_get(client::BlueskyClient, request_url::String;
    headers::Vector{Pair{String,String}} = Pair{String,String}[])::Vector{UInt8}

    return _request(client, "GET", request_url, headers, "");
end

"""
    _http_post(client::BlueskyClient, request_url::String, body::String;
        headers::Vector{Pair{String,String}} = Pair{String,String}[]) -> Vector{UInt8}

Send an HTTP POST of `body`, a JSON text, to `request_url`, and return the
response body. The package posts only to sign in and to refresh a session.
The pacing, the redirects, and the retries are those of [`_http_get`](@ref).

### Arguments
- `client::BlueskyClient`: the client.
- `request_url::String`: the complete address of the request.
- `body::String`: the JSON text to send, with the header `Content-Type: application/json`.
- `headers::Vector{Pair{String,String}}`: headers to send besides `User-Agent` and `Content-Type`.

### Returns
- `Vector{UInt8}`: the body of the HTTP `200` response.

### Throws
- `BlueskyError`: when the last try fails.
- `InterruptException`: when the user stops the call.
"""
function _http_post(client::BlueskyClient, request_url::String, body::String;
    headers::Vector{Pair{String,String}} = Pair{String,String}[])::Vector{UInt8}

    request_headers = vcat(["Content-Type" => "application/json"], headers);

    return _request(client, "POST", request_url, request_headers, body);
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
