using Documenter
using BlueskySDK

DocMeta.setdocmeta!(BlueskySDK, :DocTestSetup, :(using BlueskySDK); recursive = true)

const GITHUB_ACTIONS = get(ENV, "GITHUB_ACTIONS", "false") == "true"

makedocs(;
    modules = [BlueskySDK],
    sitename = "BlueskySDK.jl",
    authors = "Cornell MEng Prediction Markets Team",
    repo = Documenter.Remotes.GitHub("varnerlab", "bluesky-sdk"),
    format = Documenter.HTML(;
        prettyurls = GITHUB_ACTIONS,
        canonical = "https://varnerlab.github.io/bluesky-sdk",
        edit_link = "main",
        # The Feed and Graph pages hold 18 models each, with their build methods.
        size_threshold_warn = 240 * 1024,
        size_threshold = 256 * 1024,
    ),
    pages = [
        "Home" => "index.md",
        "Getting started" => "getting_started.md",
        "Recorder guide" => "recorder.md",
        "Endpoints" => [
            "Account" => "endpoints/account.md",
            "Actor" => "endpoints/actor.md",
            "Feed" => "endpoints/feed.md",
            "Graph" => "endpoints/graph.md",
            "Identity" => "endpoints/identity.md",
            "Label" => "endpoints/label.md",
            "Notification" => "endpoints/notification.md",
            "Repo" => "endpoints/repo.md",
            "Sync" => "endpoints/sync.md",
            "Unspecced" => "endpoints/unspecced.md",
        ],
        "API reference" => [
            "Client and request errors" => "api/client.md",
            "Building and reading requests" => "api/verbs.md",
            "Response handlers" => "api/handlers.md",
            "Live feed" => "api/stream.md",
            "Recorder" => "api/recorder.md",
            "Types and column names" => "api/types.md",
        ],
    ],
    checkdocs = :exports,
)

if GITHUB_ACTIONS && get(ENV, "GITHUB_EVENT_NAME", "") == "push"
    deploydocs(;
        repo = "github.com/varnerlab/bluesky-sdk.git",
        devbranch = "main",
    )
end
