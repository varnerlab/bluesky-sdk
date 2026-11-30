# Start the Bluesky recorder. Run from the bluesky-sdk folder:
#   julia --project=. bin/run.jl         runs until you press Control+C
#   julia --project=. bin/run.jl 120     runs for about 120 seconds

include(joinpath(@__DIR__, "..", "src", "BlueskyRecorder.jl"))
using .BlueskyRecorder

# The repository folder, so the script finds its files from anywhere.
root = normpath(joinpath(@__DIR__, ".."))
seconds = isempty(ARGS) ? nothing : parse(Float64, ARGS[1])

settings = BlueskyRecorder.load_settings(joinpath(root, "config", "settings.toml"), root)
result = BlueskyRecorder.run_recorder(joinpath(root, "config", "filters.toml"), settings;
                                      seconds = seconds)
println(result)
