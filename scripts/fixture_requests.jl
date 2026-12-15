# =============================================================================
# BlueskySDK | the requests of the fixture captures
# =============================================================================
# The method and the parameters of each fixture capture, and the requests that
# find their inputs, such as the recent posts of bsky.app. The script
# scripts/capture_fixtures.jl saves the answer of each request as a fixture,
# and the script scripts/smoke.jl sends each request through the package, so
# that both scripts send the same requests.
#
# A script that includes this file loads BlueskySDK, HTTP, and JSON first.
# =============================================================================

# the most items that each list of a fixture keeps -
const MOST_ITEMS = 5;

# the value of a parameter that stands for the signed-in account -
const SIGNED_IN_ACCOUNT = "<the signed-in account>";

"""
    FixtureRequest

One request of a fixture capture.

### Fields
- `name::String`: the name of the fixture file, e.g. `"app.bsky.feed.getAuthorFeed.json"`.
- `method::String`: the Bluesky method, e.g. `"app.bsky.feed.getAuthorFeed"`.
- `host::String`: the address of the host that the request goes to: the public AppView, the account's host (with sign-in), the server that hosts `bsky.app`, or the relay.
- `pairs::Vector{Pair{String,Any}}`: the parameters. The value `SIGNED_IN_ACCOUNT` stands for the DID of the signed-in account.
- `most_items::Int`: the most items that each list of the fixture keeps.
"""
struct FixtureRequest
    name::String
    method::String
    host::String
    pairs::Vector{Pair{String,Any}}
    most_items::Int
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
    fixture_requests(client::BlueskyClient, wanted::Function) -> Vector{FixtureRequest}

The request of each fixture whose name `wanted(name)` accepts, in the order of
the capture. The function first requests, without sign-in, the inputs of the
captures: the recent posts of `bsky.app`, its feeds and its lists, starter
packs about economics, the DIDs of `atproto.com` and `bsky.app`, and the server
that hosts `bsky.app`. Only when `wanted` accepts the fixture of
`com.atproto.label.queryLabels` does the function also look for a label of
Bluesky's moderation service, which takes eleven requests.
"""
function fixture_requests(client::BlueskyClient, wanted::Function)::Vector{FixtureRequest}

    public = client.public_base_url;
    account = client.account_base_url;
    relay = client.relay_base_url;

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
    missing_post = replace(own_posts[1]["uri"], r"[^/]+$" => "3zzzzzzzzzzzz");

    # the inputs of the starter-pack methods, the threads, the relationships, and the com.atproto methods -
    packs = raw(client, public, "app.bsky.graph.searchStarterPacks", ["q" => "economics", "limit" => 3])["starterPacks"];
    reply = first_post_with(replies, "replyCount")["uri"];
    atproto = raw(client, public, "app.bsky.actor.getProfile", ["actor" => "atproto.com"])["did"];
    bsky = raw(client, public, "com.atproto.identity.resolveHandle", ["handle" => "bsky.app"])["did"];
    bsky_pds = resolve_pds(client, bsky);

    # each request: the method, the host, and the parameters -
    table = Tuple{String,String,Vector{Pair{String,Any}}}[

        # the public methods of the actor group -
        ("app.bsky.actor.getProfile", public, ["actor" => "bsky.app"]),
        ("app.bsky.actor.getProfiles", public, ["actors" => ["bsky.app", "atproto.com"]]),
        ("app.bsky.actor.getSuggestions", public, ["limit" => 3]),
        ("app.bsky.actor.searchActors", public, ["q" => "federal reserve", "limit" => 3]),
        ("app.bsky.actor.searchActorsTypeahead", public, ["q" => "bsky", "limit" => 3]),
        ("app.bsky.ageassurance.getConfig", public, Pair{String,Any}[]),

        # the public methods of the feed group -
        ("app.bsky.feed.getAuthorFeed", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.feed.getRepostedBy", public, ["uri" => first_post_with(own_posts, "repostCount")["uri"], "limit" => 3]),
        ("app.bsky.feed.getFeed", public, ["feed" => discover, "limit" => 3]),
        ("app.bsky.feed.getListFeed", public, ["list" => lists[1]["uri"], "limit" => 3]),
        ("app.bsky.feed.getPosts", public, ["uris" => [own_posts[1]["uri"], own_posts[2]["uri"], missing_post, own_posts[3]["uri"]]]),
        ("app.bsky.feed.getQuotes", public, ["uri" => first_post_with(own_posts, "quoteCount")["uri"], "limit" => 3]),
        ("app.bsky.feed.getPostVersions", public, ["uri" => own_posts[1]["uri"]]),
        ("app.bsky.feed.getPostThread", public, ["uri" => reply, "depth" => 1, "parentHeight" => 2]),
        ("app.bsky.feed.getActorFeeds", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.feed.getFeedGenerator", public, ["feed" => discover]),
        ("app.bsky.feed.getFeedGenerators", public, ["feeds" => [feeds[1]["uri"], feeds[2]["uri"]]]),
        ("app.bsky.feed.getSuggestedFeeds", public, ["limit" => 3]),
        ("app.bsky.feed.getLikes", public, ["uri" => first_post_with(own_posts, "likeCount")["uri"], "limit" => 3]),
        ("app.bsky.embed.getEmbedExternalView", public, ["url" => "https://docs.bsky.app/blog"]),

        # the other public methods -
        ("app.bsky.graph.getFollowers", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getFollows", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getSuggestedFollowsByActor", public, ["actor" => "bsky.app"]),
        ("app.bsky.unspecced.getSuggestedUsersForDiscover", public, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedUsersForExplore", public, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedUsersForSeeMore", public, ["limit" => 3]),
        ("app.bsky.graph.getLists", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getList", public, ["list" => lists[1]["uri"], "limit" => 3]),
        ("app.bsky.graph.getActorStarterPacks", public, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getStarterPack", public, ["starterPack" => packs[1]["uri"]]),
        ("app.bsky.graph.getStarterPacks", public, ["uris" => [packs[1]["uri"], packs[2]["uri"]]]),
        ("app.bsky.graph.searchStarterPacks", public, ["q" => "economics", "limit" => 3]),
        ("app.bsky.graph.searchStarterPacksV2", public, ["q" => "economics", "limit" => 3]),
        ("app.bsky.unspecced.getOnboardingSuggestedStarterPacks", public, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedStarterPacks", public, ["limit" => 3]),
        ("app.bsky.unspecced.getPopularFeedGenerators", public, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedFeeds", public, ["limit" => 3]),
        ("app.bsky.unspecced.getPostThreadV2", public, ["anchor" => reply, "below" => 1]),
        ("app.bsky.unspecced.getPostThreadOtherV2", public, ["anchor" => reply]),
        ("app.bsky.unspecced.getTrends", public, ["limit" => 3]),
        ("app.bsky.unspecced.getTrendingTopics", public, ["limit" => 3]),
        ("app.bsky.labeler.getServices", public, ["dids" => ["did:plc:ar7c4by46qjdydhdevvrndac"], "detailed" => true]),
        ("app.bsky.graph.getRelationships", public, ["actor" => "bsky.app", "others" => [atproto, "no-such-account-xyz.bsky.social"]]),
        ("app.bsky.unspecced.getTaggedSuggestions", public, Pair{String,Any}[]),
        ("app.bsky.unspecced.getConfig", public, Pair{String,Any}[]),

        # the com.atproto methods: at the public AppView, at the server of bsky.app, and at the relay -
        ("com.atproto.identity.resolveHandle", public, ["handle" => "bsky.app"]),
        ("com.atproto.repo.getRecord", public, ["repo" => "bsky.app", "collection" => "app.bsky.feed.post",
            "rkey" => String(last(split(own_posts[1]["uri"], "/")))]),
        ("com.atproto.sync.getHead", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.getLatestCommit", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.getRepoStatus", bsky_pds, ["did" => bsky]),
        ("com.atproto.sync.listBlobs", bsky_pds, ["did" => bsky, "limit" => 3]),
        ("com.atproto.sync.listHosts", relay, ["limit" => 3]),
        ("com.atproto.sync.getHostStatus", relay, ["hostname" => replace(bsky_pds, "https://" => "")]),
        ("com.atproto.sync.listReposByCollection", relay, ["collection" => "app.bsky.feed.post", "limit" => 3]),

        # the methods that need sign-in; the actor SIGNED_IN_ACCOUNT stands for the signed-in account -
        ("app.bsky.feed.searchPosts", account, ["q" => "inflation", "since" => "2026-12-08T14:00:00Z",
            "until" => "2026-12-08T15:00:00Z", "limit" => 5]),
        ("app.bsky.feed.searchPostsV2", account, ["query" => "inflation", "limit" => 5]),
        ("app.bsky.feed.getTimeline", account, ["limit" => 3]),
        ("app.bsky.feed.getActorLikes", account, ["actor" => SIGNED_IN_ACCOUNT, "limit" => 3]),
        ("app.bsky.actor.getPreferences", account, Pair{String,Any}[]),
        ("app.bsky.notification.getPreferences", account, Pair{String,Any}[]),
        ("app.bsky.notification.getUnreadCount", account, Pair{String,Any}[]),
        ("app.bsky.unspecced.getAgeAssuranceState", account, Pair{String,Any}[]),
        ("app.bsky.ageassurance.getState", account, ["countryCode" => "US"]),
        ("com.atproto.server.checkAccountStatus", account, Pair{String,Any}[]),
        ("com.atproto.server.describeServer", account, Pair{String,Any}[]),
        ("com.atproto.server.getSession", account, Pair{String,Any}[]),
        ("app.bsky.graph.getBlocks", account, ["limit" => 3]),
        ("app.bsky.graph.getMutes", account, ["limit" => 3]),
        ("app.bsky.notification.listActivitySubscriptions", account, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedOnboardingUsers", account, ["limit" => 3]),
        ("app.bsky.unspecced.getSuggestedUsers", account, ["limit" => 3]),
        ("app.bsky.graph.getListBlocks", account, ["limit" => 3]),
        ("app.bsky.graph.getListMutes", account, ["limit" => 3]),
        ("app.bsky.notification.listNotifications", account, ["limit" => 3]),
        ("app.bsky.notification.getGroupedNotifications", account, ["limit" => 3]),
        ("app.bsky.bookmark.getBookmarks", account, ["limit" => 3]),
        ("app.bsky.draft.getDrafts", account, ["limit" => 3]),
        ("app.bsky.graph.getKnownFollowers", account, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getListsWithMembership", account, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.graph.getStarterPacksWithMembership", account, ["actor" => "bsky.app", "limit" => 3]),
        ("app.bsky.unspecced.getAtmosphereRecordView", account, ["uri" => reply]),
        ("com.atproto.repo.describeRepo", account, ["repo" => "bsky.app"]),
        ("com.atproto.repo.listRecords", account, ["repo" => "bsky.app", "collection" => "app.bsky.feed.post", "limit" => 3]),
        ("com.atproto.repo.listMissingBlobs", account, ["limit" => 3]),
        ("com.atproto.sync.listRepos", account, ["limit" => 3])];

    # a label of Bluesky's moderation service, found only when its fixture is wanted -
    if (wanted("com.atproto.label.queryLabels.json") == true)
        label = moderation_label(client);
        push!(table, ("com.atproto.label.queryLabels", public,
            ["uriPatterns" => [label["uri"]], "sources" => [label["src"]], "limit" => 3]));
    end

    # the requests of the wanted fixtures; a thread keeps up to 10 items, so that its replies follow its parents -
    requests = FixtureRequest[];
    for (method, host, pairs) ∈ table
        name = "$(method).json";
        if (wanted(name) == false)
            continue;
        end
        most_items = MOST_ITEMS;
        if (method == "app.bsky.unspecced.getPostThreadV2")
            most_items = 10;
        end
        push!(requests, FixtureRequest(name, method, host, pairs, most_items));
    end

    return requests;
end
