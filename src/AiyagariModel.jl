module AiyagariModel

using DelimitedFiles
using LinearAlgebra
using Printf

export Parameters, HouseholdSolution, Equilibrium,
       load_income_process, capital_demand, wage_rate,
       solve_household, stationary_distribution, solve_equilibrium,
       write_results

Base.@kwdef struct Parameters
    beta::Float64 = 0.96
    sigma::Float64 = 2.0
    A::Float64 = 1.0
    alpha::Float64 = 0.36
    delta::Float64 = 0.06
    phi::Float64 = 0.0
    amax::Float64 = 40.0
    na::Int = 500
    tol_vfi::Float64 = 1e-6
    maxit_vfi::Int = 2_000
    tol_dist::Float64 = 1e-8
    maxit_dist::Int = 5_000
end

struct HouseholdSolution
    agrid::Vector{Float64}
    lgrid::Vector{Float64}
    P::Matrix{Float64}
    V::Matrix{Float64}
    policy_index::Matrix{Int}
    policy_a::Matrix{Float64}
    policy_c::Matrix{Float64}
    r::Float64
    w::Float64
end

struct Equilibrium
    params::Parameters
    solution::HouseholdSolution
    distribution::Matrix{Float64}
    r::Float64
    w::Float64
    K_demand::Float64
    K_supply::Float64
    asset_mean::Float64
    asset_std::Float64
    asset_cv::Float64
    excess_grid::Matrix{Float64}
end

utility(c, sigma) = c <= 0 ? -Inf : (sigma == 1.0 ? log(c) : (c^(1.0 - sigma) - 1.0) / (1.0 - sigma))

function load_income_process(states_path::AbstractString, transition_path::AbstractString)
    raw_states = readdlm(states_path, ',', skipstart=1)
    log_l = vec(Float64.(raw_states))
    lgrid = exp.(log_l)
    P = Matrix{Float64}(readdlm(transition_path, ','))
    row_sums = sum(P, dims=2)
    if maximum(abs.(row_sums .- 1.0)) > 1e-5
        error("Rows of transition matrix must sum to one. Row sums: $(vec(row_sums))")
    end
    return log_l, lgrid, P
end

capital_demand(r, p::Parameters) = ((p.alpha * p.A) / (r + p.delta))^(1.0 / (1.0 - p.alpha))
wage_rate(K, p::Parameters) = (1.0 - p.alpha) * p.A * K^p.alpha

function solve_household(r::Float64, log_l::Vector{Float64}, P::Matrix{Float64}, p::Parameters)
    K = capital_demand(r, p)
    w = wage_rate(K, p)
    lgrid = exp.(log_l)
    agrid = collect(range(-p.phi, p.amax, length=p.na))
    na, nl = length(agrid), length(lgrid)

    V = zeros(na, nl)
    Vnew = similar(V)
    policy_index = ones(Int, na, nl)
    policy_c = zeros(na, nl)

    income = [w * lgrid[il] + (1.0 + r) * agrid[ia] for ia in 1:na, il in 1:nl]

    for it in 1:p.maxit_vfi
        EV = V * P'
        for il in 1:nl
            continuation = p.beta .* EV[:, il]
            start_j = 1
            for ia in 1:na
                best_val = -Inf
                best_j = start_j
                best_c = 0.0
                y = income[ia, il]
                for ja in start_j:na
                    c = y - agrid[ja]
                    val = utility(c, p.sigma)
                    if isfinite(val)
                        val += continuation[ja]
                        if val > best_val
                            best_val = val
                            best_j = ja
                            best_c = c
                        end
                    elseif agrid[ja] > y
                        break
                    end
                end
                start_j = best_j
                Vnew[ia, il] = best_val
                policy_index[ia, il] = best_j
                policy_c[ia, il] = best_c
            end
        end

        diff = maximum(abs.(Vnew .- V))
        V, Vnew = Vnew, V
        if diff < p.tol_vfi
            break
        end
        if it == p.maxit_vfi
            @warn "VFI reached max iterations" diff
        end
    end

    policy_a = agrid[policy_index]
    return HouseholdSolution(agrid, lgrid, P, V, policy_index, policy_a, policy_c, r, w)
end

function stationary_distribution(sol::HouseholdSolution, p::Parameters)
    na, nl = length(sol.agrid), length(sol.lgrid)
    mu = fill(1.0 / (na * nl), na, nl)
    mu_new = zeros(na, nl)

    for it in 1:p.maxit_dist
        fill!(mu_new, 0.0)
        for ia in 1:na, il in 1:nl
            ja = sol.policy_index[ia, il]
            mass = mu[ia, il]
            for jl in 1:nl
                mu_new[ja, jl] += mass * sol.P[il, jl]
            end
        end
        diff = maximum(abs.(mu_new .- mu))
        mu, mu_new = mu_new, mu
        if diff < p.tol_dist
            mu ./= sum(mu)
            return mu
        end
    end
    mu ./= sum(mu)
    return mu
end

aggregate_assets(sol::HouseholdSolution, mu::Matrix{Float64}) = sum(sol.agrid .* vec(sum(mu, dims=2)))

function excess_capital(r::Float64, log_l::Vector{Float64}, P::Matrix{Float64}, p::Parameters)
    sol = solve_household(r, log_l, P, p)
    mu = stationary_distribution(sol, p)
    Ks = aggregate_assets(sol, mu)
    Kd = capital_demand(r, p)
    return Ks - Kd, Ks, Kd, sol, mu
end

function solve_equilibrium(log_l::Vector{Float64}, P::Matrix{Float64}, p::Parameters;
                           r_min::Float64=1e-4,
                           r_max::Float64=min(1.0 / p.beta - 1.0 - 1e-4, 0.08),
                           n_scan::Int=21,
                           tol_r::Float64=1e-4,
                           maxit::Int=60)
    scan_r = collect(range(r_min, r_max, length=n_scan))
    scan = zeros(length(scan_r), 3)
    cached = Dict{Float64, Tuple{Float64, Float64, Float64, HouseholdSolution, Matrix{Float64}}}()
    for (i, r) in enumerate(scan_r)
        out = excess_capital(r, log_l, P, p)
        cached[r] = out
        scan[i, :] .= (r, out[2], out[3])
    end
    best_r = scan_r[argmin(abs.(scan[:, 2] .- scan[:, 3]))]
    best = cached[best_r]

    signs = sign.(scan[:, 2] .- scan[:, 3])
    bracket = nothing
    for i in 1:(length(scan_r)-1)
        if signs[i] == 0 || signs[i] * signs[i+1] < 0
            bracket = (scan_r[i], scan_r[i+1])
            break
        end
    end
    if bracket === nothing
        r = best_r
        ex, Ks, Kd, sol, mu = best
        @warn "No sign-changing bracket found; returning closest scanned point" r ex
    else
        lo, hi = bracket
        sol = nothing
        mu = nothing
        Ks = Kd = NaN
        r = (lo + hi) / 2
        for _ in 1:maxit
            r = (lo + hi) / 2
            ex, Ks, Kd, sol, mu = excess_capital(r, log_l, P, p)
            if abs(ex) < abs(best[1])
                best_r = r
                best = (ex, Ks, Kd, sol, mu)
            end
            if abs(ex) < tol_r
                break
            end
            ex_lo = cached[lo][1]
            if sign(ex) == sign(ex_lo)
                lo = r
                cached[lo] = (ex, Ks, Kd, sol, mu)
            else
                hi = r
                cached[hi] = (ex, Ks, Kd, sol, mu)
            end
        end
        r = best_r
        ex, Ks, Kd, sol, mu = best
    end

    dist_a = vec(sum(mu, dims=2))
    mean_a = sum(sol.agrid .* dist_a)
    std_a = sqrt(sum(((sol.agrid .- mean_a).^2) .* dist_a))
    cv_a = std_a / mean_a
    return Equilibrium(p, sol, mu, r, sol.w, Kd, Ks, mean_a, std_a, cv_a, scan)
end

function write_matrix_csv(path::AbstractString, M::AbstractMatrix; header=nothing)
    open(path, "w") do io
        if header !== nothing
            println(io, join(header, ","))
        end
        for i in axes(M, 1)
            println(io, join(M[i, :], ","))
        end
    end
end

function write_results(eq::Equilibrium, label::AbstractString; output_dir::AbstractString="output")
    mkpath(output_dir)
    sol = eq.solution
    p = eq.params
    prefix = joinpath(output_dir, label)

    open(prefix * "_summary.tex", "w") do io
        @printf(io, "\\newcommand{\\%sPhi}{%.4f}\n", label, p.phi)
        @printf(io, "\\newcommand{\\%sRate}{%.6f}\n", label, eq.r)
        @printf(io, "\\newcommand{\\%sCapital}{%.6f}\n", label, eq.K_supply)
        @printf(io, "\\newcommand{\\%sWage}{%.6f}\n", label, eq.w)
        @printf(io, "\\newcommand{\\%sAssetCV}{%.6f}\n", label, eq.asset_cv)
        @printf(io, "\\newcommand{\\%sAssetMean}{%.6f}\n", label, eq.asset_mean)
        @printf(io, "\\newcommand{\\%sAssetStd}{%.6f}\n", label, eq.asset_std)
    end

    open(prefix * "_summary.csv", "w") do io
        println(io, "phi,r,w,K_supply,K_demand,asset_mean,asset_std,asset_cv")
        @printf(io, "%.8f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f\n",
                p.phi, eq.r, eq.w, eq.K_supply, eq.K_demand, eq.asset_mean, eq.asset_std, eq.asset_cv)
    end

    policy_data = hcat(sol.agrid, sol.V, sol.policy_a, sol.policy_c)
    header = vcat(["a"],
                  ["V_l$(i)" for i in eachindex(sol.lgrid)],
                  ["ap_l$(i)" for i in eachindex(sol.lgrid)],
                  ["c_l$(i)" for i in eachindex(sol.lgrid)])
    write_matrix_csv(prefix * "_policy.csv", policy_data; header=header)

    asset_dist = hcat(sol.agrid, vec(sum(eq.distribution, dims=2)))
    write_matrix_csv(prefix * "_asset_distribution.csv", asset_dist; header=["a", "mass"])

    demand_supply = hcat(eq.excess_grid[:, 3], eq.excess_grid[:, 2], eq.excess_grid[:, 1])
    write_matrix_csv(prefix * "_capital_market.csv", demand_supply; header=["K_demand", "K_supply", "r"])
end

end
