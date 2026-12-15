# =============================================================================
# BlueskySDK | the models of the account group
# =============================================================================
# One model for each read method of com.atproto.server, app.bsky.bookmark, and app.bsky.draft: the signed-in account itself: its session, the state of its repository, its host, its saved posts, and its drafts. Each method needs
# sign-in.
# =============================================================================

"""
    mutable struct MyBlueskyServerCheckAccountStatusEndpointModel <: AbstractBlueskyAccountEndpointModel

Endpoint model for the Bluesky method `com.atproto.server.checkAccountStatus`,
`GET /xrpc/com.atproto.server.checkAccountStatus` at the account's host, with the token of the signed-in account. This endpoint
returns the state of the signed-in account's repository at its host, e.g. the number of records and of pictures and videos, as one row.

### Fields
None: the method `com.atproto.server.checkAccountStatus` takes no parameters.

### Constructors
- `MyBlueskyServerCheckAccountStatusEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyServerCheckAccountStatusEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyServerCheckAccountStatusEndpointModel <: AbstractBlueskyAccountEndpointModel

    # methods -
    MyBlueskyServerCheckAccountStatusEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyServerDescribeServerEndpointModel <: AbstractBlueskyAccountEndpointModel

Endpoint model for the Bluesky method `com.atproto.server.describeServer`,
`GET /xrpc/com.atproto.server.describeServer` at the account's host, with the token of the signed-in account. This endpoint
returns what the account's host offers, e.g. the domains of its handles and the links to its terms, as one row.

### Fields
None: the method `com.atproto.server.describeServer` takes no parameters.

### Constructors
- `MyBlueskyServerDescribeServerEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyServerDescribeServerEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyServerDescribeServerEndpointModel <: AbstractBlueskyAccountEndpointModel

    # methods -
    MyBlueskyServerDescribeServerEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyServerGetSessionEndpointModel <: AbstractBlueskyAccountEndpointModel

Endpoint model for the Bluesky method `com.atproto.server.getSession`,
`GET /xrpc/com.atproto.server.getSession` at the account's host, with the token of the signed-in account. This endpoint
returns the session of the signed-in account, its handle, DID, and email address, as one row.

### Fields
None: the method `com.atproto.server.getSession` takes no parameters.

### Constructors
- `MyBlueskyServerGetSessionEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyServerGetSessionEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyServerGetSessionEndpointModel <: AbstractBlueskyAccountEndpointModel

    # methods -
    MyBlueskyServerGetSessionEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyBookmarkGetBookmarksEndpointModel <: AbstractBlueskyAccountEndpointModel

Endpoint model for the Bluesky method `app.bsky.bookmark.getBookmarks`,
`GET /xrpc/app.bsky.bookmark.getBookmarks` at the account's host, with the token of the signed-in account. This endpoint
returns the posts that the signed-in account saved, newest first, one row per saved post.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of saved posts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the newest saved post. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyBookmarkGetBookmarksEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyBookmarkGetBookmarksEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyBookmarkGetBookmarksEndpointModel <: AbstractBlueskyAccountEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyBookmarkGetBookmarksEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyBlueskyDraftGetDraftsEndpointModel <: AbstractBlueskyAccountEndpointModel

Endpoint model for the Bluesky method `app.bsky.draft.getDrafts`,
`GET /xrpc/app.bsky.draft.getDrafts` at the account's host, with the token of the signed-in account. This endpoint
returns the drafts of the signed-in account, one row per draft.

### Fields
- `limit::Union{Nothing,Int64}`: the largest number of drafts to return, between `1` and `100`. Bluesky returns `50` when it is left out. Optional; `nothing` leaves it out of the request.
- `cursor::Union{Nothing,String}`: the cursor of the page to start from, from the `"next_cursor"` metadata of an earlier table. Leaving it out starts from the first draft. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyBlueskyDraftGetDraftsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyBlueskyDraftGetDraftsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyBlueskyDraftGetDraftsEndpointModel <: AbstractBlueskyAccountEndpointModel

    # data -
    limit::Union{Nothing,Int64}
    cursor::Union{Nothing,String}

    # methods -
    MyBlueskyDraftGetDraftsEndpointModel() = new(); # empty, the build method sets the fields
end

