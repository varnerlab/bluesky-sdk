# =============================================================================
# BlueskySDK | a check of the live feed
# =============================================================================
# This script is not the recorder, and it saves nothing. It opens the live feed
# of posts (Jetstream) for about 15 seconds and prints what arrived: the
# commits by operation, the field names of each operation, the delay from the
# feed's time stamp to this computer's clock, and the amount of text. Then it
# opens the live feed again from the last position it saw, and says whether
# the feed sent the event at that position again. The recorder relies on that
# repeat to resume without a gap. The script prints no post text and no account
# id, and needs no Bluesky account. Run from the repository folder:
#
#   julia --project=. --startup-file=no scripts/check_feed.jl
# =============================================================================
using BlueskySDK
using Dates
using JSON

# how long to listen, and how long to wait for the first commit after resuming -
const LISTEN_SECONDS = 15.0;
const RESUME_SECONDS = 10.0;
const PAUSE_BEFORE_RESUME_SECONDS = 5.0;

"""
    FeedTally

What the first part of the check saw.

### Fields
- `commits::Dict{String,Int}`: the number of commits, by operation.
- `fields::Dict{String,String}`: the field names of the last commit of each operation.
- `delays::Vector{Float64}`: the seconds from the time stamp of each commit to this computer's clock.
- `bytes::Int`: the size of the commits, as JSON text.
- `unrecognized::Int`: the messages that the live feed did not understand.
- `infos::Int`: the advisories of Jetstream.
- `errors::Vector{String}`: the reasons of the disconnects.
- `last_position::Union{Nothing,Int64}`: the position of the last commit.
- `sample_time::Union{Nothing,String}`: the time stamp of the last commit.
"""
mutable struct FeedTally
    commits::Dict{String,Int}
    fields::Dict{String,String}
    delays::Vector{Float64}
    bytes::Int
    unrecognized::Int
    infos::Int
    errors::Vector{String}
    last_position::Union{Nothing,Int64}
    sample_time::Union{Nothing,String}
end

"""
    FeedTally() -> FeedTally

A tally with nothing in it.
"""
function FeedTally()::FeedTally
    return FeedTally(Dict{String,Int}(), Dict{String,String}(), Float64[], 0, 0, 0, String[], nothing, nothing);
end

"""
    feed_time(value) -> Union{Nothing,DateTime}

The time stamp of a commit, e.g. `"2026-12-16T12:00:00.123456Z"`, as a
`DateTime` in UTC to the millisecond, or `nothing` for a value of another form.
"""
function feed_time(value)::Union{Nothing,DateTime}

    if (isa(value, AbstractString) == false)
        return nothing;
    end
    parts = match(r"^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.(\d+))?Z$", value);
    if (isnothing(parts) == true)
        return nothing;
    end
    fraction = "";
    if (isnothing(parts[2]) == false)
        fraction = parts[2];
    end
    milliseconds = parse(Int, first(rpad(fraction, 3, '0'), 3));

    return DateTime(parts[1]) + Millisecond(milliseconds);
end

"""
    tally_commit!(tally::FeedTally, payload::Dict{String,Any}) -> Nothing

Count one commit: its operation, its field names, its delay, and its size.
"""
function tally_commit!(tally::FeedTally, payload::Dict{String,Any})::Nothing

    arrived = now(UTC);
    operation = string(payload["operation"]);
    tally.commits[operation] = get(tally.commits, operation, 0) + 1;
    tally.fields[operation] = join(sort([String(key) for key ∈ keys(payload)]), ", ");
    tally.bytes += sizeof(JSON.json(payload));
    tally.last_position = payload["seq"];
    tally.sample_time = string(payload["time"]);
    sent = feed_time(payload["time"]);
    if (isnothing(sent) == false)
        push!(tally.delays, Dates.value(arrived - sent) / 1000);
    end

    return nothing;
end

"""
    count_unrecognized!(tally::FeedTally) -> Nothing

Count one message that the live feed did not understand.
"""
function count_unrecognized!(tally::FeedTally)::Nothing
    tally.unrecognized += 1;
    return nothing;
end

"""
    count_info!(tally::FeedTally) -> Nothing

Count one advisory of Jetstream.
"""
function count_info!(tally::FeedTally)::Nothing
    tally.infos += 1;
    return nothing;
end

"""
    note_error!(errors::Vector{String}, reason::String) -> Nothing

Keep the reason of one disconnect.
"""
function note_error!(errors::Vector{String}, reason::String)::Nothing
    push!(errors, reason);
    return nothing;
end

"""
    note_first!(first_position::Base.RefValue{Union{Nothing,Int64}}, payload::Dict{String,Any}) -> Nothing

Keep the position of the first commit after the resume.
"""
function note_first!(first_position::Base.RefValue{Union{Nothing,Int64}}, payload::Dict{String,Any})::Nothing

    if (isnothing(first_position[]) == true)
        first_position[] = payload["seq"];
    end

    return nothing;
end

"""
    resume_verdict(requested::Int64, first_position::Union{Nothing,Int64}, errors::Vector{String}) -> String

What the resume showed: that the feed sent the event at the requested position
again, that the first position after the resume differed, or that the check is
inconclusive because no commit arrived. The reasons of the disconnects, when
there were any, follow on a line of their own.

### Arguments
- `requested::Int64`: the position that the second connection asked for.
- `first_position::Union{Nothing,Int64}`: the position of the first commit after the resume, or `nothing` when no commit arrived.
- `errors::Vector{String}`: the reasons of the disconnects of the second connection.

### Returns
- `String`: the verdict, one or two lines.
"""
function resume_verdict(requested::Int64, first_position::Union{Nothing,Int64}, errors::Vector{String})::String

    verdict = "";
    if (isnothing(first_position) == true)
        verdict = "The check is inconclusive: no commit arrived within $(RESUME_SECONDS) seconds of resuming from position $(requested).";
    elseif (first_position == requested)
        verdict = "The feed sent the event at position $(requested) again, so the recorder must remove repeats, as it does.";
    else
        verdict = "The first position after resuming from position $(requested) was $(first_position). Send this output back.";
    end
    if (isempty(errors) == false)
        verdict = verdict * "\nThe connection reported: " * join(errors, "; ");
    end

    return verdict;
end

"""
    listen(tally::FeedTally, seconds::Float64) -> Float64

Open the live feed of posts, count what arrives for `seconds` seconds, and
close the live feed. Returns the seconds that the live feed was open.
"""
function listen(tally::FeedTally, seconds::Float64)::Float64

    stream = connect_stream(BlueskyClient(); collections = ["app.bsky.feed.post"], kinds = ["commit"]);
    on_commit(stream, payload -> tally_commit!(tally, payload));
    on_unrecognized(stream, message -> count_unrecognized!(tally));
    on_info(stream, payload -> count_info!(tally));
    on_disconnect(stream, reason -> note_error!(tally.errors, reason));
    started = time();
    start!(stream);
    sleep(seconds);
    stop!(stream);

    return time() - started;
end

"""
    resume(requested::Int64) -> String

Open the live feed of posts from the position `requested`, wait for the first
commit, close the live feed, and return the verdict of [`resume_verdict`](@ref).
"""
function resume(requested::Int64)::String

    first_position = Ref{Union{Nothing,Int64}}(nothing);
    errors = String[];
    stream = connect_stream(BlueskyClient(); collections = ["app.bsky.feed.post"], kinds = ["commit"],
        cursor = requested);
    on_commit(stream, payload -> note_first!(first_position, payload));
    on_disconnect(stream, reason -> note_error!(errors, reason));
    start!(stream);
    deadline = time() + RESUME_SECONDS;
    while (isnothing(first_position[]) == true && time() < deadline)
        sleep(0.1);
    end
    stop!(stream);

    return resume_verdict(requested, first_position[], errors);
end

"""
    main() -> Nothing

Run both parts of the check, and print what each part saw.
"""
function main()::Nothing

    println("Part 1: listening to the live feed of posts for about $(LISTEN_SECONDS) seconds (no account is used)...");
    tally = FeedTally();
    elapsed = listen(tally, LISTEN_SECONDS);

    total = sum(values(tally.commits); init = 0);
    println();
    println("Received $(total) commits in $(round(elapsed; digits = 1)) seconds.");
    for operation ∈ sort(collect(keys(tally.commits)))
        println("  $(operation): $(tally.commits[operation])");
        println("    fields: $(tally.fields[operation])");
    end
    println("Messages the live feed did not understand: $(tally.unrecognized)");
    println("Advisories from Jetstream: $(tally.infos)");
    if (isempty(tally.errors) == false)
        println("The connection reported: ", join(tally.errors, "; "));
    end
    println("Example time stamp of a commit: $(tally.sample_time)");
    if (isempty(tally.delays) == false)
        delays = sort(tally.delays);
        middle = delays[div(length(delays) + 1, 2)];
        println("Delay from the time stamp to this computer's clock, in seconds: " *
            "smallest $(first(delays)), middle $(middle), largest $(last(delays))");
    end
    per_day = tally.bytes / elapsed * 86_400 / 1e9;
    println("Text of the commits: $(round(tally.bytes / 1e6; digits = 2)) MB " *
        "(about $(round(per_day; digits = 1)) GB per day at this rate, for all posts, before the keywords)");

    if (isnothing(tally.last_position) == true)
        println();
        println("No commit arrived, so the resume was not checked.");
        return nothing;
    end

    println();
    println("Part 2: waiting $(PAUSE_BEFORE_RESUME_SECONDS) seconds, then resuming from position $(tally.last_position)...");
    sleep(PAUSE_BEFORE_RESUME_SECONDS);
    println(resume(tally.last_position));

    return nothing;
end

# run only when Julia was started with this script, so that the tests can load the file -
if (abspath(PROGRAM_FILE) == @__FILE__)
    main();
end
