# =============================================================================
# BlueskySDK | the README and the documentation site
# =============================================================================
# The README and the pages of docs/src/ name the endpoint models, the scripts,
# and the commands of this repository. The tests of this file check those names
# against the package and against the files of the repository, so that an
# endpoint model that is added later cannot be left out of the documentation.
# The tests read files only. Building the site is a separate command:
#
#   julia --project=docs docs/make.jl
# =============================================================================
using BlueskySDK

const DOCS_ROOT = dirname(@__DIR__);

# the files that a doc names but that the user makes, so that they are not in a fresh checkout -
const MADE_PATHS = ["config/credentials.toml"];

# the areas of endpoints, as the README names them, with the abstract type of each area -
const README_AREAS = [
    (label = "Account", type = AbstractBlueskyAccountEndpointModel),
    (label = "Actor", type = AbstractBlueskyActorEndpointModel),
    (label = "Feed", type = AbstractBlueskyFeedEndpointModel),
    (label = "Graph", type = AbstractBlueskyGraphEndpointModel),
    (label = "Identity", type = AbstractBlueskyIdentityEndpointModel),
    (label = "Label", type = AbstractBlueskyLabelEndpointModel),
    (label = "Notification", type = AbstractBlueskyNotificationEndpointModel),
    (label = "Repo", type = AbstractBlueskyRepoEndpointModel),
    (label = "Sync", type = AbstractBlueskySyncEndpointModel),
    (label = "Unspecced", type = AbstractBlueskyUnspeccedEndpointModel),
];

"""
    exported_models() -> Vector{Any}

Every endpoint model that the package exports, found by reflection.
"""
function exported_models()::Vector{Any}

    models = Any[];
    for name ∈ names(BlueskySDK)
        value = getfield(BlueskySDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false && value <: AbstractBlueskyEndpointModel)
            push!(models, value);
        end
    end

    return models;
end

"""
    code_commands(text::String) -> Vector{String}

The `julia` commands of a Markdown text: each line of a fenced code block that
starts with `julia `, and each inline code span that starts with `julia `.
"""
function code_commands(text::String)::Vector{String}

    commands = String[];

    # the lines of the fenced code blocks -
    fenced = false;
    for line ∈ split(text, '\n')
        if (startswith(line, "```") == true)
            fenced = !fenced;
            continue;
        end
        if (fenced == true && startswith(strip(line), "julia ") == true)
            push!(commands, String(strip(line)));
        end
    end

    # the inline code spans -
    for found ∈ eachmatch(r"`(julia [^`]*)`", text)
        push!(commands, String(found.captures[1]));
    end

    return commands;
end

"""
    named_paths(text::String) -> Vector{String}

The files and folders of the repository that a Markdown text names: every word
that starts with one of the top folders of the repository and a slash. A path
with a `<` is a pattern, e.g. `matched/<date>.jsonl`, and is left out, and so is
a file of `MADE_PATHS`. The data folder, `data/`, is made by the recorder and is
not in the repository.
"""
function named_paths(text::String)::Vector{String}

    paths = String[];
    for found ∈ eachmatch(r"(?<![A-Za-z0-9_./<>-])(?:\./)?((?:scripts|config|src|test|docs|bluesky-mcp|\.github)/[A-Za-z0-9_./<>-]*)", text)
        path = String(rstrip(found.captures[1], ['.', ',', ':', ')']));
        if (occursin('<', path) == false && (path in MADE_PATHS) == false)
            push!(paths, path);
        end
    end

    return unique(paths);
end

@testset "docs: the README" begin

    readme = read(joinpath(DOCS_ROOT, "README.md"), String);
    lines = split(readme, '\n');

    # the table of the areas gives the number of endpoint models of each area -
    models = exported_models();
    @testset "$(area.label)" for area ∈ README_AREAS
        number = count(model -> model <: area.type, models);
        rows = filter(line -> startswith(line, "| $(area.label) | $(number) |"), lines);
        @test length(rows) == 1
    end
    @test occursin("$(length(models)) endpoint models", readme) == true

    # the sections of the README -
    for section ∈ ["Install", "Sign-in", "Three steps", "The endpoints", "The request limits of Bluesky", "The recorder",
        "The gap filler", "AI assistant", "Not covered", "Layout", "Tests", "Documentation", "Project"]
        @test count(==("## $(section)"), lines) == 1
    end

    # a command is the full command -
    commands = code_commands(readme);
    @test length(commands) >= 5
    @testset "$(command)" for command ∈ commands
        @test startswith(command, "julia --project=. --startup-file=no ") || startswith(command, "julia --project=docs ")
    end

    # every file and folder that the README names is in the repository -
    @testset "$(path)" for path ∈ named_paths(readme)
        @test ispath(joinpath(DOCS_ROOT, path)) == true
    end
end
