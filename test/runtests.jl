# =============================================================================
# BlueskySDK | the tests
# =============================================================================
# The tests send no request to Bluesky. The recorder tests use made-up feed
# messages, and the package tests use a server on this machine that answers
# with saved Bluesky responses from test/fixtures/.
#
#   julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'
# =============================================================================
using Test

@testset "BlueskySDK" begin
    include("server.jl")
    include("jetstream_server.jl")
    include("recorder.jl")
    include("stream.jl")
    include("scripts.jl")
    include("client.jl")
    include("fixtures.jl")
    include("feed.jl")
    include("actor.jl")
    include("session.jl")
    include("signed_in.jl")
    include("graph.jl")
    include("atproto.jl")
    include("operations.jl")
    include("backfill.jl")
    include("mcp.jl")
    include("docs.jl")
end
