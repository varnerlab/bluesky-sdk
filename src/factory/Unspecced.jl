# =============================================================================
# BlueskySDK | the build methods of the unspecced group
# =============================================================================
# The build(...) method of each model of app.bsky.unspecced, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === app.bsky.unspecced.getAgeAssuranceState BELOW HERE ==================== #
_method(::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel})::String = "app.bsky.unspecced.getAgeAssuranceState";
_host_kind(::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel})::Vector{String} = ["status", "lastInitiatedAt"];

"""
    build(model::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel

Build the endpoint model for `app.bsky.unspecced.getAgeAssuranceState` from `data`, and check every value.
This endpoint returns the age-assurance state of the signed-in account, as one row. Bluesky's newer method is `app.bsky.ageassurance.getState`.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel

    name = "MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.unspecced.getAgeAssuranceState ABOVE HERE ==================== #

# === app.bsky.unspecced.getSuggestedOnboardingUsers BELOW HERE ============= #
_method(::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel})::String = "app.bsky.unspecced.getSuggestedOnboardingUsers";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedOnboardingUsers` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests to a new account, one row per account.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `category::String` (optional): the category of the accounts.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `50`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.category = _optional_value(data, :category, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedOnboardingUsers ABOVE HERE ============= #

# === app.bsky.unspecced.getSuggestedUsers BELOW HERE ======================= #
_method(::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel})::String = "app.bsky.unspecced.getSuggestedUsers";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedUsersEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedUsers` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests following, one row per account.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `category::String` (optional): the category of the accounts.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `50`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedUsersEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedUsersEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedUsersEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedUsersEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.category = _optional_value(data, :category, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedUsers ABOVE HERE ======================= #

