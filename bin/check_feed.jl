# Connection check for the Bluesky live feed (Jetstream).
#
# This is NOT the recorder. It saves nothing. It connects to the feed, listens
# for a short time, and prints a summary so we can confirm how the feed really
# behaves before writing the recorder. It does not print post text or account IDs.
#
# Run from the bluesky-sdk folder:   julia --project=. bin/check_feed.jl

using Dates
using HTTP
using JSON

# Ask only for posts. "commit" means someone created, changed or deleted a record.
const FEED_URL = "wss://jetstream.us-east.bsky.network/xrpc/" *
    "network.bsky.jetstream.subscribeEvents" *
    "?collections=app.bsky.feed.post&kinds=commit"

# Turn the feed's time text into a Julia DateTime (UTC, to the millisecond).
# Returns `nothing` if the text is not in the form we expect.
function feed_time(value)
    value isa AbstractString || return nothing
    parts = match(r"^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.(\d+))?Z$", value)
    parts === nothing && return nothing
    fraction = parts[2] === nothing ? "" : parts[2]
    milliseconds = parse(Int, first(rpad(fraction, 3, '0'), 3))
    return DateTime(parts[1]) + Millisecond(milliseconds)
end

# Connect, then read messages until `seconds` have passed or `limit` messages
# have arrived. `handle` is called with each message's text.
function listen(handle, url; seconds, limit = typemax(Int))
    HTTP.WebSockets.open(url; subprotocols = ["xrpc.v1.json"],
                         read_idle_timeout = 30) do socket
        started = time()
        count = 0
        while time() - started < seconds && count < limit
            message = HTTP.WebSockets.receive(socket)
            count += 1
            handle(String(message))
        end
    end
end

# Add one to the tally for `key`.
tally!(counts, key) = counts[key] = get(counts, key, 0) + 1

# Sorted, comma-separated field names of a JSON object.
field_names(object) = join(sort!([String(k) for k in keys(object)]), ", ")

function main(; seconds = 15)
    total = 0
    bytes = 0
    kinds = Dict{String,Int}()          # how many of each message kind
    shapes = Dict{String,String}()      # field names seen for each kind
    delays = Float64[]                  # seconds from feed time to our clock
    last_seq = nothing
    sample_time = nothing

    println("Part 1: listening for about $seconds seconds (no password or API key sent)...")
    started = time()
    listen(FEED_URL; seconds = seconds) do text
        arrived = now(UTC)
        total += 1
        bytes += sizeof(text)
        envelope = JSON.parse(text)
        payload = get(envelope, "payload", nothing)

        # Anything that is not a normal event gets reported by its field names.
        if payload === nothing
            kind = string("no payload: ", get(envelope, "\$type", "unknown"))
            tally!(kinds, kind)
            shapes[kind] = field_names(envelope)
            return
        end

        kind = string(get(payload, "operation", get(payload, "\$type", "unknown")))
        tally!(kinds, kind)
        shapes[kind] = field_names(payload)
        if haskey(payload, "seq")
            last_seq = payload["seq"]
        end
        if haskey(payload, "time")
            sample_time = payload["time"]
            sent = feed_time(sample_time)
            sent === nothing || push!(delays, Dates.value(arrived - sent) / 1000)
        end
    end
    elapsed = time() - started

    println("\nConnected and received $total messages in $(round(elapsed; digits = 1)) seconds.")
    for kind in sort!(collect(keys(kinds)))
        println("  $kind: $(kinds[kind])")
        println("    fields: $(shapes[kind])")
    end
    println("Example feed time value: $sample_time")
    if !isempty(delays)
        sort!(delays)
        middle = delays[div(length(delays) + 1, 2)]
        println("Delay, feed time to this computer's clock (seconds): ",
                "smallest $(first(delays)), middle $middle, largest $(last(delays))")
    end
    per_day = bytes / elapsed * 86_400 / 1e9
    println("Text received: $(round(bytes / 1e6; digits = 2)) MB ",
            "(about $(round(per_day; digits = 1)) GB per day at this rate, ",
            "all posts, before any keyword filter)")

    if last_seq === nothing
        println("\nNo sequence number seen, so resuming was not checked.")
        return
    end

    # Part 2: disconnect, wait, reconnect from the last position we saw.
    println("\nPart 2: waiting 5 seconds, then resuming from position $last_seq...")
    sleep(5)
    resumed = Any[]
    listen(string(FEED_URL, "&cursor=", last_seq); seconds = 10, limit = 3) do text
        envelope = JSON.parse(text)
        payload = get(envelope, "payload", envelope)
        push!(resumed, get(payload, "seq", nothing))
    end
    println("First positions after resuming: $(join(resumed, ", "))")
    if !isempty(resumed) && resumed[1] == last_seq
        println("The last event was sent again, so the recorder must remove duplicates.")
    else
        println("The first position differs from the one we resumed from. Send this output back.")
    end
end

main()
