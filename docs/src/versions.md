# Julia-Specific Differences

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
