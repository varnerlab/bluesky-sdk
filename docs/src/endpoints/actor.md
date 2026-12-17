# Actor

The Actor area reads accounts: one profile, several profiles at once, a search of accounts by name or handle, suggested accounts, the signed-in account's preferences, and the age-assurance settings of Bluesky. The methods `app.bsky.actor.getPreferences` and `app.bsky.ageassurance.getState` need the credentials file; the other methods need no account.

```@example actor
using BlueskySDK

model = build(MyBlueskyActorGetProfileEndpointModel, (actor = "bsky.app",));
url(BlueskyClient(), model)
```

## `app.bsky.actor.getPreferences`

```@docs
MyBlueskyActorGetPreferencesEndpointModel
build(::Type{MyBlueskyActorGetPreferencesEndpointModel}, ::NamedTuple)
```

## `app.bsky.actor.getProfile`

```@docs
MyBlueskyActorGetProfileEndpointModel
build(::Type{MyBlueskyActorGetProfileEndpointModel}, ::NamedTuple)
```

## `app.bsky.actor.getProfiles`

```@docs
MyBlueskyActorGetProfilesEndpointModel
build(::Type{MyBlueskyActorGetProfilesEndpointModel}, ::NamedTuple)
```

## `app.bsky.actor.getSuggestions`

```@docs
MyBlueskyActorGetSuggestionsEndpointModel
build(::Type{MyBlueskyActorGetSuggestionsEndpointModel}, ::NamedTuple)
```

## `app.bsky.actor.searchActors`

```@docs
MyBlueskyActorSearchActorsEndpointModel
build(::Type{MyBlueskyActorSearchActorsEndpointModel}, ::NamedTuple)
```

## `app.bsky.actor.searchActorsTypeahead`

```@docs
MyBlueskyActorSearchActorsTypeaheadEndpointModel
build(::Type{MyBlueskyActorSearchActorsTypeaheadEndpointModel}, ::NamedTuple)
```

## `app.bsky.ageassurance.getConfig`

```@docs
MyBlueskyAgeassuranceGetConfigEndpointModel
build(::Type{MyBlueskyAgeassuranceGetConfigEndpointModel}, ::NamedTuple)
```

## `app.bsky.ageassurance.getState`

```@docs
MyBlueskyAgeassuranceGetStateEndpointModel
build(::Type{MyBlueskyAgeassuranceGetStateEndpointModel}, ::NamedTuple)
```
