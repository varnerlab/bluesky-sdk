# =============================================================================
# BlueskySDK | the models of the notification group
# =============================================================================
# One model for each read method of app.bsky.notification: the notifications of the signed-in account: the list, the groups, the unread count, the settings, and the accounts whose posts it gets notifications of. Each method needs
# sign-in.
# =============================================================================

"""
    mutable struct MyBlueskyNotificationGetPreferencesEndpointModel <: AbstractBlueskyNotificationEndpointModel

Endpoint model for the Bluesky method `app.bsky.notification.getPreferences`,
`GET /xrpc/app.bsky.notification.getPreferences` at the account's host, with the token of the signed-in account. This endpoint
returns the notification settings of the signed-in account, as one row with a column for each kind of notification, e.g. `preferences_like`, which holds the settings of that kind.

### Fields
None: the method `app.bsky.notification.getPreferences` takes no parameters.

### Constructors
- `MyBlueskyNotificationGetPreferencesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyNotificationGetPreferencesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyNotificationGetPreferencesEndpointModel <: AbstractBlueskyNotificationEndpointModel

    # methods -
    MyBlueskyNotificationGetPreferencesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyNotificationGetUnreadCountEndpointModel <: AbstractBlueskyNotificationEndpointModel

Endpoint model for the Bluesky method `app.bsky.notification.getUnreadCount`,
`GET /xrpc/app.bsky.notification.getUnreadCount` at the account's host, with the token of the signed-in account. This endpoint
returns the number of unread notifications of the signed-in account, as one row with the column `count`.

### Fields
- `priority::Union{Nothing,Bool}`: Bluesky marks `priority` as no longer used, and ignores it. Optional; `nothing` leaves it out of the request.
- `seenAt::Union{Nothing,String}`: a time, e.g. `"2026-12-08T14:00:00Z"`. Bluesky's definition does not say what this time changes. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyNotificationGetUnreadCountEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyNotificationGetUnreadCountEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyNotificationGetUnreadCountEndpointModel <: AbstractBlueskyNotificationEndpointModel

    # data -
    priority::Union{Nothing,Bool}
    seenAt::Union{Nothing,String}

    # methods -
    MyBlueskyNotificationGetUnreadCountEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyNotificationListActivitySubscriptionsEndpointModel <: AbstractBlueskyNotificationEndpointModel

Endpoint model for the Bluesky method `app.bsky.notification.listActivitySubscriptions`,
`GET /xrpc/app.bsky.notification.listActivitySubscriptions` at the account's host, with the token of the signed-in account. This endpoint
returns the accounts whose new posts the signed-in account gets notifications of, one row per account.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of accounts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first account. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyNotificationListActivitySubscriptionsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyNotificationListActivitySubscriptionsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyNotificationListActivitySubscriptionsEndpointModel <: AbstractBlueskyNotificationEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyNotificationListActivitySubscriptionsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyNotificationListNotificationsEndpointModel <: AbstractBlueskyNotificationEndpointModel

Endpoint model for the Bluesky method `app.bsky.notification.listNotifications`,
`GET /xrpc/app.bsky.notification.listNotifications` at the account's host, with the token of the signed-in account. This endpoint
returns the notifications of the signed-in account, newest first, one row per notification. The table's metadata holds `"seenAt"`, the time the account last read its notifications.

### Fields
- `reasons::Union{Nothing,Vector{String}}`: the reasons of the notifications to return, e.g. `["mention", "reply"]`; the reasons are those of the column `reason`, e.g. `"like"`, `"follow"`, or `"quote"`. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of notifications to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `priority::Union{Nothing,Bool}`: Bluesky marks `priority` as no longer used, and ignores it. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest notification. Optional; `nothing` leaves it out of the request.
- `seenAt::Union{Nothing,String}`: a time, e.g. `"2026-12-08T14:00:00Z"`. Bluesky marks `seenAt` as no longer supported, and answers it with an error. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyNotificationListNotificationsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyNotificationListNotificationsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyNotificationListNotificationsEndpointModel <: AbstractBlueskyNotificationEndpointModel

    # data -
    reasons::Union{Nothing,Vector{String}}
    limit::Union{Nothing,Int64}
    priority::Union{Nothing,Bool}
    cursor::Union{Nothing,String}
    seenAt::Union{Nothing,String}

    # methods -
    MyBlueskyNotificationListNotificationsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyNotificationGetGroupedNotificationsEndpointModel <: AbstractBlueskyNotificationEndpointModel

Endpoint model for the Bluesky method `app.bsky.notification.getGroupedNotifications`,
`GET /xrpc/app.bsky.notification.getGroupedNotifications` at the account's host, with the token of the signed-in account. This endpoint
returns the notifications of the signed-in account, grouped the way the Bluesky app shows them, e.g. several follows in one group, one row per group. Bluesky marks this method as unstable.

### Fields
- `feed::Union{Nothing,String}`: the notifications to group: `"all"`, which Bluesky uses when it is left out, `"people-i-follow"`, `"conversations"`, `"followers"`, or `"activity"`. Optional; `nothing` leaves it out of the request.
- `limit::Union{Nothing,Int64}`: the largest number of groups to return, between `1` and `50`. Bluesky returns `30` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest group. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyNotificationGetGroupedNotificationsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyNotificationGetGroupedNotificationsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyNotificationGetGroupedNotificationsEndpointModel <: AbstractBlueskyNotificationEndpointModel

    # data -
    feed::Union{Nothing,String}
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyNotificationGetGroupedNotificationsEndpointModel() = new(); # empty, the build method sets the fields
end

