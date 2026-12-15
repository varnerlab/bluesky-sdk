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

# === app.bsky.unspecced.getSuggestedUsersForDiscover BELOW HERE ============ #
_method(::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel})::String = "app.bsky.unspecced.getSuggestedUsersForDiscover";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedUsersForDiscover` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests on the Discover page of its app, one row per account.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `50`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedUsersForDiscover ABOVE HERE ============ #

# === app.bsky.unspecced.getSuggestedUsersForExplore BELOW HERE ============= #
_method(::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel})::String = "app.bsky.unspecced.getSuggestedUsersForExplore";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedUsersForExplore` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests on the Explore page of its app, one row per account.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `category::String` (optional): the category of the accounts.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `50`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.category = _optional_value(data, :category, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedUsersForExplore ABOVE HERE ============= #

# === app.bsky.unspecced.getSuggestedUsersForSeeMore BELOW HERE ============= #
_method(::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel})::String = "app.bsky.unspecced.getSuggestedUsersForSeeMore";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel})::Function = process_actors_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedUsersForSeeMore` from `data`, and check every value.
This endpoint returns the accounts that Bluesky suggests on the See More page of its app, one row per account.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `category::String` (optional): the category of the accounts.
    - `limit::Int64` (optional): the largest number of accounts to return, between `1` and `50`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel, (limit = 25,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.category = _optional_value(data, :category, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 50, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedUsersForSeeMore ABOVE HERE ============= #

# === app.bsky.unspecced.getOnboardingSuggestedStarterPacks BELOW HERE ====== #
_method(::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel})::String = "app.bsky.unspecced.getOnboardingSuggestedStarterPacks";
_host_kind(::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel

Build the endpoint model for `app.bsky.unspecced.getOnboardingSuggestedStarterPacks` from `data`, and check every value.
This endpoint returns the starter packs that Bluesky suggests to a new account, one row per starter pack.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel, (limit = 10,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel

    name = "MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 25, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getOnboardingSuggestedStarterPacks ABOVE HERE ====== #

# === app.bsky.unspecced.getSuggestedStarterPacks BELOW HERE ================ #
_method(::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel})::String = "app.bsky.unspecced.getSuggestedStarterPacks";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel})::Function = process_starter_packs_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedStarterPacks` from `data`, and check every value.
This endpoint returns the starter packs that Bluesky suggests, one row per starter pack.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of starter packs to return, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel, (limit = 10,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 25, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedStarterPacks ABOVE HERE ================ #

# === app.bsky.unspecced.getPopularFeedGenerators BELOW HERE ================ #
_method(::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel})::String = "app.bsky.unspecced.getPopularFeedGenerators";
_host_kind(::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel

Build the endpoint model for `app.bsky.unspecced.getPopularFeedGenerators` from `data`, and check every value.
This endpoint returns the most popular feed generators, the custom feeds of Bluesky, one row per feed generator.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of feed generators to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.
    - `query::String` (optional): a search text that the feed generators must match.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel, (limit = 50, query = "news"));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel

    name = "MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);
    endpoint.query = _optional_value(data, :query, String, name);

    return endpoint;
end
# === app.bsky.unspecced.getPopularFeedGenerators ABOVE HERE ================ #

# === app.bsky.unspecced.getSuggestedFeeds BELOW HERE ======================= #
_method(::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel})::String = "app.bsky.unspecced.getSuggestedFeeds";
_host_kind(::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel})::Function = process_feed_generators_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel

Build the endpoint model for `app.bsky.unspecced.getSuggestedFeeds` from `data`, and check every value.
This endpoint returns the feed generators that Bluesky suggests, one row per feed generator.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of feed generators to return, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel, (limit = 10,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel

    name = "MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 25, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getSuggestedFeeds ABOVE HERE ======================= #

# === app.bsky.unspecced.getPostThreadV2 BELOW HERE ========================= #
_method(::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel})::String = "app.bsky.unspecced.getPostThreadV2";
_host_kind(::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel})::Function = process_thread_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetPostThreadV2EndpointModel

Build the endpoint model for `app.bsky.unspecced.getPostThreadV2` from `data`, and check every value.
This endpoint returns the thread around a post, in the order the Bluesky app shows it, one row per post, with its depth in the thread. Bluesky marks this method as under development, and says that it will change without notice.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `anchor::String` (required): the at:// address of the post the thread is built around.
    - `above::Bool` (optional): `true` returns the posts that the anchor answers.
    - `below::Int64` (optional): how many levels of replies to return, between `0` and `20`.
    - `branchingFactor::Int64` (optional): the largest number of replies at each level below the first, between `0` and `100`.
    - `sort::String` (optional): `"newest"`, `"oldest"`, or `"top"`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetPostThreadV2EndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `anchor` is missing or blank, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetPostThreadV2EndpointModel, (anchor = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l", below = 2));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetPostThreadV2EndpointModel

    name = "MyBlueskyUnspeccedGetPostThreadV2EndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.anchor = _assert_text(_required_value(data, :anchor, String, name), "anchor", name);
    endpoint.above = _optional_value(data, :above, Bool, name);
    endpoint.below = _assert_between(_optional_value(data, :below, Int64, name), 0, 20, "below", name);
    endpoint.branchingFactor = _assert_between(_optional_value(data, :branchingFactor, Int64, name), 0, 100, "branchingFactor", name);
    endpoint.sort = _assert_one_of(_optional_value(data, :sort, String, name), ["newest", "oldest", "top"], "sort", name);

    return endpoint;
end
# === app.bsky.unspecced.getPostThreadV2 ABOVE HERE ========================= #

# === app.bsky.unspecced.getPostThreadOtherV2 BELOW HERE ==================== #
_method(::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel})::String = "app.bsky.unspecced.getPostThreadOtherV2";
_host_kind(::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel})::Function = process_thread_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel

Build the endpoint model for `app.bsky.unspecced.getPostThreadOtherV2` from `data`, and check every value.
This endpoint returns the replies to a post that the thread of `app.bsky.unspecced.getPostThreadV2` leaves out, e.g. the replies that the author of the thread hid, one row per reply. Bluesky marks this method as under development, and says that it will change without notice.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `anchor::String` (required): the at:// address of the post the thread is built around.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `anchor` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel, (anchor = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l",));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel

    name = "MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.anchor = _assert_text(_required_value(data, :anchor, String, name), "anchor", name);

    return endpoint;
end
# === app.bsky.unspecced.getPostThreadOtherV2 ABOVE HERE ==================== #

# === app.bsky.unspecced.getTrends BELOW HERE =============================== #
_method(::Type{MyBlueskyUnspeccedGetTrendsEndpointModel})::String = "app.bsky.unspecced.getTrends";
_host_kind(::Type{MyBlueskyUnspeccedGetTrendsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetTrendsEndpointModel})::Function = process_trends_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetTrendsEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetTrendsEndpointModel

Build the endpoint model for `app.bsky.unspecced.getTrends` from `data`, and check every value.
This endpoint returns the current trends on Bluesky, one row per trend, with the number of posts, the time the trend started, and the accounts that post about it.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetTrendsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of trends to return, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetTrendsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetTrendsEndpointModel, (limit = 10,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetTrendsEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetTrendsEndpointModel

    name = "MyBlueskyUnspeccedGetTrendsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 25, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getTrends ABOVE HERE =============================== #

# === app.bsky.unspecced.getTrendingTopics BELOW HERE ======================= #
_method(::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel})::String = "app.bsky.unspecced.getTrendingTopics";
_host_kind(::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel})::Function = process_trends_response_dataframe;

"""
    build(model::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetTrendingTopicsEndpointModel

Build the endpoint model for `app.bsky.unspecced.getTrendingTopics` from `data`, and check every value.
This endpoint returns the trending topics of Bluesky, one row per topic. The column `group` holds `"topics"` for a trending topic and `"suggested"` for a topic that Bluesky suggests.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `viewer::String` (optional): the DID of the account that asks, to rank the topics by the accounts that it follows.
    - `limit::Int64` (optional): the largest number of topics to return, between `1` and `25`.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetTrendingTopicsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyUnspeccedGetTrendingTopicsEndpointModel, (limit = 10,));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetTrendingTopicsEndpointModel

    name = "MyBlueskyUnspeccedGetTrendingTopicsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.viewer = _optional_value(data, :viewer, String, name);
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 25, "limit", name);

    return endpoint;
end
# === app.bsky.unspecced.getTrendingTopics ABOVE HERE ======================= #

# === app.bsky.unspecced.getTaggedSuggestions BELOW HERE ==================== #
_method(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel})::String = "app.bsky.unspecced.getTaggedSuggestions";
_host_kind(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel})::Function = process_list_response_dataframe;
_list_key(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel})::String = "suggestions";
_columns(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel})::Vector{String} = ["tag", "subjectType", "subject"];

"""
    build(model::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel

Build the endpoint model for `app.bsky.unspecced.getTaggedSuggestions` from `data`, and check every value.
This endpoint returns the accounts and the feeds that Bluesky suggests for each category, e.g. `"art"` or `"books"`, one row per suggestion.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel

    name = "MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.unspecced.getTaggedSuggestions ABOVE HERE ==================== #

# === app.bsky.unspecced.getConfig BELOW HERE =============================== #
_method(::Type{MyBlueskyUnspeccedGetConfigEndpointModel})::String = "app.bsky.unspecced.getConfig";
_host_kind(::Type{MyBlueskyUnspeccedGetConfigEndpointModel})::Symbol = :public;
_default_handler(::Type{MyBlueskyUnspeccedGetConfigEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyUnspeccedGetConfigEndpointModel})::Vector{String} = ["checkEmailConfirmed", "liveNow"];

"""
    build(model::Type{MyBlueskyUnspeccedGetConfigEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetConfigEndpointModel

Build the endpoint model for `app.bsky.unspecced.getConfig` from `data`, and check every value.
This endpoint returns settings of the Bluesky app, as one row: `checkEmailConfirmed`, and `liveNow`, the accounts that may show that they are streaming live, with the domains of their streams.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetConfigEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyUnspeccedGetConfigEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyUnspeccedGetConfigEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyUnspeccedGetConfigEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetConfigEndpointModel

    name = "MyBlueskyUnspeccedGetConfigEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === app.bsky.unspecced.getConfig ABOVE HERE =============================== #

# === app.bsky.unspecced.getAtmosphereRecordView BELOW HERE ================= #
_method(::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel})::String = "app.bsky.unspecced.getAtmosphereRecordView";
_host_kind(::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel})::Vector{String} = ["view", "associatedRefs", "associatedRecords"];

"""
    build(model::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel}, data::NamedTuple) -> MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel

Build the endpoint model for `app.bsky.unspecced.getAtmosphereRecordView` from `data`, and check every value.
This endpoint returns the view of one record of an app built on the AT Protocol other than Bluesky, as one row. A record that has no such view gives a row of missing values.

### Arguments
- `model::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `uri::String` (required): the at:// address of the record, with a DID.
    - `cid::String` (optional): the CID of one version of the record.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `uri` is missing or blank, or when a value is of the wrong type.

### Example
```julia
model = build(MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel, (uri = "at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.post/3l6oveex3ii2l",));
```
"""
function build(model::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel}, data::NamedTuple)::MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel

    name = "MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.uri = _assert_text(_required_value(data, :uri, String, name), "uri", name);
    endpoint.cid = _optional_value(data, :cid, String, name);

    return endpoint;
end
# === app.bsky.unspecced.getAtmosphereRecordView ABOVE HERE ================= #

