# =============================================================================
# BlueskySDK | no fixture holds private data
# =============================================================================
# The fixtures in test/fixtures/ are real Bluesky answers, scrubbed by
# scripts/capture_fixtures.jl. These tests check that each fixture holds only
# placeholder DIDs and handles, no email address but the placeholder, and no
# token.
# =============================================================================
import JSON
import Base64

# a DID inside any text, also with underscores in place of the colons, as in a
# cursor of app.bsky.graph.getFollowers, and the placeholders a fixture may hold -
const ANY_DID = r"did:[a-z]+:[A-Za-z0-9._%:-]+|did_plc_[a-z0-9]+";
const PLACEHOLDER_DID = r"^did(:plc:|_plc_)(account|user\d+)$";
const PLACEHOLDER_HANDLE = r"^(account|user\d+)\.test$";
const AN_EMAIL = r"^[^@\s/]+@[^@\s/]+\.[A-Za-z]{2,}$";

# an at:// address whose account is named by a handle, not a DID -
const AT_HANDLE = r"^at://([^/:]+\.[^/]+?)(/|$)";

# the keys of an account's own answers whose value names the account, and the
# placeholder that each key may hold -
const ACCOUNT_KEYS = Dict("publicKeyMultibase" => "zPublicKey", "birthDate" => "2000-01-01T00:00:00.000Z",
    "repoCommit" => "bafyrepocommit", "repoRev" => "3aaaaaaaaaaaa", "accountCreatedAt" => "2026-01-01T00:00:00.000Z");

"""
    decoded_json(text::String) -> Union{Nothing,String}

The text inside a value that is base64 of JSON, such as the cursor of a
search, or `nothing` for any other value. Such a value starts with `eyJ`, the
base64 of `{"`, and has no dots.
"""
function decoded_json(text::String)::Union{Nothing,String}

    if (startswith(text, "eyJ") == false || occursin('.', text) == true)
        return nothing;
    end
    standard = replace(text, '-' => '+', '_' => '/');
    padded = standard * repeat("=", mod(-length(standard), 4));
    try
        return String(Base64.base64decode(padded));
    catch
        return nothing;
    end
end

"""
    private_values(value, key::String = "") -> Vector{String}

Every private value found in a parsed JSON value: a DID that is not a
placeholder, also inside a value that is base64 of JSON; a handle that is not
a placeholder, also as the account of an at:// address; an email address
other than `account@example.test`; a token, a JSON web token of three parts;
and a value of a key of `ACCOUNT_KEYS` other than its placeholder.
"""
function private_values(value, key::String = "")::Vector{String}

    found = String[];
    if (isa(value, AbstractString) == true)
        for match ∈ eachmatch(ANY_DID, value)
            if (occursin(PLACEHOLDER_DID, match.match) == false)
                push!(found, "DID $(match.match)");
            end
        end
        if (key == "handle" && value != "handle.invalid" && occursin(PLACEHOLDER_HANDLE, value) == false)
            push!(found, "handle $(value)");
        end
        if (occursin(AN_EMAIL, value) == true && value != "account@example.test")
            push!(found, "email $(value)");
        end
        if (startswith(value, "eyJ") == true && count(==('.'), value) >= 2)
            push!(found, "token");
        end
        address = match(AT_HANDLE, value);
        if (isnothing(address) == false && address.captures[1] != "handle.invalid" &&
            occursin(PLACEHOLDER_HANDLE, address.captures[1]) == false)
            push!(found, "handle $(value)");
        end
        if (haskey(ACCOUNT_KEYS, key) == true && value != ACCOUNT_KEYS[key])
            push!(found, key);
        end
        inside = decoded_json(String(value));
        if (isnothing(inside) == false)
            append!(found, private_values(inside, key));
        end
    elseif (isa(value, AbstractVector) == true)
        for item ∈ value
            append!(found, private_values(item, key));
        end
    elseif (isa(value, AbstractDict) == true)
        for (name, item) ∈ value
            append!(found, private_values(item, String(name)));
        end
    end

    return found;
end

@testset "the privacy check finds private values" begin
    raw = JSON.parse("""{"author": {"did": "did:plc:z72i7hdynmk6r22z27h6tvur", "handle": "bsky.app"},
        "email": "someone@example.com", "accessJwt": "eyJhbGciOi.eyJzdWIi.sig",
        "cursor": "eyJzIjpbMTAwMCwiZGlkOnBsYzphcjdjNGJ5NDZxamR5ZGhkZXZ2cm5kYWMiXX0",
        "uri": "at://did:plc:user1/app.bsky.feed.post/3abc", "avatar": "https://cdn.bsky.app/img/avatar/plain/did:plc:user1/bafk@jpeg"}""");
    found = private_values(raw);
    @test "DID did:plc:z72i7hdynmk6r22z27h6tvur" in found
    @test "handle bsky.app" in found
    @test "email someone@example.com" in found
    @test "token" in found
    @test "DID did:plc:ar7c4by46qjdydhdevvrndac" in found
    @test length(found) == 5
end

@testset "the privacy check finds the details of an account" begin
    raw = JSON.parse("""{"didDoc": {"alsoKnownAs": ["at://someone.bsky.social"],
        "verificationMethod": [{"publicKeyMultibase": "zQ3shqwJEJyMBsBXCWyCBpUBMqxcon9oHB7mCvx4sSpMdLJwc"}]},
        "preferences": [{"\$type": "app.bsky.actor.defs#personalDetailsPref", "birthDate": "1990-04-01T00:00:00.000Z"}],
        "repoCommit": "bafyreigq4zsipbk5w3uqkbmh2w2633c4tcwudryvoqkasibktkzokruc4i", "repoRev": "3n4pvi2jlyf2a",
        "metadata": {"accountCreatedAt": "2026-03-02T16:40:49.846Z"},
        "post": "at://did:plc:user1/app.bsky.feed.post/3abc", "account": "at://user1.test", "kept": "at://handle.invalid",
        "cursor": "did_plc_z72i7hdynmk6r22z27h6tvur", "next": "did_plc_user2"}""");
    found = private_values(raw);
    @test "handle at://someone.bsky.social" in found
    @test "publicKeyMultibase" in found
    @test "birthDate" in found
    @test "repoCommit" in found
    @test "repoRev" in found
    @test "accountCreatedAt" in found
    @test "DID did_plc_z72i7hdynmk6r22z27h6tvur" in found
    @test length(found) == 7
end

@testset "no fixture holds private data" begin
    directory = joinpath(@__DIR__, "fixtures");
    for name ∈ readdir(directory)
        if (endswith(name, ".json") == false)
            continue;
        end
        found = private_values(JSON.parse(read(joinpath(directory, name), String)));
        @test isempty(found) || (println("$(name): ", found); false)
    end
end
