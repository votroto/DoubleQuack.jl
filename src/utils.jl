using Printf

function max_incentive(values::NTuple{N,F}, best::NTuple{N,F}) where {N,F}
    incentive_max = typemin(F)
    for i in eachindex(values)
        incentive_i = best[i] - values[i]
        if incentive_i > incentive_max
            incentive_max = incentive_i
        end
    end
    incentive_max
end

function stop_reached_nash_or_iters(actions, mixed, values, best, iter; max_iters, eps)
    iter >= max_iters || max_incentive(values, best) <= eps
end

function unilateral_payoffs_continuous(
    payoffs::NTuple{N,Function},
    actions::NTuple{N, AbstractVector},
    weights::NTuple{N}
) where {N}
    function deviation(i, x)
        weval(w, a) = prod(w) * payoffs[i](a...)
        part_weights = ntuple(j -> (j == i) ? [1] : weights[j], N)
        part_actions = ntuple(j -> (j == i) ? [x] : actions[j], N)
        prod_actions = Iterators.product(part_actions...)
        prod_weights = Iterators.product(part_weights...)
        mapreduce(weval, +, prod_weights, prod_actions)
    end

    ntuple(i -> x -> deviation(i, x), N)
end

"""
Tries to avoid adding strategies closer than `delta`,
while keeping the last BR at the end
"""
function update_smear_strategies(xs::Vector{NTuple{N, F}}, y; delta=1e-6) where {N,F}
    ys = NTuple{N, F}[]
    for x in xs
        cont = false
        for i in 1:N
            cont |= !isapprox(x[i], y[i]; rtol=delta)
        end
        if cont
            push!(ys, x)
        end
    end
    push!(ys, y)

    ys
end

function clean_print_strategy(pures::Vector{<:NTuple{N}}, probs) where N
    function centeri(j)
        total = sum(probs[i] * pures[i][j] for i in eachindex(probs))
        round(total; digits=3)
    end

    println("Centered at ", ntuple(centeri, N), ":")

    perm = sortperm(probs; rev=true)

    for i in perm
        if probs[i] < 5e-4
            break
        end

        @printf "%10.1f%% %s\n" probs[i]*100 round.(pures[i], digits=3)
    end
end

function clean_print_ne((actions, mixed, _, _))
    N = length(actions)
    for i in 1:N
        print("Player $i - ")
        clean_print_strategy(actions[i], mixed[i])
    end
end
