# Account

The Account area reads the signed-in account's own data: its bookmarks, its drafts, the state of the account, the description of the account's host, and the session. Every method of this area goes to the account's host and needs the credentials file, `config/credentials.toml`.

```@example account
using BlueskySDK

model = build(MyBlueskyServerDescribeServerEndpointModel, NamedTuple());
url(BlueskyClient(), model)
```

## `app.bsky.bookmark.getBookmarks`

```@docs
MyBlueskyBookmarkGetBookmarksEndpointModel
build(::Type{MyBlueskyBookmarkGetBookmarksEndpointModel}, ::NamedTuple)
```

## `app.bsky.draft.getDrafts`

```@docs
MyBlueskyDraftGetDraftsEndpointModel
build(::Type{MyBlueskyDraftGetDraftsEndpointModel}, ::NamedTuple)
```

## `com.atproto.server.checkAccountStatus`

```@docs
MyBlueskyServerCheckAccountStatusEndpointModel
build(::Type{MyBlueskyServerCheckAccountStatusEndpointModel}, ::NamedTuple)
```

## `com.atproto.server.describeServer`

```@docs
MyBlueskyServerDescribeServerEndpointModel
build(::Type{MyBlueskyServerDescribeServerEndpointModel}, ::NamedTuple)
```

## `com.atproto.server.getSession`

```@docs
MyBlueskyServerGetSessionEndpointModel
build(::Type{MyBlueskyServerGetSessionEndpointModel}, ::NamedTuple)
```
