# =============================================================================
# BlueskySDK | the tests of the com.atproto models, resolve_pds, and download
# =============================================================================
using BlueskySDK
using DataFrames
using Dates
import HTTP
import JSON

const A_DID = "did:plc:user1";

"""
    signed_in_atproto_client(base_url::String) -> BlueskyClient

A test client with a handle and an app password, which signs in at the fake
sign-in routes of `fake_session_routes()`.
"""
signed_in_atproto_client(base_url::String) = test_client(base_url; handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");

"""
    binary_route(bytes::Vector{UInt8}, authorizations::Vector{String}) -> Function

A route that answers with `bytes`, as a binary method of Bluesky does, and
keeps the `Authorization` header of each request in `authorizations`.
"""
function binary_route(bytes::Vector{UInt8}, authorizations::Vector{String})::Function
    function respond(request::HTTP.Request)::HTTP.Response
        push!(authorizations, HTTP.header(request, "Authorization"));
        return HTTP.Response(200, ["Content-Type" => "application/vnd.ipld.car"], bytes);
    end
    return respond;
end

"""
    resolve_handle_route(request::HTTP.Request) -> HTTP.Response

The answer of `com.atproto.identity.resolveHandle` for every handle: the DID `did:plc:user1`.
"""
function resolve_handle_route(request::HTTP.Request)::HTTP.Response
    return HTTP.Response(200, ["Content-Type" => "application/json"], JSON.json(Dict("did" => A_DID)));
end

@testset "the com.atproto models that return JSON" begin
    cases = [
        (:public, EndpointCase(MyBlueskyIdentityResolveHandleEndpointModel, (handle = "user1.test",),
            BlueskySDK._columns(MyBlueskyIdentityResolveHandleEndpointModel), 1)),
        (:public, EndpointCase(MyBlueskyLabelQueryLabelsEndpointModel, (uriPatterns = ["did:plc:user2"], sources = [A_DID], limit = 3),
            BLUESKY_LABEL_COLUMNS, 1)),
        (:public, EndpointCase(MyBlueskyRepoGetRecordEndpointModel, (repo = "user1.test", collection = "app.bsky.feed.post", rkey = "3abc"),
            BLUESKY_RECORD_COLUMNS, 1)),
        (:account, EndpointCase(MyBlueskyRepoDescribeRepoEndpointModel, (repo = "user1.test",),
            BlueskySDK._columns(MyBlueskyRepoDescribeRepoEndpointModel), 1)),
        (:account, EndpointCase(MyBlueskyRepoListRecordsEndpointModel, (repo = "user1.test", collection = "app.bsky.feed.post", limit = 3),
            BLUESKY_RECORD_COLUMNS, 3)),
        (:account, EndpointCase(MyBlueskyRepoListMissingBlobsEndpointModel, (limit = 3,),
            BlueskySDK._columns(MyBlueskyRepoListMissingBlobsEndpointModel), 0)),
        (:account, EndpointCase(MyBlueskySyncGetHeadEndpointModel, (did = A_DID,), BlueskySDK._columns(MyBlueskySyncGetHeadEndpointModel), 1)),
        (:account, EndpointCase(MyBlueskySyncGetLatestCommitEndpointModel, (did = A_DID,),
            BlueskySDK._columns(MyBlueskySyncGetLatestCommitEndpointModel), 1)),
        (:account, EndpointCase(MyBlueskySyncGetRepoStatusEndpointModel, (did = A_DID,),
            BlueskySDK._columns(MyBlueskySyncGetRepoStatusEndpointModel), 1)),
        (:account, EndpointCase(MyBlueskySyncListBlobsEndpointModel, (did = A_DID, limit = 3), ["cid"], 3)),
        (:account, EndpointCase(MyBlueskySyncListReposEndpointModel, (limit = 3,), BLUESKY_REPO_COLUMNS, 3)),
        (:relay, EndpointCase(MyBlueskySyncListHostsEndpointModel, (limit = 3,), BLUESKY_HOST_COLUMNS, 3)),
        (:relay, EndpointCase(MyBlueskySyncGetHostStatusEndpointModel, (hostname = "pds.example.test",),
            BlueskySDK._columns(MyBlueskySyncGetHostStatusEndpointModel), 1)),
        (:relay, EndpointCase(MyBlueskySyncListReposByCollectionEndpointModel, (collection = "app.bsky.feed.post", limit = 3),
            BLUESKY_REPO_COLUMNS, 3)),
    ];
    @test length(cases) == 14
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_atproto_client(base_url);
        for (host, case) ∈ cases
            @test BlueskySDK._host_kind(case.model) == host
            check_endpoint(case, client, base_url);
        end
    finally
        close(server);
    end
end

@testset "a record keeps its value nested, and a label its times" begin
    server, base_url = start_server(xrpc_responder(routes = fake_session_routes()));
    try
        client = signed_in_atproto_client(base_url);
        record = api(client, build(MyBlueskyRepoGetRecordEndpointModel, (repo = "user1.test", collection = "app.bsky.feed.post", rkey = "3abc")));
        @test record.value[1]["\$type"] == "app.bsky.feed.post"
        @test startswith(record.uri[1], "at://")
        labels = api(client, build(MyBlueskyLabelQueryLabelsEndpointModel, (uriPatterns = ["did:plc:user2"], sources = [A_DID])));
        @test labels.val == ["vip-protection"]
        @test labels.cts[1] isa DateTime
        blobs = api(client, build(MyBlueskySyncListBlobsEndpointModel, (did = A_DID, limit = 3)));
        @test all(startswith.(blobs.cid, "bafk"))
    finally
        close(server);
    end
end

@testset "the binary models" begin
    binary = [
        (MyBlueskySyncGetBlobEndpointModel, (did = A_DID, cid = "bafkreione"), "com.atproto.sync.getBlob_did_plc_user1_bafkreione.bin"),
        (MyBlueskySyncGetBlocksEndpointModel, (did = A_DID, cids = ["bafyone", "bafytwo"]), "com.atproto.sync.getBlocks_did_plc_user1_bafyone+bafytwo.car"),
        (MyBlueskySyncGetCheckoutEndpointModel, (did = A_DID,), "com.atproto.sync.getCheckout_did_plc_user1.car"),
        (MyBlueskySyncGetRecordEndpointModel, (did = A_DID, collection = "app.bsky.feed.post", rkey = "3abc"),
            "com.atproto.sync.getRecord_did_plc_user1_app.bsky.feed.post_3abc.car"),
        (MyBlueskySyncGetRepoEndpointModel, (did = A_DID,), "com.atproto.sync.getRepo_did_plc_user1.car"),
    ];
    bytes = UInt8[0x01, 0x02, 0x03];
    authorizations = String[];
    routes = fake_session_routes();
    for (model, data, file) ∈ binary
        routes[BlueskySDK._method(model)] = binary_route(bytes, authorizations);
    end
    server, base_url = start_server(xrpc_responder(routes = routes));
    directory = mktempdir();
    try
        client = signed_in_atproto_client(base_url);
        for (model, data, file) ∈ binary
            endpoint = build(model, data);
            @test BlueskySDK._host_kind(model) == :account
            @test_throws ArgumentError build(model, merge(data, (notAKey = 1,)))
            @test startswith(url(client, endpoint), "$(base_url)/xrpc/$(BlueskySDK._method(model))")
            path = download(client, endpoint, directory);
            @test basename(path) == file
            @test dirname(path) == directory
            @test read(path) == bytes
            failure = thrown(() -> api(client, endpoint));
            @test failure isa ArgumentError
            @test failure.msg == "$(nameof(model)) returns a binary file. Use download(client, model, directory)."
        end
        @test length(authorizations) == 5
        @test all(startswith.(authorizations, "Bearer eyJ"))

        # a long name is cut, and keeps a hash of the whole name -
        many = build(MyBlueskySyncGetBlocksEndpointModel, (did = A_DID, cids = ["bafyreicid$(n)" * repeat("x", 40) for n ∈ 1:20]));
        path = download(client, many, directory);
        @test length(basename(path)) <= 200
        @test endswith(path, ".car")
        @test read(path) == bytes

        # a model that returns JSON is refused -
        failure = thrown(() -> download(client, build(MyBlueskySyncGetHeadEndpointModel, (did = A_DID,)), directory));
        @test failure isa ArgumentError
        @test occursin("api(client, model)", failure.msg)
    finally
        close(server);
    end
end

"""
    identity_server(document::Dict) -> Tuple{HTTP.Server,String}

A server that answers `com.atproto.identity.resolveHandle` with the DID
`did:plc:user1`, and `/did:plc:user1` with `document`, the way the PLC
directory does.
"""
function identity_server(document::Dict)::Tuple{HTTP.Server,String}
    inner = xrpc_responder(routes = Dict{String,Function}("com.atproto.identity.resolveHandle" => resolve_handle_route));
    function respond(request::HTTP.Request)::HTTP.Response
        if (request.target == "/$(A_DID)")
            return HTTP.Response(200, ["Content-Type" => "application/json"], JSON.json(document));
        end
        return inner(request);
    end
    return start_server(respond);
end

@testset "resolve_pds" begin
    document = Dict("id" => A_DID, "service" => [Dict("id" => "#atproto_labeler", "type" => "AtprotoLabeler",
        "serviceEndpoint" => "https://labeler.example.test"), Dict("id" => "#atproto_pds",
        "type" => "AtprotoPersonalDataServer", "serviceEndpoint" => "https://pds.example.test")]);
    server, base_url = identity_server(document);
    try
        client = test_client(base_url);
        @test resolve_pds(client, "user1.test") == "https://pds.example.test"
        @test resolve_pds(client, A_DID) == "https://pds.example.test"
        @test_throws ArgumentError resolve_pds(client, "did:key:z6Mk")
    finally
        close(server);
    end

    server, base_url = identity_server(Dict("id" => A_DID, "service" => Any[]));
    try
        failure = thrown(() -> resolve_pds(test_client(base_url), "user1.test"));
        @test failure isa BlueskyError
        @test occursin("#atproto_pds", failure.message)
    finally
        close(server);
    end
end

@testset "the host argument" begin
    model = build(MyBlueskySyncGetLatestCommitEndpointModel, (did = A_DID,));
    @test startswith(url(test_client("http://127.0.0.1:1"), model; host = "https://pds.example.test"),
        "https://pds.example.test/xrpc/com.atproto.sync.getLatestCommit?did=")

    # a second server gets no token, and the client does not sign in -
    seen = String[];
    inner = xrpc_responder();
    function recording(request::HTTP.Request)::HTTP.Response
        push!(seen, HTTP.header(request, "Authorization"));
        return inner(request);
    end
    server, base_url = start_server(recording);
    try
        client = test_client("http://127.0.0.1:1");
        table = api(client, model; host = base_url);
        @test nrow(table) == 1
        @test seen == [""]
        @test client.sign_ins == 0
    finally
        close(server);
    end
end

@testset "a download never replaces a directory, and leaves no other file" begin
    bytes = UInt8[0x01, 0x02];
    authorizations = String[];
    routes = fake_session_routes();
    routes["com.atproto.sync.getRepo"] = binary_route(bytes, authorizations);
    server, base_url = start_server(xrpc_responder(routes = routes));
    directory = mktempdir();
    try
        client = signed_in_atproto_client(base_url);
        model = build(MyBlueskySyncGetRepoEndpointModel, (did = A_DID,));

        # a directory where the file would go is kept, with what it holds -
        taken = joinpath(directory, "com.atproto.sync.getRepo_did_plc_user1.car");
        mkdir(taken);
        write(joinpath(taken, "keep.txt"), "keep");
        failure = thrown(() -> download(client, model, directory));
        @test failure isa ArgumentError
        @test failure isa ArgumentError && occursin(taken, failure.msg)
        @test read(joinpath(taken, "keep.txt"), String) == "keep"
        @test readdir(directory) == [basename(taken)]

        # a download saves one file, and an old file of the same name is replaced -
        rm(taken; recursive = true);
        write(taken, "old");
        path = download(client, model, directory);
        @test read(path) == bytes
        @test readdir(directory) == [basename(taken)]
    finally
        close(server);
    end
end

@testset "two different records never share a file name" begin
    names = String[];
    for rkey ∈ ["a:b", "a_b", "Ab", "ab", "a~b"]
        model = build(MyBlueskySyncGetRecordEndpointModel, (did = A_DID, collection = "app.bsky.feed.post", rkey = rkey));
        push!(names, BlueskySDK._file_name(model));
    end
    @test length(unique(lowercase.(names))) == 5
    @test names[4] == "com.atproto.sync.getRecord_did_plc_user1_app.bsky.feed.post_ab.car"
    for name ∈ names
        @test occursin(r"^[A-Za-z0-9._+-]+$", name)
    end

    # two long lists that differ in one character that a file name cannot hold -
    first_list = ["bafyreicid$(n)" * repeat("x", 40) for n ∈ 1:20];
    second_list = copy(first_list);
    second_list[20] = second_list[20] * ":";
    third_list = copy(first_list);
    third_list[20] = third_list[20] * "_";
    long_names = String[];
    for cids ∈ [first_list, second_list, third_list]
        push!(long_names, BlueskySDK._file_name(build(MyBlueskySyncGetBlocksEndpointModel, (did = A_DID, cids = cids))));
    end
    @test length(unique(long_names)) == 3
    @test all(length.(long_names) .<= 200)
end
