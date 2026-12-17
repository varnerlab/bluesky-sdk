# Notification

The Notification area reads the signed-in account's notifications, the count of unread notifications, the settings of notifications, and the accounts whose activity the account follows. Every method of this area goes to the account's host and needs the credentials file.

```@example notification
using BlueskySDK

model = build(MyBlueskyNotificationListNotificationsEndpointModel, (limit = 25,));
url(BlueskyClient(), model)
```

## `app.bsky.notification.getGroupedNotifications`

```@docs
MyBlueskyNotificationGetGroupedNotificationsEndpointModel
build(::Type{MyBlueskyNotificationGetGroupedNotificationsEndpointModel}, ::NamedTuple)
```

## `app.bsky.notification.getPreferences`

```@docs
MyBlueskyNotificationGetPreferencesEndpointModel
build(::Type{MyBlueskyNotificationGetPreferencesEndpointModel}, ::NamedTuple)
```

## `app.bsky.notification.getUnreadCount`

```@docs
MyBlueskyNotificationGetUnreadCountEndpointModel
build(::Type{MyBlueskyNotificationGetUnreadCountEndpointModel}, ::NamedTuple)
```

## `app.bsky.notification.listActivitySubscriptions`

```@docs
MyBlueskyNotificationListActivitySubscriptionsEndpointModel
build(::Type{MyBlueskyNotificationListActivitySubscriptionsEndpointModel}, ::NamedTuple)
```

## `app.bsky.notification.listNotifications`

```@docs
MyBlueskyNotificationListNotificationsEndpointModel
build(::Type{MyBlueskyNotificationListNotificationsEndpointModel}, ::NamedTuple)
```
