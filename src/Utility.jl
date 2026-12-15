# =============================================================================
# BlueskySDK | the utilities
# =============================================================================
# The reading of a Bluesky time stamp, and the flattening of a nested JSON
# object into the columns of a table.
#
# Bluesky writes its own times as e.g. "2026-12-08T14:59:20.346Z", but the
# time stamps inside a record, e.g. the createdAt of a post, are written by
# the app that made the record, and come in other forms: without a fraction,
# with six digits of fraction, or with an offset from UTC. The time parser
# reads each of these forms to a DateTime in UTC, and reads anything else as
# missing, so that one odd record never stops a table.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# a time stamp: the date, the time, an optional fraction, and Z or an offset -
const _TIME_PATTERN = r"^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d+))?([Zz]|[+-]\d{2}:\d{2})$";

"""
    _bluesky_time(value) -> Union{Missing,DateTime}

Read a Bluesky time stamp as a `DateTime` in UTC. The function reads
`"2026-12-08T14:59:20.346Z"`, a stamp without a fraction such as
`"2024-03-12T12:59:07Z"`, a fraction of more than three digits, which is cut
to milliseconds, and an offset from UTC such as `"-05:00"`, which is taken
away.

### Arguments
- `value`: the value of a time field, as JSON.jl parsed it.

### Returns
- `Union{Missing,DateTime}`: the time in UTC, or `missing` for a value that is not text, for an empty text, and for a text that is not a time stamp of these forms or names a date that does not exist.
"""
function _bluesky_time(value)::Union{Missing,DateTime}

    # only text can be a time stamp -
    if (isa(value, AbstractString) == false)
        return missing;
    end
    parts = match(_TIME_PATTERN, value);
    if (isnothing(parts) == true)
        return missing;
    end

    # the fraction of a second, cut or padded to three digits -
    milliseconds = 0;
    if (isnothing(parts[7]) == false)
        milliseconds = parse(Int, rpad(first(parts[7], 3), 3, '0'));
    end

    # the date and the time, as written -
    numbers = Int[];
    for index ∈ 1:6
        push!(numbers, parse(Int, parts[index]));
    end
    written = nothing;
    try
        written = DateTime(numbers[1], numbers[2], numbers[3], numbers[4], numbers[5], numbers[6], milliseconds);
    catch exception
        if (isa(exception, ArgumentError) == true)
            return missing;
        end
        rethrow();
    end

    # an offset from UTC is taken away, so that the time is in UTC -
    zone = parts[8];
    if (uppercase(zone) == "Z")
        return written;
    end
    sign = 1;
    if (startswith(zone, "-") == true)
        sign = -1;
    end
    offset = Hour(parse(Int, zone[2:3])) + Minute(parse(Int, zone[5:6]));
    if (sign == 1)
        return written - offset;
    end

    return written + offset;
end

"""
    _value(object::AbstractDict, key::String) -> Any

The value of `key` in a parsed JSON object, or `missing` when the object does
not have the key or the value is JSON `null`.
"""
function _value(object::AbstractDict, key::String)

    value = get(object, key, missing);
    if (isnothing(value) == true)
        return missing;
    end

    return value;
end

"""
    _flatten(object, prefix::String, fields::Vector{String}) -> Dict{String,Any}

The fields of a nested JSON object as columns of a table: the column
`prefix * "_" * field` for each field, with the field's value, or `missing`
when the object does not have the field. An object that is not a JSON object,
e.g. a missing author, gives `missing` in every column.
"""
function _flatten(object, prefix::String, fields::Vector{String})::Dict{String,Any}

    columns = Dict{String,Any}();
    for field ∈ fields
        column = "$(prefix)_$(field)";
        if (isa(object, AbstractDict) == true)
            columns[column] = _value(object, field);
        else
            columns[column] = missing;
        end
    end

    return columns;
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
