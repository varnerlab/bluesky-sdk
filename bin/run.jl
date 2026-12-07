# Start the Bluesky recorder. Run from the bluesky-sdk folder:
#   julia --project=. bin/run.jl         runs until you press Control+C
#   julia --project=. bin/run.jl 120     runs for about 120 seconds
#
# The exit code says whether a restart would help:
#   0  stopped on purpose, finished its time, or halted (needs a person)
#   1  crashed (the macOS setup in bin/launchd.sh restarts it)

include(joinpath(@__DIR__, "..", "src", "BlueskyRecorder.jl"))
using .BlueskyRecorder

# The repository folder, so the script finds its files from anywhere.
root = normpath(joinpath(@__DIR__, ".."))
exit(BlueskyRecorder.main(root, ARGS))
