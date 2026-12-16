# =============================================================================
# BlueskySDK | the types
# =============================================================================
# The hosts, the client, the session, the error, the abstract hierarchy that
# `url` and `api` dispatch on, and one endpoint model per Bluesky method.
#
# Every endpoint model has an empty constructor, e.g.
# MyBlueskyFeedGetAuthorFeedEndpointModel(), and is made with a build(...)
# method from src/factory/, which fills in the fields from a NamedTuple and
# checks every value.
#
# A model has one field for each parameter of its Bluesky method, with the
# parameter's exact name. A required field is typed directly, e.g.
# actor::String. An optional field is typed Union{Nothing,T}. The build method
# sets an optional field to nothing when the data leaves its key out, and a
# field that is nothing is left out of the query string, so Bluesky applies its
# own default.
# =============================================================================
# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #

# === CONSTANTS BELOW HERE =================================================== #
"""
    BLUESKY_PUBLIC_BASE_URL

The public AppView, the Bluesky service that answers the `app.bsky` read
methods without sign-in: `"https://public.api.bsky.app"`. Bluesky caches its
answers, so a post can take a few seconds to show up here.
"""
const BLUESKY_PUBLIC_BASE_URL = "https://public.api.bsky.app";

"""
    BLUESKY_ACCOUNT_BASE_URL

The account's host, where an account signs in and where the methods that need
sign-in go: `"https://bsky.social"`. Bluesky allows 3000 requests per 5
minutes from one IP address at this host.
"""
const BLUESKY_ACCOUNT_BASE_URL = "https://bsky.social";

"""
    BLUESKY_RELAY_BASE_URL

The relay, the Bluesky service that collects the repositories of every account
and answers the methods about hosts and repositories across the network:
`"https://bsky.network"`.
"""
const BLUESKY_RELAY_BASE_URL = "https://bsky.network";

"""
    BLUESKY_PLC_BASE_URL

The directory that maps a `did:plc:` DID, the permanent identifier of an
account, to the account's DID document: `"https://plc.directory"`. The
document names the account's PDS, the server that holds the account's
repository.
"""
const BLUESKY_PLC_BASE_URL = "https://plc.directory";

"""
    BLUESKY_JETSTREAM_URL

Jetstream, the Bluesky service that sends every change to every repository as
JSON over a WebSocket: `"wss://jetstream.us-east.bsky.network"`.
"""
const BLUESKY_JETSTREAM_URL = "wss://jetstream.us-east.bsky.network";

# === CONSTANTS ABOVE HERE =================================================== #

# === THE ABSTRACT HIERARCHY BELOW HERE ====================================== #
"""
    AbstractBlueskyEndpointModel

The root of every endpoint model in this package. [`url`](@ref) and [`api`](@ref)
dispatch on this type, so a model of any Bluesky method can be passed to either.

The tree below this type follows the groups of the Bluesky methods:

```
AbstractBlueskyEndpointModel
├── AbstractBlueskyActorEndpointModel          app.bsky.actor, app.bsky.ageassurance
├── AbstractBlueskyFeedEndpointModel           app.bsky.feed, app.bsky.embed
├── AbstractBlueskyGraphEndpointModel          app.bsky.graph
├── AbstractBlueskyNotificationEndpointModel   app.bsky.notification
├── AbstractBlueskyAccountEndpointModel        app.bsky.bookmark, app.bsky.draft, com.atproto.server
├── AbstractBlueskyUnspeccedEndpointModel      app.bsky.unspecced
├── AbstractBlueskyLabelEndpointModel          app.bsky.labeler, com.atproto.label
├── AbstractBlueskyIdentityEndpointModel       com.atproto.identity, com.atproto.lexicon
├── AbstractBlueskyRepoEndpointModel           com.atproto.repo
└── AbstractBlueskySyncEndpointModel           com.atproto.sync
```

Every model reads. The package has no model of a Bluesky method that writes.
"""
abstract type AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyActorEndpointModel <: AbstractBlueskyEndpointModel

Methods that read accounts: profiles, account search, suggested accounts, and
the age-assurance settings of Bluesky.
"""
abstract type AbstractBlueskyActorEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyFeedEndpointModel <: AbstractBlueskyEndpointModel

Methods that read posts: an account's posts, threads, likes, reposts, quotes,
feed generators, keyword search, and the preview of a link.
"""
abstract type AbstractBlueskyFeedEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyGraphEndpointModel <: AbstractBlueskyEndpointModel

Methods that read the social graph: followers, follows, lists, starter packs,
blocks, and mutes.
"""
abstract type AbstractBlueskyGraphEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyNotificationEndpointModel <: AbstractBlueskyEndpointModel

Methods that read the notifications of the signed-in account. Every method in
this group needs sign-in.
"""
abstract type AbstractBlueskyNotificationEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyAccountEndpointModel <: AbstractBlueskyEndpointModel

Methods that read the signed-in account itself: its bookmarks, its drafts, its
session, and the state of the account. Every method in this group needs
sign-in.
"""
abstract type AbstractBlueskyAccountEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyUnspeccedEndpointModel <: AbstractBlueskyEndpointModel

Methods that Bluesky marks as unspecced, which Bluesky may change without
notice: trends, trending topics, suggestions, and the second version of the
thread view.
"""
abstract type AbstractBlueskyUnspeccedEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyLabelEndpointModel <: AbstractBlueskyEndpointModel

Methods that read labels, the moderation tags that labeler services put on
accounts and posts, and the labeler services themselves.
"""
abstract type AbstractBlueskyLabelEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyIdentityEndpointModel <: AbstractBlueskyEndpointModel

Methods that resolve identities: a handle to a DID, and a DID to its document.
"""
abstract type AbstractBlueskyIdentityEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskyRepoEndpointModel <: AbstractBlueskyEndpointModel

Methods that read the records of one account's repository, the store of every
post, like, follow, and other record the account has written.
"""
abstract type AbstractBlueskyRepoEndpointModel <: AbstractBlueskyEndpointModel end

"""
    AbstractBlueskySyncEndpointModel <: AbstractBlueskyEndpointModel

Methods that copy repositories: whole repositories, blocks, blobs, and the
lists of repositories and hosts across the network.
"""
abstract type AbstractBlueskySyncEndpointModel <: AbstractBlueskyEndpointModel end

# === THE ABSTRACT HIERARCHY ABOVE HERE ====================================== #

# === THE SESSION, THE CLIENT, AND THE ERROR BELOW HERE ====================== #
"""
    mutable struct BlueskySession

The tokens of a signed-in account. The client keeps the session in memory
only, and never writes the tokens to disk. The printed form of a session never
shows a token.

### Fields
- `did::String`: the DID of the signed-in account.
- `handle::String`: the handle of the signed-in account.
- `access_jwt::String`: the access token, which Bluesky accepts for 120 minutes.
- `refresh_jwt::String`: the refresh token, which buys a new access token for 90 days.
- `access_expires_unix::Float64`: the time the access token expires, in seconds since 1970, read from the token.

### Constructors
- `BlueskySession(did::String, handle::String, access_jwt::String, refresh_jwt::String, access_expires_unix::Float64)`: returns a session with these values.
"""
mutable struct BlueskySession
    did::String
    handle::String
    access_jwt::String
    refresh_jwt::String
    access_expires_unix::Float64
end

"""
    mutable struct BlueskyClient

The hosts, the credentials, the session, and the request settings of a Bluesky
connection. Build a client for public reads with the keyword constructor,
`BlueskyClient(; kwargs...)`, which checks every value. Build a client that
can sign in with [`load_client`](@ref), which reads the handle and the app
password from `config/credentials.toml`.

### Fields
- `public_base_url::String`: the public AppView. The default is [`BLUESKY_PUBLIC_BASE_URL`](@ref).
- `account_base_url::String`: the account's host. The default is [`BLUESKY_ACCOUNT_BASE_URL`](@ref).
- `relay_base_url::String`: the relay. The default is [`BLUESKY_RELAY_BASE_URL`](@ref).
- `plc_base_url::String`: the DID directory. The default is [`BLUESKY_PLC_BASE_URL`](@ref).
- `jetstream_url::String`: the live feed. The default is [`BLUESKY_JETSTREAM_URL`](@ref).
- `handle::Union{Nothing,String}`: the handle of the account that signs in, or `nothing` for a client that reads public methods only.
- `app_password::Union{Nothing,String}`: the app password of that account, or `nothing`. The printed form of a client never shows the app password.
- `session::Union{Nothing,BlueskySession}`: the tokens of the signed-in account, or `nothing` before the first sign-in.
- `sign_ins::Int64`: the number of times this client has signed in.
- `session_lock::ReentrantLock`: the lock that a task holds while it signs in or refreshes the session, so that two tasks that share the client sign in once. Every constructor makes a new lock.
- `user_agent::String`: the value of the `User-Agent` header of each request.
- `timeout_seconds::Float64`: the connection and read timeouts, in seconds.
- `public_interval_seconds::Float64`: the shortest time between two requests to the public AppView.
- `account_interval_seconds::Float64`: the shortest time between two requests to the account's host, or to any host the client does not name, such as an account's PDS.
- `relay_interval_seconds::Float64`: the shortest time between two requests to the relay, or to the DID directory.
- `retry_wait_seconds::Vector{Float64}`: how long to wait before each retry of a request that failed with an HTTP status of `500` or above other than `501`, or with no response, and of an HTTP `429` that came without a `ratelimit-reset` header. The number of entries is the number of retries.

### Constructors
- `BlueskyClient(public_base_url::String, account_base_url::String, relay_base_url::String, plc_base_url::String, jetstream_url::String, handle::Union{Nothing,String}, app_password::Union{Nothing,String}, session::Union{Nothing,BlueskySession}, sign_ins::Int64, user_agent::String, timeout_seconds::Float64, public_interval_seconds::Float64, account_interval_seconds::Float64, relay_interval_seconds::Float64, retry_wait_seconds::Vector{Float64})`: returns a client with these values, unchecked, and a new `session_lock`.
- `BlueskyClient(; kwargs...)`: returns a client with the defaults, and with any field named as a keyword set to the value given. This constructor checks every value.
"""
mutable struct BlueskyClient

    # where the requests go -
    public_base_url::String
    account_base_url::String
    relay_base_url::String
    plc_base_url::String
    jetstream_url::String

    # who signs in, and the tokens of the session -
    handle::Union{Nothing,String}
    app_password::Union{Nothing,String}
    session::Union{Nothing,BlueskySession}
    sign_ins::Int64
    session_lock::ReentrantLock

    # how the requests are sent -
    user_agent::String
    timeout_seconds::Float64
    public_interval_seconds::Float64
    account_interval_seconds::Float64
    relay_interval_seconds::Float64
    retry_wait_seconds::Vector{Float64}

    function BlueskyClient(public_base_url::String, account_base_url::String,
        relay_base_url::String, plc_base_url::String, jetstream_url::String,
        handle::Union{Nothing,String}, app_password::Union{Nothing,String},
        session::Union{Nothing,BlueskySession}, sign_ins::Int64, user_agent::String,
        timeout_seconds::Float64, public_interval_seconds::Float64,
        account_interval_seconds::Float64, relay_interval_seconds::Float64,
        retry_wait_seconds::Vector{Float64})

        # build the client empty, then set each field by name, so that each
        # value can be checked against its field by reading one line -
        client = new();

        client.public_base_url = public_base_url;
        client.account_base_url = account_base_url;
        client.relay_base_url = relay_base_url;
        client.plc_base_url = plc_base_url;
        client.jetstream_url = jetstream_url;
        client.handle = handle;
        client.app_password = app_password;
        client.session = session;
        client.sign_ins = sign_ins;
        client.session_lock = ReentrantLock();
        client.user_agent = user_agent;
        client.timeout_seconds = timeout_seconds;
        client.public_interval_seconds = public_interval_seconds;
        client.account_interval_seconds = account_interval_seconds;
        client.relay_interval_seconds = relay_interval_seconds;
        client.retry_wait_seconds = retry_wait_seconds;

        return client;
    end
end

"""
    struct BlueskyError <: Exception

A request to Bluesky that failed. The error says whether Bluesky answered: the
`status` field holds the HTTP status of the answer, and holds `nothing` when
no answer came back, e.g. when the name of the host did not resolve or the
connection was refused. The error never holds a token or the app password.

### Fields
- `status::Union{Nothing,Int64}`: the HTTP status of the response, or `nothing` when there was no response.
- `error::String`: the name of the error that Bluesky sent, e.g. `"InvalidRequest"` or `"ExpiredToken"`, or `""` when the answer named none.
- `url::String`: the address of the request.
- `message::String`: the message that Bluesky sent, or the first 300 characters of the response body or of the transport error.

### Constructors
- `BlueskyError(status::Union{Nothing,Int64}, error::String, url::String, message::String)`: returns an error with these values.
"""
struct BlueskyError <: Exception
    status::Union{Nothing,Int64}
    error::String
    url::String
    message::String
end

"""
    Base.showerror(io::IO, error::BlueskyError)

Print a [`BlueskyError`](@ref) on one line: the HTTP status, the name of the
error when Bluesky sent one, and the address when Bluesky answered; "no
response" and the address when Bluesky did not. The message of the error
follows the address, when the error has a message.
"""
function Base.showerror(io::IO, error::BlueskyError)

    # no status means that no response came back -
    if (isnothing(error.status) == true)
        print(io, "BlueskyError: no response from $(error.url)");
    elseif (isempty(error.error) == true)
        print(io, "BlueskyError: HTTP $(error.status) from $(error.url)");
    else
        print(io, "BlueskyError: HTTP $(error.status) $(error.error) from $(error.url)");
    end

    # an answer can come with no text -
    if (isempty(error.message) == false)
        print(io, ": $(error.message)");
    end

    return nothing;
end

"""
    struct BlueskyRecorderHalt <: Exception

The error that ends the recorder or the gap filler when starting again at once
cannot help: a disk that is nearly full, a settings file or a filter file that
cannot be used, a damaged position file, or another copy that already holds
the data folder.

A person has to fix the cause of every halt but one. A data folder that another
copy holds is free again when that copy ends, so the halt for a held data folder
has `retry` set to `true`.

The script `scripts/record.jl` ends with the exit code `0` after a halt that a
person has to fix, so that launchd does not start the recorder again. After a
halt with `retry`, the script ends with the exit code `75`, and launchd starts
the recorder again.

### Fields
- `reason::String`: what stopped the recorder, and what to fix.
- `retry::Bool`: whether a later start can work with nothing fixed.
"""
struct BlueskyRecorderHalt <: Exception
    reason::String
    retry::Bool
end

"""
    BlueskyRecorderHalt(reason::AbstractString) -> BlueskyRecorderHalt

A halt that a person has to fix: the `retry` field is `false`.
"""
function BlueskyRecorderHalt(reason::AbstractString)::BlueskyRecorderHalt
    return BlueskyRecorderHalt(String(reason), false);
end

"""
    Base.showerror(io::IO, halt::BlueskyRecorderHalt)

Print the reason of the halt.
"""
function Base.showerror(io::IO, halt::BlueskyRecorderHalt)
    print(io, halt.reason);
end

"""
    Base.show(io::IO, session::BlueskySession)

Print a [`BlueskySession`](@ref) on one line: the handle, the DID, and the time
the access token expires. The printed form never shows a token.
"""
function Base.show(io::IO, session::BlueskySession)

    # the expiry as a UTC time, which is easier to read than seconds since 1970 -
    expires = unix2datetime(session.access_expires_unix);
    print(io, "BlueskySession(handle = $(session.handle), did = $(session.did), access token expires $(expires) UTC)");

    return nothing;
end

"""
    Base.show(io::IO, client::BlueskyClient)

Print a [`BlueskyClient`](@ref) on one line: the handle, whether the client has
signed in, and the public and account hosts. The printed form never shows the
app password or a token.
"""
function Base.show(io::IO, client::BlueskyClient)

    # a client without a handle reads public methods only -
    handle = "none";
    if (isnothing(client.handle) == false)
        handle = client.handle;
    end
    signed_in = (isnothing(client.session) == false);

    print(io, "BlueskyClient(handle = $(handle), signed in = $(signed_in), " *
        "public = $(client.public_base_url), account = $(client.account_base_url))");

    return nothing;
end

# === THE SESSION, THE CLIENT, AND THE ERROR ABOVE HERE ====================== #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #

# the endpoint models, one file for each group -
include("types/Actor.jl");
include("types/Feed.jl");
include("types/Notification.jl");
include("types/Unspecced.jl");
include("types/Account.jl");
include("types/Graph.jl");
include("types/Label.jl");
include("types/Identity.jl");
include("types/Repo.jl");
include("types/Sync.jl");
