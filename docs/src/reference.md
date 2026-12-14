# User Reference

```julia
usort(t, keys; kwargs...)                 # a sorted copy of t
usortperm(t, keys; by = nothing, subset = nothing, first = nothing,
          last = nothing, first_mode = "exact", last_mode = "exact",
          ignorecase = false, mfirst = false, mlast = false,
          ignorem = false, locale = nothing, fmt = "%.15g",
          collate = nothing) -> Vector{Int}
```

**Arguments**

- `t` : *NamedTuple, AbstractDict or DataFrame*<br>
  The table. Columns may hold numbers, `Bool`, strings, `missing` and `nothing`.
- `keys` : *String or vector*<br>
  Column names with an optional attached `+` or `-`; wildcards `*` and `?`.

**Keyword arguments**

- `by` : *String, Symbol or vector*<br>
  Group columns; the rows are sorted within the groups.
- `subset` : *Bool vector, range or positions*<br>
  Only these rows are sorted, among their own positions. A vector of `Bool` must have one value per row; `missing` counts as `false`. Positions outside `1:n` are ignored.
- `first`, `last` : *String or vector*<br>
  Words whose rows come first or last; a string may end in `", pos"`, `", rpos"` or `", regex"`.
- `first_mode`, `last_mode` : *`"exact"`, `"pos"`, `"rpos"` or `"regex"`*<br>
  How the words are matched (Stata's names `strpos`, `ustrpos`, `strrpos`, `ustrrpos`, `regexm` and `ustrregexm` are accepted too).
- `ignorecase` : *Bool*<br>
  Match the words regardless of case.
- `mfirst`, `mlast`, `ignorem` : *Bool*<br>
  Missing values first, last (default) or sorted as ordinary values (they are then not matched by the words).
- `locale` : *String*<br>
  The name of a locale; it needs `collate`.
- `fmt` : *String*<br>
  The printf format of numbers matched as text; default `"%.15g"`.
- `collate` : *Function*<br>
  A function that maps a string to a sort key (e.g. from an ICU binding), used instead of the approximation.

**Returns**

`usort` returns a table of the same kind as `t`; `usortperm` returns a `Vector{Int}`.
