# =============================================================================
# BlueskySDK | the build methods of the actor group
# =============================================================================
# The build(...) method of each model of app.bsky.actor and
# app.bsky.ageassurance, and the facts the package keeps about each model: the
# name of its Bluesky method, the host it goes to, and the handler that turns
# its answer into a table.
# =============================================================================

# === app.bsky.actor.getProfile BELOW HERE ================================== #
_method(::Type{MyBlueskyActorGetProfileEndpointModel})::String = "app.bsky.actor.getProfile";
_host_kind(::Type{MyBlueskyActorGetProfileEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyActorGetProfileEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyActorGetProfileEndpointModel}, data::NamedTuple) -> MyBlueskyActorGetProfileEndpointModel

Build the endpoint model for `app.bsky.actor.getProfile` from `data`, and check every value.
This endpoint returns the profile of one account, as one row.

### Arguments
- `model::Type{MyBlueskyActorGetProfileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actor::String` (required): the account, as a handle or a DID.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyActorGetProfileEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actor` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyActorGetProfileEndpointModel, (actor = "bsky.app",));
```
"""
function build(model::Type{MyBlueskyActorGetProfileEndpointModel}, data::NamedTuple)::MyBlueskyActorGetProfileEndpointModel

    name = "MyBlueskyActorGetProfileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actor = _assert_text(_required_value(data, :actor, String, name), "actor", name);

    return endpoint;
end
# === app.bsky.actor.getProfile ABOVE HERE ================================== #

# === app.bsky.actor.getProfiles BELOW HERE ================================= #
_method(::Type{MyBlueskyActorGetProfilesEndpointModel})::String = "app.bsky.actor.getProfiles";
_host_kind(::Type{MyBlueskyActorGetProfilesEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyActorGetProfilesEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyActorGetProfilesEndpointModel}, data::NamedTuple) -> MyBlueskyActorGetProfilesEndpointModel

Build the endpoint model for `app.bsky.actor.getProfiles` from `data`, and check every value.
This endpoint returns the profiles of up to 25 accounts, one row per account.

### Arguments
- `model::Type{MyBlueskyActorGetProfilesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `actors::Vector{String}` (required): the accounts, between `1` and `25`, each as a handle or a DID.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyActorGetProfilesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `actors` is missing, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyActorGetProfilesEndpointModel, (actors = ["bsky.app", "atproto.com"],));
```
"""
function build(model::Type{MyBlueskyActorGetProfilesEndpointModel}, data::NamedTuple)::MyBlueskyActorGetProfilesEndpointModel

    name = "MyBlueskyActorGetProfilesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.actors = _assert_items(_required_value(data, :actors, Vector{String}, name), 1, 25, "actors", name);

    return endpoint;
end
# === app.bsky.actor.getProfiles ABOVE HERE ================================= #

# === app.bsky.actor.getSuggestions BELOW HERE ============================== #
_method(::Type{MyBlueskyActorGetSuggestionsEndpointModel})::String = "app.bsky.actor.getSuggestions";
_host_kind(::Type{MyBlueskyActorGetSuggestionsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyActorGetSuggestionsEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyActorGetSuggestionsEndpointModel}, data::NamedTuple) -> MyBlueskyActorGetSuggestionsEndpointModel

Build the endpoint model for `app.bsky.actor.getSuggestions` from `data`, and check every value.
This endpoint returns accounts that Bluesky suggests following, one row per account. On 2026-12-15, the public AppView returned an empty list.

### Arguments
- `model::Type{MyBlueskyActorGetSuggestionsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyActorGetSuggestionsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyActorGetSuggestionsEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyActorGetSuggestionsEndpointModel}, data::NamedTuple)::MyBlueskyActorGetSuggestionsEndpointModel

    name = "MyBlueskyActorGetSuggestionsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.actor.getSuggestions ABOVE HERE ============================== #

# === app.bsky.actor.searchActors BELOW HERE ================================ #
_method(::Type{MyBlueskyActorSearchActorsEndpointModel})::String = "app.bsky.actor.searchActors";
_host_kind(::Type{MyBlueskyActorSearchActorsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyActorSearchActorsEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyActorSearchActorsEndpointModel}, data::NamedTuple) -> MyBlueskyActorSearchActorsEndpointModel

Build the endpoint model for `app.bsky.actor.searchActors` from `data`, and check every value.
This endpoint returns the accounts whose handle, name, or description match a search, one row per account.

### Arguments
- `model::Type{MyBlueskyActorSearchActorsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `term::String` (optional): the search text, under its old name; use `q`.
    - `q::String` (optional): the search text to match against the handle, the name, and the description of each account.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyActorSearchActorsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyActorSearchActorsEndpointModel, (q = "federal reserve", limit = 25));
```
"""
function build(model::Type{MyBlueskyActorSearchActorsEndpointModel}, data::NamedTuple)::MyBlueskyActorSearchActorsEndpointModel

    name = "MyBlueskyActorSearchActorsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.term = _optional_value(data, :term, String, name);
    endpoint.q = _optional_value(data, :q, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.actor.searchActors ABOVE HERE ================================ #

# === app.bsky.actor.searchActorsTypeahead BELOW HERE ======================= #
_method(::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel})::String = "app.bsky.actor.searchActorsTypeahead";
_host_kind(::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel}, data::NamedTuple) -> MyBlueskyActorSearchActorsTypeaheadEndpointModel

Build the endpoint model for `app.bsky.actor.searchActorsTypeahead` from `data`, and check every value.
This endpoint returns the accounts whose handle or name starts with a prefix, one row per account, the way an app completes a name as it is typed.

### Arguments
- `model::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `term::String` (optional): the search text, under its old name; use `q`.
    - `q::String` (optional): the search text that starts the handle or the name.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `100`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyActorSearchActorsTypeaheadEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyActorSearchActorsTypeaheadEndpointModel, (q = "bsky", limit = 10));
```
"""
function build(model::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel}, data::NamedTuple)::MyBlueskyActorSearchActorsTypeaheadEndpointModel

    name = "MyBlueskyActorSearchActorsTypeaheadEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.term = _optional_value(data, :term, String, name);
    endpoint.q = _optional_value(data, :q, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);

    return endpoint;
end
# === app.bsky.actor.searchActorsTypeahead ABOVE HERE ======================= #

# === app.bsky.ageassurance.getConfig BELOW HERE ============================ #
_method(::Type{MyBlueskyAgeassuranceGetConfigEndpointModel})::String = "app.bsky.ageassurance.getConfig";
_host_kind(::Type{MyBlueskyAgeassuranceGetConfigEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyAgeassuranceGetConfigEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyAgeassuranceGetConfigEndpointModel})::Vector{String} = ["regions"];

"""
    build(model::Type{MyBlueskyAgeassuranceGetConfigEndpointModel}, data::NamedTuple) -> MyBlueskyAgeassuranceGetConfigEndpointModel

Build the endpoint model for `app.bsky.ageassurance.getConfig` from `data`, and check every value.
This endpoint returns the age-assurance rules of Bluesky for each region, as one row.

### Arguments
- `model::Type{MyBlueskyAgeassuranceGetConfigEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyAgeassuranceGetConfigEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyAgeassuranceGetConfigEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyAgeassuranceGetConfigEndpointModel}, data::NamedTuple)::MyBlueskyAgeassuranceGetConfigEndpointModel

    name = "MyBlueskyAgeassuranceGetConfigEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.ageassurance.getConfig ABOVE HERE ============================ #

# === app.bsky.actor.getPreferences BELOW HERE ============================== #
_method(::Type{MyBlueskyActorGetPreferencesEndpointModel})::String = "app.bsky.actor.getPreferences";
_host_kind(::Type{MyBlueskyActorGetPreferencesEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyActorGetPreferencesEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyActorGetPreferencesEndpointModel})::Vector{String} = ["preferences"];

"""
    build(model::Type{MyBlueskyActorGetPreferencesEndpointModel}, data::NamedTuple) -> MyBlueskyActorGetPreferencesEndpointModel

Build the endpoint model for `app.bsky.actor.getPreferences` from `data`, and check every value.
This endpoint returns the settings of the signed-in account in the Bluesky app, e.g. its saved feeds and its interests, as one row with the column `preferences`, a list of settings.

### Arguments
- `model::Type{MyBlueskyActorGetPreferencesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyActorGetPreferencesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyActorGetPreferencesEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyActorGetPreferencesEndpointModel}, data::NamedTuple)::MyBlueskyActorGetPreferencesEndpointModel

    name = "MyBlueskyActorGetPreferencesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.actor.getPreferences ABOVE HERE ============================== #

# === app.bsky.ageassurance.getState BELOW HERE ============================= #
_method(::Type{MyBlueskyAgeassuranceGetStateEndpointModel})::String = "app.bsky.ageassurance.getState";
_host_kind(::Type{MyBlueskyAgeassuranceGetStateEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyAgeassuranceGetStateEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyAgeassuranceGetStateEndpointModel})::Vector{String} = ["state_status", "state_access", "state_lastInitiatedAt", "metadata_accountCreatedAt"];

"""
    build(model::Type{MyBlueskyAgeassuranceGetStateEndpointModel}, data::NamedTuple) -> MyBlueskyAgeassuranceGetStateEndpointModel

Build the endpoint model for `app.bsky.ageassurance.getState` from `data`, and check every value.
This endpoint returns the age-assurance state of the signed-in account in one region, as one row.

### Arguments
- `model::Type{MyBlueskyAgeassuranceGetStateEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `countryCode::String` (required): the country, as a two-letter code.
    - `regionCode::String` (optional): the region of the country.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyAgeassuranceGetStateEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `countryCode` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyAgeassuranceGetStateEndpointModel, (countryCode = "US",));
```
"""
function build(model::Type{MyBlueskyAgeassuranceGetStateEndpointModel}, data::NamedTuple)::MyBlueskyAgeassuranceGetStateEndpointModel

    name = "MyBlueskyAgeassuranceGetStateEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.countryCode = _assert_text(_required_value(data, :countryCode, String, name), "countryCode", name);
    endpoint.regionCode = _optional_value(data, :regionCode, String, name);

    return endpoint;
end
# === app.bsky.ageassurance.getState ABOVE HERE ============================= #

