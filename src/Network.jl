# =============================================================================
# BlueskySDK | the network
# =============================================================================
# The HTTP calls of the package: a GET and a POST, each paced, each retried
# when a later try can succeed; the sign-in and the session; and api(...).
#
# The client signs in at the first call of a method that needs sign-in, and
# keeps the tokens in memory. Before a call, the client refreshes the session
# when the access token expires within 5 minutes. When the account's host
# answers that the token has expired, the client refreshes once and repeats
# the call. When the refresh fails, the client signs in again. The token goes
# only to the account's host.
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

# a JSON web token: three parts of base64, the first of which starts with eyJ -
const _TOKEN_PATTERN = r"eyJ[A-Za-z0-9_-]*\.[A-Za-z0-9_-]*\.[A-Za-z0-9_-]*";

"""
    _secrets(client::BlueskyClient) -> Vector{String}

The values of a client that no error and no log may show: the app password,
and the access token and the refresh token of the session.
"""
function _secrets(client::BlueskyClient)::Vector{String}

    secrets = String[];
    if (isnothing(client.app_password) == false && isempty(client.app_password) == false)
        push!(secrets, client.app_password);
    end
    if (isnothing(client.session) == false)
        push!(secrets, client.session.access_jwt);
        push!(secrets, client.session.refresh_jwt);
    end

    return secrets;
end

"""
    _redact(text::String, secrets::Vector{String}) -> String

The text with each of `secrets`, and any JSON web token, replaced by
`[redacted]`. A server or a proxy can repeat the request in its answer, so an
answer can hold the app password or a token.
"""
function _redact(text::String, secrets::Vector{String})::String

    redacted = text;
    for secret ∈ secrets
        redacted = replace(redacted, secret => "[redacted]");
    end

    return replace(redacted, _TOKEN_PATTERN => "[redacted]");
end

"""
    _failure(status::Int64, request_url::String, body::Vector{UInt8},
        secrets::Vector{String}) -> BlueskyError

The error of a response that failed. Bluesky answers a failed request with the
body `{"error": ..., "message": ...}`; the error takes its name and its
message from that body. For any other body, the message is the first 300
characters of the body. Each of `secrets`, and any JSON web token, is replaced
by `[redacted]` before the body is read, so that a cut message never ends with
part of a secret.
"""
function _failure(status::Int64, request_url::String, body::Vector{UInt8},
    secrets::Vector{String})::BlueskyError

    text = _redact(_valid_text(body), secrets);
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
the pacing clock of its host. A hop of a GET to another host, or to the same
host by another scheme, drops the `Authorization` header, so that a token never
reaches a server the account did not sign in to. A POST, which carries the app
password or the refresh token, is never sent to another host: a redirect of a
POST to another host raises a `BlueskyError`.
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

        # a POST carries a credential in its body or its header, so it never goes to another host -
        next_address = string(HTTP.resolvereference(HTTP.URI(address), location));
        if (_host_key(next_address) != _host_key(address) && method != "GET")
            throw(BlueskyError(Int64(response.status), "", request_url,
                "Bluesky redirected the request to another host, $(_host_key(next_address)). " *
                "A request that carries the app password or a token is not sent there."));
        end

        # a hop to another host goes without the token -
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
            failure = BlueskyError(nothing, "", request_url,
                first(_redact(sprint(showerror, cause), _secrets(client)), _MESSAGE_LENGTH));
        end

        # wait before the next try: the next entry of retry_wait_seconds, unless Bluesky said how long -
        wait_seconds = nothing;
        if (isnothing(response) == false)

            # a 200 is the answer -
            if (response.status == 200)
                return response.body;
            end

            # Bluesky answered with an error. Only a 429 and a server error are worth another try;
            # a 501 says the server does not run the method, which no later try changes -
            failure = _failure(Int64(response.status), request_url, response.body, _secrets(client));
            if (response.status != 429 && (response.status < 500 || response.status == 501))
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
Bluesky answers an HTTP status of `500` or above other than `501`, and when no
response comes back. The wait before a retry of a `429` is the time until the
`ratelimit-reset` header of the answer; a `429` whose reset is more than 300
seconds away is raised at once. The wait before any other retry is the next
entry of `client.retry_wait_seconds`. Any other status is not retried: e.g.
`400`, or `501` (Method Not Implemented), which says that the server does not
run the method.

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
The pacing and the retries are those of [`_http_get`](@ref). A redirect to
another host raises a `BlueskyError`, so that the app password and the refresh
token never leave the account's host.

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

    # a POST without a body, e.g. a refresh of the session, has no content type -
    request_headers = copy(headers);
    if (isempty(body) == false)
        request_headers = vcat(["Content-Type" => "application/json"], headers);
    end

    return _request(client, "POST", request_url, request_headers, body);
end

# the time before the expiry of the access token at which the client refreshes, in seconds -
const _REFRESH_MARGIN_SECONDS = 300.0;

# the names of the errors with which Bluesky refuses an expired or a bad token -
const _TOKEN_ERRORS = ["ExpiredToken", "InvalidToken"];

"""
    _session_from(body::Vector{UInt8}, request_url::String) -> BlueskySession

The session in the answer of `createSession` or `refreshSession`.

### Throws
- `BlueskyError`: when the answer is not a session, e.g. an answer cut off in the middle. The error does not quote the answer, which can hold a token.
"""
function _session_from(body::Vector{UInt8}, request_url::String)::BlueskySession

    # read the answer. The error of the JSON reader quotes the text near the error, which can be a part of a
    # token, so an answer that is not a session raises an error that does not quote it -
    session = nothing;
    try
        answer = JSON.parse(String(copy(body)));
        access_jwt = String(answer["accessJwt"]);
        session = BlueskySession(String(answer["did"]), String(answer["handle"]), access_jwt,
            String(answer["refreshJwt"]), _token_expiry(access_jwt));
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        throw(BlueskyError(200, "", request_url, "Bluesky's answer to the sign-in could not be read as a " *
            "session. The answer is not shown, because it can hold a token."));
    end

    return session;
end

"""
    _sign_in!(client::BlueskyClient) -> BlueskySession

Sign in with the handle and the app password, with
`com.atproto.server.createSession` at the account's host, and keep the
session on the client. Each call adds `1` to `client.sign_ins`, because
Bluesky counts each sign-in, at most 30 per 5 minutes and 300 per day for one
account.

### Throws
- `BlueskyError`: when Bluesky refuses the sign-in. A refusal of the handle and the app password, HTTP `401`, says to check `config/credentials.toml`.
"""
function _sign_in!(client::BlueskyClient)::BlueskySession

    request_url = "$(client.account_base_url)/xrpc/com.atproto.server.createSession";
    body = JSON.json(Dict("identifier" => client.handle, "password" => client.app_password));

    client.sign_ins += 1;
    answer = UInt8[];
    try
        answer = _http_post(client, request_url, body);
    catch exception
        if (isa(exception, BlueskyError) == true && exception.status == 401)
            throw(BlueskyError(401, exception.error, request_url,
                "Bluesky refused the handle and app password. Check config/credentials.toml."));
        end
        rethrow();
    end

    client.session = _session_from(answer, request_url);

    return client.session;
end

"""
    _refresh!(client::BlueskyClient) -> BlueskySession

Buy a new access token with the refresh token, with
`com.atproto.server.refreshSession` at the account's host, and keep the new
session on the client.

### Throws
- `BlueskyError`: when Bluesky refuses the refresh.
"""
function _refresh!(client::BlueskyClient)::BlueskySession

    request_url = "$(client.account_base_url)/xrpc/com.atproto.server.refreshSession";
    headers = ["Authorization" => "Bearer $(client.session.refresh_jwt)"];
    client.session = _session_from(_http_post(client, request_url, ""; headers = headers), request_url);

    return client.session;
end

"""
    _session!(client::BlueskyClient; force_refresh::Bool = false) -> BlueskySession

The session of the signed-in account, ready for a request: the client signs
in when it has no session, and refreshes the session when the access token
expires within 5 minutes or when `force_refresh` is `true`. When Bluesky
refuses the refresh token, with HTTP `400` or `401`, the client signs in
again; any other failure of the refresh is raised, so that a busy or
unavailable server does not spend a sign-in.

A task holds `client.session_lock` while it signs in or refreshes, so that
two tasks that share the client sign in once, and refresh with the newest
refresh token.

### Throws
- `ArgumentError`: when the client has no handle or no app password, before any request.
- `BlueskyError`: when Bluesky refuses the sign-in, or when the refresh fails in a way other than a refusal of the refresh token.
"""
function _session!(client::BlueskyClient; force_refresh::Bool = false)::BlueskySession

    # a client without credentials cannot sign in -
    if (isnothing(client.handle) == true || isnothing(client.app_password) == true)
        throw(ArgumentError("This method needs sign-in. Make the client with load_client(), " *
            "which reads config/credentials.toml."));
    end

    lock(client.session_lock);
    try

        # no session yet: sign in -
        if (isnothing(client.session) == true)
            return _sign_in!(client);
        end

        # a session that still has time left -
        expires_soon = (client.session.access_expires_unix - time() < _REFRESH_MARGIN_SECONDS);
        if (expires_soon == false && force_refresh == false)
            return client.session;
        end

        # refresh; a refused refresh token calls for a new sign-in, and any other failure is raised -
        try
            return _refresh!(client);
        catch exception
            if (isa(exception, BlueskyError) == false || in(exception.status, [400, 401]) == false)
                rethrow();
            end
        end

        return _sign_in!(client);
    finally
        unlock(client.session_lock);
    end
end

"""
    _needs_token(client::BlueskyClient, kind::Type, host::Union{Nothing,String}) -> Bool

Whether a request of the model type `kind` carries the token: only a model of
the account's host, and only when the request goes to the account's host. A
request sent with `host` to any other server goes without the token.
"""
function _needs_token(client::BlueskyClient, kind::Type, host::Union{Nothing,String})::Bool

    if (_host_kind(kind) != :account)
        return false;
    end
    if (isnothing(host) == true)
        return true;
    end

    return (_host_key(host) == _host_key(client.account_base_url));
end

"""
    _get_bytes(client::BlueskyClient, kind::Type, request_url::String, host::Union{Nothing,String}) -> Vector{UInt8}

The body of one answer, as bytes. A request to the account's host carries the
token of the session; when Bluesky answers that the token has expired, the
client refreshes the session once and repeats the request once.
"""
function _get_bytes(client::BlueskyClient, kind::Type, request_url::String,
    host::Union{Nothing,String})::Vector{UInt8}

    # a public request carries no token -
    if (_needs_token(client, kind, host) == false)
        return _http_get(client, request_url);
    end

    session = _session!(client);
    try
        return _http_get(client, request_url; headers = ["Authorization" => "Bearer $(session.access_jwt)"]);
    catch exception
        if (isa(exception, BlueskyError) == false || in(exception.error, _TOKEN_ERRORS) == false)
            rethrow();
        end
    end

    # the token expired: refresh once, and repeat the request once -
    session = _session!(client; force_refresh = true);

    return _http_get(client, request_url; headers = ["Authorization" => "Bearer $(session.access_jwt)"]);
end

"""
    _get_page(client::BlueskyClient, kind::Type, request_url::String, host::Union{Nothing,String}) -> String

The body of one page of an answer, as text, from `_get_bytes(...)`.
"""
function _get_page(client::BlueskyClient, kind::Type, request_url::String,
    host::Union{Nothing,String})::String

    return String(_get_bytes(client, kind, request_url, host));
end

# the methods whose since field is a cursor, which Bluesky returns when the newer items run out -
const _SINCE_CURSOR_METHODS = ["app.bsky.feed.getTimeline", "app.bsky.feed.getListFeed"];

# the longest name of a file that download(...) saves, in characters -
const _LONGEST_FILE_NAME = 200;

# a value written into a file name as it is: lowercase letters, digits, `.`, and `-` -
const _PLAIN_VALUE = r"^[a-z0-9.-]+$";

# a DID written into a file name with `_` in place of each colon -
const _PLAIN_DID = r"^did:(plc|web):[a-z0-9.-]+$";

"""
    _file_name(model::AbstractBlueskyEndpointModel) -> String

The name of the file that [`download`](@ref) saves for `model`: the method's
name and each value of the model that is not `nothing`, in the order of the
fields, joined by `_`, then the model's file extension. The items of a list
are joined by `+`, and the colons of a DID become `_`, e.g.
`com.atproto.sync.getRepo_did_plc_z72i7hdynmk6r22z27h6tvur.car`.

A value other than a DID that has a character other than a lowercase letter,
a digit, `.`, or `-`, such as the record key `"a:b"` or `"Ab"`, has each
character other than a letter, a digit, `.`, `+`, or `-` replaced by `_`, and
the name then ends with 16 characters of the SHA-256 hash of the method and the
values as given. Two models with different values thus never share a name,
even on a disk that does not tell capital letters from lowercase ones. A name
longer than 200 characters is cut, and also ends with that hash.
"""
function _file_name(model::AbstractBlueskyEndpointModel)::String

    kind = typeof(model);
    parts = String[_method(kind)];
    given = String[_method(kind)];
    changed = false;
    for field ∈ fieldnames(kind)
        value = getfield(model, field);
        if (isnothing(value) == true)
            continue;
        end

        # each value, or each item of a list, as given -
        items = String[];
        if (isa(value, AbstractVector) == true)
            for item ∈ value
                push!(items, string(item));
            end
        else
            push!(items, string(value));
        end
        push!(given, "$(field)=$(repr(items))");

        # each item in the name: a DID or a plain value as it is, anything else marked as changed -
        written = String[];
        for item ∈ items
            if (occursin(_PLAIN_DID, item) == true)
                push!(written, replace(item, ":" => "_"));
            elseif (occursin(_PLAIN_VALUE, item) == true)
                push!(written, item);
            else
                push!(written, replace(item, r"[^A-Za-z0-9.+-]" => "_"));
                changed = true;
            end
        end
        push!(parts, join(written, "+"));
    end
    stem = join(parts, "_");
    extension = _file_extension(kind);

    # a changed value or a long name keeps a hash of the values as given -
    too_long = (length(stem) + length(extension) > _LONGEST_FILE_NAME);
    if (changed == true || too_long == true)
        digest = first(bytes2hex(SHA.sha256(join(given, "\n"))), 16);
        room = _LONGEST_FILE_NAME - length(extension) - length(digest) - 1;
        stem = first(stem, room) * "_" * digest;
    end

    return stem * extension;
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    api(client::BlueskyClient, model::AbstractBlueskyEndpointModel;
        handler::Function = _default_handler(typeof(model)), max_pages::Union{Nothing,Int64} = 1,
        host::Union{Nothing,String} = nothing) -> DataFrame

Send the request that `model` describes, and return the answer as a table.
The `api` method reads one page by default. A method whose answer comes in
pages has a `cursor` field; with `max_pages` above `1`, or `nothing` for every
page, the method follows the cursor and joins the pages into one table.

The `since` field of the models of `app.bsky.feed.getTimeline` and
`app.bsky.feed.getListFeed` holds a cursor, and asks for the items newer than
that cursor only. When the newer items run out, Bluesky returns the `since`
cursor itself. The pages then stop, and the `"next_cursor"` metadata of the
table is `nothing`. To read the older items, build a model without `since`,
with `cursor` set to the `since` cursor.

### Arguments
- `client::BlueskyClient`: the client.
- `model::AbstractBlueskyEndpointModel`: a model made with [`build`](@ref).
- `handler::Function`: the function that turns one page into a table, called as `handler(typeof(model), body::String)`. The default is the handler of the model's method.
- `max_pages::Union{Nothing,Int64}`: the most pages to read, at least `1`; `nothing` reads every page.
- `host::Union{Nothing,String}`: a host to send the request to, in place of the host of the model's method.

### Returns
- `DataFrame`: the table. Its metadata holds `"next_cursor"`, the cursor of the page after the last page read, or `nothing` when there is no further page; pass it as the `cursor` of a new model to read on. The metadata also holds each top-level text, number, or `true`/`false` of the first page under its own name, e.g. `"hitsTotal"` of `app.bsky.feed.searchPosts`.

### Throws
- `ArgumentError`: when `max_pages` is below `1`, when `model` was never built, or when the model's method returns a file, which [`download`](@ref) saves.
- `BlueskyError`: when a request fails.
- `ErrorException`: when Bluesky returns a cursor that an earlier page returned, because following that cursor would repeat the same pages without end.

### Example
```julia
client = BlueskyClient();
model = build(MyBlueskyFeedGetAuthorFeedEndpointModel, (actor = "bsky.app", limit = 100));
posts = api(client, model; max_pages = 3);
next_cursor = metadata(posts, "next_cursor");
```
"""
function api(client::BlueskyClient, model::AbstractBlueskyEndpointModel;
    handler::Function = _default_handler(typeof(model)), max_pages::Union{Nothing,Int64} = 1,
    host::Union{Nothing,String} = nothing)::DataFrame

    kind = typeof(model);
    name = string(nameof(kind));
    if (isnothing(_file_extension(kind)) == false)
        throw(_binary_error(kind));
    end
    if (isnothing(max_pages) == false && max_pages < 1)
        throw(ArgumentError("$(name): max_pages must be at least 1, or nothing for every page, got $(max_pages)"));
    end

    # the address of the first page; url(...) refuses a model that was never built -
    request_url = url(client, model; host = host);

    # every cursor followed so far, to catch a cursor that comes back -
    paginated = hasfield(kind, :cursor);
    seen_cursors = Set{String}();
    if (paginated == true && isnothing(model.cursor) == false)
        push!(seen_cursors, model.cursor);
    end

    # get a page, turn it into a table, and follow the cursor -
    pages = DataFrame[];
    first_page_values = Pair{String,Any}[];
    next_cursor = nothing;
    while (true)
        body = _get_page(client, kind, request_url, host);
        push!(pages, handler(kind, body));
        parsed = JSON.parse(body);

        # the top-level values of the first page, e.g. hitsTotal -
        if (length(pages) == 1 && isa(parsed, AbstractDict) == true)
            for key ∈ sort(collect(keys(parsed)))
                value = parsed[key];
                if (key != "cursor" && isa(value, Union{AbstractString,Number,Bool}) == true)
                    push!(first_page_values, key => value);
                end
            end
        end

        # the cursor of the next page; no cursor means this was the last page -
        token = nothing;
        if (paginated == true && isa(parsed, AbstractDict) == true)
            candidate = get(parsed, "cursor", nothing);
            if (isa(candidate, AbstractString) == true && isempty(candidate) == false)
                token = String(candidate);
            end
        end
        if (isnothing(token) == true)
            next_cursor = nothing;
            break;
        end

        # a read bounded by since ends when Bluesky returns the since cursor, which marks the end of the newer items -
        if (in(_method(kind), _SINCE_CURSOR_METHODS) == true && token == model.since)
            next_cursor = nothing;
            break;
        end

        # a cursor that comes back would repeat the same pages without end -
        if (in(token, seen_cursors) == true)
            throw(ErrorException("$(name): Bluesky returned the cursor \"$(token)\" twice. The " *
                "pages stopped, because following that cursor again would repeat the same pages."));
        end
        push!(seen_cursors, token);

        # the page cap: hand back the cursor of the next page -
        if (isnothing(max_pages) == false && length(pages) >= max_pages)
            next_cursor = token;
            break;
        end

        # the address of the next page -
        next_model = deepcopy(model);
        next_model.cursor = token;
        request_url = url(client, next_model; host = host);
    end

    # join the pages, and keep the cursor and the top-level values -
    table = vcat(pages...);
    metadata!(table, "next_cursor", next_cursor; style = :note);
    for (key, value) ∈ first_page_values
        metadata!(table, key, value; style = :note);
    end

    return table;
end

"""
    download(client::BlueskyClient, model::AbstractBlueskyEndpointModel, directory::AbstractString;
        host::Union{Nothing,String} = nothing) -> String

Send the request that `model` describes, for a method that returns a file, and
save the file in `directory`. Five models return a file, and [`api`](@ref)
refuses them: those of `com.atproto.sync.getBlob`, `getBlocks`, `getCheckout`,
`getRecord`, and `getRepo`.

The name of the file is the method's name and the model's values, joined by
`_`, e.g. `com.atproto.sync.getRepo_did_plc_z72i7hdynmk6r22z27h6tvur.car`. The
items of a list are joined by `+`, and the colons of a DID become `_`. A value
other than a DID that has a character other than a lowercase letter, a digit,
`.`, or `-`, such as the record key `"a:b"`, has each character other than a
letter, a digit, `.`, `+`, or `-` replaced by `_`, and the name then ends with
16 characters of the SHA-256 hash of the method and the values as given, so
that two models with different values never share a name. A name longer than
200 characters is cut, and also ends with that hash. The file replaces a file
of the same name, but never a directory.

### Arguments
- `client::BlueskyClient`: the client.
- `model::AbstractBlueskyEndpointModel`: a model of a method that returns a file, made with [`build`](@ref).
- `directory::AbstractString`: the directory to save the file in. The function makes the directory when it does not exist.
- `host::Union{Nothing,String}`: a host to send the request to, in place of the account's host, e.g. the address that [`resolve_pds`](@ref) returns. A request to any other host carries no token.

### Returns
- `String`: the path of the saved file.

### Throws
- `ArgumentError`: when the model's method returns JSON, which [`api`](@ref) reads, when `model` was never built, or when a directory has the name of the file.
- `BlueskyError`: when the request fails.

### Example
```julia
client = BlueskyClient();
model = build(MyBlueskySyncGetRepoEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
path = download(client, model, "data/repos"; host = resolve_pds(client, "bsky.app"));
```
"""
function Base.download(client::BlueskyClient, model::AbstractBlueskyEndpointModel, directory::AbstractString;
    host::Union{Nothing,String} = nothing)::String

    kind = typeof(model);
    if (isnothing(_file_extension(kind)) == true)
        throw(ArgumentError("$(nameof(kind)) returns JSON, not a file. Use api(client, model), which returns a table."));
    end

    # the address; url(...) refuses a model that was never built -
    request_url = url(client, model; host = host);
    bytes = _get_bytes(client, kind, request_url, host);

    # a directory under the name of the file is never replaced -
    mkpath(directory);
    path = joinpath(directory, _file_name(model));
    if (isdir(path) == true)
        throw(ArgumentError("download: $(path) is a directory. Move that directory, or save the file in another directory."));
    end

    # write a temporary file of a unique name, then rename it, so that a failed
    # write leaves no part of a file under the name, and two downloads at once
    # never write to one temporary file -
    (temporary, stream) = mktemp(directory);
    try
        write(stream, bytes);
        close(stream);

        # a temporary file is readable by its owner only; the saved file is readable by all, as a new file is -
        chmod(temporary, 0o644);
        Base.Filesystem.rename(temporary, path);
    finally
        close(stream);
        if (isfile(temporary) == true)
            rm(temporary);
        end
    end

    return path;
end

"""
    resolve_pds(client::BlueskyClient, actor::String) -> String

The address of the server that hosts an account, its personal data server
(PDS). Pass the address as the `host` of [`api`](@ref) or [`download`](@ref)
to read the account's repository at that server, without sign-in.

For a handle, the function first asks the public AppView for the account's DID
with `com.atproto.identity.resolveHandle`. For a DID that starts with
`did:plc:`, the function reads the account's DID document from the PLC
directory at `client.plc_base_url`; for a DID that starts with `did:web:`,
from `https://<domain>/.well-known/did.json`. The address is the
`serviceEndpoint` of the service whose `id` ends in `#atproto_pds`.

### Arguments
- `client::BlueskyClient`: the client.
- `actor::String`: the account, as a handle, e.g. `"bsky.app"`, or as a DID.

### Returns
- `String`: the address of the server, e.g. `"https://puffball.us-east.host.bsky.network"` for `bsky.app` on 2026-12-15.

### Throws
- `ArgumentError`: when `actor` is blank, or is a DID that starts with neither `did:plc:` nor `did:web:`.
- `BlueskyError`: when a request fails, or when the DID document names no service whose `id` ends in `#atproto_pds`.

### Example
```julia
client = BlueskyClient();
host = resolve_pds(client, "bsky.app");
model = build(MyBlueskySyncGetLatestCommitEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
commit = api(client, model; host = host);
```
"""
function resolve_pds(client::BlueskyClient, actor::String)::String

    name = String(strip(actor));
    if (isempty(name) == true)
        throw(ArgumentError("resolve_pds: actor must be a handle or a DID, got a blank text"));
    end

    # a handle names a DID, which names the document -
    did = name;
    if (startswith(name, "did:") == false)
        answer = api(client, build(MyBlueskyIdentityResolveHandleEndpointModel, (handle = name,)));
        did = String(answer.did[1]);
    end

    # the address of the DID document -
    document_url = nothing;
    if (startswith(did, "did:plc:") == true)
        document_url = "$(rstrip(client.plc_base_url, '/'))/$(did)";
    elseif (startswith(did, "did:web:") == true)
        domain = replace(did[(length("did:web:") + 1):end], "%3A" => ":");
        document_url = "https://$(domain)/.well-known/did.json";
    else
        throw(ArgumentError("resolve_pds: a DID must start with did:plc: or did:web:, got \"$(did)\""));
    end

    # the server is the service whose id ends in #atproto_pds -
    document = JSON.parse(String(_http_get(client, document_url)));
    services = Any[];
    if (isa(document, AbstractDict) == true && isa(get(document, "service", nothing), AbstractVector) == true)
        services = document["service"];
    end
    for service ∈ services
        if (isa(service, AbstractDict) == false)
            continue;
        end
        id = get(service, "id", nothing);
        endpoint = get(service, "serviceEndpoint", nothing);
        if (isa(id, AbstractString) == true && endswith(id, "#atproto_pds") == true && isa(endpoint, AbstractString) == true)
            return String(endpoint);
        end
    end

    throw(BlueskyError(nothing, "", document_url, "the DID document of $(did) names no service whose id ends in #atproto_pds"));
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
