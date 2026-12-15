# =============================================================================
# BlueskySDK | the smoke test: every endpoint model against Bluesky
# =============================================================================
# Send one request of every endpoint model through the package, against
# Bluesky, and print one line for each model: the number of rows and columns
# of the table, the size of the saved file, or the error.
#
# A model that returns JSON uses the parameters of its fixture capture, from
# scripts/fixture_requests.jl. Of the five models that return a file, three
# read the repository of bsky.app at the server that hosts it, and two
# download the whole repository of the signed-in account into a temporary
# directory.
#
# The script reads the handle and the app password from config/credentials.toml,
# prints neither, and signs in once. The script exits with the status 1 when a
# model returns an error.
#
#   julia --project=. --startup-file=no scripts/smoke.jl
# =============================================================================
using BlueskySDK
using DataFrames
import HTTP
import JSON

# the requests of the fixture captures, and the helpers that find their inputs -
include(joinpath(@__DIR__, "fixture_requests.jl"));

"""
    every_fixture(name::String) -> Bool

Accept every fixture, so that the smoke test sends the request of each one.
"""
function every_fixture(name::String)::Bool
    return true;
end

"""
    endpoint_types() -> Vector{Type}

Every exported endpoint model of BlueskySDK: each concrete type below
`AbstractBlueskyEndpointModel`.
"""
function endpoint_types()::Vector{Type}

    types = Type[];
    for name ∈ names(BlueskySDK)
        value = getfield(BlueskySDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false && value <: AbstractBlueskyEndpointModel)
            push!(types, value);
        end
    end

    return types;
end

"""
    model_of(method::String) -> Type

The endpoint model of the Bluesky method `method`, e.g.
`MyBlueskyFeedGetAuthorFeedEndpointModel` for `"app.bsky.feed.getAuthorFeed"`.
"""
function model_of(method::String)::Type

    for model ∈ endpoint_types()
        if (BlueskySDK._method(model) == method)
            return model;
        end
    end

    error("no endpoint model has the method $(method)");
end

"""
    host_argument(client::BlueskyClient, model::Type, host::String) -> Union{Nothing,String}

The `host` argument of `api` for a request to `host`: `nothing` when `host` is
the host of the model's method, so that the call uses the package's own
choice of host, and `host` otherwise.
"""
function host_argument(client::BlueskyClient, model::Type, host::String)::Union{Nothing,String}

    own_host = Dict(:public => client.public_base_url, :account => client.account_base_url,
        :relay => client.relay_base_url)[BlueskySDK._host_kind(model)];
    if (host == own_host)
        return nothing;
    end

    return host;
end

"""
    data_of(pairs::Vector{Pair{String,Any}}, account_did::String) -> NamedTuple

The data of `build` for the parameters `pairs`, with `SIGNED_IN_ACCOUNT`
replaced by the DID of the signed-in account.
"""
function data_of(pairs::Vector{Pair{String,Any}}, account_did::String)::NamedTuple

    keys = Symbol[];
    values = Any[];
    for (key, value) ∈ pairs
        if (value == SIGNED_IN_ACCOUNT)
            value = account_did;
        end
        push!(keys, Symbol(key));
        push!(values, value);
    end

    return NamedTuple{Tuple(keys)}(Tuple(values));
end

"""
    report(model::Type, detail::String) -> Nothing

Print the line of one model: its name and the detail, e.g. the size of its table.
"""
function report(model::Type, detail::String)::Nothing

    println(rpad(string(nameof(model)), 68), detail);

    return nothing;
end

"""
    error_text(exception) -> String

The first line of the message of `exception`, at most 160 characters long.
"""
function error_text(exception)::String

    text = sprint(showerror, exception);

    return "ERROR: " * first(first(split(text, '\n')), 160);
end

"""
    smoke_table(client::BlueskyClient, model::Type, data::NamedTuple, host::Union{Nothing,String}) -> Bool

Build `model` from `data`, read one page with `api`, and print the size of
the table, or the error. Returns `true` when the call succeeded.
"""
function smoke_table(client::BlueskyClient, model::Type, data::NamedTuple, host::Union{Nothing,String})::Bool

    try
        table = api(client, build(model, data); host = host);
        report(model, "$(nrow(table)) rows, $(ncol(table)) columns");
        return true;
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        report(model, error_text(exception));
        return false;
    end
end

"""
    smoke_file(client::BlueskyClient, model::Type, data::NamedTuple, host::Union{Nothing,String},
        directory::String) -> Bool

Build `model` from `data`, save its file with `download` in `directory`, and
print the size of the file, or the error. Returns `true` when the call succeeded.
"""
function smoke_file(client::BlueskyClient, model::Type, data::NamedTuple, host::Union{Nothing,String},
    directory::String)::Bool

    try
        path = download(client, build(model, data), directory; host = host);
        report(model, "$(filesize(path)) bytes in $(basename(path))");
        return true;
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        report(model, error_text(exception));
        return false;
    end
end

"""
    main() -> Int

Send one request of every endpoint model, print one line for each, and
return the number of models that returned an error.
"""
function main()::Int

    # the client reads config/credentials.toml, and signs in once -
    client = load_client();
    session = BlueskySDK._session!(client);
    failures = 0;
    done = Type[];

    # the models that return JSON, with the parameters of their fixture captures -
    for request ∈ fixture_requests(client, every_fixture)
        model = model_of(request.method);
        data = data_of(request.pairs, session.did);
        if (smoke_table(client, model, data, host_argument(client, model, request.host)) == false)
            failures = failures + 1;
        end
        push!(done, model);
    end

    # the inputs of the models that return a file: a file, the latest commit, and a post of bsky.app -
    bsky_pds = resolve_pds(client, "bsky.app");
    bsky = api(client, build(MyBlueskyIdentityResolveHandleEndpointModel, (handle = "bsky.app",))).did[1];
    blobs = api(client, build(MyBlueskySyncListBlobsEndpointModel, (did = bsky, limit = 1)); host = bsky_pds);
    commit = api(client, build(MyBlueskySyncGetLatestCommitEndpointModel, (did = bsky,)); host = bsky_pds);
    posts = api(client, build(MyBlueskyRepoListRecordsEndpointModel, (repo = bsky, collection = "app.bsky.feed.post",
        limit = 1)); host = bsky_pds);
    rkey = String(last(split(posts.uri[1], "/")));

    # the models that return a file: three at the server of bsky.app, and two for the signed-in account -
    files = Tuple{Type,NamedTuple,Union{Nothing,String}}[
        (MyBlueskySyncGetBlobEndpointModel, (did = bsky, cid = blobs.cid[1]), bsky_pds),
        (MyBlueskySyncGetBlocksEndpointModel, (did = bsky, cids = [commit.cid[1]]), bsky_pds),
        (MyBlueskySyncGetRecordEndpointModel, (did = bsky, collection = "app.bsky.feed.post", rkey = rkey), bsky_pds),
        (MyBlueskySyncGetCheckoutEndpointModel, (did = session.did,), nothing),
        (MyBlueskySyncGetRepoEndpointModel, (did = session.did,), nothing)];
    directory = mktempdir();
    for (model, data, host) ∈ files
        if (smoke_file(client, model, data, host, directory) == false)
            failures = failures + 1;
        end
        push!(done, model);
    end

    # a model without a request is a gap in the smoke test -
    for model ∈ endpoint_types()
        if (in(model, done) == false)
            report(model, "ERROR: the smoke test sends no request of this model");
            failures = failures + 1;
        end
    end

    println("$(length(unique(done))) models, $(failures) errors, $(client.sign_ins) sign-in");

    return failures;
end

failures = main();
if (failures > 0)
    exit(1);
end
