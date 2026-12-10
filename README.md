# USort.jl 2.0.0

The Julia version of the Stata command `usort` 2.0.0. It works on a NamedTuple of vectors, a Dict of vectors, or a DataFrame, and needs only the standard library.

```julia
using USort
d = (make = ["VW Golf", "Audi", "AMC", missing, "VW Polo"],
     mpg = [30, 25, 18, 22, 30])
usort(d, "-mpg make")
usort(d, "make"; first = "VW, pos")
usort(d, "make"; subset = d.mpg .> 20)
p = usortperm(d, "make")                  # the permutation only
```

The rules are the same in every version:

- **Stable:** tied rows keep their original order.
- **Values:** numbers are compared as numbers, and text by the collation rules of a locale.
- **Missing values** (and empty strings) come last. `mfirst` puts them first, and `ignorem` sorts them as ordinary values.
- **`first` / `last`:** words whose rows come first (in the order of the words) or last (the first word very last). A word matches exactly, as a substring (`pos`/`rpos`) or as a regular expression (`regex`), optionally regardless of case. Numbers are matched as text and as numbers; categories/factors are matched by their labels.
- **Descending keys** (`-name`) reverse the whole order of that key, missing values and words included.
- **`subset`:** only the selected rows are sorted, among their own positions; the other rows do not move.
- **`by`:** the rows are sorted within groups.
- **Invalid calls** (`mfirst` with `mlast`, a detached sign, an unknown column, a bad regular expression) raise an error, and the data are not changed.

Text is compared by an approximation of the Unicode root collation (letters first, then accents, then case). For the rules of a locale, pass `collate` (a function that returns sort keys, e.g. from ICU.jl).
