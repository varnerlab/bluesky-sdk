# Building and reading requests

The call `build(Model, fields)` checks the named fields of one endpoint and returns the model of the request. Each endpoint page lists the models of its area and the fields that each `build(...)` method accepts. The call `url(client, model)` returns the address of the request without sending it.

## Read a table or save a file

The call `api(client, model)` sends the request and returns a DataFrame. The keyword `max_pages` follows the cursor of a paged answer for up to that many pages. To read the answer yourself, pass a function as the `handler` keyword; the [response handlers](handlers.md) take the model type and the text of the answer.

Five methods of the Sync area return a file, not a table. The call `download(client, model, directory)` saves the file in the folder `directory` and returns its path.

```@docs
url
api
download(::BlueskyClient, ::AbstractBlueskyEndpointModel, ::AbstractString)
```
