# =============================================================================
# BlueskySDK | the build methods of the account group
# =============================================================================
# The build(...) method of each model of com.atproto.server, app.bsky.bookmark, and app.bsky.draft, and the facts the
# package keeps about each model: the name of its Bluesky method, the host it
# goes to, and the handler that turns its answer into a table.
# =============================================================================

# === com.atproto.server.checkAccountStatus BELOW HERE ====================== #
_method(::Type{MyBlueskyServerCheckAccountStatusEndpointModel})::String = "com.atproto.server.checkAccountStatus";
_host_kind(::Type{MyBlueskyServerCheckAccountStatusEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyServerCheckAccountStatusEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyServerCheckAccountStatusEndpointModel})::Vector{String} = ["activated", "validDid", "repoCommit", "repoRev", "repoBlocks", "indexedRecords", "privateStateValues", "expectedBlobs", "importedBlobs"];

"""
    build(model::Type{MyBlueskyServerCheckAccountStatusEndpointModel}, data::NamedTuple) -> MyBlueskyServerCheckAccountStatusEndpointModel

Build the endpoint model for `com.atproto.server.checkAccountStatus` from `data`, and check every value.
This endpoint returns the state of the signed-in account's repository at its host, e.g. the number of records and of pictures and videos, as one row.

### Arguments
- `model::Type{MyBlueskyServerCheckAccountStatusEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyServerCheckAccountStatusEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyServerCheckAccountStatusEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyServerCheckAccountStatusEndpointModel}, data::NamedTuple)::MyBlueskyServerCheckAccountStatusEndpointModel

    name = "MyBlueskyServerCheckAccountStatusEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === com.atproto.server.checkAccountStatus ABOVE HERE ====================== #

# === com.atproto.server.describeServer BELOW HERE ========================== #
_method(::Type{MyBlueskyServerDescribeServerEndpointModel})::String = "com.atproto.server.describeServer";
_host_kind(::Type{MyBlueskyServerDescribeServerEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyServerDescribeServerEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyServerDescribeServerEndpointModel})::Vector{String} = ["inviteCodeRequired", "phoneVerificationRequired", "blobUploadLimit", "availableUserDomains", "links_privacyPolicy", "links_termsOfService", "contact_email", "did"];

"""
    build(model::Type{MyBlueskyServerDescribeServerEndpointModel}, data::NamedTuple) -> MyBlueskyServerDescribeServerEndpointModel

Build the endpoint model for `com.atproto.server.describeServer` from `data`, and check every value.
This endpoint returns what the account's host offers, e.g. the domains of its handles and the links to its terms, as one row.

### Arguments
- `model::Type{MyBlueskyServerDescribeServerEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyServerDescribeServerEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyServerDescribeServerEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyServerDescribeServerEndpointModel}, data::NamedTuple)::MyBlueskyServerDescribeServerEndpointModel

    name = "MyBlueskyServerDescribeServerEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === com.atproto.server.describeServer ABOVE HERE ========================== #

# === com.atproto.server.getSession BELOW HERE ============================== #
_method(::Type{MyBlueskyServerGetSessionEndpointModel})::String = "com.atproto.server.getSession";
_host_kind(::Type{MyBlueskyServerGetSessionEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyServerGetSessionEndpointModel})::Function = process_object_response_dataframe;
_columns(::Type{MyBlueskyServerGetSessionEndpointModel})::Vector{String} = ["handle", "did", "didDoc", "email", "emailConfirmed", "emailAuthFactor", "active", "status"];

"""
    build(model::Type{MyBlueskyServerGetSessionEndpointModel}, data::NamedTuple) -> MyBlueskyServerGetSessionEndpointModel

Build the endpoint model for `com.atproto.server.getSession` from `data`, and check every value.
This endpoint returns the session of the signed-in account, its handle, DID, and email address, as one row.

### Arguments
- `model::Type{MyBlueskyServerGetSessionEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. This method takes no parameters, so `data` is the empty `NamedTuple()`.

### Returns
- `MyBlueskyServerGetSessionEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments.

### Example
```julia
model = build(MyBlueskyServerGetSessionEndpointModel, NamedTuple());
```
"""
function build(model::Type{MyBlueskyServerGetSessionEndpointModel}, data::NamedTuple)::MyBlueskyServerGetSessionEndpointModel

    name = "MyBlueskyServerGetSessionEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build the model, which has no fields -
    endpoint = model();

    return endpoint;
end
# === com.atproto.server.getSession ABOVE HERE ============================== #

# === app.bsky.bookmark.getBookmarks BELOW HERE ============================= #
_method(::Type{MyBlueskyBookmarkGetBookmarksEndpointModel})::String = "app.bsky.bookmark.getBookmarks";
_host_kind(::Type{MyBlueskyBookmarkGetBookmarksEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyBookmarkGetBookmarksEndpointModel})::Function = process_bookmarks_response_dataframe;

"""
    build(model::Type{MyBlueskyBookmarkGetBookmarksEndpointModel}, data::NamedTuple) -> MyBlueskyBookmarkGetBookmarksEndpointModel

Build the endpoint model for `app.bsky.bookmark.getBookmarks` from `data`, and check every value.
This endpoint returns the posts that the signed-in account saved, newest first, one row per saved post.

### Arguments
- `model::Type{MyBlueskyBookmarkGetBookmarksEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of saved posts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyBookmarkGetBookmarksEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyBookmarkGetBookmarksEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyBookmarkGetBookmarksEndpointModel}, data::NamedTuple)::MyBlueskyBookmarkGetBookmarksEndpointModel

    name = "MyBlueskyBookmarkGetBookmarksEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.bookmark.getBookmarks ABOVE HERE ============================= #

# === app.bsky.draft.getDrafts BELOW HERE =================================== #
_method(::Type{MyBlueskyDraftGetDraftsEndpointModel})::String = "app.bsky.draft.getDrafts";
_host_kind(::Type{MyBlueskyDraftGetDraftsEndpointModel})::Symbol = :account;
_default_handler(::Type{MyBlueskyDraftGetDraftsEndpointModel})::Function = process_drafts_response_dataframe;

"""
    build(model::Type{MyBlueskyDraftGetDraftsEndpointModel}, data::NamedTuple) -> MyBlueskyDraftGetDraftsEndpointModel

Build the endpoint model for `app.bsky.draft.getDrafts` from `data`, and check every value.
This endpoint returns the drafts of the signed-in account, one row per draft.

### Arguments
- `model::Type{MyBlueskyDraftGetDraftsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `limit::Int64` (optional): the largest number of drafts to return, between `1` and `100`.
    - `cursor::String` (optional): the cursor of the page to start from.

  A key that is left out is left out of the request.

### Returns
- `MyBlueskyDraftGetDraftsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when a value is outside the range or the list given for its key.

### Example
```julia
model = build(MyBlueskyDraftGetDraftsEndpointModel, (limit = 50,));
```
"""
function build(model::Type{MyBlueskyDraftGetDraftsEndpointModel}, data::NamedTuple)::MyBlueskyDraftGetDraftsEndpointModel

    name = "MyBlueskyDraftGetDraftsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, fill in its fields from the data, and check each value -
    endpoint = model();
    endpoint.limit = _assert_between(_optional_value(data, :limit, Int64, name), 1, 100, "limit", name);
    endpoint.cursor = _optional_value(data, :cursor, String, name);

    return endpoint;
end
# === app.bsky.draft.getDrafts ABOVE HERE =================================== #

