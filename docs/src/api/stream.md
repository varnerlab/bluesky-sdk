# Live feed

A `BlueskyStream` reads Jetstream, Bluesky's live feed of every new, edited, and deleted record. The recorder uses a stream; to read the live feed yourself, connect a stream, add a callback for each kind of event, and start the stream. The callbacks run in a task of their own, so the call `start!(stream)` returns at once.

```julia
stream = connect_stream(BlueskyClient(); collections = ["app.bsky.feed.post"])
on_commit(stream, event -> println(event["operation"], " ", event["did"]))
start!(stream)
sleep(10)
stop!(stream)
```

A stream connects again when the connection drops, or when no message arrives for 60 seconds. The first wait before connecting again is 1 second, and each later wait is twice the wait before, up to 60 seconds; a connection that moved the position resets the wait to 1 second.

```@docs
connect_stream
start!
stop!(::BlueskyStream)
isrunning
on_commit
on_identity
on_account
on_info
on_unrecognized
on_gap
on_connect
on_disconnect
BlueskyStream
```
