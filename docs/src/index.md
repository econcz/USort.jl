# USort.jl — Stable, Locale-Aware Sorting of Tables

**USort.jl** is the Julia version of the Stata command `usort` 2.0.0. It sorts a table (a NamedTuple of vectors, a Dict of vectors or a DataFrame) **stably** (tied rows keep their original order), compares **numbers as numbers** and **text by a collation** (an approximation of the Unicode root collation, or the rules of a locale through a `collate` function), places **missing values** first, last or among the ordinary values, moves rows that match **words** (exactly, as a substring or as a regular expression) to the **top** or the **bottom** of a key, and sorts a **subset of rows in place** while the other rows stay where they are. It reproduces the results of Stata's `usort` row for row and needs only the standard library.

The command is described in the help file of Stata's `usort` (Bolotov, 2024), see [Bibliography](citing.md#Bibliography). USort.jl shares its rules with the Stata command and with the [other versions](versions.md#Other-Versions) for Python, R and MATLAB/Octave; the [Julia-specific differences](versions.md) are listed in the manual. Changes between versions are listed in [CHANGELOG.md](https://github.com/econcz/USort.jl/blob/main/CHANGELOG.md).

## Installation

```julia
using Pkg
Pkg.add("USort")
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

See the [worked examples](examples.md), [user reference](reference.md) and [API](api.md).
