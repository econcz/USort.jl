"""
    USort

Stable sorting of a table (NamedTuple of vectors, Dict of vectors or a
DataFrame) with words that come first or last, placement of missing values
and in-place sorting of a subset of rows; the Julia version of the Stata
command usort 2.0.0.

Rules shared by all ports (Stata, Python, R, Julia, MATLAB/Octave): the
sort is stable; numbers are compared as numbers and strings by a collation
(default: an approximation of the Unicode root collation, letters first,
then accents, then case; pass `collate` for locale rules); missing values
(`missing`, `nothing`, `NaN` and `""`) come last, or first with
`mfirst=true`, and `ignorem=true` sorts them as ordinary values; `first`
and `last` list words whose rows come first or last; a descending key
(`-name`) reverses the whole order of that key; `subset` sorts only the
selected rows among their own positions; `by` sorts within groups.

The same command exists for Stata
([usort](https://github.com/econcz/stata-usort)), Python
([pyusort](https://github.com/econcz/pyusort)), R
([rusort](https://github.com/econcz/rusort)) and MATLAB/GNU Octave
([musort](https://github.com/econcz/musort)).
"""
module USort

using Printf
using Unicode

export usort, usortperm, UsortError

"""Invalid arguments of `usort` (the data are never changed)."""
struct UsortError <: Exception
    msg::String
end
Base.showerror(io::IO, e::UsortError) = print(io, "UsortError: ", e.msg)

const MODES = Dict("exact" => "exact", "pos" => "pos", "rpos" => "rpos",
                   "regex" => "regex", "strpos" => "pos", "ustrpos" => "pos",
                   "strrpos" => "rpos", "ustrrpos" => "rpos",
                   "regexm" => "regex", "ustrregexm" => "regex")

_colnames(t) = t isa AbstractDict ? [string(k) for k in keys(t)] :
               [string(k) for k in propertynames(t)]

function _getcol(t, name::String)
    if t isa AbstractDict
        return haskey(t, name) ? t[name] : t[Symbol(name)]
    end
    return getproperty(t, Symbol(name))
end

_ismiss(v) = v === missing || v === nothing ||
             (v isa AbstractFloat && isnan(v)) ||
             (v isa AbstractString && isempty(v))

_swapcase(s) = map(c -> isuppercase(c) ? lowercase(c) :
                        islowercase(c) ? uppercase(c) : c, s)

"""Approximation of the root collation: letters, then accents, then case."""
_approx_key(s::AbstractString) =
    (Unicode.normalize(s; stripmark = true, casefold = true),
     Unicode.normalize(s; casefold = true), _swapcase(s))

_glob(p) = Regex("^" * replace(p, r"[.^$+(){}|\\]" => s"\\\0",
                               "*" => ".*", "?" => ".") * "\$")

function _keys(keys, columns, by)
    tokens = keys isa AbstractString ? split(strip(keys)) :
             [string(k) for k in keys]
    out, seen = Tuple{String,Bool}[], Set{String}(by)
    for tok in tokens
        m = match(r"^([+-]?)(\S.*)$", strip(tok))
        if m === nothing || m[2][1] in ('+', '-')
            throw(UsortError("a sign must be attached to a name: '$tok'"))
        end
        name = String(m[2])
        names = occursin(r"[*?\[]", name) ?
                filter(c -> occursin(_glob(name), c), columns) :
                filter(==(name), columns)
        isempty(names) && throw(UsortError("variable $name not found"))
        for c in names
            c in seen && continue
            push!(seen, c)
            push!(out, (c, m[1] == "-"))
        end
    end
    return out
end

function _words(spec, mode, option)
    spec === nothing && return String[], "exact"
    if spec isa AbstractString
        m = match(r"^(.*?),\s*([A-Za-z]+)\s*$"s, spec)
        if m !== nothing && haskey(MODES, lowercase(m[2]))
            spec, mode = m[1], m[2]
        end
        words = [x[1] === nothing ? String(x[2]) : String(x[1])
                 for x in eachmatch(r"\"([^\"]*)\"|(\S+)", spec)]
    else
        words = [string(w) for w in spec]
    end
    mode = get(MODES, lowercase(string(mode)), nothing)
    mode === nothing &&
        throw(UsortError("$option: mode must be exact, pos, rpos or regex"))
    if mode == "regex"
        for w in words
            try
                Regex(w)
            catch
                throw(UsortError("$option: invalid regular expression '$w'"))
            end
        end
    end
    return words, mode
end

_z(x) = x == 0 ? 0.0 : Float64(x)          # -0.0 and 0.0 are equal

function _column(x, fmt, collate; need_text::Bool = true)
    m = length(x)
    miss = [_ismiss(v) for v in x]
    vals = [v for (v, b) in zip(x, miss) if !b]
    k = zeros(m)
    if all(v -> v isa Real, vals)
        nums = [b ? NaN : Float64(v) for (v, b) in zip(x, miss)]
        f = Printf.Format(fmt)
        text = need_text ? Union{Nothing,String}[b ? nothing :
                Printf.format(f, v) for (v, b) in zip(nums, miss)] : nothing
        k .= [b ? Inf : _z(v) for (v, b) in zip(nums, miss)]  # . largest
        return k, miss, text, nums, false
    end
    isstr = all(v -> v isa AbstractString || v isa AbstractChar, vals)
    text = Union{Nothing,String}[b ? nothing : string(v)
                                 for (v, b) in zip(x, miss)]
    keyf = collate !== nothing ? collate :
           isstr ? _approx_key : identity
    u = unique(isstr ? [string(v) for v in vals] : vals)
    ku = [keyf(v) for v in u]
    o = sortperm(ku; alg = MergeSort)
    rank, r, prev = Dict{Any,Int}(), 0, nothing
    for (j, i) in enumerate(o)
        (j == 1 || ku[i] != prev) && (r += 1)
        prev = ku[i]
        rank[u[i]] = r
    end
    for i in 1:m
        miss[i] || (k[i] = rank[isstr ? string(x[i]) : x[i]])
    end
    return k, miss, text, nothing, isstr
end

function _match(text, nums, words, mode, ic)
    out = zeros(Int, length(text))
    low = [t === nothing ? nothing : ic ? lowercase(t) : t for t in text]
    for (j, w) in enumerate(words)
        isempty(w) && continue              # an empty word matches nothing
        lw = ic ? lowercase(w) : w
        v = tryparse(Float64, w)
        rx = mode == "regex" ? Regex(w, ic ? "i" : "") : nothing
        for i in eachindex(text)
            (out[i] != 0 || text[i] === nothing) && continue
            hit = mode == "exact" ? (low[i] == lw ||
                   (nums !== nothing && v !== nothing && nums[i] == v)) :
                  mode == "regex" ? occursin(rx, text[i]) :
                  occursin(lw, low[i])
            hit && (out[i] = j)
        end
    end
    return out
end

"""
    usortperm(t, keys; kwargs...) -> Vector{Int}

Row positions `p` such that the table `t` indexed by `p` is sorted like
Stata's usort; the arguments are those of [`usort`](@ref).

# Examples
```julia
d = (make = ["VW Golf", "Audi", "AMC", missing, "VW Polo"],
     mpg = [30, 25, 18, 22, 30])
usortperm(d, "-mpg make")                 # [1, 5, 2, 4, 3]
usortperm(d, "make"; mfirst = true)       # [4, 3, 2, 1, 5]
```
"""
function usortperm(t, keys; by = nothing, subset = nothing,
                   first = nothing, last = nothing, first_mode = "exact",
                   last_mode = "exact", ignorecase::Bool = false,
                   mfirst::Bool = false, mlast::Bool = false,
                   ignorem::Bool = false, locale = nothing,
                   fmt::AbstractString = "%.15g", collate = nothing)
    mfirst && mlast &&
        throw(UsortError("mfirst and mlast may not be combined"))
    locale !== nothing && collate === nothing &&
        throw(UsortError("locale rules need collate= (e.g. a key " *
                         "function from ICU.jl)"))
    columns = _colnames(t)
    by = by === nothing ? String[] :
         by isa Union{AbstractString,Symbol} ? [string(by)] :
         [string(b) for b in by]
    for b in by
        b in columns || throw(UsortError("variable $b not found"))
    end
    try
        Printf.Format(fmt)
    catch
        throw(UsortError("invalid format '$fmt'"))
    end
    spec = _keys(keys, columns, by)
    fw, fm = _words(first, first_mode, "first")
    lw, lm = _words(last, last_mode, "last")
    n = isempty(columns) ? 0 : length(_getcol(t, columns[1]))
    if subset === nothing
        sel = trues(n)
    elseif nonmissingtype(eltype(subset)) == Bool
        length(subset) == n ||
            throw(UsortError("subset must have one value per row"))
        sel = [v === true for v in subset]  # missing: not selected
    else
        sel = falses(n)
        for i in subset
            i isa Integer && 1 <= i <= n && (sel[i] = true)
        end
    end
    function bykeys(rows)                 # as Stata's sort: "" first,
        cols = Vector{Vector{Float64}}()  # numeric missing last, text in
        for b in by                       # code-point (byte) order
            k, miss, _, _, isstr = _column(_getcol(t, b)[rows], fmt,
                                           identity; need_text = false)
            c = fill(4.0, length(rows))
            c[miss] .= isstr ? 3.0 : 5.0
            append!(cols, [c, Float64.(k)])
        end
        return cols
    end
    function stable(cols, o)              # least significant key first
        for key in reverse(cols)
            o = o[sortperm(key[o]; alg = MergeSort)]
        end
        return o
    end
    base = collect(1:n)                   # all rows sorted by `by`
    isempty(by) || n < 2 || (base = base[stable(bykeys(base), base)])
    idx = findall(sel[base])              # selected, in that order
    length(idx) < 2 && return base
    rows = base[idx]
    m = length(idx)
    cols = bykeys(rows)                   # primary key first
    for (name, desc) in spec
        k, miss, text, nums, isstr = _column(_getcol(t, name)[rows], fmt,
                                             collate; need_text =
                                             !(isempty(fw) && isempty(lw)))
        c = fill(4.0, m)
        c[miss] .= mfirst && !ignorem ? 0.0 : ignorem ? (isstr ? 3.0 : 5.0) :
                   8.0
        r = zeros(m)
        if !(isempty(fw) && isempty(lw))
            ignorem || (text[miss] .= ".")  # as Stata: missing reads "."
            m1 = isempty(fw) ? zeros(Int, m) :
                 _match(text, nums, fw, fm, ignorecase)
            m2 = isempty(lw) ? zeros(Int, m) :
                 _match(text, nums, lw, lm, ignorecase)
            m2[m1 .> 0] .= 0
            c[m1 .> 0] .= 2.0
            r[m1 .> 0] .= m1[m1 .> 0]
            c[m2 .> 0] .= 6.0
            r[m2 .> 0] .= length(lw) .- m2[m2 .> 0] .+ 1
        end
        desc && (c = _z.(-c); r = _z.(-r); k = _z.(-k))
        append!(cols, [c, r, k])
    end
    o = stable(cols, collect(1:m))
    p = copy(base)
    p[idx] = rows[o]
    return p
end

"""
    usort(t, keys; by, subset, first, last, first_mode, last_mode,
          ignorecase, mfirst, mlast, ignorem, locale, fmt, collate)

Sort the table `t` (a NamedTuple of vectors, a Dict of vectors or a
DataFrame) like Stata's usort 2.0.0 and return a sorted copy of the same
kind. The sort is stable; numbers are compared as numbers and text by a
collation (an approximation of the Unicode root collation, or `collate`).

# Arguments
- `keys`: column names, each with an optional attached `+` (ascending,
  default) or `-` (descending), e.g. `"-mpg price"` or `["-mpg", "price"]`;
  `*` and `?` wildcards are expanded; duplicates and `by` columns are
  skipped; a detached sign (`"- mpg"`) is an error.
- `by`: group columns. The groups are put in ascending order first (text
  by code point, as Stata's `sort`), and the rows are sorted within them.
- `subset`: a `Bool` vector (one value per row; `missing` counts as
  `false`), a range or row positions (positions outside `1:n` are
  ignored); only these rows are sorted, among their own positions. An
  empty subset sorts nothing.
- `first`, `last`: words whose rows come first (in the order of the words)
  or last (the first word very last). In one string, words are separated
  by blanks, a word with blanks is put in double quotes, and the string
  may end in `", pos"`, `", rpos"` or `", regex"` as in Stata; a vector
  gives one word per element. Numbers are matched as text (see `fmt`) and,
  with exact words, as numbers. An empty word matches nothing.
- `first_mode`, `last_mode`: `"exact"` (default), `"pos"` (substring),
  `"rpos"` (substring searched from the right) or `"regex"`.
- `ignorecase`: match the words regardless of case.
- `mfirst`, `mlast`, `ignorem`: missing values (`missing`, `nothing`,
  `NaN`, `""`) first, last (default) or as ordinary values (`""` before all
  text, numbers missing last); words match a missing value as `"."` unless
  `ignorem=true`.
- `locale`: the name of a locale; it needs `collate`.
- `fmt`: printf format of numbers matched as text (default `"%.15g"`;
  Stata: `%21.0g`).
- `collate`: a function returning a sort key for a string (e.g. from an
  ICU binding), used instead of the approximation.

Invalid calls throw a [`UsortError`](@ref) before anything is sorted.

# Examples
```julia
cars = (make = ["AMC Concord", "Buick Opel", "Linc. Mark V", "VW Diesel"],
        mpg = [22, 26, 12, 41], rep78 = [3, missing, 3, 5],
        foreign = ["Domestic", "Domestic", "Domestic", "Foreign"])
usort(cars, "rep78"; mfirst = true)            # missing values first
usort(cars, "-mpg")                            # descending
usort(cars, "make"; by = "foreign", first = "VW, pos")
usort(cars, "make"; first = "^linc, regex", ignorecase = true)
usort(cars, "mpg"; subset = cars.foreign .== "Domestic")
```
"""
function usort(t, keys; kwargs...)
    p = usortperm(t, keys; kwargs...)
    t isa NamedTuple && return map(c -> c[p], t)
    t isa AbstractDict && return typeof(t)(k => v[p] for (k, v) in t)
    return t[p, :]
end

end # module
