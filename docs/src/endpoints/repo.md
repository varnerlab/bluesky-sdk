# Repo

The Repo area reads the records of an account's repository, the store of everything that the account has written, e.g., its posts and its profile. The method `com.atproto.repo.getRecord` needs no account; the other three methods need the credentials file.

```@example repo
using BlueskySDK

model = build(MyBlueskyRepoGetRecordEndpointModel, (repo = "bsky.app", collection = "app.bsky.actor.profile", rkey = "self"));
url(BlueskyClient(), model)
```

## `com.atproto.repo.describeRepo`

```@docs
MyBlueskyRepoDescribeRepoEndpointModel
build(::Type{MyBlueskyRepoDescribeRepoEndpointModel}, ::NamedTuple)
```

## `com.atproto.repo.getRecord`

```@docs
MyBlueskyRepoGetRecordEndpointModel
build(::Type{MyBlueskyRepoGetRecordEndpointModel}, ::NamedTuple)
```

## `com.atproto.repo.listMissingBlobs`

```@docs
MyBlueskyRepoListMissingBlobsEndpointModel
build(::Type{MyBlueskyRepoListMissingBlobsEndpointModel}, ::NamedTuple)
```

## `com.atproto.repo.listRecords`

```@docs
MyBlueskyRepoListRecordsEndpointModel
build(::Type{MyBlueskyRepoListRecordsEndpointModel}, ::NamedTuple)
```
