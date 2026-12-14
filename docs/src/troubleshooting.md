# Warnings and Troubleshooting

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
