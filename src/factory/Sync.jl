# =============================================================================
# BlueskySDK | the build methods of the sync group
# =============================================================================
# The build(...) method of each model of com.atproto.sync, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table or, for a model
# that returns a file, the extension of the file.
# =============================================================================

# === com.atproto.sync.getHead BELOW HERE =================================== #
_method(::Type{MyBlueskySyncGetHeadEndpointModel})::String = "com.atproto.sync.getHead";
_host_kind(::Type{MyBlueskySyncGetHeadEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskySyncGetHeadEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskySyncGetHeadEndpointModel})::Vector{String} = ["root"];

"""
    build(model::Type{MyBlueskySyncGetHeadEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetHeadEndpointModel

Build the endpoint model for `com.atproto.sync.getHead` from `data`, and check every value.
This endpoint returns the CID of the latest commit of an account's repository, as one row with the column `root`. Bluesky marks this method as replaced by `com.atproto.sync.getLatestCommit`.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncGetHeadEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetHeadEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetHeadEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
```
"""
function build(model::Type{MyBlueskySyncGetHeadEndpointModel}, data::NamedTuple)::MyBlueskySyncGetHeadEndpointModel

    name = "MyBlueskySyncGetHeadEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);

    return endpoint;
end
# === com.atproto.sync.getHead ABOVE HERE =================================== #

# === com.atproto.sync.getLatestCommit BELOW HERE =========================== #
_method(::Type{MyBlueskySyncGetLatestCommitEndpointModel})::String = "com.atproto.sync.getLatestCommit";
_host_kind(::Type{MyBlueskySyncGetLatestCommitEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskySyncGetLatestCommitEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskySyncGetLatestCommitEndpointModel})::Vector{String} = ["cid", "rev"];

"""
    build(model::Type{MyBlueskySyncGetLatestCommitEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetLatestCommitEndpointModel

Build the endpoint model for `com.atproto.sync.getLatestCommit` from `data`, and check every value.
This endpoint returns the CID and the revision of the latest commit of an account's repository, as one row.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncGetLatestCommitEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetLatestCommitEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetLatestCommitEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
```
"""
function build(model::Type{MyBlueskySyncGetLatestCommitEndpointModel}, data::NamedTuple)::MyBlueskySyncGetLatestCommitEndpointModel

    name = "MyBlueskySyncGetLatestCommitEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);

    return endpoint;
end
# === com.atproto.sync.getLatestCommit ABOVE HERE =========================== #

# === com.atproto.sync.getRepoStatus BELOW HERE ============================= #
_method(::Type{MyBlueskySyncGetRepoStatusEndpointModel})::String = "com.atproto.sync.getRepoStatus";
_host_kind(::Type{MyBlueskySyncGetRepoStatusEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskySyncGetRepoStatusEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskySyncGetRepoStatusEndpointModel})::Vector{String} = ["did", "active", "status", "rev"];

"""
    build(model::Type{MyBlueskySyncGetRepoStatusEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetRepoStatusEndpointModel

Build the endpoint model for `com.atproto.sync.getRepoStatus` from `data`, and check every value.
This endpoint returns whether an account is active on the server that answers, the reason when it is not, e.g. `"deactivated"`, and the revision of its repository, as one row.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncGetRepoStatusEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetRepoStatusEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetRepoStatusEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
```
"""
function build(model::Type{MyBlueskySyncGetRepoStatusEndpointModel}, data::NamedTuple)::MyBlueskySyncGetRepoStatusEndpointModel

    name = "MyBlueskySyncGetRepoStatusEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);

    return endpoint;
end
# === com.atproto.sync.getRepoStatus ABOVE HERE ============================= #

# === com.atproto.sync.listBlobs BELOW HERE ================================= #
_method(::Type{MyBlueskySyncListBlobsEndpointModel})::String = "com.atproto.sync.listBlobs";
_host_kind(::Type{MyBlueskySyncListBlobsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskySyncListBlobsEndpointModel})::Function = process_list_response_dataframe;
_list_key(::Type{MyBlueskySyncListBlobsEndpointModel})::String = "cids";
_columns(::Type{MyBlueskySyncListBlobsEndpointModel})::Vector{String} = ["cid"];

"""
    build(model::Type{MyBlueskySyncListBlobsEndpointModel}, data::NamedTuple) -> MyBlueskySyncListBlobsEndpointModel

Build the endpoint model for `com.atproto.sync.listBlobs` from `data`, and check every value.
This endpoint returns the CIDs of the files, e.g. pictures and videos, of an account's repository, one row per file, with the one column `cid`.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncListBlobsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.
    - `since::String` (optional): a revision of the repository, to return only the files added after it.
    - `limit::Int64` (optional): the largest number of files to return, between `1` and `1000`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncListBlobsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskySyncListBlobsEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur", limit = 1000));
```
"""
function build(model::Type{MyBlueskySyncListBlobsEndpointModel}, data::NamedTuple)::MyBlueskySyncListBlobsEndpointModel

    name = "MyBlueskySyncListBlobsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);
    endpoint.since = _optional_value(data, :since, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 1000, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === com.atproto.sync.listBlobs ABOVE HERE ================================= #

# === com.atproto.sync.listRepos BELOW HERE ================================= #
_method(::Type{MyBlueskySyncListReposEndpointModel})::String = "com.atproto.sync.listRepos";
_host_kind(::Type{MyBlueskySyncListReposEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskySyncListReposEndpointModel})::Function = process_repos_response_dataframe;

"""
    build(model::Type{MyBlueskySyncListReposEndpointModel}, data::NamedTuple) -> MyBlueskySyncListReposEndpointModel

Build the endpoint model for `com.atproto.sync.listRepos` from `data`, and check every value.
This endpoint returns the repositories on the server that answers, one row per repository, with the DID, the latest commit, and the revision of each.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered.

### Arguments
- `model::Type{MyBlueskySyncListReposEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of repositories to return, between `1` and `1000`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncListReposEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskySyncListReposEndpointModel, (limit = 1000,));
```
"""
function build(model::Type{MyBlueskySyncListReposEndpointModel}, data::NamedTuple)::MyBlueskySyncListReposEndpointModel

    name = "MyBlueskySyncListReposEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 1000, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === com.atproto.sync.listRepos ABOVE HERE ================================= #

# === com.atproto.sync.getBlob BELOW HERE =================================== #
_method(::Type{MyBlueskySyncGetBlobEndpointModel})::String = "com.atproto.sync.getBlob";
_host_kind(::Type{MyBlueskySyncGetBlobEndpointModel})::Symbol = :account;
_file_extension(::Type{MyBlueskySyncGetBlobEndpointModel})::String = ".bin";
_default_handler(::Type{MyBlueskySyncGetBlobEndpointModel})::Function = _binary_handler;

"""
    build(model::Type{MyBlueskySyncGetBlobEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetBlobEndpointModel

Build the endpoint model for `com.atproto.sync.getBlob` from `data`, and check every value.
This endpoint returns one file of an account's repository, e.g. a picture, as the server holds it. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Arguments
- `model::Type{MyBlueskySyncGetBlobEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose file to read.
    - `cid::String` (required): the CID of the file.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetBlobEndpointModel`: the model, ready to pass to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` or `cid` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetBlobEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur", cid = "bafkreia2z7vm5iuxqtf76p6vqsxcwj5x6pqyu3s75j3xhaezyadxerw7fi"));
```
"""
function build(model::Type{MyBlueskySyncGetBlobEndpointModel}, data::NamedTuple)::MyBlueskySyncGetBlobEndpointModel

    name = "MyBlueskySyncGetBlobEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);
    endpoint.cid = _assert_text(_required_value(data, :cid, String, name), "cid", name);

    return endpoint;
end
# === com.atproto.sync.getBlob ABOVE HERE =================================== #

# === com.atproto.sync.getBlocks BELOW HERE ================================= #
_method(::Type{MyBlueskySyncGetBlocksEndpointModel})::String = "com.atproto.sync.getBlocks";
_host_kind(::Type{MyBlueskySyncGetBlocksEndpointModel})::Symbol = :account;
_file_extension(::Type{MyBlueskySyncGetBlocksEndpointModel})::String = ".car";
_default_handler(::Type{MyBlueskySyncGetBlocksEndpointModel})::Function = _binary_handler;

"""
    build(model::Type{MyBlueskySyncGetBlocksEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetBlocksEndpointModel

Build the endpoint model for `com.atproto.sync.getBlocks` from `data`, and check every value.
This endpoint returns blocks of an account's repository, named by their CIDs, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncGetBlocksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose blocks to read.
    - `cids::Vector{String}` (required): the CIDs of the blocks, at least `1`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetBlocksEndpointModel`: the model, ready to pass to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` or `cids` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskySyncGetBlocksEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur", cids = ["bafyreid2ifn2tu6hiw2bc3ardxdaetny2hkw35fwjg3cnvs4lh22zuhchy"]));
```
"""
function build(model::Type{MyBlueskySyncGetBlocksEndpointModel}, data::NamedTuple)::MyBlueskySyncGetBlocksEndpointModel

    name = "MyBlueskySyncGetBlocksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);
    endpoint.cids = _assert_items(_required_value(data, :cids, Vector{String}, name), 1, typemax(Int64), "cids", name);

    return endpoint;
end
# === com.atproto.sync.getBlocks ABOVE HERE ================================= #

# === com.atproto.sync.getCheckout BELOW HERE =============================== #
_method(::Type{MyBlueskySyncGetCheckoutEndpointModel})::String = "com.atproto.sync.getCheckout";
_host_kind(::Type{MyBlueskySyncGetCheckoutEndpointModel})::Symbol = :account;
_file_extension(::Type{MyBlueskySyncGetCheckoutEndpointModel})::String = ".car";
_default_handler(::Type{MyBlueskySyncGetCheckoutEndpointModel})::Function = _binary_handler;

"""
    build(model::Type{MyBlueskySyncGetCheckoutEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetCheckoutEndpointModel

Build the endpoint model for `com.atproto.sync.getCheckout` from `data`, and check every value.
This endpoint returns the whole repository of an account, as a CAR file, the file format of a repository. Bluesky marks this method as replaced by `com.atproto.sync.getRepo`. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts the signed-in account without sign-in both returned the repository of the signed-in account.

### Arguments
- `model::Type{MyBlueskySyncGetCheckoutEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetCheckoutEndpointModel`: the model, ready to pass to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetCheckoutEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
```
"""
function build(model::Type{MyBlueskySyncGetCheckoutEndpointModel}, data::NamedTuple)::MyBlueskySyncGetCheckoutEndpointModel

    name = "MyBlueskySyncGetCheckoutEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);

    return endpoint;
end
# === com.atproto.sync.getCheckout ABOVE HERE =============================== #

# === com.atproto.sync.getRecord BELOW HERE ================================= #
_method(::Type{MyBlueskySyncGetRecordEndpointModel})::String = "com.atproto.sync.getRecord";
_host_kind(::Type{MyBlueskySyncGetRecordEndpointModel})::Symbol = :account;
_file_extension(::Type{MyBlueskySyncGetRecordEndpointModel})::String = ".car";
_default_handler(::Type{MyBlueskySyncGetRecordEndpointModel})::Function = _binary_handler;

"""
    build(model::Type{MyBlueskySyncGetRecordEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetRecordEndpointModel

Build the endpoint model for `com.atproto.sync.getRecord` from `data`, and check every value.
This endpoint returns one record of an account's repository, with the blocks that prove that the repository holds it, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Arguments
- `model::Type{MyBlueskySyncGetRecordEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose record to read.
    - `collection::String` (required): the collection, the kind of record, e.g. `"app.bsky.feed.post"`.
    - `rkey::String` (required): the key of the record, the last part of its at:// address.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetRecordEndpointModel`: the model, ready to pass to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` or `collection` or `rkey` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetRecordEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur", collection = "app.bsky.feed.post", rkey = "3l6oveex3ii2l"));
```
"""
function build(model::Type{MyBlueskySyncGetRecordEndpointModel}, data::NamedTuple)::MyBlueskySyncGetRecordEndpointModel

    name = "MyBlueskySyncGetRecordEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);
    endpoint.collection = _assert_text(_required_value(data, :collection, String, name), "collection", name);
    endpoint.rkey = _assert_text(_required_value(data, :rkey, String, name), "rkey", name);

    return endpoint;
end
# === com.atproto.sync.getRecord ABOVE HERE ================================= #

# === com.atproto.sync.getRepo BELOW HERE =================================== #
_method(::Type{MyBlueskySyncGetRepoEndpointModel})::String = "com.atproto.sync.getRepo";
_host_kind(::Type{MyBlueskySyncGetRepoEndpointModel})::Symbol = :account;
_file_extension(::Type{MyBlueskySyncGetRepoEndpointModel})::String = ".car";
_default_handler(::Type{MyBlueskySyncGetRepoEndpointModel})::Function = _binary_handler;

"""
    build(model::Type{MyBlueskySyncGetRepoEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetRepoEndpointModel

Build the endpoint model for `com.atproto.sync.getRepo` from `data`, and check every value.
This endpoint returns the whole repository of an account, every record it holds, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts the signed-in account without sign-in both returned the repository of the signed-in account.

### Arguments
- `model::Type{MyBlueskySyncGetRepoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `did::String` (required): the DID of the account whose repository to read.
    - `since::String` (optional): a revision of the repository, to return only the changes after it.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetRepoEndpointModel`: the model, ready to pass to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `did` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetRepoEndpointModel, (did = "did:plc:z72i7hdynmk6r22z27h6tvur",));
```
"""
function build(model::Type{MyBlueskySyncGetRepoEndpointModel}, data::NamedTuple)::MyBlueskySyncGetRepoEndpointModel

    name = "MyBlueskySyncGetRepoEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.did = _assert_text(_required_value(data, :did, String, name), "did", name);
    endpoint.since = _optional_value(data, :since, String, name);

    return endpoint;
end
# === com.atproto.sync.getRepo ABOVE HERE =================================== #

# === com.atproto.sync.listHosts BELOW HERE ================================= #
_method(::Type{MyBlueskySyncListHostsEndpointModel})::String = "com.atproto.sync.listHosts";
_host_kind(::Type{MyBlueskySyncListHostsEndpointModel})::Symbol = :relay;
_default_handler(::Type{MyBlueskySyncListHostsEndpointModel})::Function = process_hosts_response_dataframe;

"""
    build(model::Type{MyBlueskySyncListHostsEndpointModel}, data::NamedTuple) -> MyBlueskySyncListHostsEndpointModel

Build the endpoint model for `com.atproto.sync.listHosts` from `data`, and check every value.
This endpoint returns the servers that the relay collects updates from, one row per server, with its number of accounts.

### Arguments
- `model::Type{MyBlueskySyncListHostsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of servers to return, between `1` and `1000`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncListHostsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskySyncListHostsEndpointModel, (limit = 1000,));
```
"""
function build(model::Type{MyBlueskySyncListHostsEndpointModel}, data::NamedTuple)::MyBlueskySyncListHostsEndpointModel

    name = "MyBlueskySyncListHostsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 1000, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === com.atproto.sync.listHosts ABOVE HERE ================================= #

# === com.atproto.sync.getHostStatus BELOW HERE ============================= #
_method(::Type{MyBlueskySyncGetHostStatusEndpointModel})::String = "com.atproto.sync.getHostStatus";
_host_kind(::Type{MyBlueskySyncGetHostStatusEndpointModel})::Symbol = :relay;
_default_handler(::Type{MyBlueskySyncGetHostStatusEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskySyncGetHostStatusEndpointModel})::Vector{String} = ["hostname", "seq", "accountCount", "status"];

"""
    build(model::Type{MyBlueskySyncGetHostStatusEndpointModel}, data::NamedTuple) -> MyBlueskySyncGetHostStatusEndpointModel

Build the endpoint model for `com.atproto.sync.getHostStatus` from `data`, and check every value.
This endpoint returns the state of one server that the relay collects updates from, as one row.

### Arguments
- `model::Type{MyBlueskySyncGetHostStatusEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `hostname::String` (required): the name of the server, without `https://`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncGetHostStatusEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `hostname` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskySyncGetHostStatusEndpointModel, (hostname = "puffball.us-east.host.bsky.network",));
```
"""
function build(model::Type{MyBlueskySyncGetHostStatusEndpointModel}, data::NamedTuple)::MyBlueskySyncGetHostStatusEndpointModel

    name = "MyBlueskySyncGetHostStatusEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.hostname = _assert_text(_required_value(data, :hostname, String, name), "hostname", name);

    return endpoint;
end
# === com.atproto.sync.getHostStatus ABOVE HERE ============================= #

# === com.atproto.sync.listReposByCollection BELOW HERE ===================== #
_method(::Type{MyBlueskySyncListReposByCollectionEndpointModel})::String = "com.atproto.sync.listReposByCollection";
_host_kind(::Type{MyBlueskySyncListReposByCollectionEndpointModel})::Symbol = :relay;
_default_handler(::Type{MyBlueskySyncListReposByCollectionEndpointModel})::Function = process_repos_response_dataframe;

"""
    build(model::Type{MyBlueskySyncListReposByCollectionEndpointModel}, data::NamedTuple) -> MyBlueskySyncListReposByCollectionEndpointModel

Build the endpoint model for `com.atproto.sync.listReposByCollection` from `data`, and check every value.
This endpoint returns the DIDs of the accounts whose repositories hold at least one record of a collection, one row per account.

### Arguments
- `model::Type{MyBlueskySyncListReposByCollectionEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `collection::String` (required): the collection, the kind of record, e.g. `"app.bsky.feed.post"`.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `2000`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskySyncListReposByCollectionEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `collection` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskySyncListReposByCollectionEndpointModel, (collection = "app.bsky.feed.post", limit = 2000));
```
"""
function build(model::Type{MyBlueskySyncListReposByCollectionEndpointModel}, data::NamedTuple)::MyBlueskySyncListReposByCollectionEndpointModel

    name = "MyBlueskySyncListReposByCollectionEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.collection = _assert_text(_required_value(data, :collection, String, name), "collection", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 2000, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === com.atproto.sync.listReposByCollection ABOVE HERE ===================== #

