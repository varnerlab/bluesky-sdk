# =============================================================================
# Bluesky MCP server: the endpoints of the SDK
# =============================================================================
# The server reads the list of the Bluesky endpoints from the SDK when it
# starts: one entry for each endpoint model that the SDK exports, except the
# models whose method returns a file and the methods of PRIVATE_METHODS. An
# entry holds the name, the method, the area, and the fields of its endpoint,
# with the description of each field from the docstring of the endpoint model.
# When an endpoint model is added to the SDK, the server offers its endpoint
# with no change to the server.
#
# This file also holds the step from the JSON arguments of a tool call to an
# endpoint model: the server checks the names of the arguments, and the
# build(...) method of the SDK checks their values.
# =============================================================================

# the start and the end of the name of each endpoint model, e.g., MyBlueskyFeedSearchPostsEndpointModel. The name
# of the endpoint is the part between the two, e.g., FeedSearchPosts -
const ENDPOINT_NAME_PREFIX = "MyBluesky";
const ENDPOINT_NAME_SUFFIX = "EndpointModel";

# the methods that read the private settings and lists of the signed-in account: its preferences, its age check,
# its notifications, its bookmarks, its drafts, its mutes and blocks, and its session. The server does not offer
# them, so a language model cannot read what the account keeps to itself -
const PRIVATE_METHODS = [
    "app.bsky.actor.getPreferences",
    "app.bsky.ageassurance.getState",
    "app.bsky.unspecced.getAgeAssuranceState",
    "app.bsky.notification.getPreferences",
    "app.bsky.notification.getUnreadCount",
    "app.bsky.notification.listActivitySubscriptions",
    "app.bsky.notification.listNotifications",
    "app.bsky.notification.getGroupedNotifications",
    "app.bsky.bookmark.getBookmarks",
    "app.bsky.draft.getDrafts",
    "app.bsky.graph.getMutes",
    "app.bsky.graph.getListMutes",
    "app.bsky.graph.getBlocks",
    "app.bsky.graph.getListBlocks",
    "com.atproto.server.getSession",
    "com.atproto.server.checkAccountStatus"];

# the sentence that the docstring of most optional fields ends with. The input schema of a tool says which
# arguments are required, and `nothing` is a value of Julia, so the description of an argument leaves the
# sentence out. A docstring that says more about `nothing`, e.g., "Optional; `nothing` starts from the newest
# item.", keeps its sentence with the words of OPTIONAL_FIELD_START replaced by OPTIONAL_ARGUMENT_START -
const OPTIONAL_FIELD_SENTENCE = " Optional; `nothing` leaves it out of the request.";
const OPTIONAL_FIELD_START = "Optional; `nothing` ";
const OPTIONAL_ARGUMENT_START = "A call that leaves it out ";

# the words of the first paragraph of the docstring of an endpoint model where the summary of the endpoint starts -
const SUMMARY_START = "This endpoint returns ";

# the areas of the endpoints: the name of each area, the abstract type of the SDK that its endpoint models
# extend, and what its endpoints read -
const ENDPOINT_AREAS = [
    ("actor", BlueskySDK.AbstractBlueskyActorEndpointModel, "accounts and profiles"),
    ("feed", BlueskySDK.AbstractBlueskyFeedEndpointModel, "posts, threads, likes, reposts, quotes, and feeds"),
    ("graph", BlueskySDK.AbstractBlueskyGraphEndpointModel, "followers, follows, lists, and starter packs"),
    ("notification", BlueskySDK.AbstractBlueskyNotificationEndpointModel, "the notifications of the account"),
    ("account", BlueskySDK.AbstractBlueskyAccountEndpointModel, "the signed-in account and its host"),
    ("unspecced", BlueskySDK.AbstractBlueskyUnspeccedEndpointModel, "trends, trending topics, and suggestions"),
    ("label", BlueskySDK.AbstractBlueskyLabelEndpointModel, "the moderation tags on accounts and posts"),
    ("identity", BlueskySDK.AbstractBlueskyIdentityEndpointModel, "handles and DIDs"),
    ("repo", BlueskySDK.AbstractBlueskyRepoEndpointModel, "the records of one account"),
    ("sync", BlueskySDK.AbstractBlueskySyncEndpointModel, "repositories and hosts across the network")];

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# The type of a field without its Nothing part: Union{Nothing,Int64} becomes Int64 -
function _field_kind(field_type::Type)::Type

    # a Union of two types holds them in its fields a and b -
    if (isa(field_type, Union) == true)
        if (field_type.a == Nothing)
            return field_type.b;
        end
        return field_type.a;
    end
    return field_type;
end

# The JSON Schema of a field, from its Julia type. A list of text is a JSON array of strings -
function _field_schema(kind::Type)::Dict{String,Any}

    schema = Dict{String,Any}();
    if (kind == String)
        schema["type"] = "string";
    elseif (kind == Bool)
        schema["type"] = "boolean";
    elseif (kind == Int64)
        schema["type"] = "integer";
    elseif (kind == Vector{String})
        schema["type"] = "array";
        schema["items"] = Dict{String,Any}("type" => "string");
    else
        throw(ArgumentError("the server has no JSON type for a field of the type $(kind)"));
    end
    return schema;
end

# The area of an endpoint model: the name of the first abstract type of ENDPOINT_AREAS that the model extends -
function _endpoint_area(model_type::Type)::String

    for (area, abstract_type, reads) ∈ ENDPOINT_AREAS
        if (model_type <: abstract_type)
            return area;
        end
    end
    return "other";
end

# The name of an endpoint, from the type of its model: MyBlueskyFeedSearchPostsEndpointModel becomes
# FeedSearchPosts -
function _endpoint_name(model_type::Type)::String

    type_name = string(nameof(model_type));
    return type_name[length(ENDPOINT_NAME_PREFIX)+1:end-length(ENDPOINT_NAME_SUFFIX)];
end

# The docstring of an endpoint model, as the text that the module of the model holds for it. From Julia 1.13 on,
# the Docs.doc(...) function returns a docstring only when the REPL package is loaded, and the server does not
# load that package, so the server reads the text from the documentation table of the module -
function _docstring_text(model_type::Type)::String

    table = Base.Docs.meta(parentmodule(model_type));
    binding = Base.Docs.Binding(parentmodule(model_type), nameof(model_type));
    if (haskey(table, binding) == false)
        return "";
    end

    # a name holds one docstring for each signature that was documented. A type has one docstring -
    text = "";
    for (signature, docstring) ∈ table[binding].docs
        text = text * join(docstring.text) * "\n";
    end
    return text;
end

# The lines of a docstring, with each paragraph and each list item on one line. The text of a docstring breaks a
# long paragraph over several lines, and the server reads the summary and the description of a field each from
# one line -
function _docstring_lines(text::String)::Array{String,1}

    lines = Array{String,1}();
    for piece ∈ split(text, "\n")
        line = String(strip(piece));

        # a blank line, a heading, and a list item each start a new line. So does the text after a blank line
        # or a heading. Any other text continues the line before it -
        starts_new_line = false;
        if (isempty(line) == true || startswith(line, "- ") == true || startswith(line, "#") == true)
            starts_new_line = true;
        elseif (isempty(lines) == true || isempty(lines[end]) == true || startswith(lines[end], "#") == true)
            starts_new_line = true;
        end

        if (starts_new_line == true)
            push!(lines, line);
        else
            lines[end] = lines[end] * " " * line;
        end
    end
    return lines;
end

# The text of a docstring without the links of the documentation site: [`build`](@ref) becomes `build` -
function _plain_text(text::AbstractString)::String

    return replace(String(text), r"\[(`[^`]+`)\]\(@ref[^)]*\)" => s"\1");
end

# The entry of one endpoint model: what the server tells a client about the endpoint, and what the server needs
# to call it. The summary comes from the first paragraph of the docstring of the model, e.g., "Endpoint model for
# the Bluesky method `app.bsky.feed.searchPosts`, ... This endpoint returns the posts that match a search, ...":
# the summary is the paragraph from SUMMARY_START on, starting with "Returns". The description of a field comes
# from its line in the Fields list of the docstring -
function _endpoint_entry(model_type::Type)::Dict{String,Any}

    type_name = string(nameof(model_type));
    lines = _docstring_lines(_docstring_text(model_type)); # the docstring of the model, one paragraph on each line

    # the summary -
    summary = "";
    for line ∈ lines
        if (startswith(line, "Endpoint model for ") == false)
            continue;
        end
        position = findfirst(SUMMARY_START, line);
        if (isnothing(position) == false)
            summary = "Returns " * _plain_text(line[last(position)+1:end]);
        end
        break;
    end
    if (isempty(summary) == true)
        throw(ArgumentError("the docstring of $(type_name) does not say what its endpoint returns"));
    end

    # the fields, in the order of the model -
    fields = Array{Dict{String,Any},1}();
    for field_name ∈ fieldnames(model_type)
        field_type = fieldtype(model_type, field_name);
        kind = _field_kind(field_type);

        # the description: the text after the name and the type on the line of the field -
        description = "";
        start = "`$(field_name)::";
        for line ∈ lines
            position = findfirst(start, line);
            if (isnothing(position) == true)
                continue;
            end
            rest = line[last(position)+1:end];
            closing = findfirst("`: ", rest);
            if (isnothing(closing) == false)
                description = String(strip(rest[last(closing)+1:end]));
                break;
            end
        end
        if (isempty(description) == true)
            throw(ArgumentError("the docstring of $(type_name) does not describe the field $(field_name)"));
        end
        description = replace(description, OPTIONAL_FIELD_SENTENCE => "");
        description = replace(description, OPTIONAL_FIELD_START => OPTIONAL_ARGUMENT_START);
        description = _plain_text(description);

        # a field that cannot be nothing is required -
        field = Dict{String,Any}();
        field["name"] = string(field_name);
        field["schema"] = _field_schema(kind);
        field["required"] = (field_type == kind);
        field["description"] = description;
        field["kind"] = kind; # the Julia type, which the server uses and does not send
        push!(fields, field);
    end

    entry = Dict{String,Any}();
    entry["name"] = _endpoint_name(model_type);
    entry["method"] = BlueskySDK._method(model_type);
    entry["area"] = _endpoint_area(model_type);
    entry["sign_in"] = (BlueskySDK._host_kind(model_type) == :account);
    entry["summary"] = summary;
    entry["fields"] = fields;
    entry["type"] = model_type; # the Julia type, which the server uses and does not send
    return entry;
end

# What the server tells a client about one endpoint: its entry without the Julia types and the fields -
function _endpoint_row(entry::AbstractDict)::Dict{String,Any}

    row = Dict{String,Any}();
    for key ∈ ["name", "method", "area", "sign_in", "summary"]
        row[key] = entry[key];
    end
    return row;
end

# Find the entry of an endpoint by its name, e.g., FeedSearchPosts. The name of the model, e.g.,
# MyBlueskyFeedSearchPostsEndpointModel, and the name of the method, e.g., app.bsky.feed.searchPosts, work too -
function _find_endpoint(configuration::AbstractDict, name::String)::Dict{String,Any}

    endpoints = configuration["endpoints"];

    # the name of the endpoint -
    if (haskey(endpoints, name) == true)
        return endpoints[name];
    end

    # the name of the model -
    if (startswith(name, ENDPOINT_NAME_PREFIX) == true && endswith(name, ENDPOINT_NAME_SUFFIX) == true)
        short = name[length(ENDPOINT_NAME_PREFIX)+1:end-length(ENDPOINT_NAME_SUFFIX)];
        if (haskey(endpoints, short) == true)
            return endpoints[short];
        end
    end

    # the name of the method -
    for (endpoint_name, entry) ∈ endpoints
        if (entry["method"] == name)
            return entry;
        end
    end
    throw(ArgumentError("there is no endpoint named $(name). Call list_endpoints for the names of the endpoints."));
end

# Turn one JSON value of a call into the Julia value that the build method of the SDK takes for a field. A JSON
# list of text becomes a list of text. Every other value goes to the build method as it is, and the build method
# checks it -
function _field_value(value, kind::Type, name::String)

    if (kind == Vector{String})
        if (isa(value, AbstractVector) == false)
            throw(ArgumentError("the $(name) must be a list of text, e.g. [\"…\"]"));
        end
        texts = Array{String,1}();
        for item ∈ value
            if (isa(item, AbstractString) == false)
                throw(ArgumentError("the $(name) must be a list of text, e.g. [\"…\"]"));
            end
            push!(texts, String(item));
        end
        return texts;
    elseif (kind == String)
        if (isa(value, AbstractString) == true)
            return String(value);
        end
    elseif (kind == Int64)
        if (isa(value, Integer) == true && isa(value, Bool) == false)
            return Int64(value);
        end
    end
    return value;
end

# Build the endpoint model of a call from its JSON arguments. An argument that is not a field of the endpoint is
# an error that lists the fields. An argument whose value is null is left out. The build method of the SDK checks
# the values, and its error message goes back to the language model -
function _endpoint_model(entry::AbstractDict, arguments::AbstractDict)::BlueskySDK.AbstractBlueskyEndpointModel

    # the kind of each field, by its name -
    kinds = Dict{String,Type}();
    field_names = Array{String,1}();
    for field ∈ entry["fields"]
        kinds[field["name"]] = field["kind"];
        push!(field_names, field["name"]);
    end

    # read each argument into the value that the build method takes -
    keys_given = Array{Symbol,1}();
    values_given = Array{Any,1}();
    for (name, value) ∈ arguments
        if (haskey(kinds, name) == false)
            if (isempty(field_names) == true)
                throw(ArgumentError("unknown argument: $(name). The endpoint $(entry["name"]) takes no arguments."));
            end
            throw(ArgumentError("unknown argument: $(name). The arguments of the endpoint $(entry["name"]) are: " *
                "$(join(field_names, ", "))."));
        end
        if (isnothing(value) == true)
            continue;
        end
        push!(keys_given, Symbol(name));
        push!(values_given, _field_value(value, kinds[name], name));
    end

    # the build method takes its data as a NamedTuple -
    data = NamedTuple{Tuple(keys_given)}(Tuple(values_given));
    return BlueskySDK.build(entry["type"], data);
end

# The properties of an input schema for the fields of an endpoint, and the names of the required fields -
function _endpoint_properties(entry::AbstractDict)

    properties = Dict{String,Any}();
    required = Array{String,1}();
    for field ∈ entry["fields"]
        property = copy(field["schema"]);
        property["description"] = field["description"];
        properties[field["name"]] = property;
        if (field["required"] == true)
            push!(required, field["name"]);
        end
    end
    return (properties, required);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    endpoint_registry() -> Dict{String,Dict{String,Any}}

Read the endpoints of the Bluesky SDK: one entry for each endpoint model that the SDK exports, keyed by the name
of the endpoint, e.g., `"FeedSearchPosts"` for `BlueskySDK.MyBlueskyFeedSearchPostsEndpointModel`. The registry
leaves out the models whose method returns a file, which `api(...)` does not read, and the methods of
`PRIVATE_METHODS`.

### Returns
- `Dict{String,Dict{String,Any}}`: the entries. An entry holds the keys `"name"`, `"method"` (e.g.,
  `"app.bsky.feed.searchPosts"`), `"area"` (e.g., `"feed"`), `"sign_in"` (whether the endpoint needs a signed-in
  account), `"summary"`, `"fields"` (the name, the JSON Schema, the description, and whether it is required, for
  each field), and `"type"` (the endpoint model).

### Throws
- `ArgumentError`: when the docstring of an endpoint model does not say what its endpoint returns or does not
  describe one of its fields.
"""
function endpoint_registry()::Dict{String,Dict{String,Any}}

    registry = Dict{String,Dict{String,Any}}();
    for name ∈ names(BlueskySDK)

        # an endpoint model is a concrete subtype of AbstractBlueskyEndpointModel -
        value = getfield(BlueskySDK, name);
        if (isa(value, Type) == false || isabstracttype(value) == true)
            continue;
        end
        if ((value <: BlueskySDK.AbstractBlueskyEndpointModel) == false)
            continue;
        end

        # leave out the methods that return a file, and the private methods -
        if (isnothing(BlueskySDK._file_extension(value)) == false)
            continue;
        end
        if ((BlueskySDK._method(value) in PRIVATE_METHODS) == true)
            continue;
        end

        entry = _endpoint_entry(value);
        registry[entry["name"]] = entry;
    end
    return registry;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
