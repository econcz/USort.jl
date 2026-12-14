# Examples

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

## 1. Missing Values First

```julia
s = usort(cars, "rep78"; mfirst = true)
collect(zip(s.make, s.rep78))[1:4]
```

```
("Buick Opel", missing), ("Olds Starfire", 1), ("Pont. Sunbird", 2),
("AMC Concord", 3)
```

## 2. Several Descending Keys

```julia
s = usort(cars, "-mpg -price")
collect(zip(s.make, s.mpg, s.price))[1:4]
```

```
("VW Diesel", 41, 5397), ("Datsun 210", 35, 4589), ("Subaru", 35, 3798),
("Buick Opel", 26, 4453)
```

`usortperm(cars, "-mpg -price")[1:4]` returns `[13, 11, 12, 2]`.

## 3. Sorting a Subset of Rows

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

## 4. Groups and a Substring That Comes First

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

## 5. Numbers That Come First and Last

Repair record 3 comes first and 1 last; the missing value stays last.

```julia
s = usort(cars, "rep78"; first = "3", last = "1")
s.rep78
```

```
3, 3, 3, 3, 3, 2, 4, 4, 5, 5, 5, 5, 1, missing
```

The makes are AMC Concord, Cad. Deville, Linc. Mark V, Linc. Versailles, Merc. Zephyr (3), Pont. Sunbird (2), Merc. Bobcat, VW Rabbit (4), Audi 5000, Datsun 210, Subaru, VW Diesel (5), Olds Starfire (1) and Buick Opel (missing).

## 6. Labels That Come First

Stata matches a value-labeled variable by its labels; in Julia, the labels are a text column.

```julia
usort(cars, "foreign"; first = "Foreign").make[1:3]
```

```
"Audi 5000", "Datsun 210", "Subaru"
```

## 7. A Regular Expression Regardless of Case

```julia
usort(cars, "make"; first = "^(linc|merc), regex",
      ignorecase = true).make[1:5]
```

```
"Linc. Mark V", "Linc. Versailles", "Merc. Bobcat", "Merc. Zephyr",
"AMC Concord"
```

## 8. Sorting a Range of Rows

The first ten rows are sorted by price (Stata: `usort price in 1/10`); rows 11–14 do not move.

```julia
usort(cars, "price"; subset = 1:10).price
```

```
3291, 3829, 4099, 4172, 4195, 4453, 9690, 11385, 13466, 13594,
4589, 3798, 5397, 4697
```

## 9. Locales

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

## 10. Missing Values and Descending Order

```julia
x = (x = [3, missing, -1, 2],)
usort(x, "x").x                    # [-1, 2, 3, missing]
usort(x, "x"; mfirst = true).x     # [missing, -1, 2, 3]
usort(x, "-x").x                   # [missing, 3, 2, -1]
```
