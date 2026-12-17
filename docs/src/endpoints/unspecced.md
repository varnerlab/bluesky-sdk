# Unspecced

The Unspecced area holds methods whose definitions Bluesky has not settled: trends and trending topics, suggestions of accounts, feeds, and starter packs, the second version of threads, and Bluesky's configuration. Bluesky can change these methods without notice. The methods `getAgeAssuranceState`, `getAtmosphereRecordView`, `getSuggestedOnboardingUsers`, and `getSuggestedUsers` need the credentials file, `config/credentials.toml`; the other methods need no account.

```@example unspecced
using BlueskySDK

model = build(MyBlueskyUnspeccedGetTrendsEndpointModel, (limit = 10,));
url(BlueskyClient(), model)
```

## `app.bsky.unspecced.getAgeAssuranceState`

```@docs
MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel
build(::Type{MyBlueskyUnspeccedGetAgeAssuranceStateEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getAtmosphereRecordView`

```@docs
MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel
build(::Type{MyBlueskyUnspeccedGetAtmosphereRecordViewEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getConfig`

```@docs
MyBlueskyUnspeccedGetConfigEndpointModel
build(::Type{MyBlueskyUnspeccedGetConfigEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getOnboardingSuggestedStarterPacks`

```@docs
MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel
build(::Type{MyBlueskyUnspeccedGetOnboardingSuggestedStarterPacksEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getPopularFeedGenerators`

```@docs
MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel
build(::Type{MyBlueskyUnspeccedGetPopularFeedGeneratorsEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getPostThreadOtherV2`

```@docs
MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel
build(::Type{MyBlueskyUnspeccedGetPostThreadOtherV2EndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getPostThreadV2`

```@docs
MyBlueskyUnspeccedGetPostThreadV2EndpointModel
build(::Type{MyBlueskyUnspeccedGetPostThreadV2EndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedFeeds`

```@docs
MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedFeedsEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedOnboardingUsers`

```@docs
MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedOnboardingUsersEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedStarterPacks`

```@docs
MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedStarterPacksEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedUsers`

```@docs
MyBlueskyUnspeccedGetSuggestedUsersEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedUsersEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedUsersForDiscover`

```@docs
MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedUsersForDiscoverEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedUsersForExplore`

```@docs
MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedUsersForExploreEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getSuggestedUsersForSeeMore`

```@docs
MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel
build(::Type{MyBlueskyUnspeccedGetSuggestedUsersForSeeMoreEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getTaggedSuggestions`

```@docs
MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel
build(::Type{MyBlueskyUnspeccedGetTaggedSuggestionsEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getTrendingTopics`

```@docs
MyBlueskyUnspeccedGetTrendingTopicsEndpointModel
build(::Type{MyBlueskyUnspeccedGetTrendingTopicsEndpointModel}, ::NamedTuple)
```

## `app.bsky.unspecced.getTrends`

```@docs
MyBlueskyUnspeccedGetTrendsEndpointModel
build(::Type{MyBlueskyUnspeccedGetTrendsEndpointModel}, ::NamedTuple)
```
