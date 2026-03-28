using ProgressMeter
using UnicodePlots

include("../src/DoubleQuack.jl")

"""
Two-player zero-sum polynomial game 6.1 (iii) from Nie et al. 2021
with a saddle point at:
    x∗ = (0.2500, 0.2500, 0.2500, 0.2500),
    y∗ = ei
"""
function ex_nie21_6_1_iii()
    g = DoubleQuack.@game (x{4}, y{4}) begin
        -(sum(x[i]^2 * y[i]^2 for i in 1:4, j in 1:4) - sum(x[i] * x[j] + y[i] * y[j] for i in 1:4, j in 1:4 if i != j))
    end
    DoubleQuack.@strategy_set g (x, y) as v in begin
        v .>= 0
        sum(v) == 1
    end

    g
end


"""
A custom stopping criterion which saves the deviation incentives of all players
and stops if they are all <= eps. It also shows the solution progress using
an interactive ProgressMeter.
"""
function track_incentives(incs::Vector{NTuple{N,F}}, bar; eps) where {N,F}
    function stop(actions, mixed, values::NTuple{N,F}, best::NTuple{N,F}, iter)
        current_incentives = ntuple(i -> best[i] - values[i], N)
        current_eps = maximum(current_incentives)
        push!(incs, current_incentives)
        update!(bar, current_eps)

        return current_eps <= eps
    end

    stop
end

"""
Decorates the default strategy-set update rule by saves the best responses from
each iteration, then delegates back to the default update rule.
"""
function track_responses(saved_responses_per_player)
    default_update = DoubleQuack.default_update(delta=1e-6)

    function inner(actions, responses)
        push!.(saved_responses_per_player, responses)
        return default_update(actions, responses)
    end

    inner
end

eps = 1e-4
bar = ProgressThresh(eps; desc="Computing an ϵ-NE:")
g = ex_nie21_6_1_iii()

incentives = NTuple{length(g.dimensions),Float64}[]
responsess = NTuple{g.dimensions[1],Float64}[], NTuple{g.dimensions[2],Float64}[]

results = DoubleQuack.custom_solve(g;
    stop=track_incentives(incentives, bar; eps),
    update=track_responses(responsess))


print("\n --------- Found an ϵ-NE with ϵ=$eps --------- \n\n")
DoubleQuack.clean_print_ne(results)
println()

plt = lineplot(eachindex(incentives), [max(i[1], 0) for i in incentives], name="P1", title="Deviation Incentives", xlabel="Iteration", yscale=:log10)
lineplot!(plt, [max(i[2], 0) for i in incentives], color=:red, name="P2")
display(plt)

print("\n ---------- Best-Response Sequences ----------- \n\n")

for p in eachindex(g.dimensions)
    println("Player $p tried the following best-responses:")
    for i in eachindex(responsess[p])
        println("$i:\t$(round.(responsess[p][i]; digits=4))")
    end
end