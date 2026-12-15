# =============================================================================
# BlueskySDK | the models of the repo group
# =============================================================================
# One model for each read method of com.atproto.repo: the records of one
# account's repository, and a description of the repository.
# =============================================================================

"""
    mutable struct MyBlueskyRepoGetRecordEndpointModel <: AbstractBlueskyRepoEndpointModel

Endpoint model for the Bluesky method `com.atproto.repo.getRecord`,
`GET /xrpc/com.atproto.repo.getRecord` at the public AppView. This endpoint
returns one record of an account's repository, e.g. a post or a like, as one row with its at:// address, its CID, and its value.

### Fields
- `repo::String`: the account whose repository to read, as a handle, e.g. `"bsky.app"`, or as a DID.
- `collection::String`: the collection, the kind of record, e.g. `"app.bsky.feed.post"` for posts.
- `rkey::String`: the key of the record in its collection, the last part of its at:// address, e.g. `"3l6oveex3ii2l"`.
- `cid::Union{Nothing,String}`: the CID, the content hash, of one version of the record. Bluesky returns the latest version when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyRepoGetRecordEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyRepoGetRecordEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyRepoGetRecordEndpointModel <: AbstractBlueskyRepoEndpointModel

    # data -
    repo::String
    collection::String
    rkey::String
    cid::Union{Nothing,String}

    # methods -
    MyBlueskyRepoGetRecordEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyRepoDescribeRepoEndpointModel <: AbstractBlueskyRepoEndpointModel

Endpoint model for the Bluesky method `com.atproto.repo.describeRepo`,
`GET /xrpc/com.atproto.repo.describeRepo` at the account's host, with the token of the signed-in account. This endpoint
returns an account's handle, DID, DID document, and the collections, the kinds of record, in its repository, as one row.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Fields
- `repo::String`: the account whose repository to read, as a handle, e.g. `"bsky.app"`, or as a DID.

### Constructors
- `MyBlueskyRepoDescribeRepoEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyRepoDescribeRepoEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyRepoDescribeRepoEndpointModel <: AbstractBlueskyRepoEndpointModel

    # data -
    repo::String

    # methods -
    MyBlueskyRepoDescribeRepoEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyRepoListRecordsEndpointModel <: AbstractBlueskyRepoEndpointModel

Endpoint model for the Bluesky method `com.atproto.repo.listRecords`,
`GET /xrpc/com.atproto.repo.listRecords` at the account's host, with the token of the signed-in account. This endpoint
returns the records of one collection of an account's repository, e.g. its posts, newest first, one row per record.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Fields
- `repo::String`: the account whose repository to read, as a handle, e.g. `"bsky.app"`, or as a DID.
- `collection::String`: the collection, the kind of record, e.g. `"app.bsky.feed.post"` for posts.
- `limit::Union{Nothing,Int64}`: the largest number of records to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest record. Optional; `nothing` leaves it out of the request.
- `reverse::Union{Nothing,Bool}`: `true` returns the records oldest first. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyRepoListRecordsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyRepoListRecordsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyRepoListRecordsEndpointModel <: AbstractBlueskyRepoEndpointModel

    # data -
    repo::String
    collection::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}
    reverse::Union{Nothing,Bool}

    # methods -
    MyBlueskyRepoListRecordsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyRepoListMissingBlobsEndpointModel <: AbstractBlueskyRepoEndpointModel

Endpoint model for the Bluesky method `com.atproto.repo.listMissingBlobs`,
`GET /xrpc/com.atproto.repo.listMissingBlobs` at the account's host, with the token of the signed-in account. This endpoint
returns the files, e.g. pictures, that the records of the signed-in account name and that its server does not hold, one row per file. The method serves the move of an account to another server.

On 2026-12-15, the account's host answered with sign-in, and the server that hosts `bsky.app` refused the request without sign-in (`401`).

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of files to return, between `1` and `1000`. Bluesky returns `500` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first file. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyRepoListMissingBlobsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyRepoListMissingBlobsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyRepoListMissingBlobsEndpointModel <: AbstractBlueskyRepoEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyRepoListMissingBlobsEndpointModel() = new(); # empty, the build method sets the fields
end

