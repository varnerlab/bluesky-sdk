# Sync

The Sync area reads repositories as a whole: their state, their latest commit, their blobs, and the lists of repositories and of the servers that host them. The methods `getHostStatus`, `listHosts`, and `listReposByCollection` go to the relay; the other methods go to the account's host and need the credentials file. Five methods return a file, not a table: `getBlob`, `getBlocks`, `getCheckout`, `getRecord`, and `getRepo`. The call `download(client, model, directory)` saves such a file.

```@example sync
using BlueskySDK

model = build(MyBlueskySyncListHostsEndpointModel, (limit = 10,));
url(BlueskyClient(), model)
```

## `com.atproto.sync.getBlob`

```@docs
MyBlueskySyncGetBlobEndpointModel
build(::Type{MyBlueskySyncGetBlobEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getBlocks`

```@docs
MyBlueskySyncGetBlocksEndpointModel
build(::Type{MyBlueskySyncGetBlocksEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getCheckout`

```@docs
MyBlueskySyncGetCheckoutEndpointModel
build(::Type{MyBlueskySyncGetCheckoutEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getHead`

```@docs
MyBlueskySyncGetHeadEndpointModel
build(::Type{MyBlueskySyncGetHeadEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getHostStatus`

```@docs
MyBlueskySyncGetHostStatusEndpointModel
build(::Type{MyBlueskySyncGetHostStatusEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getLatestCommit`

```@docs
MyBlueskySyncGetLatestCommitEndpointModel
build(::Type{MyBlueskySyncGetLatestCommitEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getRecord`

```@docs
MyBlueskySyncGetRecordEndpointModel
build(::Type{MyBlueskySyncGetRecordEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getRepo`

```@docs
MyBlueskySyncGetRepoEndpointModel
build(::Type{MyBlueskySyncGetRepoEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.getRepoStatus`

```@docs
MyBlueskySyncGetRepoStatusEndpointModel
build(::Type{MyBlueskySyncGetRepoStatusEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.listBlobs`

```@docs
MyBlueskySyncListBlobsEndpointModel
build(::Type{MyBlueskySyncListBlobsEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.listHosts`

```@docs
MyBlueskySyncListHostsEndpointModel
build(::Type{MyBlueskySyncListHostsEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.listRepos`

```@docs
MyBlueskySyncListReposEndpointModel
build(::Type{MyBlueskySyncListReposEndpointModel}, ::NamedTuple)
```

## `com.atproto.sync.listReposByCollection`

```@docs
MyBlueskySyncListReposByCollectionEndpointModel
build(::Type{MyBlueskySyncListReposByCollectionEndpointModel}, ::NamedTuple)
```
