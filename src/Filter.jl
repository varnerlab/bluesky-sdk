# =============================================================================
# BlueskySDK | the recorder's filters, and the matching of one post
# =============================================================================
# The filter file config/filters.toml lists the keywords. A post matches a
# keyword when the keyword appears as whole words in the post's text, its tags,
# its tag facets, or the title or description of its link card. Case,
# punctuation, and the way an accent is written do not matter.
# =============================================================================

# the type of a rich-text feature that holds a hashtag -
const _TAG_FACET_TYPE = "app.bsky.richtext.facet#tag";

"""
    BlueskyFilters

The keywords of the recorder, read from the filter file.

### Fields
- `keywords::Vector{Tuple{String,String}}`: each keyword as written in the file, and its search form, e.g. `("Federal Reserve", " federal reserve ")`.
- `version::String`: the first 12 hex digits of the SHA-256 of the file's bytes. Any edit to the file, even to a comment, gives a new version.
- `source::Vector{UInt8}`: the bytes of the filter file, from which the recorder writes its copy in `filters/<version>.toml`.
"""
struct BlueskyFilters
    keywords::Vector{Tuple{String,String}}
    version::String
    source::Vector{UInt8}
end

"""
    _as_words(text::AbstractString) -> String

The search form of `text`: lowercase words with one space between them and one
space at each end. Each invalid character becomes a space, the text is
normalized to NFC, so that an accent written as a separate mark is the same
letter as the accented letter, and each run of characters other than letters,
digits, and marks becomes one space. Example: `"#NFL-Week 12!"` becomes
`" nfl week 12 "`. The spaces at the ends make only whole words match, so
`" nfl "` is not found inside `"inflation"`.
"""
function _as_words(text::AbstractString)::String

    # replace each invalid character with a space -
    clean = String(text);
    if (isvalid(clean) == false)
        characters = Char[];
        for character ∈ clean
            if (isvalid(character) == true)
                push!(characters, character);
            else
                push!(characters, ' ');
            end
        end
        clean = String(characters);
    end

    # one form for each letter, then lowercase words -
    normal = Base.Unicode.normalize(clean, :NFC);
    words = replace(lowercase(normal), r"[^\p{L}\p{N}\p{M}]+" => " ");

    return string(" ", strip(words), " ");
end

"""
    _load_filters(path::AbstractString) -> BlueskyFilters

Read the filter file at `path`. The file holds one key, `keywords`, a list of
text. A keyword with no letters or digits is dropped.

### Throws
- `BlueskyRecorderHalt`: when the file is missing or cannot be parsed, when `keywords` is missing, is not a list of text, or holds no keyword, or when the file holds another key. The reason names the file and the key.
"""
function _load_filters(path::AbstractString)::BlueskyFilters

    if (isfile(path) == false)
        throw(BlueskyRecorderHalt("The filter file $(path) was not found."));
    end
    source = read(path);
    config = nothing;
    try
        config = TOML.parse(String(copy(source)));
    catch exception
        throw(BlueskyRecorderHalt("The filter file $(path) could not be read: $(sprint(showerror, exception))"));
    end

    # the file holds one key -
    for key ∈ keys(config)
        if (key != "keywords")
            throw(BlueskyRecorderHalt("The filter file $(path) holds the key $(key), which the recorder does not use. The file holds only keywords."));
        end
    end
    listed = get(config, "keywords", nothing);
    if (isa(listed, AbstractVector) == false)
        throw(BlueskyRecorderHalt("The filter file $(path) must hold keywords, a list of text such as keywords = [\"nfl\"]."));
    end

    # each keyword and its search form -
    keywords = Tuple{String,String}[];
    for keyword ∈ listed
        if (isa(keyword, AbstractString) == false)
            throw(BlueskyRecorderHalt("The filter file $(path) has keywords with an item that is not text: $(repr(keyword))."));
        end
        search_form = _as_words(keyword);
        if (isempty(strip(search_form)) == false)
            push!(keywords, (String(keyword), search_form));
        end
    end
    if (isempty(keywords) == true)
        throw(BlueskyRecorderHalt("The filter file $(path) has no keywords."));
    end

    return BlueskyFilters(keywords, bytes2hex(SHA.sha256(source))[1:12], source);
end

"""
    _field(object, key::String) -> Any

The value of `key` in a JSON object, or `nothing` when the key is missing or
`object` is not a JSON object.
"""
function _field(object, key::String)

    if (isa(object, AbstractDict) == false)
        return nothing;
    end

    return get(object, key, nothing);
end

"""
    _add_text!(texts::Vector{Tuple{String,String}}, label::String, value)

Add `(label, value)` to `texts` when `value` is text.
"""
function _add_text!(texts::Vector{Tuple{String,String}}, label::String, value)

    if (isa(value, AbstractString) == true)
        push!(texts, (label, String(value)));
    end

    return nothing;
end

"""
    _searchable_texts(record) -> Vector{Tuple{String,String}}

The pieces of a post record that the matching searches, each with its label:
`"text"`, the post's text; `"tags"`, each item of the record's `tags` and the
`tag` of each tag facet; and `"link_title"` and `"link_description"`, from the
link card in `embed` or in `embed.media`. A value that is not text is skipped.
"""
function _searchable_texts(record)::Vector{Tuple{String,String}}

    texts = Tuple{String,String}[];
    _add_text!(texts, "text", _field(record, "text"));

    # the tags of the record -
    tags = _field(record, "tags");
    if (isa(tags, AbstractVector) == true)
        for tag ∈ tags
            _add_text!(texts, "tags", tag);
        end
    end

    # the hashtags in the text, which Bluesky keeps as tag facets -
    facets = _field(record, "facets");
    if (isa(facets, AbstractVector) == true)
        for facet ∈ facets
            features = _field(facet, "features");
            if (isa(features, AbstractVector) == false)
                continue;
            end
            for feature ∈ features
                if (_field(feature, "\$type") == _TAG_FACET_TYPE)
                    _add_text!(texts, "tags", _field(feature, "tag"));
                end
            end
        end
    end

    # a link card sits in embed, or in embed.media when the post also quotes a post -
    embed = _field(record, "embed");
    for holder ∈ (embed, _field(embed, "media"))
        card = _field(holder, "external");
        _add_text!(texts, "link_title", _field(card, "title"));
        _add_text!(texts, "link_description", _field(card, "description"));
    end

    return texts;
end

"""
    _find_matches(record, filters::BlueskyFilters) -> NamedTuple

The keywords that appear in a post record, and the pieces of the record where
they appear.

### Returns
- `NamedTuple` with `keywords::Vector{String}`, each keyword as written in the filter file, and `places::Vector{String}`, the labels of [`_searchable_texts`](@ref). Both are empty for a record that matches nothing, or that is not a JSON object.
"""
function _find_matches(record, filters::BlueskyFilters)::NamedTuple

    keywords = String[];
    places = String[];
    for (label, text) ∈ _searchable_texts(record)
        words = _as_words(text);
        for (keyword, search_form) ∈ filters.keywords
            if (occursin(search_form, words) == true)
                if ((keyword ∈ keywords) == false)
                    push!(keywords, keyword);
                end
                if ((label ∈ places) == false)
                    push!(places, label);
                end
            end
        end
    end

    return (keywords = keywords, places = places);
end
