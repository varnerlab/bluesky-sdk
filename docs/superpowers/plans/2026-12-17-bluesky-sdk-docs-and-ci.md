# BlueskySDK.jl README, Documentation Site, and CI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the package a README for the whole SDK, a Documenter site that holds every exported docstring, and the two GitHub workflows of `kalshi-api-sdk`.

**Architecture:** The README replaces the README of the old recorder and follows the order of the `gdelt-api-sdk` README: install, sign-in, three steps, the endpoints by area, the recorder, the gap filler, the AI assistant, "Not covered". The detail of the recorder and the gap filler moves to one page of the Documenter site. The file `test/docs.jl`, adapted from `gdelt-api-sdk/test/docs.jl`, checks the README and the site against the package by reflection, so that an endpoint model added later cannot be left out.

**Tech Stack:** Julia 1.10 or later, Documenter 1, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-15-bluesky-sdk-design.md`, section "Docs and CI", and the sections "Endpoint inventory" and "The gap filler" for the facts that the README states.

## Global Constraints

- The repository is `github.com/varnerlab/bluesky-sdk`, and the site is `https://varnerlab.github.io/bluesky-sdk`.
- Every command in a doc is the full command, e.g. `julia --project=. --startup-file=no scripts/record.jl`.
- The writing rules of the user's global CLAUDE.md apply: no sentence starts with a backticked name or value, a function is named as `name(...)`, no vague pointers, no jargon from the code.
- No claim about Bluesky that the spec, the code, or this session did not check. Search coverage is the spec's: about 95% of the posts that Bluesky counted, on 2026-12-15.
- No doc shows the app password or a token. The credentials file is described through `config/credentials-template.toml`.
- Nothing is pushed, and no site is deployed. The `deploydocs(...)` call of `docs/make.jl` runs only in GitHub Actions on a push.

## Review Focus

- A person who reads the README to record around an event: the section "The recorder" says that the recorder saves only the posts that match the keywords in `config/filters.toml`, that it reads the file only at start, and lists the steps before an event (set the keywords, start the recorder, check its heartbeat).
- An endpoint model with no entry in the site: the build of the site fails (`checkdocs = :exports` without `warnonly`), and the testset "the site" fails first.
- A code example that calls `searchPosts`: the text beside the example says that search needs the credentials file and `load_client(...)`.
- A link from one page of the site to a docstring that is on no page: the build of the site fails.
- The CI matrix runs Julia 1.10 on `ubuntu-latest`: the suite passes on Julia 1.10.14 in a fresh clone before the workflows are committed. The launchd tests that need macOS are guarded with `Sys.isapple()` in `test/scripts.jl`; Linux is checked only by the first CI run after a push.

---

### Task 1: The README

**Files:**
- Modify: `README.md` (rewritten)
- Test: `test/docs.jl` (new), `test/runtests.jl`

**Interfaces:**
- Consumes: the exported names of `BlueskySDK`; the tool table of `bluesky-mcp/README.md`.
- Produces: `README.md` with the sections `Install`, `Sign-in`, `Three steps`, `The endpoints`, `The request limits of Bluesky`, `The recorder`, `The gap filler`, `AI assistant`, `Not covered`, `Layout`, `Tests`, `Documentation`, `Project`.

- [ ] **Step 1: Write the failing test** `test/docs.jl`, copied from `gdelt-api-sdk/test/docs.jl` and adapted, testset "the README". The areas are the ten abstract types under `AbstractBlueskyEndpointModel`, each named by its type name without `AbstractBluesky` and `EndpointModel`; the README's table `The endpoints` has a row for each that starts with `| <area> | <count> |`, with the count found by reflection (Account 5, Actor 8, Feed 18, Graph 18, Identity 1, Label 2, Notification 5, Repo 4, Sync 13, Unspecced 17; 91 in all). Every `julia` command of the README starts with `julia --project=. --startup-file=no` or `julia --project=docs`; every file and script that the README names exists. Add `include("docs.jl")` to `test/runtests.jl` after `mcp.jl`.
- [ ] **Step 2: Run** `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: the testset "the README" fails on the current README.
- [ ] **Step 3: Rewrite `README.md`.** Keep the section `Project` of the current README. The section `The recorder` holds what the recorder saves, the keywords file and the steps before an event, the commands `julia --project=. --startup-file=no scripts/record.jl`, `julia --project=. --startup-file=no scripts/watchdog.jl`, and `bash scripts/launchd.sh install`, and a link to the recorder page of the site. The section `The gap filler` holds both commands of `scripts/backfill.jl` and what search cannot give (spec, section "The gap filler"). The section `Not covered` lists the 27 methods, the 3 methods of "Not resolved", the namespaces that the spec's "Non-goals" leave out, and Jetstream's archive methods, which need an API key from Jetstream's operator, each with the answer and the date. The section `AI assistant` links to `bluesky-mcp/README.md`.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** "Rewrite the README for the whole SDK".

### Task 2: The Documenter site

**Files:**
- Create: `docs/Project.toml` (Documenter `1`, and `BlueskySDK` with uuid `5d736c4c-3915-4ab2-8f43-b136dc087dab`), `docs/make.jl`, `docs/src/index.md`, `docs/src/getting_started.md`, `docs/src/recorder.md`, `docs/src/endpoints/{account,actor,feed,graph,identity,label,notification,repo,sync,unspecced}.md`, `docs/src/api/{client,verbs,handlers,stream,recorder,types}.md`
- Modify: `.gitignore` (adds `docs/build/` and `docs/Manifest.toml`)
- Test: `test/docs.jl`

**Interfaces:**
- Consumes: every exported name of `BlueskySDK` and its docstring.
- Produces: a site that `julia --project=docs docs/make.jl` builds into `docs/build/`.

- [ ] **Step 1: Write the failing test**, testset "the site", adapted from GDELT: every exported name of `BlueskySDK` appears in exactly one `@docs` block of `docs/src/`; every endpoint model and its `build(::Type{<model>}, ::NamedTuple)` method are on the endpoint page of the model's area; every page of `docs/src/` is in the `pages` list of `docs/make.jl`, and every page of the list exists.
- [ ] **Step 2: Run the suite.** Expected: the testset fails, because `docs/src/` does not exist.
- [ ] **Step 3: Write the pages.** The file `docs/make.jl` copies `gdelt-api-sdk/docs/make.jl` with the names, the repository, and the site of this package. Each endpoint page opens with what the area reads and one example that calls `build(...)` and `url(...)`, which sends no request. The recorder page holds the detail of the current README (the files of the data folder, the settings, the filters, launchd, the watchdog, the heartbeat, the exit codes) and the gap filler; every statement is checked against `src/Recorder.jl`, `src/Storage.jl`, `src/Filter.jl`, `src/Watchdog.jl`, and `src/Backfill.jl`. The page `api/handlers.md` holds the 21 `process_..._dataframe` functions, which the spec's list of API pages leaves out and `checkdocs = :exports` requires.
- [ ] **Step 4: Build the site:** `julia --project=docs -e 'using Pkg; Pkg.develop(PackageSpec(path=pwd())); Pkg.instantiate()'`, then `julia --project=docs docs/make.jl`. Expected: no error, and no warning about a missing docstring or a link.
- [ ] **Step 5: Run the suite, and commit** "Add the documentation site".

### Task 3: The workflows

**Files:**
- Create: `.github/workflows/CI.yml`, `.github/workflows/Docs.yml`

- [ ] **Step 1:** Copy both files from `kalshi-api-sdk`. The matrix of `CI.yml` stays `["1.10", "1"]` on `ubuntu-latest` and `macOS-latest`.
- [ ] **Step 2:** Run the suite on Julia 1.10.14 in a fresh clone of the branch: `julia +1.10 --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate(); Pkg.test()'`. Expected: PASS.
- [ ] **Step 3: Commit** "Add the CI and documentation workflows".
