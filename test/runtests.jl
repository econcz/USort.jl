using Test
using USort

eqm(a, b) = length(a) == length(b) &&
            all(x -> isequal(x[1], x[2]), zip(a, b))

@testset "USort" begin
    @testset "numbers" begin
        d = (x = [-5, -10, 3, -0.5, NaN, 100, 1e20, -100.25, 2, 9e19],)
        @test eqm(usort(d, "x").x,
                  [-100.25, -10, -5, -0.5, 2, 3, 100, 9e19, 1e20, NaN])
        @test eqm(usort(d, "-x").x[1:3], [NaN, 1e20, 9e19])
        @test isnan(usort(d, "x"; mfirst = true).x[1])
        @test isnan(usort(d, "-x"; mfirst = true).x[end])
        m = (x = [2, missing, 1],)
        @test eqm(usort(m, "x").x, [1, 2, missing])
    end
    @testset "stable and several keys" begin
        d = (g = [i % 3 for i in 0:299], id = collect(0:299))
        s = usort(d, "g")
        for g in 0:2
            @test issorted(s.id[s.g .== g])
        end
        s = usort(d, "-g")
        @test s.g[1] == 2 && issorted(s.id[s.g .== 2])
        d = (a = [1, 1, 2, 2], b = [1, 2, 1, 2])
        @test usortperm(d, "-a b") == [3, 4, 1, 2]
        @test usortperm(d, ["a", "-b"]) == [2, 1, 4, 3]
    end
    @testset "strings" begin
        w = ["Zebra", "čaj", "Hrad", "Ångström", "Chata", "Cesta", ""]
        d = (s = w,)
        @test usort(d, "s").s == w[[4, 2, 6, 5, 3, 1, 7]]
        @test usort(d, "-s").s[1:2] == ["", "Zebra"]
        @test usort((s = ["b", "a", "C"],), "s"; collate = identity).s ==
              ["C", "a", "b"]
        @test_throws UsortError usort(d, "s"; locale = "cs_CZ")
    end
    @testset "words" begin
        d = (make = ["VW Rabbit", "Audi 5000", "AMC Pacer", "VW Dasher",
                     "Lincoln Mark", "Buick Opel", "Mercury Zephyr",
                     missing],)
        s = usort(d, "make"; first = "VW, pos").make
        @test s[1:2] == ["VW Dasher", "VW Rabbit"] && ismissing(s[end])
        s = usort(d, "make"; last = ["Audi 5000", "AMC Pacer"]).make
        @test eqm(s[6:8], ["AMC Pacer", "Audi 5000", missing])
        s = usort(d, "make"; first = "^(merc|linc), regex",
                  ignorecase = true).make
        @test s[1:2] == ["Lincoln Mark", "Mercury Zephyr"]
        s = usort(d, "-make"; first = "VW, pos").make
        @test ismissing(s[1]) && s[7:8] == ["VW Rabbit", "VW Dasher"]
        x = (x = [1, 2, 3, NaN, 4],)
        @test eqm(usort(x, "x"; first = [3], last = [1]).x,
                  [3, 2, 4, 1, NaN])
        @test_throws UsortError usort(x, "x"; first = "(, regex")
    end
    @testset "subset and by" begin
        d = (x = [5, 4, 3, 2, 1, 0],)
        @test usort(d, "x"; subset = in([5, 3, 1]).(d.x)).x ==
              [1, 4, 3, 2, 5, 0]
        @test usort(d, "x"; subset = 1:3).x == [3, 4, 5, 2, 1, 0]
        d = (g = [2, 1, 2, 1], x = [1, 2, 3, 4])
        s = usort(d, "-x"; by = "g")
        @test collect(zip(s.g, s.x)) == [(1, 4), (1, 2), (2, 3), (2, 1)]
        @test usort(d, "g x"; by = "g").x == [2, 4, 1, 3]
        dd = Dict("g" => [2, 1], "x" => [1, 2])
        @test usort(dd, "g")["x"] == [2, 1]
    end
    @testset "errors and edge cases" begin
        d = (x = [2, 1],)
        @test_throws UsortError usort(d, "x"; mfirst = true, mlast = true)
        @test_throws UsortError usort(d, "x"; first = "a",
                                      first_mode = "fuzzy")
        for k in ("- x", "nosuch", "+")
            @test_throws UsortError usort(d, k)
        end
        @test d.x == [2, 1]
        d = (f1 = [2, 1, 1], f2 = [0, 1, 0])
        @test usortperm(d, "f*") == [3, 2, 1]
        @test usortperm((f1 = Int[],), "f1") == Int[]
    end
end
