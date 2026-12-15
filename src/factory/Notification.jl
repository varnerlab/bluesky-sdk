# =============================================================================
# BlueskySDK | the build methods of the notification group
# =============================================================================
# The build(...) method of each model of app.bsky.notification, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === app.bsky.notification.getPreferences BELOW HERE ======================= #
_method(::Type{MyBlueskyNotificationGetPreferencesEndpointModel})::String = "app.bsky.notification.getPreferences";
_host_kind(::Type{MyBlueskyNotificationGetPreferencesEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyNotificationGetPreferencesEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyNotificationGetPreferencesEndpointModel})::Vector{String} = ["preferences_chat", "preferences_follow", "preferences_like", "preferences_likeViaRepost", "preferences_mention", "preferences_quote", "preferences_reply", "preferences_repost", "preferences_repostViaRepost", "preferences_starterpackJoined", "preferences_subscribedPost", "preferences_unverified", "preferences_verified"];

"""
    build(model::Type{MyBlueskyNotificationGetPreferencesEndpointModel}, data::NamedTuple) -> MyBlueskyNotificationGetPreferencesEndpointModel

Build the endpoint model for `app.bsky.notification.getPreferences` from `data`, and check every value.
This endpoint returns the notification settings of the signed-in account, as one row with a column for each kind of notification, e.g. `preferences_like`, which holds the settings of that kind.

### Arguments
- `model::Type{MyBlueskyNotificationGetPreferencesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyNotificationGetPreferencesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyNotificationGetPreferencesEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyNotificationGetPreferencesEndpointModel}, data::NamedTuple)::MyBlueskyNotificationGetPreferencesEndpointModel

    name = "MyBlueskyNotificationGetPreferencesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.notification.getPreferences ABOVE HERE ======================= #

# === app.bsky.notification.getUnreadCount BELOW HERE ======================= #
_method(::Type{MyBlueskyNotificationGetUnreadCountEndpointModel})::String = "app.bsky.notification.getUnreadCount";
_host_kind(::Type{MyBlueskyNotificationGetUnreadCountEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyNotificationGetUnreadCountEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyNotificationGetUnreadCountEndpointModel})::Vector{String} = ["count"];

"""
    build(model::Type{MyBlueskyNotificationGetUnreadCountEndpointModel}, data::NamedTuple) -> MyBlueskyNotificationGetUnreadCountEndpointModel

Build the endpoint model for `app.bsky.notification.getUnreadCount` from `data`, and check every value.
This endpoint returns the number of unread notifications of the signed-in account, as one row with the column `count`.

### Arguments
- `model::Type{MyBlueskyNotificationGetUnreadCountEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `priority::Bool` (optional): Bluesky marks `priority` as no longer used, and ignores it.
    - `seenAt::String` (optional): a time. Bluesky's definition does not say what this time changes.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyNotificationGetUnreadCountEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when `seenAt` is not a date, such as `"2026-12-08"`, or a time, such as `"2026-12-08T14:00:00Z"`.

### Example
```julia
model = build(MyBlueskyNotificationGetUnreadCountEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyNotificationGetUnreadCountEndpointModel}, data::NamedTuple)::MyBlueskyNotificationGetUnreadCountEndpointModel

    name = "MyBlueskyNotificationGetUnreadCountEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.priority = _optional_value(data, :priority, Bool, name);
    endpoint.seenAt = _assert_time(_optional_value(data, :seenAt, String, name), "seenAt", name);

    return endpoint;
end
# === app.bsky.notification.getUnreadCount ABOVE HERE ======================= #

# === app.bsky.notification.listActivitySubscriptions BELOW HERE ============ #
_method(::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel})::String = "app.bsky.notification.listActivitySubscriptions";
_host_kind(::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel}, data::NamedTuple) -> MyBlueskyNotificationListActivitySubscriptionsEndpointModel

Build the endpoint model for `app.bsky.notification.listActivitySubscriptions` from `data`, and check every value.
This endpoint returns the accounts whose new posts the signed-in account gets notifications of, one row per account.

### Arguments
- `model::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyNotificationListActivitySubscriptionsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyNotificationListActivitySubscriptionsEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel}, data::NamedTuple)::MyBlueskyNotificationListActivitySubscriptionsEndpointModel

    name = "MyBlueskyNotificationListActivitySubscriptionsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.notification.listActivitySubscriptions ABOVE HERE ============ #

# === app.bsky.notification.listNotifications BELOW HERE ==================== #
_method(::Type{MyBlueskyNotificationListNotificationsEndpointModel})::String = "app.bsky.notification.listNotifications";
_host_kind(::Type{MyBlueskyNotificationListNotificationsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyNotificationListNotificationsEndpointModel})::Function = process_notifications_response_dataframe;

"""
    build(model::Type{MyBlueskyNotificationListNotificationsEndpointModel}, data::NamedTuple) -> MyBlueskyNotificationListNotificationsEndpointModel

Build the endpoint model for `app.bsky.notification.listNotifications` from `data`, and check every value.
This endpoint returns the notifications of the signed-in account, newest first, one row per notification. The table's metadata holds `"seenAt"`, the time the account last read its notifications.

### Arguments
- `model::Type{MyBlueskyNotificationListNotificationsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `reasons::Vector{String}` (optional): the reasons of the notifications to return, e.g. `["mention", "reply"]`.
    - `limit::Int64` (optional): the largest number of notifications to return, between `1` and `100`.
    - `priority::Bool` (optional): Bluesky marks `priority` as no longer used, and ignores it.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `seenAt::String` (optional): a time. Bluesky marks `seenAt` as no longer supported, and answers it with an error.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyNotificationListNotificationsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, when a value is outside the range or the list given for its key, or when `seenAt` is not a date, such as `"2026-12-08"`, or a time, such as `"2026-12-08T14:00:00Z"`.

### Example
```julia
model = build(MyBlueskyNotificationListNotificationsEndpointModel, (reasons = ["mention", "reply"], limit = 50));
```
"""
function build(model::Type{MyBlueskyNotificationListNotificationsEndpointModel}, data::NamedTuple)::MyBlueskyNotificationListNotificationsEndpointModel

    name = "MyBlueskyNotificationListNotificationsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.reasons = _optional_value(data, :reasons, Vector{String}, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.priority = _optional_value(data, :priority, Bool, name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.seenAt = _assert_time(_optional_value(data, :seenAt, String, name), "seenAt", name);

    return endpoint;
end
# === app.bsky.notification.listNotifications ABOVE HERE ==================== #

# === app.bsky.notification.getGroupedNotifications BELOW HERE ============== #
_method(::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel})::String = "app.bsky.notification.getGroupedNotifications";
_host_kind(::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel})::Function = process_notification_groups_response_dataframe;

"""
    build(model::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel}, data::NamedTuple) -> MyBlueskyNotificationGetGroupedNotificationsEndpointModel

Build the endpoint model for `app.bsky.notification.getGroupedNotifications` from `data`, and check every value.
This endpoint returns the notifications of the signed-in account, grouped the way the Bluesky app shows them, e.g. several follows in one group, one row per group. Bluesky marks this method as unstable.

### Arguments
- `model::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `feed::String` (optional): `"all"`, `"people-i-follow"`, `"conversations"`, `"followers"`, or `"activity"`.
    - `limit::Int64` (optional): the largest number of groups to return, between `1` and `50`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyNotificationGetGroupedNotificationsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyNotificationGetGroupedNotificationsEndpointModel, (feed = "all", limit = 30));
```
"""
function build(model::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel}, data::NamedTuple)::MyBlueskyNotificationGetGroupedNotificationsEndpointModel

    name = "MyBlueskyNotificationGetGroupedNotificationsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.feed = _assert_one_of(_optional_value(data, :feed, String, name), ["all", "people-i-follow", "conversations", "followers", "activity"], "feed", name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.notification.getGroupedNotifications ABOVE HERE ============== #

