using EconStats
using Test

@testset "EconStats.jl" begin
    v = [1.0, 2.0, 3.0, 4.0]
    w = [1.0, 1.0, 1.0, 1.0]       # uniform weights → standard formulas

    @testset "weighted_var" begin
        @test weighted_var(v, w) ≈ 1.25             # population variance of [1,2,3,4]
        @test weighted_var(v, [2.0, 1.0, 1.0, 2.0]) ≈ weighted_var(v, [2.0, 1.0, 1.0, 2.0])

        # skipmissing: missing entry ignored
        vm = [1.0, missing, 3.0, 4.0]
        wm = [1.0, 1.0, 1.0, 1.0]
        @test weighted_var(vm, wm; skipmissing=true) ≈ weighted_var([1.0, 3.0, 4.0], [1.0, 1.0, 1.0])

        @test ismissing(weighted_var(Float64[], Float64[]))  # empty → missing
    end

    @testset "weighted_cv" begin
        @test weighted_cv(v, w) ≈ sqrt(1.25) / 2.5  # std/mean
        @test weighted_cv([2.0, 2.0, 2.0], [1.0, 1.0, 1.0]) ≈ 0.0  # zero variance

        # skipmissing
        vm = [missing, 2.0, 3.0, 4.0]
        wm = [1.0, 1.0, 1.0, 1.0]
        @test weighted_cv(vm, wm; skipmissing=true) ≈ weighted_cv([2.0, 3.0, 4.0], [1.0, 1.0, 1.0])

        @test ismissing(weighted_cv(Float64[], Float64[]))  # empty → missing
    end

    @testset "weighted_mode" begin
        @test weighted_mode([1, 2, 2, 3], [1.0, 1.0, 2.0, 1.0]) == 2
        @test weighted_mode([1, 2, 1, 2], [1.0, 2.0, 2.0, 1.0]) == 1  # tie → first appearance
        @test weighted_mode(["a", "b", "b"], [1.0, 1.0, 2.0]) == "b"

        vm = [1.0, missing, 2.0, 2.0]
        wm = [1.0, 1.0, 1.0, 2.0]
        @test weighted_mode(vm, wm; skipmissing=true) == 2.0
        @test weighted_mode(vm, wm; missing_as_zeros=true) == 2.0

        vsm = Union{Missing, String}["a", missing, "b", "b"]
        wsm = [1.0, 1.0, 1.0, 2.0]
        @test weighted_mode(vsm, wsm; skipmissing=true) == "b"

        @test ismissing(weighted_mode(Float64[], Float64[]))  # empty → missing
    end
end
