# =============================================================================
# BlueskySDK | copy Bluesky's definitions of the covered methods
# =============================================================================
# Download the definition (lexicon) of the method of each endpoint model from
# GitHub, and save it as test/lexicons/<method>.json. The definitions of the
# app.bsky methods come from the repository bluesky-social/bsky, and those of
# the com.atproto methods from bluesky-social/atproto. The test
# test/operations.jl checks each model's fields against these copies.
#
#   julia --project=. --startup-file=no scripts/update_lexicons.jl
#
# Run the script again when Bluesky changes a definition; the test then shows
# each model whose fields no longer match.
# =============================================================================
using BlueskySDK
import HTTP

# where the copies go, and where the definitions come from -
const LEXICON_DIR = joinpath(@__DIR__, "..", "test", "lexicons");
const SOURCE_OF = Dict("app" => "https://raw.githubusercontent.com/bluesky-social/bsky/main/lexicons",
    "com" => "https://raw.githubusercontent.com/bluesky-social/atproto/main/lexicons");

"""
    endpoint_types() -> Vector{Type}

Every exported endpoint model of BlueskySDK: each concrete type below
`AbstractBlueskyEndpointModel`.
"""
function endpoint_types()::Vector{Type}

    types = Type[];
    for name ∈ names(BlueskySDK)
        value = getfield(BlueskySDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false && value <: AbstractBlueskyEndpointModel)
            push!(types, value);
        end
    end

    return types;
end

"""
    definition_url(method::String) -> String

The address of the definition of `method` on GitHub: the source of the
method's first part, then the method's name with each `.` replaced by `/`, e.g.
`.../bluesky-social/bsky/main/lexicons/app/bsky/feed/getAuthorFeed.json`.
"""
function definition_url(method::String)::String

    first_part = String(first(split(method, ".")));
    if (haskey(SOURCE_OF, first_part) == false)
        error("no source of definitions for the method $(method)");
    end

    return "$(SOURCE_OF[first_part])/$(replace(method, "." => "/")).json";
end

"""
    main() -> Nothing

Download the definition of the method of each endpoint model, and save it in
`test/lexicons/`. The script stops at the first download that fails.
"""
function main()::Nothing

    mkpath(LEXICON_DIR);
    methods = String[];
    for model ∈ endpoint_types()
        push!(methods, BlueskySDK._method(model));
    end

    # one download for each method, each saved as GitHub sent it -
    for method ∈ sort(unique(methods))
        response = HTTP.get(definition_url(method); headers = ["User-Agent" => "BlueskySDK.jl update_lexicons"]);
        path = joinpath(LEXICON_DIR, "$(method).json");
        write(path, response.body);
        println(rpad(method, 66), lpad(string(length(response.body)), 7), " bytes");
    end
    println("$(length(unique(methods))) definitions in $(normpath(LEXICON_DIR))");

    return nothing;
end

main();
