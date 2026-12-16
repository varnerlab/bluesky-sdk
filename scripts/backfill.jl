# =============================================================================
# BlueskySDK | the gap filler entry point
# =============================================================================
# Recovers, through Bluesky's keyword search, the posts that the recorder
# missed while it was stopped, and saves them in the backfill/ folder of the
# data folder that config/settings.toml names. Search needs sign-in, so the
# gap filler reads the account from config/credentials.toml. Run from the
# repository folder:
#
#   julia --project=. --startup-file=no scripts/backfill.jl 2026-12-07T06:00:00Z 2026-12-07T18:00:00Z
#   julia --project=. --startup-file=no scripts/backfill.jl --gaps
#
# The first command fills a range of times, in UTC. The second command fills
# every gap in state/gaps.jsonl that is not filled yet. The gap filler can run
# while the recorder runs.
#
# Exit codes:
#   0     the gap filler finished, or halted on a problem that starting again
#         cannot fix, e.g. a disk that is nearly full or a credentials file
#         that cannot be read. The reason of a halt is printed.
#   1     the gap filler crashed, e.g. on a search that still failed after its
#         retries. The error is printed. The posts saved so far stay, and the
#         next run saves only the posts that are missing.
#   2     the arguments could not be read. The message gives the commands.
#   75    another gap filler holds the data folder.
# =============================================================================
using BlueskySDK
using Dates

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));

# a time of the command line: UTC, to the second, with the Z -
const _TIME_PATTERN = r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$";

"""
    usage(problem::String) -> Int

Print what is wrong with the arguments, and the two commands; return the exit code `2`.
"""
function usage(problem::String)::Int

    println("The arguments could not be read: $(problem)");
    println("To fill a range of times, in UTC, run: " *
        "julia --project=. --startup-file=no scripts/backfill.jl 2026-12-07T06:00:00Z 2026-12-07T18:00:00Z");
    println("To fill every gap that the recorder noted, run: " *
        "julia --project=. --startup-file=no scripts/backfill.jl --gaps");

    return 2;
end

"""
    main(root::String, arguments::Vector{String}; client::Union{Nothing,BlueskyClient} = nothing) -> Int

Run the gap filler of the root folder `root`, and return the exit code of the script.

### Arguments
- `root::String`: the folder that holds `config/settings.toml`, `config/filters.toml`, and `config/credentials.toml`.
- `arguments::Vector{String}`: two times in UTC, such as `2026-12-07T06:00:00Z`, or `--gaps`.
- `client::Union{Nothing,BlueskyClient}`: the client with the account. The default, `nothing`, reads `config/credentials.toml` under `root`.

### Returns
- `Int`: the exit code: `0` for a run that finished and for a halt that a person has to fix, `1` for a crash, `2` for arguments that could not be read, and `75` for a data folder that another gap filler holds.
"""
function main(root::String, arguments::Vector{String}; client::Union{Nothing,BlueskyClient} = nothing)::Int

    # what to fill: two times, or every gap -
    gaps = false;
    start = nothing;
    stop = nothing;
    if (arguments == ["--gaps"])
        gaps = true;
    elseif (length(arguments) == 2)
        for argument ∈ arguments
            if (occursin(_TIME_PATTERN, argument) == false)
                return usage("'$(argument)' is not a time in UTC such as 2026-12-07T06:00:00Z.");
            end
        end
        start = tryparse(DateTime, arguments[1][1:(end - 1)]);
        stop = tryparse(DateTime, arguments[2][1:(end - 1)]);
        if (isnothing(start) == true || isnothing(stop) == true)
            return usage("'$(join(arguments, " "))' does not hold two dates that exist.");
        end
    else
        return usage("give two times, or --gaps.");
    end

    try
        if (isnothing(client) == true)
            client = load_client(joinpath(root, "config", "credentials.toml"));
        end
        recorder = connect_recorder(root);
        lines = Dict{String,Any}[];
        if (gaps == true)
            lines = backfill_gaps!(recorder, client);
        else
            lines = backfill!(recorder, client; start = start, stop = stop);
        end
        println("The gap filler searched $(length(lines)) hour(s).");
    catch exception

        # arguments that the gap filler refuses, and a credentials file that cannot be read -
        if (isa(exception, ArgumentError) == true)
            if (occursin("backfill!", exception.msg) == true)
                return usage(exception.msg);
            end
            println("Halted: ", exception.msg);
            return 0;
        end

        # a halt; the exit code 75 says that another gap filler holds the data folder -
        if (isa(exception, BlueskyRecorderHalt) == true)
            println("Halted: ", exception.reason);
            if (exception.retry == true)
                return 75;
            end
            return 0;
        end

        print(stderr, "Crashed: ");
        showerror(stderr, exception, catch_backtrace());
        println(stderr);
        return 1;
    end

    return 0;
end

# run only when Julia was started with this script, so that the tests can load the file -
if (abspath(PROGRAM_FILE) == @__FILE__)
    exit(main(_PATH_TO_ROOT, String.(ARGS)));
end
