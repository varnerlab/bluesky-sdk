# =============================================================================
# BlueskySDK | the models of the sync group
# =============================================================================
# One model for each read method of com.atproto.sync: the commits, files,
# and whole repositories of an account, and the lists of repositories and of
# the servers that the relay collects updates from.
# =============================================================================

"""
    mutable struct MyBlueskySyncGetHeadEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getHead`,
`GET /xrpc/com.atproto.sync.getHead` at the account's host, with the token of the signed-in account. This endpoint
returns the CID of the latest commit of an account's repository, as one row with the column `root`. Bluesky marks this method as replaced by `com.atproto.sync.getLatestCommit`.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.

### Constructors
- `MyBlueskySyncGetHeadEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetHeadEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetHeadEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String

    # methods -
    MyBlueskySyncGetHeadEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetLatestCommitEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getLatestCommit`,
`GET /xrpc/com.atproto.sync.getLatestCommit` at the account's host, with the token of the signed-in account. This endpoint
returns the CID and the revision of the latest commit of an account's repository, as one row.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.

### Constructors
- `MyBlueskySyncGetLatestCommitEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetLatestCommitEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetLatestCommitEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String

    # methods -
    MyBlueskySyncGetLatestCommitEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetRepoStatusEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getRepoStatus`,
`GET /xrpc/com.atproto.sync.getRepoStatus` at the account's host, with the token of the signed-in account. This endpoint
returns whether an account is active on the server that answers, the reason when it is not, e.g. `"deactivated"`, and the revision of its repository, as one row.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.

### Constructors
- `MyBlueskySyncGetRepoStatusEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetRepoStatusEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetRepoStatusEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String

    # methods -
    MyBlueskySyncGetRepoStatusEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncListBlobsEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.listBlobs`,
`GET /xrpc/com.atproto.sync.listBlobs` at the account's host, with the token of the signed-in account. This endpoint
returns the CIDs of the files, e.g. pictures and videos, of an account's repository, one row per file, with the one column `cid`.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.
- `since::Union{Nothing,String}`: a revision of the repository, e.g. the `rev` of `com.atproto.sync.getLatestCommit`; only the files added after that revision are returned. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of files to return, between `1` and `1000`. Bluesky returns `500` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first file. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskySyncListBlobsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncListBlobsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncListBlobsEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String
    since::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskySyncListBlobsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncListReposEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.listRepos`,
`GET /xrpc/com.atproto.sync.listRepos` at the account's host, with the token of the signed-in account. This endpoint
returns the repositories on the server that answers, one row per repository, with the DID, the latest commit, and the revision of each.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of repositories to return, between `1` and `1000`. Bluesky returns `500` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first repository. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskySyncListReposEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncListReposEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncListReposEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskySyncListReposEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetBlobEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getBlob`,
`GET /xrpc/com.atproto.sync.getBlob` at the account's host, with the token of the signed-in account. This endpoint
returns one file of an account's repository, e.g. a picture, as the server holds it. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts `bsky.app` without sign-in both answered for the repository of `bsky.app`.

### Fields
- `did::String`: the DID of the account whose file to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.
- `cid::String`: the CID of the file, e.g. one of the CIDs of `com.atproto.sync.listBlobs`.

### Constructors
- `MyBlueskySyncGetBlobEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetBlobEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetBlobEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String
    cid::String

    # methods -
    MyBlueskySyncGetBlobEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetBlocksEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getBlocks`,
`GET /xrpc/com.atproto.sync.getBlocks` at the account's host, with the token of the signed-in account. This endpoint
returns blocks of an account's repository, named by their CIDs, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose blocks to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.
- `cids::Vector{String}`: the CIDs of the blocks, at least `1`, e.g. the `cid` of `com.atproto.sync.getLatestCommit`.

### Constructors
- `MyBlueskySyncGetBlocksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetBlocksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetBlocksEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String
    cids::Vector{String}

    # methods -
    MyBlueskySyncGetBlocksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetCheckoutEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getCheckout`,
`GET /xrpc/com.atproto.sync.getCheckout` at the account's host, with the token of the signed-in account. This endpoint
returns the whole repository of an account, as a CAR file, the file format of a repository. Bluesky marks this method as replaced by `com.atproto.sync.getRepo`. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts the signed-in account without sign-in both returned the repository of the signed-in account.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.

### Constructors
- `MyBlueskySyncGetCheckoutEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetCheckoutEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetCheckoutEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String

    # methods -
    MyBlueskySyncGetCheckoutEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetRecordEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getRecord`,
`GET /xrpc/com.atproto.sync.getRecord` at the account's host, with the token of the signed-in account. This endpoint
returns one record of an account's repository, with the blocks that prove that the repository holds it, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host answered `400` (`RepoNotFound`) for the repository of `bsky.app`, and the server that hosts `bsky.app` answered without sign-in. Pass `host = resolve_pds(client, actor)`, the address of the server that hosts the account `actor`, to read the repository there.

### Fields
- `did::String`: the DID of the account whose record to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.
- `collection::String`: the collection, the kind of record, e.g. `"app.bsky.feed.post"` for posts.
- `rkey::String`: the key of the record in its collection, the last part of its at:// address, e.g. `"3l6oveex3ii2l"`.

### Constructors
- `MyBlueskySyncGetRecordEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetRecordEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetRecordEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String
    collection::String
    rkey::String

    # methods -
    MyBlueskySyncGetRecordEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetRepoEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getRepo`,
`GET /xrpc/com.atproto.sync.getRepo` at the account's host, with the token of the signed-in account. This endpoint
returns the whole repository of an account, every record it holds, as a CAR file, the file format of a repository. Use [`download`](@ref), which saves the file; `api` refuses this model.

On 2026-12-15, the account's host with sign-in and the server that hosts the signed-in account without sign-in both returned the repository of the signed-in account.

### Fields
- `did::String`: the DID of the account whose repository to read, e.g. `"did:plc:z72i7hdynmk6r22z27h6tvur"`, the DID of `bsky.app`.
- `since::Union{Nothing,String}`: a revision of the repository, e.g. the `rev` of `com.atproto.sync.getLatestCommit`; only the changes after that revision are returned. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskySyncGetRepoEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetRepoEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetRepoEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    did::String
    since::Union{Nothing,String}

    # methods -
    MyBlueskySyncGetRepoEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncListHostsEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.listHosts`,
`GET /xrpc/com.atproto.sync.listHosts` at the relay. This endpoint
returns the servers that the relay collects updates from, one row per server, with its number of accounts.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of servers to return, between `1` and `1000`. Bluesky returns `200` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first server. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskySyncListHostsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncListHostsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncListHostsEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskySyncListHostsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncGetHostStatusEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.getHostStatus`,
`GET /xrpc/com.atproto.sync.getHostStatus` at the relay. This endpoint
returns the state of one server that the relay collects updates from, as one row.

### Fields
- `hostname::String`: the name of the server, without `https://`, e.g. `"puffball.us-east.host.bsky.network"`.

### Constructors
- `MyBlueskySyncGetHostStatusEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncGetHostStatusEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncGetHostStatusEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    hostname::String

    # methods -
    MyBlueskySyncGetHostStatusEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskySyncListReposByCollectionEndpointModel <: AbstractBlueskySyncEndpointModel

Endpoint model for the Bluesky method `com.atproto.sync.listReposByCollection`,
`GET /xrpc/com.atproto.sync.listReposByCollection` at the relay. This endpoint
returns the DIDs of the accounts whose repositories hold at least one record of a collection, one row per account.

### Fields
- `collection::String`: the collection, the kind of record, e.g. `"app.bsky.feed.post"` for posts.
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `2000`. Bluesky returns `500` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskySyncListReposByCollectionEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskySyncListReposByCollectionEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskySyncListReposByCollectionEndpointModel <: AbstractBlueskySyncEndpointModel

    # data -
    collection::String
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskySyncListReposByCollectionEndpointModel() = new(); # empty, the build method sets the fields
end

