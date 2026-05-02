include(joinpath(@__DIR__, "src", "AiyagariModel.jl"))

using .AiyagariModel
using Printf

const ROOT = @__DIR__
const DATA = joinpath(ROOT, "data")
const OUT = joinpath(ROOT, "output")
const FIG = joinpath(ROOT, "figures")

mkpath(OUT)
mkpath(FIG)

log_l, lgrid, P = load_income_process(joinpath(DATA, "states.csv"),
                                      joinpath(DATA, "transition_matrix.csv"))

function maybe_make_plots(eq::Equilibrium, label::String)
    sol = eq.solution
    dist_a = vec(sum(eq.distribution, dims=2))
    labels = ["l=$(round(x, digits=3))" for x in sol.lgrid]

    write_svg_lines(joinpath(FIG, "$(label)_value_functions.svg"), sol.agrid, sol.V,
                    labels, "Value functions, $(label)", "assets a", "V(a,l)")
    write_svg_lines(joinpath(FIG, "$(label)_asset_policy.svg"), sol.agrid,
                    hcat(sol.agrid, sol.policy_a), vcat(["45-degree"], labels),
                    "Savings policy, $(label)", "assets a", "next assets a'")
    write_svg_lines(joinpath(FIG, "$(label)_consumption_policy.svg"), sol.agrid, sol.policy_c,
                    labels, "Consumption policy, $(label)", "assets a", "consumption c")
    write_svg_bars(joinpath(FIG, "$(label)_asset_distribution.svg"), sol.agrid, dist_a,
                   "Stationary asset distribution, $(label)", "assets a", "mass")
    write_svg_lines(joinpath(FIG, "$(label)_capital_market.svg"), eq.excess_grid[:, 1],
                    hcat(eq.excess_grid[:, 3], eq.excess_grid[:, 2]),
                    ["capital demand", "capital supply"], "Capital market, $(label)", "r", "K")
end

function svg_escape(s)
    replace(string(s), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")
end

function write_svg_lines(path, x, Y, labels, title, xlabel, ylabel)
    colors = ["#1f77b4", "#d62728", "#2ca02c", "#9467bd", "#ff7f0e", "#111111"]
    width, height = 820, 520
    left, right, top, bottom = 70, 210, 48, 70
    xmin, xmax = minimum(x), maximum(x)
    ymin, ymax = minimum(Y), maximum(Y)
    if ymax == ymin
        ymax += 1
        ymin -= 1
    end
    xmap(v) = left + (v - xmin) / (xmax - xmin) * (width - left - right)
    ymap(v) = height - bottom - (v - ymin) / (ymax - ymin) * (height - top - bottom)
    open(path, "w") do io
        println(io, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"$width\" height=\"$height\" viewBox=\"0 0 $width $height\">")
        println(io, "<rect width=\"100%\" height=\"100%\" fill=\"white\"/>")
        println(io, "<text x=\"$(width/2)\" y=\"28\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"18\">$(svg_escape(title))</text>")
        println(io, "<line x1=\"$left\" y1=\"$(height-bottom)\" x2=\"$(width-right)\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")
        println(io, "<line x1=\"$left\" y1=\"$top\" x2=\"$left\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")
        for k in 0:5
            xv = xmin + k * (xmax - xmin) / 5
            yv = ymin + k * (ymax - ymin) / 5
            println(io, "<text x=\"$(xmap(xv))\" y=\"$(height-bottom+22)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"11\">$(round(xv,digits=2))</text>")
            println(io, "<text x=\"$(left-8)\" y=\"$(ymap(yv)+4)\" text-anchor=\"end\" font-family=\"Arial\" font-size=\"11\">$(round(yv,digits=2))</text>")
            println(io, "<line x1=\"$(xmap(xv))\" y1=\"$top\" x2=\"$(xmap(xv))\" y2=\"$(height-bottom)\" stroke=\"#eee\"/>")
            println(io, "<line x1=\"$left\" y1=\"$(ymap(yv))\" x2=\"$(width-right)\" y2=\"$(ymap(yv))\" stroke=\"#eee\"/>")
        end
        println(io, "<text x=\"$(left + (width-left-right)/2)\" y=\"$(height-18)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(xlabel))</text>")
        println(io, "<text transform=\"translate(18,$(top + (height-top-bottom)/2)) rotate(-90)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(ylabel))</text>")
        for j in axes(Y, 2)
            pts = join(["$(round(xmap(x[i]),digits=2)),$(round(ymap(Y[i,j]),digits=2))" for i in eachindex(x)], " ")
            println(io, "<polyline points=\"$pts\" fill=\"none\" stroke=\"$(colors[mod1(j,length(colors))])\" stroke-width=\"2\"/>")
            println(io, "<line x1=\"$(width-right+25)\" y1=\"$(top+22*j)\" x2=\"$(width-right+45)\" y2=\"$(top+22*j)\" stroke=\"$(colors[mod1(j,length(colors))])\" stroke-width=\"2\"/>")
            println(io, "<text x=\"$(width-right+52)\" y=\"$(top+22*j+4)\" font-family=\"Arial\" font-size=\"12\">$(svg_escape(labels[j]))</text>")
        end
        println(io, "</svg>")
    end
end

function write_svg_bars(path, x, y, title, xlabel, ylabel)
    width, height = 820, 520
    left, right, top, bottom = 70, 40, 48, 70
    xmin, xmax = minimum(x), maximum(x)
    ymax = maximum(y)
    xmap(v) = left + (v - xmin) / (xmax - xmin) * (width - left - right)
    ymap(v) = height - bottom - v / ymax * (height - top - bottom)
    barw = max(1.0, (width - left - right) / length(x))
    open(path, "w") do io
        println(io, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"$width\" height=\"$height\" viewBox=\"0 0 $width $height\">")
        println(io, "<rect width=\"100%\" height=\"100%\" fill=\"white\"/>")
        println(io, "<text x=\"$(width/2)\" y=\"28\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"18\">$(svg_escape(title))</text>")
        println(io, "<line x1=\"$left\" y1=\"$(height-bottom)\" x2=\"$(width-right)\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")
        println(io, "<line x1=\"$left\" y1=\"$top\" x2=\"$left\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")
        for i in eachindex(x)
            h = height - bottom - ymap(y[i])
            println(io, "<rect x=\"$(xmap(x[i])-barw/2)\" y=\"$(ymap(y[i]))\" width=\"$barw\" height=\"$h\" fill=\"#1f77b4\" opacity=\"0.75\"/>")
        end
        println(io, "<text x=\"$(left + (width-left-right)/2)\" y=\"$(height-18)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(xlabel))</text>")
        println(io, "<text transform=\"translate(18,$(top + (height-top-bottom)/2)) rotate(-90)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(ylabel))</text>")
        println(io, "</svg>")
    end
end

function run_case(phi::Float64, label::String)
    params = Parameters(phi=phi, amax=40.0, na=800, tol_vfi=1e-5)
    @printf("Solving case %s with phi = %.2f\n", label, phi)
    eq = solve_equilibrium(log_l, P, params; n_scan=13, tol_r=5e-4, maxit=30)
    write_results(eq, label; output_dir=OUT)
    maybe_make_plots(eq, label)
    @printf("  r = %.6f, K = %.6f, asset CV = %.6f\n", eq.r, eq.K_supply, eq.asset_cv)
    return eq
end

eq0 = run_case(0.0, "Benchmark")
eq4 = run_case(4.0, "LooseCredit")

open(joinpath(OUT, "all_results.csv"), "w") do io
    println(io, "case,phi,r,w,K_supply,K_demand,asset_mean,asset_std,asset_cv")
    for (name, eq) in [("Benchmark", eq0), ("LooseCredit", eq4)]
        @printf(io, "%s,%.8f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f\n",
                name, eq.params.phi, eq.r, eq.w, eq.K_supply, eq.K_demand,
                eq.asset_mean, eq.asset_std, eq.asset_cv)
    end
end

println("Done. CSV/TEX results are in output/ and SVG figures are in figures/.")
