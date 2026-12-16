# =============================================================================
# BlueskySDK | the gap filler
# =============================================================================
# The gap filler recovers, through Bluesky's keyword search, the posts that the
# recorder missed while it was stopped. Search needs sign-in, so the gap filler
# needs the account. For each whole UTC hour of a time range and each keyword
# of config/filters.toml, the gap filler searches app.bsky.feed.searchPosts,
# applies the recorder's own matching to each post that search returns, and
# saves each new matching post in backfill/posts-YYYY-MM-DD.jsonl. An hour
# whose searches all ended gets a line in state/backfill.jsonl.
#
# The gap filler holds its own lock, state/backfill.lock, so that it can run
# while the recorder runs, and it only reads matched/.
# =============================================================================

# the most posts on one page of search -
const _SEARCH_PAGE_LIMIT = 100;

"""
    _raw_posts_response_dataframe(T::Type, body::String) -> DataFrame

Turn one page of `app.bsky.feed.searchPosts` into a table with the one column
`post`: each post as Bluesky returned it, so that the gap filler can save the
post whole.

### Throws
- `ErrorException`: when the page holds no list under `posts`, so that an answer that is not a page of posts never counts as an hour with no posts.
"""
function _raw_posts_response_dataframe(T::Type, body::String)::DataFrame

    parsed = _parse_object(body, T);
    if (isa(get(parsed, "posts", nothing), AbstractVector) == false)
        throw(ErrorException("app.bsky.feed.searchPosts answered without a list of posts: " * first(body, 200)));
    end
    posts = Any[];
    for post ∈ parsed["posts"]
        push!(posts, post);
    end

    return DataFrame(post = posts);
end

"""
    _hour_windows(start::DateTime, stop::DateTime) -> Vector{Tuple{DateTime,DateTime}}

The whole UTC hours that cover the range from `start` to `stop`: from the hour
of `start` to the end of the hour of `stop`, as `(start, stop)` pairs.
"""
function _hour_windows(start::DateTime, stop::DateTime)::Vector{Tuple{DateTime,DateTime}}

    windows = Tuple{DateTime,DateTime}[];
    window_start = floor(start, Hour);
    last_stop = ceil(stop, Hour);
    while (window_start < last_stop)
        push!(windows, (window_start, window_start + Hour(1)));
        window_start = window_start + Hour(1);
    end

    return windows;
end

"""
    _search_query(keyword::String) -> String

The search text of a keyword: the keyword itself, or the keyword in double
quotes when it holds more than one word, so that search looks for the phrase.
"""
function _search_query(keyword::String)::String

    if (occursin(' ', strip(keyword)) == true)
        return "\"$(keyword)\"";
    end

    return keyword;
end

"""
    _complete_lines(path::AbstractString) -> Vector{String}

The lines of the file `path` up to its last line break. A last line with no line
break is still being written, and is left out.
"""
function _complete_lines(path::AbstractString)::Vector{String}

    text = read(path, String);
    last_break = findlast('\n', text);
    if (isnothing(last_break) == true)
        return String[];
    end
    lines = String[];
    for line ∈ split(text[1:last_break], '\n')
        if (isempty(strip(line)) == false)
            push!(lines, String(line));
        end
    end

    return lines;
end

"""
    _KnownPosts

The posts that the gap filler must not save again, read from the saved files.

### Fields
- `created::Set{String}`: the address (`uri`) of each post that has a `create` line in `matched/`: the posts that the live feed saved.
- `created_offsets::Dict{String,Int64}`: for each file of `matched/`, the number of bytes already read, so that each read takes only the lines that the recorder added since.
- `backfilled::Set{Tuple{String,String}}`: the address and the `cid` of each post in `backfill/`.
"""
mutable struct _KnownPosts
    created::Set{String}
    created_offsets::Dict{String,Int64}
    backfilled::Set{Tuple{String,String}}
end

"""
    _parsed_object(line::AbstractString) -> Union{Nothing,AbstractDict}

The line `line` parsed, when the line is a JSON object, or `nothing`.
"""
function _parsed_object(line::AbstractString)::Union{Nothing,AbstractDict}

    if (isempty(strip(line)) == true)
        return nothing;
    end
    parsed = nothing;
    try
        parsed = JSON.parse(line);
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
    end
    if (isa(parsed, AbstractDict) == false)
        return nothing;
    end

    return parsed;
end

"""
    _read_created!(known::_KnownPosts, data_dir::AbstractString) -> Nothing

Read the lines of `matched/*.jsonl` that the recorder added since the last read,
up to the last newline of each file, and keep the address of each `create`. The
gap filler calls this method before it saves each page, because the recorder
can save a post while a search runs. Mutates `known`.
"""
function _read_created!(known::_KnownPosts, data_dir::AbstractString)::Nothing

    for path ∈ _jsonl_files(joinpath(data_dir, "matched"))

        # the bytes not read yet, up to the last newline -
        offset = get(known.created_offsets, path, 0);
        size = filesize(path);
        if (size < offset)
            offset = 0;
        end
        if (size == offset)
            continue;
        end
        fresh = UInt8[];
        io = open(path, "r");
        try
            seek(io, offset);
            fresh = read(io, size - offset);
        finally
            close(io);
        end
        last_newline = findlast(==(UInt8('\n')), fresh);
        if (isnothing(last_newline) == true)
            continue;
        end

        # the address of each create, and nothing else of the line -
        count = 0;
        for line ∈ split(String(fresh[1:last_newline]), '\n')
            count += 1;
            if (count % _LINES_BETWEEN_YIELDS == 0)
                yield();
            end
            parsed = _parsed_object(line);
            if (isnothing(parsed) == true)
                continue;
            end
            uri = get(parsed, "uri", nothing);
            if (get(parsed, "operation", nothing) == "create" && isa(uri, AbstractString) == true)
                push!(known.created, String(uri));
            end
        end
        known.created_offsets[path] = offset + last_newline;
    end

    return nothing;
end

"""
    _read_backfilled(data_dir::AbstractString) -> Set{Tuple{String,String}}

The address and the `cid` of each post in `backfill/`, read one line at a time.
A last line with no line break was written by a run that stopped before the line
break: when the line is a whole post, the method adds the line break and keeps
the post, so that the post is not saved a second time. The gap filler holds its
lock here, so no other program writes `backfill/`.
"""
function _read_backfilled(data_dir::AbstractString)::Set{Tuple{String,String}}

    found = Set{Tuple{String,String}}();
    for path ∈ _jsonl_files(joinpath(data_dir, "backfill"))
        last_whole = false;
        count = 0;
        for line ∈ eachline(path)
            count += 1;
            if (count % _LINES_BETWEEN_YIELDS == 0)
                yield();
            end
            last_whole = false;
            parsed = _parsed_object(line);
            if (isnothing(parsed) == true)
                continue;
            end
            uri = get(parsed, "uri", nothing);
            cid = get(parsed, "cid", nothing);
            if (isa(uri, AbstractString) == true && isa(cid, AbstractString) == true)
                push!(found, (String(uri), String(cid)));
                last_whole = true;
            end
        end

        # finish a whole last line that has no line break -
        if (last_whole == true && _ends_cleanly(path) == false)
            io = open(path, "a");
            try
                write(io, "\n");
                flush(io);
                _sync_file(io);
            finally
                close(io);
            end
        end
    end

    return found;
end

"""
    _filled_windows(data_dir::AbstractString, version::String) -> Set{String}

The starts of the hours that `state/backfill.jsonl` records as filled with the
filter version `version`.
"""
function _filled_windows(data_dir::AbstractString, version::String)::Set{String}

    found = Set{String}();
    path = joinpath(data_dir, "state", "backfill.jsonl");
    if (isfile(path) == false)
        return found;
    end
    for line ∈ _complete_lines(path)
        parsed = nothing;
        try
            parsed = JSON.parse(line);
        catch exception
            if (isa(exception, InterruptException) == true)
                rethrow();
            end
        end
        if (isa(parsed, AbstractDict) == true && get(parsed, "filter_version", nothing) == version)
            start = get(parsed, "window_start", nothing);
            if (isa(start, AbstractString) == true)
                push!(found, String(start));
            end
        end
    end

    return found;
end

"""
    _save_search_result!(recorder::BlueskyRecorder, post, keyword_query::String, window::Tuple{DateTime,DateTime},
        known::_KnownPosts) -> Bool

Save one post that search returned, when the recorder's matching finds a
keyword in its record, its address has no `create` line in `matched/`, and its
address and `cid` are not in `backfill/` yet. Returns whether the post was saved.
"""
function _save_search_result!(recorder::BlueskyRecorder, post, keyword_query::String,
    window::Tuple{DateTime,DateTime}, known::_KnownPosts)::Bool

    if (isa(post, AbstractDict) == false)
        return false;
    end
    uri = get(post, "uri", nothing);
    cid = get(post, "cid", nothing);
    if (isa(uri, AbstractString) == false || isa(cid, AbstractString) == false)
        return false;
    end

    # the recorder's own matching, and the two skips -
    record = get(post, "record", nothing);
    matches = _find_matches(record, recorder.filters);
    if (isempty(matches.keywords) == true)
        return false;
    end
    if (in(uri, known.created) == true || in((uri, cid), known.backfilled) == true)
        return false;
    end

    # the file of the UTC date of the time Bluesky indexed the post -
    indexed_at = get(post, "indexedAt", nothing);
    indexed = _bluesky_time(indexed_at);
    if (ismissing(indexed) == true)
        indexed = window[1];
    end
    entry = (
        source = "search",
        searched_at = _utc_text(recorder.clock()),
        query = keyword_query,
        window_start = _utc_text(window[1]),
        window_stop = _utc_text(window[2]),
        uri = String(uri),
        cid = String(cid),
        created_at = _field(record, "createdAt"),
        indexed_at = indexed_at,
        filter_version = recorder.filters.version,
        matched_keywords = matches.keywords,
        matched_in = matches.places,
        post = post,
    );
    day = format(indexed, dateformat"yyyy-mm-dd");
    _append_line(joinpath(recorder.settings.data_dir, "backfill", "posts-$(day).jsonl"), JSON.json(entry));
    push!(known.backfilled, (String(uri), String(cid)));

    return true;
end

"""
    _search_window!(recorder::BlueskyRecorder, client::BlueskyClient, keyword::String,
        window::Tuple{DateTime,DateTime}, max_pages::Int64, known::_KnownPosts) -> NamedTuple

Search one keyword in one hour, page by page up to `max_pages` pages, and save
each new matching post. Before the posts of each page are saved, the lines
that the recorder added to `matched/` are read, so that a post that the live
feed saved during the search is not saved again.

### Returns
- `NamedTuple` with `keyword`, `query`, `pages`, `posts`, `saved`, `hitsTotal`, and `capped`, the record of the search in `state/backfill.jsonl`.

### Throws
- `BlueskyError`: when a search still fails after its retries.
- `ErrorException`: when a page holds no list of posts, or when Bluesky returns a cursor a second time.
"""
function _search_window!(recorder::BlueskyRecorder, client::BlueskyClient, keyword::String,
    window::Tuple{DateTime,DateTime}, max_pages::Int64, known::_KnownPosts)::NamedTuple

    query = _search_query(keyword);
    cursor = nothing;
    pages = 0;
    posts = 0;
    saved = 0;
    hits = nothing;
    capped = false;
    seen_cursors = Set{String}();
    while (true)

        # one page -
        data = (q = query, sort = "latest", since = _utc_text(window[1]), until = _utc_text(window[2]),
            limit = _SEARCH_PAGE_LIMIT);
        if (isnothing(cursor) == false)
            data = merge(data, (cursor = cursor,));
        end
        model = build(MyBlueskyFeedSearchPostsEndpointModel, data);
        table = api(client, model; handler = _raw_posts_response_dataframe, max_pages = 1);
        pages += 1;
        if (pages == 1)
            hits = get(metadata(table), "hitsTotal", nothing);
        end

        # the posts of the page, after the posts that the live feed saved meanwhile -
        _read_created!(known, recorder.settings.data_dir);
        for post ∈ table.post
            posts += 1;
            if (_save_search_result!(recorder, post, query, window, known) == true)
                saved += 1;
            end
        end

        # the next page, unless the search has ended or reached the page cap -
        next_cursor = get(metadata(table), "next_cursor", nothing);
        if (isnothing(next_cursor) == true)
            break;
        end

        # a cursor that comes back would repeat the same pages without end -
        if (in(next_cursor, seen_cursors) == true)
            throw(ErrorException("app.bsky.feed.searchPosts returned the cursor \"$(next_cursor)\" twice for " *
                "$(query) from $(_utc_text(window[1])) to $(_utc_text(window[2])). The search stopped, and the " *
                "hour is not recorded as filled."));
        end
        push!(seen_cursors, next_cursor);
        if (pages >= max_pages)
            capped = true;
            break;
        end
        cursor = next_cursor;
    end

    return (keyword = keyword, query = query, pages = pages, posts = posts, saved = saved, hitsTotal = hits,
        capped = capped);
end

"""
    _fill_windows!(recorder::BlueskyRecorder, client::BlueskyClient,
        windows::Vector{Tuple{DateTime,DateTime}}, max_pages::Int64) -> Vector{Dict{String,Any}}

Search every keyword in each hour of `windows`, and add a line to
`state/backfill.jsonl` for each hour whose searches all ended, when the hour
had ended before its searches began. An hour that had not ended is searched,
and a later run searches the hour again. The free space is checked before each
hour. The saved files are read only when there is an hour to search. Returns
the lines added.
"""
function _fill_windows!(recorder::BlueskyRecorder, client::BlueskyClient,
    windows::Vector{Tuple{DateTime,DateTime}}, max_pages::Int64)::Vector{Dict{String,Any}}

    data_dir = recorder.settings.data_dir;
    added = Dict{String,Any}[];
    if (isempty(windows) == true)
        return added;
    end
    known = _KnownPosts(Set{String}(), Dict{String,Int64}(), _read_backfilled(data_dir));
    for window ∈ windows
        _check_space!(recorder; warn = true);
        searched_at = recorder.clock();
        searches = NamedTuple[];
        for (keyword, _) ∈ recorder.filters.keywords
            push!(searches, _search_window!(recorder, client, keyword, window, max_pages, known));
        end
        total = 0;
        for search ∈ searches
            total += search.saved;
        end

        # an hour that had not ended can still gain posts -
        if (window[2] > searched_at)
            println("Searched $(_utc_text(window[1])) to $(_utc_text(window[2])): $(total) post(s) saved. " *
                "The hour had not ended, so it is not recorded as filled; run the gap filler again after " *
                "$(_utc_text(window[2])) to search the rest of the hour.");
            continue;
        end
        line = JSON.json((filled_at = _utc_text(recorder.clock()), window_start = _utc_text(window[1]),
            window_stop = _utc_text(window[2]), filter_version = recorder.filters.version, searches = searches));
        _append_line(joinpath(data_dir, "state", "backfill.jsonl"), line);
        push!(added, Dict{String,Any}(JSON.parse(line)));
        println("Filled $(_utc_text(window[1])) to $(_utc_text(window[2])): $(total) post(s) saved.");
    end

    return added;
end

"""
    backfill!(recorder::BlueskyRecorder, client::BlueskyClient; start::DateTime, stop::DateTime,
        max_pages::Int64 = 50) -> Vector{Dict{String,Any}}

Recover the posts that match the recorder's keywords from `start` to `stop`,
both in UTC, through keyword search. The method searches each whole UTC hour
that the range covers, one hour at a time, and for each keyword asks
`app.bsky.feed.searchPosts` for the newest posts first, 100 to a page, up to
`max_pages` pages. Each post that search returns goes through the recorder's own
matching; a post that matches, whose address has no `create` line in
`matched/`, and whose address and `cid` are not in `backfill/` yet, is saved in
`backfill/posts-YYYY-MM-DD.jsonl`, by the UTC date of its `indexedAt` time. Each
hour whose searches all ended gets a line in `state/backfill.jsonl`, unless the
hour had not ended when its searches began; a later run searches that hour again.

The method holds the lock of the gap filler, `state/backfill.lock`, and not
the recorder's lock, so that it can run while the recorder runs. A search
that still fails after its retries ends the run; the posts saved so far stay,
the hour gets no line, and a later run saves only the posts that are missing.

Search returns only the current version of each post, and no deleted post.

### Arguments
- `recorder::BlueskyRecorder`: the recorder, from [`connect_recorder`](@ref), whose data folder, keywords, and free-space limits the gap filler uses.
- `client::BlueskyClient`: a client with the account, as [`load_client`](@ref) makes it; search needs sign-in.
- `start::DateTime`: the start of the range, in UTC.
- `stop::DateTime`: the end of the range, in UTC, after `start` and not in the future.
- `max_pages::Int64`: the most pages of one keyword in one hour. The default is `50`, which is 5,000 posts.

### Returns
- `Vector{Dict{String,Any}}`: the lines added to `state/backfill.jsonl`, one for each hour.

### Throws
- `ArgumentError`: when `start` is not before `stop`, when `stop` is in the future, or when `max_pages` is below `1`.
- `BlueskyRecorderHalt`: when another gap filler holds the data folder (the `retry` field is then `true`), or the disk is nearly full.
- `BlueskyError`: when a search still fails after its retries.
- `ErrorException`: when search answers without a list of posts, or returns a cursor a second time.

### Example
```julia
client = load_client();
recorder = connect_recorder(pwd());
backfill!(recorder, client; start = DateTime(2026, 12, 7, 6), stop = DateTime(2026, 12, 7, 18));
```
"""
function backfill!(recorder::BlueskyRecorder, client::BlueskyClient; start::DateTime, stop::DateTime,
    max_pages::Int64 = 50)::Vector{Dict{String,Any}}

    if (start >= stop)
        throw(ArgumentError("backfill!: start, $(start), must be before stop, $(stop)"));
    end
    if (stop > recorder.clock())
        throw(ArgumentError("backfill!: stop, $(stop), is in the future; search cannot return posts that do not exist yet"));
    end
    if (max_pages < 1)
        throw(ArgumentError("backfill!: max_pages must be at least 1, got $(max_pages)"));
    end

    data_dir = recorder.settings.data_dir;
    mkpath(data_dir);
    held = _claim_lock!(data_dir; name = "backfill");
    try
        return _fill_windows!(recorder, client, _hour_windows(start, stop), max_pages);
    finally
        _release_lock!(held);
    end
end

"""
    backfill_gaps!(recorder::BlueskyRecorder, client::BlueskyClient; max_pages::Int64 = 50) -> Vector{Dict{String,Any}}

Fill each gap that the recorder noted in `state/gaps.jsonl`, as
[`backfill!`](@ref) fills a range: from the gap's `last_collection`, the time of
the last saved position before the gap, to its `next_feed_time`, the time of
the first event after the gap. An hour that `state/backfill.jsonl` records as
filled with the current filter version is not searched again. A gap with no
`last_collection` is skipped, and the method prints the time the gap was noted
and the command that fills a range of times.

### Arguments
- `recorder::BlueskyRecorder`: the recorder, from [`connect_recorder`](@ref).
- `client::BlueskyClient`: a client with the account, as [`load_client`](@ref) makes it.
- `max_pages::Int64`: the most pages of one keyword in one hour. The default is `50`.

### Returns
- `Vector{Dict{String,Any}}`: the lines added to `state/backfill.jsonl`, one for each hour.

### Throws
- `BlueskyRecorderHalt`: when another gap filler holds the data folder, or the disk is nearly full.
- `BlueskyError`: when a search still fails after its retries.
- `ErrorException`: when search answers without a list of posts, or returns a cursor a second time.
"""
function backfill_gaps!(recorder::BlueskyRecorder, client::BlueskyClient;
    max_pages::Int64 = 50)::Vector{Dict{String,Any}}

    if (max_pages < 1)
        throw(ArgumentError("backfill_gaps!: max_pages must be at least 1, got $(max_pages)"));
    end

    data_dir = recorder.settings.data_dir;
    mkpath(data_dir);
    held = _claim_lock!(data_dir; name = "backfill");
    try

        # the hours of each gap that are not filled yet -
        filled = _filled_windows(data_dir, recorder.filters.version);
        windows = Tuple{DateTime,DateTime}[];
        path = joinpath(data_dir, "state", "gaps.jsonl");
        gaps = Dict{String,Any}[];
        if (isfile(path) == true)
            for line ∈ _complete_lines(path)
                parsed = nothing;
                try
                    parsed = JSON.parse(line);
                catch exception
                    if (isa(exception, InterruptException) == true)
                        rethrow();
                    end
                end
                if (isa(parsed, AbstractDict) == true)
                    push!(gaps, Dict{String,Any}(parsed));
                end
            end
        end
        for gap ∈ gaps
            start = _bluesky_time(get(gap, "last_collection", nothing));
            stop = _bluesky_time(get(gap, "next_feed_time", nothing));
            if (ismissing(start) == true || ismissing(stop) == true || start >= stop)
                println("The gap noted at $(get(gap, "recorded_at", "an unknown time")) was skipped, because its " *
                    "last_collection or its next_feed_time is not a time. To fill the gap, run: " *
                    "julia --project=. --startup-file=no scripts/backfill.jl <start> <stop>, " *
                    "with two times in UTC such as 2026-12-07T06:00:00Z.");
                continue;
            end
            for window ∈ _hour_windows(start, stop)
                if (in(_utc_text(window[1]), filled) == false && in(window, windows) == false)
                    push!(windows, window);
                end
            end
        end

        return _fill_windows!(recorder, client, sort(windows), max_pages);
    finally
        _release_lock!(held);
    end
end
