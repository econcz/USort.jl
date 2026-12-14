# USort.jl — Stable, Locale-Aware Sorting of Tables

[![CI](https://github.com/econcz/USort.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/econcz/USort.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/econcz/USort.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/econcz/USort.jl)
[![Docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://econcz.github.io/USort.jl/dev/)

**USort.jl** sorts tables by one or more columns while preserving the original order of ties. You can choose where missing values go, give particular words priority, supply a locale-specific sort key, or sort only selected rows.

## Installation

In Julia 1.10 or later:

```julia
using Pkg
Pkg.add("USort")
```

## Example

Sort by fuel economy (highest first), then by make (alphabetically):

```julia
using USort

cars = (make = ["VW Golf", "Audi", "AMC", "VW Polo"], mpg = [30, 25, 18, 30])
usort(cars, "-mpg make").make  # ["VW Golf", "VW Polo", "Audi", "AMC"]
```

## Documentation

[Manual](https://econcz.github.io/USort.jl/dev/) · [Examples](https://econcz.github.io/USort.jl/dev/examples/) · [User reference](https://econcz.github.io/USort.jl/dev/reference/) · [API](https://econcz.github.io/USort.jl/dev/api/) · [Citation and license](https://econcz.github.io/USort.jl/dev/citing/)
