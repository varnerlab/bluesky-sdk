# Response handlers

The model of each method that returns a table has a response handler that turns the text of an answer into a DataFrame. Five methods of the Sync area return a file, not a table: the call `api(...)` refuses their models, and the call `download(...)` saves their file. To read a saved answer, call the handler with the model **type** and the text.

```@example
using BlueskySDK

path = joinpath(pkgdir(BlueskySDK), "test", "fixtures", "app.bsky.actor.getProfile.json")
profile = process_actors_response_dataframe(MyBlueskyActorGetProfileEndpointModel, read(path, String))
size(profile)
```

The pair that `size(...)` returns gives the number of rows and the number of columns of the saved answer.

## Posts, threads, and feeds

```@docs
process_posts_response_dataframe
process_feed_response_dataframe
process_thread_response_dataframe
process_likes_response_dataframe
process_feed_generators_response_dataframe
process_bookmarks_response_dataframe
process_drafts_response_dataframe
```

## Accounts, lists, and starter packs

```@docs
process_actors_response_dataframe
process_lists_response_dataframe
process_list_response_dataframe
process_list_items_response_dataframe
process_starter_packs_response_dataframe
```

## Notifications, labels, and trends

```@docs
process_notifications_response_dataframe
process_notification_groups_response_dataframe
process_labels_response_dataframe
process_labelers_response_dataframe
process_trends_response_dataframe
```

## Repositories and hosts

```@docs
process_records_response_dataframe
process_repos_response_dataframe
process_hosts_response_dataframe
process_object_response_dataframe
```
