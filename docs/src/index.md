# BlueskySDK.jl

BlueskySDK.jl reads [Bluesky](https://bsky.app), a social network whose posts, accounts, and follows are public. Each read method of Bluesky has a Julia model that describes one request. The package returns the answer of each method as a DataFrame, except for five methods of the [Sync](endpoints/sync.md) area that return a file, which the call `download(...)` saves to a folder. The package only reads, and never posts, likes, follows, or deletes.

To build a request and read an answer in Julia, follow the [getting started guide](getting_started.md). The [recorder guide](recorder.md) explains how to save the posts of Bluesky's live feed that match your keywords, and how to recover through search the posts that the recorder missed.

## Choose an endpoint

| What do you want to read? | Endpoint area |
|:---|:---|
| The signed-in account's bookmarks, drafts, and session | [Account](endpoints/account.md) |
| Profiles, and a search of accounts by name | [Actor](endpoints/actor.md) |
| Posts: a search of posts, the posts of an account, threads, quotes, likes, reposts, and custom feeds | [Feed](endpoints/feed.md) |
| Followers, follows, lists, and starter packs | [Graph](endpoints/graph.md) |
| The DID of a handle | [Identity](endpoints/identity.md) |
| The labels of moderation services | [Label](endpoints/label.md) |
| The signed-in account's notifications | [Notification](endpoints/notification.md) |
| The records of an account's repository | [Repo](endpoints/repo.md) |
| Whole repositories, their files, and the servers that host them | [Sync](endpoints/sync.md) |
| Trends, trending topics, and suggestions | [Unspecced](endpoints/unspecced.md) |
