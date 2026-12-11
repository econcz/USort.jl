# USort.jl — Stable, Locale-Aware Sorting of Tables

**USort.jl** is the Julia version of the Stata command `usort` 2.0.0. It sorts a table (a NamedTuple of vectors, a Dict of vectors or a DataFrame) **stably** (tied rows keep their original order), compares **numbers as numbers** and **text by a collation** (an approximation of the Unicode root collation, or the rules of a locale through a `collate` function), places **missing values** first, last or among the ordinary values, moves rows that match **words** (exactly, as a substring or as a regular expression) to the **top** or the **bottom** of a key, and sorts a **subset of rows in place** while the other rows stay where they are. It reproduces the results of Stata's `usort` row for row and needs only the standard library.

The command is described in the help file of Stata's `usort` (Bolotov, 2024), see [Bibliography](#bibliography). USort.jl shares its rules with the Stata command and with the [other versions](#other-versions) for Python, R and MATLAB/Octave; the [Julia-specific differences](#julia-specific-differences) are listed below. Changes between versions are listed in [CHANGELOG.md](CHANGELOG.md).

## Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [How usort Works](#how-usort-works): [Order of the Values](#order-of-the-values), [Words That Come First or Last](#words-that-come-first-or-last), [Selected Rows and Groups](#selected-rows-and-groups), [Keys](#keys)
- [Examples](#examples):
  [1. Missing Values First](#1-missing-values-first),
  [2. Several Descending Keys](#2-several-descending-keys),
  [3. Sorting a Subset of Rows](#3-sorting-a-subset-of-rows),
  [4. Groups and a Substring That Comes First](#4-groups-and-a-substring-that-comes-first),
  [5. Numbers That Come First and Last](#5-numbers-that-come-first-and-last),
  [6. Labels That Come First](#6-labels-that-come-first),
  [7. A Regular Expression Regardless of Case](#7-a-regular-expression-regardless-of-case),
  [8. Sorting a Range of Rows](#8-sorting-a-range-of-rows),
  [9. Locales](#9-locales),
  [10. Missing Values and Descending Order](#10-missing-values-and-descending-order)
- [User Reference](#user-reference)
- [Warnings and Troubleshooting](#warnings-and-troubleshooting)
- [Limitations](#limitations)
- [Speed](#speed)
- [Julia-Specific Differences](#julia-specific-differences)
- [Other Versions](#other-versions)
- [Citing](#citing)
- [Acknowledgements](#acknowledgements)
- [Bibliography](#bibliography)
- [License](#license)

## Installation

```julia
using Pkg
Pkg.add(url = "https://github.com/econcz/USort.jl")
```

The package requires Julia ≥ 1.10 and depends only on the standard libraries Printf and Unicode. It works on any table whose columns are reachable by name: a NamedTuple of vectors, a Dict of vectors (with `String` or `Symbol` keys) or a DataFrame. The tests run with `Pkg.test("USort")`.

## Quick Start

```julia
using USort

d = (make = ["VW Golf", "Audi", "AMC", missing, "VW Polo"],
     mpg = [30, 25, 18, 22, 30])

usort(d, "-mpg make")                    # mpg descending, then make
usort(d, "make"; first = "VW, pos")      # makes that contain VW first
usort(d, "make"; subset = d.mpg .> 20)   # only these rows move
usortperm(d, "-mpg make")                # the positions only
```

`usort` returns a sorted copy of the table, of the same kind. `usortperm` returns the row positions `p` such that the table indexed by `p` is sorted.

## How usort Works

### Order of the Values

- The sort is **stable**: rows with equal keys keep their original order.
- **Numbers** are compared as numbers, so that `-10 < -5 < -0.5 < 2`.
- **Text** is compared by a collation: letters first, then accents, then case, so that `čaj` comes before `Cesta`. By default, an approximation of the Unicode root collation is used; for the rules of a locale (e.g. Czech, where `čaj` follows `Cesta`), pass a `collate` function.
- **Missing values** (`missing`, `nothing`, `NaN` and the empty string `""`) come **last** by default, or **first** with `mfirst = true`. With `ignorem = true` they are sorted as ordinary values: `""` before all other text, `missing` after all numbers.
- A **descending key** (`-name`) reverses the whole order of that key, missing values and words included: `"-x"` puts the missing values first, like Stata's `gsort -x, mfirst`.

### Words That Come First or Last

- `first` lists words whose rows come **first**, in the order of the words; `last` lists words whose rows come **last**, the first word very last. Within the rows of one word, and among the other rows, the values are sorted as usual.
- A word matches the **text** of a value: **exactly** (default), as a **substring** (`pos`, searched from the left, or `rpos`, from the right) or as a **regular expression** (`regex`, PCRE syntax). The mode is given with `first_mode`/`last_mode` or, as in Stata, at the end of the string: `first = "VW, pos"`.
- `ignorecase = true` matches the words regardless of case.
- In one string, words are separated by blanks, and a word with blanks is written in double quotes (`first = "\"VW Golf\" Audi"`); a vector gives one word per element. Apostrophes and backslashes are kept (`O'Brien`, `\d+`). An empty word (`""`) matches nothing.
- **Numbers** are matched as text, formatted with `fmt` (default `"%.15g"`), and, with an exact word, as numbers too (`first = "3"` matches `3.0`).
- A **missing value** reads `"."` for the words, as in Stata (`first = "., pos"` moves the missing values first), unless `ignorem = true`.

### Selected Rows and Groups

- `subset` (a `Bool` vector with one value per row, a range or row positions) sorts **only the selected rows, among their own positions**; the other rows do not move. `missing` in a vector counts as `false`, positions outside `1:n` are ignored, and an empty subset sorts nothing.
- `by` sorts the rows **within groups**. The groups themselves are put in ascending order first, text by code point (byte order) as Stata's `sort` does. With both `by` and `subset`, all rows are put in group order and the selected rows are sorted within their groups.

### Keys

- `keys` is one string or a vector of column names, each with an optional attached `+` (ascending, default) or `-` (descending): `"-mpg price"`.
- `*` and `?` wildcards are expanded (`"p*"`); repeated columns and the `by` columns are skipped.
- A sign followed by a blank (`"- mpg"`) is an error, as in Stata.

The order is computed from three numeric keys per column: a class (missing first, words that come first, ordinary values, words that come last, missing last), the rank of the word, and the value itself (numbers) or its rank in the collation order (text). For a descending column the three keys are negated. The keys and the original position are then sorted together, which makes the sort stable.

## Examples

Each example below uses the 14 cars from Stata's `auto` data set and is self-contained; the output shown was produced by running it with USort.jl 2.0.0. The same examples are in the help file of Stata's `usort`.

```julia
using USort

cars = (
    make = ["AMC Concord", "Buick Opel", "Cad. Deville", "Linc. Mark V",
            "Linc. Versailles", "Merc. Bobcat", "Merc. Zephyr",
            "Olds Starfire", "Pont. Sunbird", "Audi 5000", "Datsun 210",
            "Subaru", "VW Diesel", "VW Rabbit"],
    mpg = [22, 26, 14, 12, 14, 22, 20, 24, 24, 17, 35, 35, 41, 25],
    price = [4099, 4453, 11385, 13594, 13466, 3829, 3291, 4195, 4172,
             9690, 4589, 3798, 5397, 4697],
    rep78 = [3, missing, 3, 3, 3, 4, 3, 1, 2, 5, 5, 5, 5, 4],
    foreign = [fill("Domestic", 9); fill("Foreign", 5)])
```

### 1. Missing Values First

```julia
s = usort(cars, "rep78"; mfirst = true)
collect(zip(s.make, s.rep78))[1:4]
```

```
("Buick Opel", missing), ("Olds Starfire", 1), ("Pont. Sunbird", 2),
("AMC Concord", 3)
```

### 2. Several Descending Keys

```julia
s = usort(cars, "-mpg -price")
collect(zip(s.make, s.mpg, s.price))[1:4]
```

```
("VW Diesel", 41, 5397), ("Datsun 210", 35, 4589), ("Subaru", 35, 3798),
("Buick Opel", 26, 4453)
```

`usortperm(cars, "-mpg -price")[1:4]` returns `[13, 11, 12, 2]`.

### 3. Sorting a Subset of Rows

Only the domestic cars are sorted; the foreign cars stay in rows 10–14.

```julia
usort(cars, "-mpg -price"; subset = cars.foreign .== "Domestic").make
```

```
"Buick Opel", "Olds Starfire", "Pont. Sunbird", "AMC Concord",
"Merc. Bobcat", "Merc. Zephyr", "Linc. Versailles", "Cad. Deville",
"Linc. Mark V", "Audi 5000", "Datsun 210", "Subaru", "VW Diesel",
"VW Rabbit"
```

### 4. Groups and a Substring That Comes First

Within each group, the makes that contain `VW` come first.

```julia
usort(cars, "make"; by = "foreign", first = "VW, pos").make
```

```
"AMC Concord", "Buick Opel", "Cad. Deville", "Linc. Mark V",
"Linc. Versailles", "Merc. Bobcat", "Merc. Zephyr", "Olds Starfire",
"Pont. Sunbird", "VW Diesel", "VW Rabbit", "Audi 5000", "Datsun 210",
"Subaru"
```

### 5. Numbers That Come First and Last

Repair record 3 comes first and 1 last; the missing value stays last.

```julia
s = usort(cars, "rep78"; first = "3", last = "1")
s.rep78
```

```
3, 3, 3, 3, 3, 2, 4, 4, 5, 5, 5, 5, 1, missing
```

The makes are AMC Concord, Cad. Deville, Linc. Mark V, Linc. Versailles, Merc. Zephyr (3), Pont. Sunbird (2), Merc. Bobcat, VW Rabbit (4), Audi 5000, Datsun 210, Subaru, VW Diesel (5), Olds Starfire (1) and Buick Opel (missing).

### 6. Labels That Come First

Stata matches a value-labeled variable by its labels; in Julia, the labels are a text column.

```julia
usort(cars, "foreign"; first = "Foreign").make[1:3]
```

```
"Audi 5000", "Datsun 210", "Subaru"
```

### 7. A Regular Expression Regardless of Case

```julia
usort(cars, "make"; first = "^(linc|merc), regex",
      ignorecase = true).make[1:5]
```

```
"Linc. Mark V", "Linc. Versailles", "Merc. Bobcat", "Merc. Zephyr",
"AMC Concord"
```

### 8. Sorting a Range of Rows

The first ten rows are sorted by price (Stata: `usort price in 1/10`); rows 11–14 do not move.

```julia
usort(cars, "price"; subset = 1:10).price
```

```
3291, 3829, 4099, 4172, 4195, 4453, 9690, 11385, 13466, 13594,
4589, 3798, 5397, 4697
```

### 9. Locales

Without `collate`, the approximation of the root collation gives the English order:

```julia
w = (w = ["Zebra", "čaj", "Hrad", "Ångström", "Chata", "Cesta"],)
usort(w, "w").w
```

```
"Ångström", "čaj", "Cesta", "Chata", "Hrad", "Zebra"
```

The ICU rules of a locale (Stata's `locale()`) need a `collate` function that returns a sort key for each string, e.g. from an ICU binding: `usort(w, "w"; locale = "cs_CZ", collate = f)`. With ICU, the orders are

```
en_US: Ångström čaj Cesta Chata Hrad Zebra
cs_CZ: Ångström Cesta čaj Hrad Chata Zebra
sv_SE: čaj Cesta Chata Hrad Zebra Ångström
```

In Czech, `č` follows `c` and `ch` follows `h`; in Swedish, `Å` follows `z`.

### 10. Missing Values and Descending Order

```julia
x = (x = [3, missing, -1, 2],)
usort(x, "x").x                    # [-1, 2, 3, missing]
usort(x, "x"; mfirst = true).x     # [missing, -1, 2, 3]
usort(x, "-x").x                   # [missing, 3, 2, -1]
```

## User Reference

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

## Warnings and Troubleshooting

Invalid calls throw a `UsortError` before anything is sorted, so the data are never changed:

```julia
julia> usort(cars, "- mpg")
ERROR: UsortError: a sign must be attached to a name: '-'
```

The messages are:

- `mfirst and mlast may not be combined`;
- `a sign must be attached to a name: '-'` and `variable y not found`;
- `first: mode must be exact, pos, rpos or regex` and `first: invalid regular expression '('`;
- `locale rules need collate= (e.g. a key function from ICU.jl)`;
- `invalid format '...'` and `subset must have one value per row`.

| Symptom | Cause | What to do |
|---|---|---|
| Text order differs from Stata | the approximation of the root collation is used | pass `collate` with ICU sort keys |
| `first = "0.5, pos"` matches other rows than in Stata | Stata formats numbers with `%21.0g` (`.5`), USort.jl with `%.15g` (`0.5`) | pass `fmt` or match exactly |
| A word with blanks does not match | words in one string are split at blanks | put it in double quotes or pass a vector |

## Limitations

- **Without `collate`**, text is ordered by an approximation of the Unicode root collation: letters without accents and case first, then accents, then case (lowercase first). It agrees with ICU for ordinary letters and accented Latin letters, but the relative order of ASCII punctuation (`\`, `'`, `-`, `.`, `_`) and of some letters (`Ø`, `Æ`, `ł`) may differ.
- There is one kind of missing value; Stata's `.a`–`.z` have no equivalent.
- Categorical columns are not read by their labels; pass the labels as a text column.
- The sort is done in memory; `usort` returns a copy and there is no "sorted by" flag.

## Speed

Seconds for one million rows (best of three; Apple M5 Max, Julia 1.13). `x` is a number with 1% missing values, `s` a random eight-letter string, `g` a group number 0–99.

| Case | `sortperm` | USort.jl 2.0.0 | Stata `sort`/`gsort` | Stata `usort` 2.0.0 |
|---|---:|---:|---:|---:|
| `x` ascending | 0.032 | 0.120 | 0.180 | 0.186 |
| `x` descending | | 0.095 | 0.379 | 0.275 |
| `s` ascending | 0.237 | 1.409 | 0.168 | 0.517 |
| `s` descending | | 1.309 | 0.306 | 0.656 |
| `g` ascending, `x` descending | | 0.175 | 0.442 | 0.317 |
| `x` by `g` | | 0.223 | | 0.338 |
| `x` for half of the rows | | 0.050 | | 0.528 |
| `s` with `first = "a, pos"` | | 1.272 | | 0.720 |

Numbers are sorted faster than by Stata. Text is slower than `sortperm`, which compares code points, because each distinct string gets a collation key.

## Julia-Specific Differences

- Positions in `subset` are 1-based; positions outside `1:n` are ignored (Python counts negative positions from the end).
- `fmt` defaults to `"%.15g"` (Stata: `%21.0g`), so `0.5` reads `0.5` rather than `.5`.
- Locale rules need a `collate` function; there is no ICU in the standard library.
- Regular expressions use the PCRE syntax of Julia's `Regex`.

## Other Versions

The same command, with the same rules and the same examples, exists for:

- **Stata**: [usort](https://github.com/econcz/stata-usort) 2.0.0 (SSC: `ssc install usort`);
- **Python**: [pyusort](https://github.com/econcz/pyusort) (pandas);
- **R**: [rusort](https://github.com/econcz/rusort) (data frames, ICU through stringi);
- **MATLAB and GNU Octave**: [musort](https://github.com/econcz/musort) (tables and structures).

## Citing

If you use usort in your work, please cite

> Bolotov, I. (2024). USORT: Stata module to perform locale-based ascending and descending sort that supports conditional statements, observation ranges, and user-defined handling of substrings and missing values. Statistical Software Components S459385, Boston College Department of Economics. https://ideas.repec.org/c/boc/bocode/s459385.html

and the version of the package you used (`pkgversion(USort)`):

USort.jl, version 2.0.0: Stable, locale-aware sorting of tables [Julia package]. [https://github.com/econcz/USort.jl](https://github.com/econcz/USort.jl)

```bibtex
@software{usortjl,
  author  = {Bolotov, Ilya},
  title   = {USort.jl: Stable, Locale-Aware Sorting of Tables},
  version = {2.0.0},
  url     = {https://github.com/econcz/USort.jl}
}
```

## Acknowledgements

The preparation of version 2.0.0 — code, tests and documentation — was assisted by Claude (Anthropic), an AI assistant.

## Bibliography

- Bolotov, I. (2024). USORT: Stata module to perform locale-based ascending and descending sort. Statistical Software Components S459385, Boston College Department of Economics.
- Unicode Consortium. *Unicode Technical Standard #10: Unicode Collation Algorithm*. https://www.unicode.org/reports/tr10/

## License

MIT License — see the [LICENSE](LICENSE) file.
