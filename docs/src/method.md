# How usort Works

## Order of the Values

- The sort is **stable**: rows with equal keys keep their original order.
- **Numbers** are compared as numbers, so that `-10 < -5 < -0.5 < 2`.
- **Text** is compared by a collation: letters first, then accents, then case, so that `čaj` comes before `Cesta`. By default, an approximation of the Unicode root collation is used; for the rules of a locale (e.g. Czech, where `čaj` follows `Cesta`), pass a `collate` function.
- **Missing values** (`missing`, `nothing`, `NaN` and the empty string `""`) come **last** by default, or **first** with `mfirst = true`. With `ignorem = true` they are sorted as ordinary values: `""` before all other text, `missing` after all numbers.
- A **descending key** (`-name`) reverses the whole order of that key, missing values and words included: `"-x"` puts the missing values first, like Stata's `gsort -x, mfirst`.

## Words That Come First or Last

- `first` lists words whose rows come **first**, in the order of the words; `last` lists words whose rows come **last**, the first word very last. Within the rows of one word, and among the other rows, the values are sorted as usual.
- A word matches the **text** of a value: **exactly** (default), as a **substring** (`pos`, searched from the left, or `rpos`, from the right) or as a **regular expression** (`regex`, PCRE syntax). The mode is given with `first_mode`/`last_mode` or, as in Stata, at the end of the string: `first = "VW, pos"`.
- `ignorecase = true` matches the words regardless of case.
- In one string, words are separated by blanks, and a word with blanks is written in double quotes (`first = "\"VW Golf\" Audi"`); a vector gives one word per element. Apostrophes and backslashes are kept (`O'Brien`, `\d+`). An empty word (`""`) matches nothing.
- **Numbers** are matched as text, formatted with `fmt` (default `"%.15g"`), and, with an exact word, as numbers too (`first = "3"` matches `3.0`).
- A **missing value** reads `"."` for the words, as in Stata (`first = "., pos"` moves the missing values first), unless `ignorem = true`.

## Selected Rows and Groups

- `subset` (a `Bool` vector with one value per row, a range or row positions) sorts **only the selected rows, among their own positions**; the other rows do not move. `missing` in a vector counts as `false`, positions outside `1:n` are ignored, and an empty subset sorts nothing.
- `by` sorts the rows **within groups**. The groups themselves are put in ascending order first, text by code point (byte order) as Stata's `sort` does. With both `by` and `subset`, all rows are put in group order and the selected rows are sorted within their groups.

## Keys

- `keys` is one string or a vector of column names, each with an optional attached `+` (ascending, default) or `-` (descending): `"-mpg price"`.
- `*` and `?` wildcards are expanded (`"p*"`); repeated columns and the `by` columns are skipped.
- A sign followed by a blank (`"- mpg"`) is an error, as in Stata.

The order is computed from three numeric keys per column: a class (missing first, words that come first, ordinary values, words that come last, missing last), the rank of the word, and the value itself (numbers) or its rank in the collation order (text). For a descending column the three keys are negated. The keys and the original position are then sorted together, which makes the sort stable.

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
