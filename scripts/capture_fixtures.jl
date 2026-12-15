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
# The method and the parameters of each capture are in scripts/fixture_requests.jl,
# which the smoke script scripts/smoke.jl also reads. The capture script builds
# each request address itself, from the method name and the parameters, so
# that the fixtures do not depend on the url(...) code they test.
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

# the requests of the captures, and the helpers that find their inputs -
include(joinpath(@__DIR__, "fixture_requests.jl"));

# where the fixtures go, and how much of each answer is kept -
const FIXTURE_DIR = joinpath(@__DIR__, "..", "test", "fixtures");
const MOST_BYTES = 40_000;

# the keys whose text is replaced by "<key> <N>" -
const TEXT_KEYS = ["displayName", "description", "text", "alt", "title", "pronouns", "website", "name"];

# the keys whose link to an image or a video is replaced by a placeholder link -
const MEDIA_KEYS = ["avatar", "banner", "thumb", "thumbnail", "fullsize", "playlist"];

# a DID inside any text: did:plc: and 24 letters and digits, or did:web: and a domain -
const DID_PATTERN = r"did:plc:[a-z2-7]{24}|did:web:[A-Za-z0-9.%_-]+(?::[A-Za-z0-9.%_-]+)*";

# a value that can be base64 of other data: at least 16 characters of the two base64 alphabets -
const BASE64_PATTERN = r"^[A-Za-z0-9+/_-]{16,}={0,2}$";

# a DID with underscores in place of the colons, as in a cursor of app.bsky.graph.getFollowers -
const UNDERSCORE_DID_PATTERN = r"did_plc_[a-z2-7]{24}";

# a DID with each colon written %3A, as in a link to a video -
const ESCAPED_DID_PATTERN = r"did%3[Aa]plc%3[Aa][a-z2-7]{24}";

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

A text with every DID in the text replaced, also a DID written with `_` or
`%3A` in place of each colon, and a whole text that is an email address or a
token replaced.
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

    # a DID with escaped colons gets the placeholder of the same DID, with its colons escaped -
    for found ∈ collect(eachmatch(ESCAPED_DID_PATTERN, scrubbed))
        did = replace(String(found.match), r"%3[Aa]" => ":");
        placeholder = replace(did_placeholder!(scrubber, did), ":" => "%3A");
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
    main() -> Nothing

Capture every fixture, or the fixtures of the methods named on the command
line, with the requests of `fixture_requests(...)`. The client signs in only
when a request goes to the account's host.
"""
function main()::Nothing

    # the client reads config/credentials.toml -
    mkpath(FIXTURE_DIR);
    client = load_client();
    requests = fixture_requests(client, wanted);

    # sign in only when a request goes to the account's host -
    session = nothing;
    headers = Pair{String,String}[];
    for request ∈ requests
        if (request.host == client.account_base_url && isnothing(session) == true)
            session = BlueskySDK._session!(client);
            headers = ["Authorization" => "Bearer $(session.access_jwt)"];
        end
    end

    for request ∈ requests

        # a request without sign-in, and the second page of the posts of one account -
        if (request.host != client.account_base_url)
            answer = capture(client, request.name, request.host, request.method, request.pairs;
                most_items = request.most_items);
            if (request.name == "app.bsky.feed.getAuthorFeed.json")
                capture(client, "app.bsky.feed.getAuthorFeed.page2.json", request.host, request.method,
                    vcat(request.pairs, Pair{String,Any}["cursor" => answer["cursor"]]));
            end
            continue;
        end

        # a request at the account's host: SIGNED_IN_ACCOUNT becomes the DID of the account -
        parameters = Pair{String,Any}[];
        for (key, value) ∈ request.pairs
            if (value == SIGNED_IN_ACCOUNT)
                value = session.did;
            end
            push!(parameters, key => value);
        end

        # a refusal is printed, and the next capture goes on -
        try
            capture(client, request.name, request.host, request.method, parameters;
                account_did = session.did, account_handle = session.handle, headers = headers,
                most_items = request.most_items);
        catch exception
            if (isa(exception, BlueskyError) == false)
                rethrow();
            end
            println(rpad(request.name, 60), "  refused: ", sprint(showerror, exception));
        end
    end

    return nothing;
end

main();
