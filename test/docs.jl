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

"""
    docs_entries_of_page(path::String) -> Vector{String}

Every entry of every `@docs` block of the page at `path`, one entry per line of
a block, or no entry when the page does not exist.
"""
function docs_entries_of_page(path::String)::Vector{String}

    entries = String[];
    if (isfile(path) == false)
        return entries;
    end

    # a fence that opens a @docs block starts the entries, and any other fence ends them -
    inside = false;
    for line ∈ eachline(path)
        if (startswith(line, "```@docs") == true)
            inside = true;
        elseif (startswith(line, "```") == true)
            inside = false;
        elseif (inside == true && isempty(strip(line)) == false)

            # each line of a block that is not blank is one entry -
            push!(entries, String(strip(line)));
        end
    end

    return entries;
end

"""
    docs_entries(folder::String) -> Vector{String}

Every entry of every `@docs` block of the Markdown pages under `folder`, read
page by page with `docs_entries_of_page(...)`.
"""
function docs_entries(folder::String)::Vector{String}

    entries = String[];
    if (isdir(folder) == false)
        return entries;
    end

    # the Markdown pages of the folder and of its subfolders -
    for (directory, _, files) ∈ walkdir(folder)
        for file ∈ files
            if (endswith(file, ".md") == false)
                continue;
            end

            # the entries of one page -
            append!(entries, docs_entries_of_page(joinpath(directory, file)));
        end
    end

    return entries;
end

@testset "docs: the site" begin

    source = joinpath(DOCS_ROOT, "docs", "src");
    @test isdir(source) == true
    entries = docs_entries(source);

    # no docstring is on two pages -
    @test length(entries) == length(unique(entries))

    # every exported name has its docstring on a page: the name alone, or one entry for each of its methods.
    # The build methods are checked with the endpoint models -
    @testset "$(name)" for name ∈ names(BlueskySDK)
        if (name == :build)
            continue;
        end
        text = String(name);
        alone = count(==(text), entries);
        by_method = count(entry -> startswith(entry, text * "("), entries);
        @test alone + by_method >= 1
        @test alone == 0 || by_method == 0
    end

    # every endpoint model has its type and its build method on the page of its area -
    @testset "$(area.label)" for area ∈ README_AREAS
        page = docs_entries_of_page(joinpath(source, "endpoints", lowercase(area.label) * ".md"));
        for model ∈ filter(model -> model <: area.type, exported_models())
            name = String(nameof(model));
            @test (name in page) == true
            @test ("build(::Type{$(name)}, ::NamedTuple)" in page) == true
        end
    end

    # the download method is a method of Base.download, which the package does not export -
    @test count(entry -> startswith(entry, "download("), entries) == 1

    # every page is in the list of docs/make.jl, and every page of the list exists -
    make = "";
    if (isfile(joinpath(DOCS_ROOT, "docs", "make.jl")) == true)
        make = read(joinpath(DOCS_ROOT, "docs", "make.jl"), String);
    end
    listed = String[];
    for found ∈ eachmatch(r"\"([A-Za-z0-9_/]+\.md)\"", make)
        push!(listed, String(found.captures[1]));
    end
    pages = String[];
    if (isdir(source) == true)
        for (folder, _, files) ∈ walkdir(source)
            for file ∈ files
                if (endswith(file, ".md") == true)
                    push!(pages, relpath(joinpath(folder, file), source));
                end
            end
        end
    end
    @test isempty(pages) == false
    @test sort(listed) == sort(pages)

    # a command of a page is the full command, and a named file is in the repository -
    @testset "$(page)" for page ∈ pages
        text = read(joinpath(source, page), String);
        for command ∈ code_commands(text)
            @test startswith(command, "julia --project=. --startup-file=no ") || startswith(command, "julia --project=docs ")
        end
        for path ∈ named_paths(text)
            @test ispath(joinpath(DOCS_ROOT, path)) == true
        end
    end
end

"""
    section_text(text::String, heading::String) -> String

The text of the section `## heading` of `text`, up to the next `## ` heading,
or `""` when `text` has no such section.
"""
function section_text(text::String, heading::String)::String

    lines = split(text, '\n');
    inside = false;
    kept = String[];
    for line ∈ lines

        # a heading of the second level starts or ends the section -
        if (startswith(line, "## ") == true)
            inside = (strip(line[4:end]) == heading);
            continue;
        end
        if (inside == true)
            push!(kept, String(line));
        end
    end

    return join(kept, '\n');
end

@testset "docs: the commands, the tables, and the facts that the review of plan 4 checked" begin

    readme = read(joinpath(DOCS_ROOT, "README.md"), String);
    guide = read(joinpath(DOCS_ROOT, "docs", "src", "recorder.md"), String);
    source = joinpath(DOCS_ROOT, "docs", "src");

    # every script or build file that a command runs is in the repository -
    pages = [readme, guide, read(joinpath(source, "getting_started.md"), String)];
    for text ∈ pages
        for command ∈ code_commands(text)
            for found ∈ eachmatch(r"(\S+\.(?:jl|sh))(?:\s|$)", command)
                @test ispath(joinpath(DOCS_ROOT, found.captures[1])) == true
            end
            # the gap filler's command always takes arguments -
            @test strip(command) != "julia --project=. --startup-file=no scripts/backfill.jl"
        end
    end

    # each row of the README's endpoint table names the methods of the area's models -
    @testset "the methods of $(area.label)" for area ∈ README_AREAS
        row = "";
        for line ∈ split(readme, '\n')
            if (startswith(line, "| $(area.label) | ") == true)
                row = String(line);
            end
        end
        cells = split(row, '|');
        listed = Set{String}();
        if (length(cells) >= 4)
            for found ∈ eachmatch(r"`([A-Za-z0-9.]+)`", cells[4])
                push!(listed, String(found.captures[1]));
            end
        end
        expected = Set{String}();
        for model ∈ filter(model -> model <: area.type, exported_models())
            push!(expected, BlueskySDK._method(model));
        end
        @test listed == expected
    end

    # a mark of the endpoint table is escaped, so that GitHub does not read two marks as emphasis -
    @test occursin(r"`\*", readme) == false
    @test count("`\\*", readme) == count(model -> BlueskySDK._host_kind(model) == :account, exported_models())

    # the pages of docs/make.jl that a comment leaves out do not count -
    make = read(joinpath(DOCS_ROOT, "docs", "make.jl"), String);
    listed = String[];
    for line ∈ split(make, '\n')
        if (startswith(strip(line), "#") == false)
            for found ∈ eachmatch(r"\"([A-Za-z0-9_/]+\.md)\"", line)
                push!(listed, String(found.captures[1]));
            end
        end
    end
    @test ("recorder.md" in listed) == true
    @test length(listed) == 3 + length(README_AREAS) + 6

    # both methods of stop!, and the one method of download, by their exact signatures -
    entries = docs_entries(source);
    @test ("stop!(::BlueskyStream)" in entries) == true
    @test ("stop!(::BlueskyRecorder)" in entries) == true
    @test ("download(::BlueskyClient, ::AbstractBlueskyEndpointModel, ::AbstractString)" in entries) == true

    # the steps before an event check that the recorder is connected, and name the command for a computer that is not a Mac -
    @test occursin("`connected`", section_text(readme, "The recorder")) == true
    @test occursin("`connected`", section_text(guide, "Record the posts around an event")) == true
    @test occursin("julia --project=. --startup-file=no scripts/record.jl`", section_text(guide, "Record the posts around an event")) == true

    # a replayed post has a late received_at -
    @test occursin("replay", section_text(readme, "The recorder")) == true
    @test occursin("replay", section_text(guide, "Saved files")) == true

    # the address uri joins the two folders, and a new post that matches no keyword is the one that is not saved -
    @test occursin("`uri`", section_text(readme, "The gap filler")) == true
    @test occursin("A post that matched no keyword while the recorder ran is not saved", readme) == false

    # a skipped gap, a capped hour, the whole hours of a search, and a post with two versions -
    filler = section_text(guide, "Gap filler");
    @test occursin("`capped = true`", filler) == true
    @test occursin("max_pages", filler) == true
    @test occursin("`indexed_at`", filler) == true
    @test occursin("skips a gap", filler) == true

    # the position passes every handled event, and the refusal is written at the next event -
    @test occursin("never past a post that the recorder has not saved", guide) == false
    @test occursin("not yet saved or passed over", section_text(guide, "What the recorder does")) == true

    # a filter file that cannot be opened crashes the recorder; the reason of a halt is in the watchdog's report -
    ends = section_text(guide, "How a run ends");
    @test occursin("cannot be opened", ends) == true
    @test occursin("read the reason in `data/logs/recorder.log`", guide) == false

    # the docs project finds the package by a relative path, and the commands keep that path -
    project = read(joinpath(DOCS_ROOT, "docs", "Project.toml"), String);
    @test occursin("path = \"..\"", project) == true
    @test occursin("/Users/", project) == false
    @test occursin("Pkg.develop(path=\".\")", readme) == true
    @test occursin("Pkg.develop(path=\".\")", read(joinpath(DOCS_ROOT, ".github", "workflows", "Docs.yml"), String)) == true

    # the example of the Label area has the shape that Bluesky answers -
    @test occursin("sources", read(joinpath(source, "endpoints", "label.md"), String)) == true

    # the limits of the recorder: the date of the change of matching, a half-written line, and the replay window -
    limits = section_text(guide, "Limits");
    @test occursin("2026-12-16", limits) == true
    @test occursin("not valid JSON", limits) == true
    @test occursin("scripts/check_feed.jl", limits) == true

    # the section "Not covered" names each method, and claims only what the checks showed -
    covered = section_text(readme, "Not covered");
    for name ∈ ["getOnboardingSuggestedStarterPacksSkeleton", "getOnboardingSuggestedUsersSkeleton", "getSuggestedFeedsSkeleton",
        "getSuggestedStarterPacksSkeleton", "getSuggestedUsersForDiscoverSkeleton", "getSuggestedUsersForExploreSkeleton",
        "getSuggestedUsersForSeeMoreSkeleton", "getSuggestedUsersSkeleton", "getSuggestionsSkeleton", "getTrendsSkeleton",
        "searchActorsSkeleton", "searchPostsSkeleton", "searchStarterPacksSkeleton", "getAtmosphereActivityRecommendations",
        "getAtmosphereApps", "getAtmosphereExploreArticleRecommendations", "getAtmosphereExploreGalleryRecommendations",
        "getAtmosphereExploreTab", "getAtmosphereRecommendedActivity", "getAtmosphereTimelineV2"]
        @test occursin(name, covered) == true
    end
    @test occursin("No host runs", covered) == false
    @test occursin("Jetstream sends the same events", covered) == false
end

@testset "docs: the minor findings of the review of plan 4" begin

    readme = read(joinpath(DOCS_ROOT, "README.md"), String);
    source = joinpath(DOCS_ROOT, "docs", "src");
    guide = read(joinpath(source, "recorder.md"), String);
    started = read(joinpath(source, "getting_started.md"), String);
    client_page = read(joinpath(source, "api", "client.md"), String);

    # five methods return a file, not a table, and the MCP server offers 70 endpoints -
    @test count(model -> isnothing(BlueskySDK._file_extension(model)) == false, exported_models()) == 5
    @test occursin("returns each answer as a DataFrame", readme) == false
    @test occursin("returns each answer as a DataFrame", read(joinpath(source, "index.md"), String)) == false
    @test occursin("Each model has a response handler", read(joinpath(source, "api", "handlers.md"), String)) == false
    @test occursin("The server offers 70 of the 91 endpoints", readme) == true
    @test occursin("save pages of any endpoint", readme) == false

    # the metadata of a search: a last page has no cursor, and the estimate can be missing -
    for text ∈ [readme, started]
        @test occursin("`nothing` when no page follows", text) == true
        @test occursin("when Bluesky sends that estimate", text) == true
    end
    @test occursin("has no metadata", started) == true

    # the waits hold within one Julia process, and a refusal that names no time is retried -
    for text ∈ [readme, client_page]
        @test occursin("one Julia process share these waits", text) == true
        @test occursin("names no time, the client sends the request again", text) == true
    end

    # the files under another data folder, the copy of the filters, and the lines of unrecognized/ -
    @test occursin("With another `data_dir`", section_text(guide, "Saved files")) == true
    @test occursin("The gap filler writes no copy", section_text(guide, "Keywords")) == true
    @test occursin("A line of `unrecognized/`", section_text(guide, "Saved files")) == true
    @test occursin("The event as the live feed sent it", guide) == false

    # the destinations are links, and the build checks only the links of the site -
    @test occursin("[README of the server](bluesky-mcp/README.md)", readme) == true
    @test occursin("](https://varnerlab.github.io/bluesky-sdk/)", readme) == true
    @test occursin("does not check the links to other websites", readme) == true
end
