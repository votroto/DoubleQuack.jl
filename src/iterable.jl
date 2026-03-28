default_update(; delta) = (actions, responses) -> update_smear_strategies.(actions, responses; delta)
default_stop(; max_iters, eps) = (dat...) -> stop_reached_nash_or_iters(dat...; max_iters, eps)

function custom_solve(
    g::Game{N};
    update::Function=default_update(delta=1e-6),
    stop::Function=default_stop(max_iters=100, eps=1e-4),
    start::NTuple{N}=feasible_init(g.set_nneg, g.set_null, g.dimensions),
) where {N}
    actions = start
    iter = 1
    while true
        values, mixed = equilibrium(g.utilities, actions)
        best, responses = oracle(g.utilities, g.set_nneg, g.set_null, actions, mixed)
        extended = update(actions, responses)

        if stop(actions, mixed, values, best, iter)
            return actions, mixed, values, best, iter
        end

        iter += 1
        actions = extended
    end
end

function solve(
    g::Game{N};
    delta=1e-6,
    max_iters=100,
    eps=1e-4
) where {N}
    update = default_update(; delta)
    stop = default_stop(; max_iters, eps)
    start = feasible_init(g.set_nneg, g.set_null, g.dimensions)
    custom_solve(g; update, stop, start)
end