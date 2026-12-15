# =============================================================================
# BlueskySDK | the tests of the client and the error
# =============================================================================
using BlueskySDK

@testset "the client" begin
    client = BlueskyClient();
    @test client.public_base_url == "https://public.api.bsky.app"
    @test client.account_base_url == "https://bsky.social"
    @test client.relay_base_url == "https://bsky.network"
    @test client.account_interval_seconds == 0.2
    @test client.public_interval_seconds == 0.1
    @test client.session === nothing
    @test client.sign_ins == 0
    @test_throws ArgumentError BlueskyClient(account_interval_seconds = 0.1)   # Bluesky's own hosts have a floor
    @test_throws ArgumentError BlueskyClient(public_interval_seconds = 0.05)
    @test_throws ArgumentError BlueskyClient(account_base_url = "https://bsky.social/", account_interval_seconds = 0.0)
    local_client = BlueskyClient(account_base_url = "http://127.0.0.1:8080", account_interval_seconds = 0.0);
    @test local_client.account_interval_seconds == 0.0                       # any other host takes any interval
    @test_throws ArgumentError BlueskyClient(timeout_seconds = 0.0)
    @test_throws ArgumentError BlueskyClient(retry_wait_seconds = [-1.0])
    secret = BlueskyClient(handle = "account.test", app_password = "abcd-efgh-ijkl-mnop");
    @test occursin("account.test", sprint(show, secret))
    @test occursin("abcd", sprint(show, secret)) == false
    @test sprint(showerror, BlueskyError(400, "InvalidRequest", "https://x/xrpc/m", "Bad")) == "BlueskyError: HTTP 400 InvalidRequest from https://x/xrpc/m: Bad"
    @test sprint(showerror, BlueskyError(404, "", "https://x/xrpc/m", "Not Found")) == "BlueskyError: HTTP 404 from https://x/xrpc/m: Not Found"
    @test sprint(showerror, BlueskyError(nothing, "", "https://x/xrpc/m", "connection refused")) == "BlueskyError: no response from https://x/xrpc/m: connection refused"
    @test AbstractBlueskyFeedEndpointModel <: AbstractBlueskyEndpointModel
    @test AbstractBlueskySyncEndpointModel <: AbstractBlueskyEndpointModel
end
