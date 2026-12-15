# =============================================================================
# BlueskySDK | the build methods of the repo group
# =============================================================================
# The build(...) method of each model of com.atproto.repo, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === com.atproto.repo.getRecord BELOW HERE ================================= #
_method(::Type{MyBlueskyRepoGetRecordEndpointModel})::String = "com.atproto.repo.getRecord";
_host_kind(::Type{MyBlueskyRepoGetRecordEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyRepoGetRecordEndpointModel})::Function = process_records_response_dataframe;

"""
    build(model::Type{MyBlueskyRepoGetRecordEndpointModel}, data::NamedTuple) -> MyBlueskyRepoGetRecordEndpointModel

Build the endpoint model for `com.atproto.repo.getRecord` from `data`, and check every value.
This endpoint returns one record of an account's repository, e.g. a post or a like, as one row with its at:// address, its CID, and its value.

### Arguments
- `model::Type{MyBlueskyRepoGetRecordEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `repo::String` (required): the account whose repository to read, as a handle or a DID.
    - `collection::String` (required): the collection, the kind of record, e.g. `"app.bsky.feed.post"`.
    - `rkey::String` (required): the key of the record, the last part of its at:// address.
    - `cid::String` (optional): the CID of one version of the record.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyRepoGetRecordEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `repo` or `collection` or `rkey` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyRepoGetRecordEndpointModel, (repo = "bsky.app", collection = "app.bsky.feed.post", rkey = "3l6oveex3ii2l"));
```
"""
function build(model::Type{MyBlueskyRepoGetRecordEndpointModel}, data::NamedTuple)::MyBlueskyRepoGetRecordEndpointModel

    name = "MyBlueskyRepoGetRecordEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.repo = _assert_text(_required_value(data, :repo, String, name), "repo", name);
    endpoint.collection = _assert_text(_required_value(data, :collection, String, name), "collection", name);
    endpoint.rkey = _assert_text(_required_value(data, :rkey, String, name), "rkey", name);
    endpoint.cid = _optional_value(data, :cid, String, name);

    return endpoint;
end
# === com.atproto.repo.getRecord ABOVE HERE ================================= #

# === com.atproto.repo.describeRepo BELOW HERE ============================== #
_method(::Type{MyBlueskyRepoDescribeRepoEndpointModel})::String = "com.atproto.repo.describeRepo";
_host_kind(::Type{MyBlueskyRepoDescribeRepoEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyRepoDescribeRepoEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyRepoDescribeRepoEndpointModel})::Vector{String} = ["handle", "did", "didDoc", "collections", "handleIsCorrect"];

"""
    build(model::Type{MyBlueskyRepoDescribeRepoEndpointModel}, data::NamedTuple) -> MyBlueskyRepoDescribeRepoEndpointModel

Build the endpoint model for `com.atproto.repo.describeRepo` from `data`, and check every value.
This endpoint returns an account's handle, DID, DID document, and the collections, the kinds of record, in its repository, as one row.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Arguments
- `model::Type{MyBlueskyRepoDescribeRepoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `repo::String` (required): the account whose repository to read, as a handle or a DID.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyRepoDescribeRepoEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `repo` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyRepoDescribeRepoEndpointModel, (repo = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyRepoDescribeRepoEndpointModel}, data::NamedTuple)::MyBlueskyRepoDescribeRepoEndpointModel

    name = "MyBlueskyRepoDescribeRepoEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.repo = _assert_text(_required_value(data, :repo, String, name), "repo", name);

    return endpoint;
end
# === com.atproto.repo.describeRepo ABOVE HERE ============================== #

# === com.atproto.repo.listRecords BELOW HERE =============================== #
_method(::Type{MyBlueskyRepoListRecordsEndpointModel})::String = "com.atproto.repo.listRecords";
_host_kind(::Type{MyBlueskyRepoListRecordsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyRepoListRecordsEndpointModel})::Function = process_records_response_dataframe;

"""
    build(model::Type{MyBlueskyRepoListRecordsEndpointModel}, data::NamedTuple) -> MyBlueskyRepoListRecordsEndpointModel

Build the endpoint model for `com.atproto.repo.listRecords` from `data`, and check every value.
This endpoint returns the records of one collection of an account's repository, e.g. its posts, newest first, one row per record.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Arguments
- `model::Type{MyBlueskyRepoListRecordsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `repo::String` (required): the account whose repository to read, as a handle or a DID.
    - `collection::String` (required): the collection, the kind of record, e.g. `"app.bsky.feed.post"`.
    - `limit::Int64` (optional): the largest number of records to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `reverse::Bool` (optional): `true` returns the records oldest first.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyRepoListRecordsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `repo` or `collection` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyRepoListRecordsEndpointModel, (repo = "bsky.app", collection = "app.bsky.feed.post", limit = 100));
```
"""
function build(model::Type{MyBlueskyRepoListRecordsEndpointModel}, data::NamedTuple)::MyBlueskyRepoListRecordsEndpointModel

    name = "MyBlueskyRepoListRecordsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.repo = _assert_text(_required_value(data, :repo, String, name), "repo", name);
    endpoint.collection = _assert_text(_required_value(data, :collection, String, name), "collection", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.reverse = _optional_value(data, :reverse, Bool, name);

    return endpoint;
end
# === com.atproto.repo.listRecords ABOVE HERE =============================== #

# === com.atproto.repo.listMissingBlobs BELOW HERE ========================== #
_method(::Type{MyBlueskyRepoListMissingBlobsEndpointModel})::String = "com.atproto.repo.listMissingBlobs";
_host_kind(::Type{MyBlueskyRepoListMissingBlobsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyRepoListMissingBlobsEndpointModel})::Function = process_list_response_dataframe;
_list_key(::Type{MyBlueskyRepoListMissingBlobsEndpointModel})::String = "blobs";
_columns(::Type{MyBlueskyRepoListMissingBlobsEndpointModel})::Vector{String} = ["cid", "recordUri"];

"""
    build(model::Type{MyBlueskyRepoListMissingBlobsEndpointModel}, data::NamedTuple) -> MyBlueskyRepoListMissingBlobsEndpointModel

Build the endpoint model for `com.atproto.repo.listMissingBlobs` from `data`, and check every value.
This endpoint returns the files, e.g. pictures, that the records of the signed-in account name and that its server does not hold, one row per file. The method serves the move of an account to another server.

On 2026-12-15, the account's host answered with sign-in, and the server that hosts `bsky.app` refused the request without sign-in (`401`).

### Arguments
- `model::Type{MyBlueskyRepoListMissingBlobsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of files to return, between `1` and `1000`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyRepoListMissingBlobsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyRepoListMissingBlobsEndpointModel, (limit = 500,));
```
"""
function build(model::Type{MyBlueskyRepoListMissingBlobsEndpointModel}, data::NamedTuple)::MyBlueskyRepoListMissingBlobsEndpointModel

    name = "MyBlueskyRepoListMissingBlobsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 1000, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === com.atproto.repo.listMissingBlobs ABOVE HERE ========================== #

