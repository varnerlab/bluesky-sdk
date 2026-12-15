# =============================================================================
# BlueskySDK | capture the test fixtures
# =============================================================================
# Request each Bluesky method once, and save the answer as a test fixture in
# test/fixtures/<method>.json. The tests answer requests with these files, so
# no test calls Bluesky.
#
# Each saved answer is trimmed and scrubbed before it is written:
#   - every list keeps its first 5 items;
#   - every DID becomes did:plc:account (the signed-in account) or
#     did:plc:user<N>, and every handle becomes account.test or user<N>.test;
#   - names, descriptions, post text, image text, profile pictures, and links
#     to images become placeholders;
#   - an email address becomes account@example.test, and a token becomes "token".
#
# The script builds each request address itself, from the method name and the
# parameters, so that the fixtures do not depend on the url(...) code they test.
#
# The script reads the handle and the app password from config/credentials.toml,
# and prints neither.
#
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl app.bsky.feed.getAuthorFeed
#
# With names, the script captures only the methods named, and leaves every
# other fixture as it is.
# =============================================================================
using BlueskySDK
import Base64
import HTTP
import JSON

# where the fixtures go, and how much of each answer is kept -
const FIXTURE_DIR = joinpath(@__DIR__, "..", "test", "fixtures");
const MOST_ITEMS = 5;
const MOST_BYTES = 40_000;

# the value of a parameter that stands for the signed-in account -
const SIGNED_IN_ACCOUNT = "<the signed-in account>";

# the keys whose text is replaced by "<key> <N>" -
const TEXT_KEYS = ["displayName", "description", "text", "alt", "title", "pronouns", "website", "name"];

# the keys whose link to an image or a video is replaced by a placeholder link -
const MEDIA_KEYS = ["avatar", "banner", "thumb", "fullsize", "playlist"];

# a DID inside any text: did:plc: and 24 letters and digits, or did:web: and a domain -
const DID_PATTERN = r"did:plc:[a-z2-7]{24}|did:web:[A-Za-z0-9.%_-]+(?::[A-Za-z0-9.%_-]+)*";

# a value that can be base64 of other data: at least 16 characters of the two base64 alphabets -
const BASE64_PATTERN = r"^[A-Za-z0-9+/_-]{16,}={0,2}$";

# a DID with underscores in place of the colons, as in a cursor of app.bsky.graph.getFollowers -
const UNDERSCORE_DID_PATTERN = r"did_plc_[a-z2-7]{24}";

# a text that is an email address, and a text that is a token -
const EMAIL_PATTERN = r"^[^@\s/]+@[^@\s/]+\.[A-Za-z]{2,}$";

# an at:// address whose account is named by a handle, not a DID -
const AT_HANDLE_PATTERN = r"^at://([^/:]+\.[^/]+?)(/|$)";

# the keys of the account's own answers whose value names the account, and their placeholders -
const ACCOUNT_KEYS = Dict("publicKeyMultibase" => "zPublicKey", "birthDate" => "2000-01-01T00:00:00.000Z",
    "repoCommit" => "bafyrepocommit", "repoRev" => "3aaaaaaaaaaaa", "accountCreatedAt" => "2026-01-01T00:00:00.000Z");

"""
    Scrubber

The placeholders of one fixture, so that one DID, one handle, or one text
gets the same placeholder at every place in the fixture.

### Fields
- `account_did::Union{Nothing,String}`: the DID of the signed-in account, which becomes `did:plc:account`.
- `account_handle::Union{Nothing,String}`: the handle of the signed-in account, which becomes `account.test`.
- `dids::Dict{String,String}`: each DID seen, and its placeholder.
- `handles::Dict{String,String}`: each handle seen, and its placeholder.
- `texts::Dict{String,String}`: each text seen under a key of `TEXT_KEYS` or `MEDIA_KEYS`, and its placeholder.
- `counts::Dict{String,Int}`: how many placeholders each key has handed out.
- `next_user::Int`: the number of the next `user<N>` placeholder.
"""
mutable struct Scrubber
    account_did::Union{Nothing,String}
    account_handle::Union{Nothing,String}
    dids::Dict{String,String}
    handles::Dict{String,String}
    texts::Dict{String,String}
    counts::Dict{String,Int}
    next_user::Int
end

"""
    new_scrubber(account_did::Union{Nothing,String}, account_handle::Union{Nothing,String}) -> Scrubber

A `Scrubber` for one fixture, which knows the placeholders of the signed-in
account before it reads the fixture, so that the handle of the account in an
at:// address becomes `account.test` wherever it comes in the fixture.
"""
function new_scrubber(account_did::Union{Nothing,String}, account_handle::Union{Nothing,String})::Scrubber

    scrubber = Scrubber(account_did, account_handle, Dict{String,String}(), Dict{String,String}(),
        Dict{String,String}(), Dict{String,Int}(), 1);
    if (isnothing(account_did) == false)
        scrubber.dids[account_did] = "did:plc:account";
    end
    if (isnothing(account_handle) == false)
        scrubber.handles[account_handle] = "account.test";
    end

    return scrubber;
end

"""
    did_placeholder!(scrubber::Scrubber, did::String) -> String

The placeholder of a DID: `did:plc:account` for the signed-in account, and
`did:plc:user<N>` for any other account, numbered in order of first sight.
"""
function did_placeholder!(scrubber::Scrubber, did::String)::String

    if (haskey(scrubber.dids, did) == true)
        return scrubber.dids[did];
    end

    placeholder = "did:plc:user$(scrubber.next_user)";
    if (did == scrubber.account_did)
        placeholder = "did:plc:account";
    else
        scrubber.next_user += 1;
    end
    scrubber.dids[did] = placeholder;

    return placeholder;
end

"""
    handle_placeholder!(scrubber::Scrubber, handle::String, did_placeholder::Union{Nothing,String}) -> String

The placeholder of a handle: the handle of the DID placeholder of the same
object (`account.test` or `user<N>.test`), or the next unused `user<N>.test`
for a handle whose object has no DID. The handle `handle.invalid`, which
Bluesky shows for an account whose handle does not resolve, is kept.
"""
function handle_placeholder!(scrubber::Scrubber, handle::String,
    did_placeholder::Union{Nothing,String})::String

    if (handle == "handle.invalid")
        return handle;
    end
    if (haskey(scrubber.handles, handle) == true)
        return scrubber.handles[handle];
    end

    placeholder = "";
    if (isnothing(did_placeholder) == false)
        placeholder = replace(did_placeholder, "did:plc:" => "") * ".test";
    else
        placeholder = "user$(scrubber.next_user).test";
        scrubber.next_user += 1;
    end
    scrubber.handles[handle] = placeholder;

    return placeholder;
end

"""
    text_placeholder!(scrubber::Scrubber, key::String, text::String) -> String

The placeholder of a text under `key`: `"<key> <N>"` for a key of `TEXT_KEYS`,
and `"https://cdn.example.test/<key>/<N>"` for a key of `MEDIA_KEYS`, numbered
for each key in order of first sight.
"""
function text_placeholder!(scrubber::Scrubber, key::String, text::String)::String

    remembered = "$(key)\n$(text)";
    if (haskey(scrubber.texts, remembered) == true)
        return scrubber.texts[remembered];
    end

    number = get(scrubber.counts, key, 0) + 1;
    scrubber.counts[key] = number;
    placeholder = "$(key) $(number)";
    if (in(key, MEDIA_KEYS) == true)
        placeholder = "https://cdn.example.test/$(key)/$(number)";
    end
    scrubber.texts[remembered] = placeholder;

    return placeholder;
end

"""
    scrub_text(scrubber::Scrubber, text::String) -> String

A text with every DID in the text replaced, and a whole text that is an email
address or a token replaced.
"""
function scrub_text(scrubber::Scrubber, text::String)::String

    # a token: a JSON web token starts with eyJ and has three parts -
    if (startswith(text, "eyJ") == true && count(==('.'), text) >= 2)
        return "token";
    end

    # an email address -
    if (occursin(EMAIL_PATTERN, text) == true)
        return "account@example.test";
    end

    # base64 of other data, e.g. the cursor of a search, can hold a DID: scrub
    # the bytes inside, one character for each byte, and encode them again the
    # way they were encoded -
    if (occursin(BASE64_PATTERN, text) == true)
        core = rstrip(replace(text, '-' => '+', '_' => '/'), '=');
        bytes = nothing;
        try
            bytes = Base64.base64decode(core * repeat("=", mod(-length(core), 4)));
        catch
            bytes = nothing;
        end
        inside = "";
        if (isnothing(bytes) == false)
            inside = String(map(Char, bytes));
        end
        if (occursin("did:", inside) == true)
            scrubbed_bytes = UInt8[];
            for character ∈ scrub_text(scrubber, inside)
                push!(scrubbed_bytes, UInt8(character));
            end
            encoded = Base64.base64encode(scrubbed_bytes);
            if (occursin('-', text) == true || occursin('_', text) == true)
                encoded = replace(encoded, '+' => '-', '/' => '_');
            end
            if (endswith(text, "=") == false)
                encoded = rstrip(encoded, '=');
            end
            return String(encoded);
        end
    end

    # an at:// address that names its account by a handle -
    address = match(AT_HANDLE_PATTERN, text);
    if (isnothing(address) == false && address.captures[1] != "handle.invalid")
        handle = String(address.captures[1]);
        text = replace(text, "at://$(handle)" => "at://$(handle_placeholder!(scrubber, handle, nothing))"; count = 1);
    end

    # every DID inside the text, e.g. in an at:// address or a link to a picture -
    scrubbed = text;
    for found ∈ collect(eachmatch(DID_PATTERN, text))
        did = String(found.match);
        scrubbed = replace(scrubbed, did => did_placeholder!(scrubber, did));
    end

    # a DID with underscores gets the placeholder of the same DID with colons -
    for found ∈ collect(eachmatch(UNDERSCORE_DID_PATTERN, scrubbed))
        did = replace(String(found.match), "_" => ":");
        placeholder = replace(did_placeholder!(scrubber, did), ":" => "_");
        scrubbed = replace(scrubbed, String(found.match) => placeholder);
    end

    return scrubbed;
end

"""
    scrub(scrubber::Scrubber, value) -> Any

A copy of a parsed JSON value with every private value replaced. The keys of
each object are visited in sorted order, so that the numbering of the
placeholders does not depend on the order of a `Dict`.
"""
function scrub(scrubber::Scrubber, value)

    if (isa(value, AbstractString) == true)
        return scrub_text(scrubber, String(value));
    end

    if (isa(value, AbstractVector) == true)
        items = Any[];
        for item ∈ value
            push!(items, scrub(scrubber, item));
        end
        return items;
    end

    if (isa(value, AbstractDict) == false)
        return value;
    end

    # the DID of this object names the placeholder of its handle, before any
    # other key of the object, e.g. a DID document, can name the handle -
    object = Dict{String,Any}();
    did_placeholder = nothing;
    if (isa(get(value, "did", nothing), AbstractString) == true)
        did_placeholder = scrub_text(scrubber, String(value["did"]));
        if (isa(get(value, "handle", nothing), AbstractString) == true)
            handle_placeholder!(scrubber, String(value["handle"]), did_placeholder);
        end
    end

    for key ∈ sort(collect(keys(value)))
        item = value[key];
        if (key == "handle" && isa(item, AbstractString) == true)
            object[key] = handle_placeholder!(scrubber, String(item), did_placeholder);
        elseif (key == "email" && isa(item, AbstractString) == true)
            object[key] = "account@example.test";
        elseif (haskey(ACCOUNT_KEYS, key) == true && isa(item, AbstractString) == true)
            object[key] = ACCOUNT_KEYS[key];
        elseif (in(key, TEXT_KEYS) == true && isa(item, AbstractString) == true)
            object[key] = text_placeholder!(scrubber, key, String(item));
        elseif (in(key, MEDIA_KEYS) == true && isa(item, AbstractString) == true)
            object[key] = text_placeholder!(scrubber, key, String(item));
        else
            object[key] = scrub(scrubber, item);
        end
    end

    return object;
end

"""
    trim(value, most_items::Int = MOST_ITEMS) -> Any

A copy of a parsed JSON value with every list, at any depth, cut to its first
`most_items` items.
"""
function trim(value, most_items::Int = MOST_ITEMS)

    if (isa(value, AbstractVector) == true)
        items = Any[];
        for item ∈ value[1:min(end, most_items)]
            push!(items, trim(item, most_items));
        end
        return items;
    end

    if (isa(value, AbstractDict) == true)
        object = Dict{String,Any}();
        for (key, item) ∈ value
            object[key] = trim(item, most_items);
        end
        return object;
    end

    return value;
end

"""
    query_string(pairs::Vector{<:Pair}) -> String

The query string of a request, with the key repeated for each item of a list.
"""
function query_string(pairs::Vector{<:Pair})::String

    parts = String[];
    for (key, value) ∈ pairs
        if (isa(value, AbstractVector) == true)
            for item ∈ value
                push!(parts, "$(key)=$(HTTP.escapeuri(string(item)))");
            end
        else
            push!(parts, "$(key)=$(HTTP.escapeuri(string(value)))");
        end
    end

    return join(parts, "&");
end

"""
    capture(client::BlueskyClient, name::String, base_url::String, method::String,
        pairs::Vector{<:Pair}; account_did = nothing, account_handle = nothing,
        headers = Pair{String,String}[], most_items = MOST_ITEMS) -> Dict{String,Any}

Request `method` at `base_url` with the parameters `pairs`, write the answer,
with each list cut to `most_items` items and every private value scrubbed, to
`test/fixtures/<name>`, and return the answer as Bluesky sent it, so that a
later capture can take its inputs from the answer.
"""
function capture(client::BlueskyClient, name::String, base_url::String, method::String,
    pairs::Vector{<:Pair}; account_did::Union{Nothing,String} = nothing,
    account_handle::Union{Nothing,String} = nothing,
    headers::Vector{Pair{String,String}} = Pair{String,String}[], most_items::Int = MOST_ITEMS)::Dict{String,Any}

    address = "$(base_url)/xrpc/$(method)";
    query = query_string(pairs);
    if (isempty(query) == false)
        address = "$(address)?$(query)";
    end

    body = BlueskySDK._http_get(client, address; headers = headers);
    answer = JSON.parse(String(body));
    saved = scrub(new_scrubber(account_did, account_handle), trim(answer, most_items));

    path = joinpath(FIXTURE_DIR, name);
    open(path, "w") do io
        JSON.print(io, saved, 2);
    end
    size = filesize(path);
    flag = "";
    if (size > MOST_BYTES)
        flag = "  <-- over $(MOST_BYTES) bytes";
    end
    println(rpad(name, 60), lpad(string(size), 8), " bytes", flag);

    return answer;
end

"""
    wanted(name::String) -> Bool

Whether the command line asks for the fixture `name`: every fixture when the
command line names none, and otherwise the fixtures whose method is named.
"""
function wanted(name::String)::Bool

    if (isempty(ARGS) == true)
        return true;
    end
    for method ∈ ARGS
        if (startswith(name, method * ".") == true)
            return true;
        end
    end

    return false;
end

"""
    raw(client::BlueskyClient, base_url::String, method::String, pairs::Vector{<:Pair};
        headers = Pair{String,String}[]) -> Dict{String,Any}

Request `method` and return the answer as Bluesky sent it, without saving a
fixture. The captures use this function to find their inputs.
"""
function raw(client::BlueskyClient, base_url::String, method::String, pairs::Vector{<:Pair};
    headers::Vector{Pair{String,String}} = Pair{String,String}[])::Dict{String,Any}

    address = "$(base_url)/xrpc/$(method)";
    query = query_string(pairs);
    if (isempty(query) == false)
        address = "$(address)?$(query)";
    end

    return JSON.parse(String(BlueskySDK._http_get(client, address; headers = headers)));
end

"""
    first_post_with(posts::Vector, count_field::String) -> Dict{String,Any}

The first post of `posts` whose count `count_field`, e.g. `"quoteCount"`, is
above zero, or the first post when none is.
"""
function first_post_with(posts::Vector, count_field::String)::Dict{String,Any}

    for post ∈ posts
        if (get(post, count_field, 0) > 0)
            return post;
        end
    end

    return posts[1];
end

"""
    moderation_label(client::BlueskyClient) -> Dict{String,Any}

A label that Bluesky's moderation service put on an account or a post in the
ten most popular feeds that answer without sign-in: a `vip-protection` label
when there is one, and otherwise the first label that does not mark adult
content.
"""
function moderation_label(client::BlueskyClient)::Dict{String,Any}

    moderation = "did:plc:ar7c4by46qjdydhdevvrndac";
    adult = ["porn", "sexual", "sexual-figurative", "nudity", "graphic-media"];
    found = Dict{String,Any}[];
    popular = raw(client, client.public_base_url, "app.bsky.unspecced.getPopularFeedGenerators", ["limit" => 10])["feeds"];
    for generator ∈ popular

        # a feed that needs a signed-in reader, e.g. Popular with Friends, answers an error: skip it -
        items = Any[];
        try
            items = raw(client, client.public_base_url, "app.bsky.feed.getFeed", ["feed" => generator["uri"], "limit" => 100])["feed"];
        catch exception
            if (isa(exception, BlueskyError) == false)
                rethrow();
            end
        end
        for item ∈ items
            for label ∈ vcat(get(item["post"], "labels", []), get(item["post"]["author"], "labels", []))
                if (label["src"] == moderation && in(label["val"], adult) == false)
                    push!(found, label);
                end
            end
        end
    end

    for label ∈ found
        if (label["val"] == "vip-protection")
            return label;
        end
    end

    return found[1];
end

"""
    main() -> Nothing

Capture every fixture, or the fixtures of the methods named on the command line.
"""
function main()::Nothing

    # the client reads config/credentials.toml, and signs in only for a method that needs sign-in -
    mkpath(FIXTURE_DIR);
    client = load_client();
    public = client.public_base_url;

    # the posts of one account, and the second page of those posts -
    if (wanted("app.bsky.feed.getAuthorFeed.json") == true)
        first_page = capture(client, "app.bsky.feed.getAuthorFeed.json", public,
            "app.bsky.feed.getAuthorFeed", ["actor" => "bsky.app", "limit" => 3]);
        capture(client, "app.bsky.feed.getAuthorFeed.page2.json", public,
            "app.bsky.feed.getAuthorFeed",
            ["actor" => "bsky.app", "limit" => 3, "cursor" => first_page["cursor"]]);
    end

    # the inputs of the post methods: recent posts of bsky.app, its feeds, and its list -
    recent = raw(client, public, "app.bsky.feed.getAuthorFeed", ["actor" => "bsky.app", "limit" => 50]);
    own_posts = Any[];
    replies = Any[];
    for item ∈ recent["feed"]
        if (haskey(item, "reason") == true)
            continue;
        end
        push!(own_posts, item["post"]);
        if (haskey(item, "reply") == true)
            push!(replies, item["post"]);
        end
    end
    discover = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot";
    feeds = raw(client, public, "app.bsky.feed.getActorFeeds", ["actor" => "bsky.app", "limit" => 5])["feeds"];
    lists = raw(client, public, "app.bsky.graph.getLists", ["actor" => "bsky.app", "limit" => 5])["lists"];

    # the public methods of the actor group -
    if (wanted("app.bsky.actor.getProfile.json") == true)
        capture(client, "app.bsky.actor.getProfile.json", public, "app.bsky.actor.getProfile", ["actor" => "bsky.app"]);
    end
    if (wanted("app.bsky.actor.getProfiles.json") == true)
        capture(client, "app.bsky.actor.getProfiles.json", public, "app.bsky.actor.getProfiles",
            ["actors" => ["bsky.app", "atproto.com"]]);
    end
    if (wanted("app.bsky.actor.getSuggestions.json") == true)
        capture(client, "app.bsky.actor.getSuggestions.json", public, "app.bsky.actor.getSuggestions", ["limit" => 3]);
    end
    if (wanted("app.bsky.actor.searchActors.json") == true)
        capture(client, "app.bsky.actor.searchActors.json", public, "app.bsky.actor.searchActors",
            ["q" => "federal reserve", "limit" => 3]);
    end
    if (wanted("app.bsky.actor.searchActorsTypeahead.json") == true)
        capture(client, "app.bsky.actor.searchActorsTypeahead.json", public, "app.bsky.actor.searchActorsTypeahead",
            ["q" => "bsky", "limit" => 3]);
    end
    if (wanted("app.bsky.ageassurance.getConfig.json") == true)
        capture(client, "app.bsky.ageassurance.getConfig.json", public, "app.bsky.ageassurance.getConfig", Pair{String,Any}[]);
    end

    # the public methods of the feed group -
    if (wanted("app.bsky.feed.getRepostedBy.json") == true)
        capture(client, "app.bsky.feed.getRepostedBy.json", public, "app.bsky.feed.getRepostedBy",
            ["uri" => first_post_with(own_posts, "repostCount")["uri"], "limit" => 3]);
    end
    if (wanted("app.bsky.feed.getFeed.json") == true)
        capture(client, "app.bsky.feed.getFeed.json", public, "app.bsky.feed.getFeed", ["feed" => discover, "limit" => 3]);
    end
    if (wanted("app.bsky.feed.getListFeed.json") == true)
        capture(client, "app.bsky.feed.getListFeed.json", public, "app.bsky.feed.getListFeed",
            ["list" => lists[1]["uri"], "limit" => 3]);
    end
    if (wanted("app.bsky.feed.getPosts.json") == true)
        missing_post = replace(own_posts[1]["uri"], r"[^/]+$" => "3zzzzzzzzzzzz");
        capture(client, "app.bsky.feed.getPosts.json", public, "app.bsky.feed.getPosts",
            ["uris" => [own_posts[1]["uri"], own_posts[2]["uri"], missing_post, own_posts[3]["uri"]]]);
    end
    if (wanted("app.bsky.feed.getQuotes.json") == true)
        capture(client, "app.bsky.feed.getQuotes.json", public, "app.bsky.feed.getQuotes",
            ["uri" => first_post_with(own_posts, "quoteCount")["uri"], "limit" => 3]);
    end
    if (wanted("app.bsky.feed.getPostVersions.json") == true)
        capture(client, "app.bsky.feed.getPostVersions.json", public, "app.bsky.feed.getPostVersions",
            ["uri" => own_posts[1]["uri"]]);
    end
    if (wanted("app.bsky.feed.getPostThread.json") == true)
        capture(client, "app.bsky.feed.getPostThread.json", public, "app.bsky.feed.getPostThread",
            ["uri" => first_post_with(replies, "replyCount")["uri"], "depth" => 1, "parentHeight" => 2]);
    end
    if (wanted("app.bsky.feed.getActorFeeds.json") == true)
        capture(client, "app.bsky.feed.getActorFeeds.json", public, "app.bsky.feed.getActorFeeds",
            ["actor" => "bsky.app", "limit" => 3]);
    end
    if (wanted("app.bsky.feed.getFeedGenerator.json") == true)
        capture(client, "app.bsky.feed.getFeedGenerator.json", public, "app.bsky.feed.getFeedGenerator", ["feed" => discover]);
    end
    if (wanted("app.bsky.feed.getFeedGenerators.json") == true)
        capture(client, "app.bsky.feed.getFeedGenerators.json", public, "app.bsky.feed.getFeedGenerators",
            ["feeds" => [feeds[1]["uri"], feeds[2]["uri"]]]);
    end
    if (wanted("app.bsky.feed.getSuggestedFeeds.json") == true)
        capture(client, "app.bsky.feed.getSuggestedFeeds.json", public, "app.bsky.feed.getSuggestedFeeds", ["limit" => 3]);
    end
    if (wanted("app.bsky.feed.getLikes.json") == true)
        capture(client, "app.bsky.feed.getLikes.json", public, "app.bsky.feed.getLikes",
            ["uri" => first_post_with(own_posts, "likeCount")["uri"], "limit" => 3]);
    end
    if (wanted("app.bsky.embed.getEmbedExternalView.json") == true)
        capture(client, "app.bsky.embed.getEmbedExternalView.json", public, "app.bsky.embed.getEmbedExternalView",
            ["url" => "https://docs.bsky.app/blog"]);
    end

    # the inputs of the starter-pack methods: starter packs about economics -
    packs = raw(client, public, "app.bsky.graph.searchStarterPacks", ["q" => "economics", "limit" => 3])["starterPacks"];
    reply = first_post_with(replies, "replyCount")["uri"];
    atproto = raw(client, public, "app.bsky.actor.getProfile", ["actor" => "atproto.com"])["did"];

    # the other public methods, each with its parameters -
    others = Pair{String,Vector{Pair{String,Any}}}[
        "app.bsky.graph.getFollowers" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getFollows" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getSuggestedFollowsByActor" => ["actor" => "bsky.app"],
        "app.bsky.unspecced.getSuggestedUsersForDiscover" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedUsersForExplore" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedUsersForSeeMore" => ["limit" => 3],
        "app.bsky.graph.getLists" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getList" => ["list" => lists[1]["uri"], "limit" => 3],
        "app.bsky.graph.getActorStarterPacks" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getStarterPack" => ["starterPack" => packs[1]["uri"]],
        "app.bsky.graph.getStarterPacks" => ["uris" => [packs[1]["uri"], packs[2]["uri"]]],
        "app.bsky.graph.searchStarterPacks" => ["q" => "economics", "limit" => 3],
        "app.bsky.graph.searchStarterPacksV2" => ["q" => "economics", "limit" => 3],
        "app.bsky.unspecced.getOnboardingSuggestedStarterPacks" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedStarterPacks" => ["limit" => 3],
        "app.bsky.unspecced.getPopularFeedGenerators" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedFeeds" => ["limit" => 3],
        "app.bsky.unspecced.getPostThreadV2" => ["anchor" => reply, "below" => 1],
        "app.bsky.unspecced.getPostThreadOtherV2" => ["anchor" => reply],
        "app.bsky.unspecced.getTrends" => ["limit" => 3],
        "app.bsky.unspecced.getTrendingTopics" => ["limit" => 3],
        "app.bsky.labeler.getServices" => ["dids" => ["did:plc:ar7c4by46qjdydhdevvrndac"], "detailed" => true],
        "app.bsky.graph.getRelationships" => ["actor" => "bsky.app", "others" => [atproto, "no-such-account-xyz.bsky.social"]],
        "app.bsky.unspecced.getTaggedSuggestions" => Pair{String,Any}[],
        "app.bsky.unspecced.getConfig" => Pair{String,Any}[]];
    for (method, pairs) ∈ others
        if (wanted("$(method).json") == true)

            # a thread keeps up to 10 items, so that its replies follow its parents -
            most_items = MOST_ITEMS;
            if (method == "app.bsky.unspecced.getPostThreadV2")
                most_items = 10;
            end
            capture(client, "$(method).json", public, method, pairs; most_items = most_items);
        end
    end

    # the com.atproto methods: at the public AppView, at the server of bsky.app, and at the relay -
    bsky = raw(client, public, "com.atproto.identity.resolveHandle", ["handle" => "bsky.app"])["did"];
    bsky_pds = resolve_pds(client, bsky);
    elsewhere = Tuple{String,String,Vector{Pair{String,Any}}}[
        ("com.atproto.identity.resolveHandle", public, ["handle" => "bsky.app"]),
        ("com.atproto.repo.getRecord", public, ["repo" => "bsky.app", "collection" => "app.bsky.feed.post",
            "rkey" => String(last(split(own_posts[1]["uri"], "/")))]),
        ("com.atproto.sync.getHead", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.getLatestCommit", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.getRepoStatus", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.listBlobs", bsky_pds, ["did" => bsky, "limit" => 3]),
        ("com.atproto.sync.listHosts", client.relay_base_url, ["limit" => 3]),
        ("com.atproto.sync.getHostStatus", client.relay_base_url, ["hostname" => replace(bsky_pds, "https://" => "")]),
        ("com.atproto.sync.listReposByCollection", client.relay_base_url, ["collection" => "app.bsky.feed.post", "limit" => 3])];
    for (method, base, pairs) ∈ elsewhere
        if (wanted("$(method).json") == true)
            capture(client, "$(method).json", base, method, pairs);
        end
    end
    if (wanted("com.atproto.label.queryLabels.json") == true)
        label = moderation_label(client);
        capture(client, "com.atproto.label.queryLabels.json", public, "com.atproto.label.queryLabels",
            ["uriPatterns" => [label["uri"]], "sources" => [label["src"]], "limit" => 3]);
    end

    # the methods that need sign-in, each with its parameters; the actor
    # SIGNED_IN_ACCOUNT stands for the signed-in account -
    signed_in = Pair{String,Vector{Pair{String,Any}}}[
        "app.bsky.feed.searchPosts" => ["q" => "inflation", "since" => "2026-12-08T14:00:00Z",
            "until" => "2026-12-08T15:00:00Z", "limit" => 5],
        "app.bsky.feed.searchPostsV2" => ["query" => "inflation", "limit" => 5],
        "app.bsky.feed.getTimeline" => ["limit" => 3],
        "app.bsky.feed.getActorLikes" => ["actor" => SIGNED_IN_ACCOUNT, "limit" => 3],
        "app.bsky.actor.getPreferences" => Pair{String,Any}[],
        "app.bsky.notification.getPreferences" => Pair{String,Any}[],
        "app.bsky.notification.getUnreadCount" => Pair{String,Any}[],
        "app.bsky.unspecced.getAgeAssuranceState" => Pair{String,Any}[],
        "app.bsky.ageassurance.getState" => ["countryCode" => "US"],
        "com.atproto.server.checkAccountStatus" => Pair{String,Any}[],
        "com.atproto.server.describeServer" => Pair{String,Any}[],
        "com.atproto.server.getSession" => Pair{String,Any}[],
        "app.bsky.graph.getBlocks" => ["limit" => 3],
        "app.bsky.graph.getMutes" => ["limit" => 3],
        "app.bsky.notification.listActivitySubscriptions" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedOnboardingUsers" => ["limit" => 3],
        "app.bsky.unspecced.getSuggestedUsers" => ["limit" => 3],
        "app.bsky.graph.getListBlocks" => ["limit" => 3],
        "app.bsky.graph.getListMutes" => ["limit" => 3],
        "app.bsky.notification.listNotifications" => ["limit" => 3],
        "app.bsky.notification.getGroupedNotifications" => ["limit" => 3],
        "app.bsky.bookmark.getBookmarks" => ["limit" => 3],
        "app.bsky.draft.getDrafts" => ["limit" => 3],
        "app.bsky.graph.getKnownFollowers" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getListsWithMembership" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.graph.getStarterPacksWithMembership" => ["actor" => "bsky.app", "limit" => 3],
        "app.bsky.unspecced.getAtmosphereRecordView" => ["uri" => reply],
        "com.atproto.repo.describeRepo" => ["repo" => "bsky.app"],
        "com.atproto.repo.listRecords" => ["repo" => "bsky.app", "collection" => "app.bsky.feed.post", "limit" => 3],
        "com.atproto.repo.listMissingBlobs" => ["limit" => 3],
        "com.atproto.sync.listRepos" => ["limit" => 3]];

    # sign in only when the command line asks for a method that needs sign-in -
    asked = Pair{String,Vector{Pair{String,Any}}}[];
    for (method, pairs) ∈ signed_in
        if (wanted("$(method).json") == true)
            push!(asked, method => pairs);
        end
    end
    if (isempty(asked) == true)
        return nothing;
    end
    session = BlueskySDK._session!(client);
    headers = ["Authorization" => "Bearer $(session.access_jwt)"];

    # each capture at the account's host; a refusal is printed, and the next capture goes on -
    for (method, pairs) ∈ asked
        parameters = Pair{String,Any}[];
        for (key, value) ∈ pairs
            if (value == SIGNED_IN_ACCOUNT)
                value = session.did;
            end
            push!(parameters, key => value);
        end
        try
            capture(client, "$(method).json", client.account_base_url, method, parameters;
                account_did = session.did, account_handle = session.handle, headers = headers);
        catch exception
            if (isa(exception, BlueskyError) == false)
                rethrow();
            end
            println(rpad("$(method).json", 60), "  refused: ", sprint(showerror, exception));
        end
    end

    return nothing;
end

main();
