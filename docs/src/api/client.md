# Client and request errors

A `BlueskyClient` holds the addresses of Bluesky's hosts, the waits between requests, and the session of the signed-in account. The call `BlueskyClient()` makes a client with no account, for the methods of the public host. The call `load_client("config/credentials.toml")` makes a client that signs in at its first request that needs sign-in, and keeps the tokens of the session in memory only.

The client waits at least 0.1 seconds between two requests to the public host, and at least 0.2 seconds between two requests to the account's host or to the relay. A request that fails with a server error other than HTTP 501, or that gets no answer, is sent again after 1, 5, and 15 seconds. When Bluesky refuses a request with HTTP 429, the client waits until the time that Bluesky's answer names and sends the request again, unless that time is more than 300 seconds away. A `BlueskyError` carries the HTTP status, Bluesky's error name and message, and the address of the request; the message never shows the app password or a token.

```@docs
BlueskyClient
load_client
BlueskySession
resolve_pds
BlueskyError
```

## Hosts

```@docs
BLUESKY_PUBLIC_BASE_URL
BLUESKY_ACCOUNT_BASE_URL
BLUESKY_RELAY_BASE_URL
BLUESKY_PLC_BASE_URL
BLUESKY_JETSTREAM_URL
```
