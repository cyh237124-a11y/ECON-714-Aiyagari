# `run_aiyagari.jl` Line-by-Line Explanation

This file explains the current version of `run_aiyagari.jl` line by line. The script is the main driver for the Aiyagari problem set: it loads the model module, reads the income process, solves the benchmark and loose-credit equilibria, writes numerical outputs, and generates SVG figures.

| Line | Code | Explanation |
|---:|---|---|
| 1 | `include(joinpath(@__DIR__, "src", "AiyagariModel.jl"))` | Loads the model code from `src/AiyagariModel.jl`. `@__DIR__` is the folder containing `run_aiyagari.jl`, so this path works even if Julia is launched from another directory. |
| 2 |  | Blank line for readability. |
| 3 | `using .AiyagariModel` | Imports the local module just included on line 1. The leading dot means the module is found in the current Julia namespace rather than from an installed package. |
| 4 | `using Printf` | Imports Julia's formatted printing tools, especially `@printf`, which is used later to print and write neatly formatted numerical results. |
| 5 |  | Blank line separating imports from constants. |
| 6 | `const ROOT = @__DIR__` | Defines `ROOT` as the folder containing this script. Declaring it `const` tells Julia that this global binding should not change. |
| 7 | `const DATA = joinpath(ROOT, "data")` | Defines the path to the `data` folder, where the income states and transition matrix CSV files live. |
| 8 | `const OUT = joinpath(ROOT, "output")` | Defines the path to the `output` folder, where CSV and TeX summary result files are written. |
| 9 | `const FIG = joinpath(ROOT, "figures")` | Defines the path to the `figures` folder, where generated SVG figures are written. |
| 10 |  | Blank line separating path definitions from directory creation. |
| 11 | `mkpath(OUT)` | Creates the `output` folder if it does not already exist. If it already exists, Julia leaves it unchanged. |
| 12 | `mkpath(FIG)` | Creates the `figures` folder if it does not already exist. |
| 13 |  | Blank line before loading the exogenous income process. |
| 14 | `log_l, lgrid, P = load_income_process(joinpath(DATA, "states.csv"),` | Calls `load_income_process` from the model module. The first returned object is the vector of log labor-income states, the second is the exponentiated labor-income grid, and the third is the Markov transition matrix. The first argument points to `data/states.csv`. |
| 15 | `                                      joinpath(DATA, "transition_matrix.csv"))` | Supplies the second argument to `load_income_process`: the CSV file containing the transition matrix. The indentation visually shows that this line continues the function call from line 14. |
| 16 |  | Blank line before defining the plotting helper. |
| 17 | `function maybe_make_plots(eq::Equilibrium, label::String)` | Starts a helper function that generates all figures for one solved equilibrium. `eq` must be an `Equilibrium` object, and `label` is a string such as `"Benchmark"` or `"LooseCredit"`. |
| 18 | `    sol = eq.solution` | Extracts the household solution from the equilibrium object and stores it as `sol` for shorter notation. |
| 19 | `    dist_a = vec(sum(eq.distribution, dims=2))` | Computes the marginal asset distribution by summing the joint distribution over income states. `vec` converts the resulting column-like array into a one-dimensional vector. |
| 20 | `    labels = ["l=$(round(x, digits=3))" for x in sol.lgrid]` | Creates legend labels for each labor-income state, rounded to three decimal places. |
| 21 |  | Blank line before the figure-writing calls. |
| 22 | `    write_svg_lines(joinpath(FIG, "$(label)_value_functions.svg"), sol.agrid, sol.V,` | Begins the call that writes the value-function figure. The output filename includes the case label, and the plotted x-axis is the asset grid. |
| 23 | `                    labels, "Value functions, $(label)", "assets a", "V(a,l)")` | Completes the value-function figure call by passing legend labels, plot title, x-axis label, and y-axis label. |
| 24 | `    write_svg_lines(joinpath(FIG, "$(label)_asset_policy.svg"), sol.agrid,` | Begins the call that writes the savings-policy figure. Again, assets are on the x-axis. |
| 25 | `                    hcat(sol.agrid, sol.policy_a), vcat(["45-degree"], labels),` | Builds the y-series for the savings-policy figure. `hcat` combines the 45-degree line and all policy functions column by column; `vcat` adds the label `"45-degree"` before the income-state labels. |
| 26 | `                    "Savings policy, $(label)", "assets a", "next assets a'")` | Completes the savings-policy figure call with the title and axis labels. |
| 27 | `    write_svg_lines(joinpath(FIG, "$(label)_consumption_policy.svg"), sol.agrid, sol.policy_c,` | Writes the consumption-policy figure, plotting consumption against current assets for each income state. |
| 28 | `                    labels, "Consumption policy, $(label)", "assets a", "consumption c")` | Supplies the labels, title, and axis labels for the consumption-policy figure. |
| 29 | `    write_svg_bars(joinpath(FIG, "$(label)_asset_distribution.svg"), sol.agrid, dist_a,` | Begins the call that writes a bar chart of the stationary marginal asset distribution. |
| 30 | `                   "Stationary asset distribution, $(label)", "assets a", "mass")` | Completes the asset-distribution figure call with its title and axis labels. |
| 31 | `    write_svg_lines(joinpath(FIG, "$(label)_capital_market.svg"), eq.excess_grid[:, 1],` | Begins the call that writes the capital-market figure. The x-axis is the first column of `excess_grid`, which stores trial interest rates. |
| 32 | `                    hcat(eq.excess_grid[:, 3], eq.excess_grid[:, 2]),` | Builds the y-series for capital demand and capital supply. Column 3 is capital demand and column 2 is capital supply. |
| 33 | `                    ["capital demand", "capital supply"], "Capital market, $(label)", "r", "K")` | Completes the capital-market figure call with legend labels, title, and axis labels. |
| 34 | `end` | Ends the `maybe_make_plots` function. |
| 35 |  | Blank line before the SVG text-escaping helper. |
| 36 | `function svg_escape(s)` | Starts a helper function that prepares text for safe insertion into SVG markup. |
| 37 | `    replace(string(s), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")` | Converts the input to a string and replaces special XML characters with their escaped forms, preventing malformed SVG output. |
| 38 | `end` | Ends the `svg_escape` function. |
| 39 |  | Blank line before the line-plot SVG writer. |
| 40 | `function write_svg_lines(path, x, Y, labels, title, xlabel, ylabel)` | Starts a function that writes a multi-line SVG plot. `x` is the horizontal vector and `Y` contains one or more vertical series in columns. |
| 41 | `    colors = ["#1f77b4", "#d62728", "#2ca02c", "#9467bd", "#ff7f0e", "#111111"]` | Defines a small color palette for different plotted lines. The colors are stored as hexadecimal RGB strings. |
| 42 | `    width, height = 820, 520` | Sets the SVG canvas size in pixels. |
| 43 | `    left, right, top, bottom = 70, 210, 48, 70` | Sets plot margins. The right margin is larger to leave room for the legend. |
| 44 | `    xmin, xmax = minimum(x), maximum(x)` | Finds the horizontal data range. |
| 45 | `    ymin, ymax = minimum(Y), maximum(Y)` | Finds the vertical data range across all plotted series. |
| 46 | `    if ymax == ymin` | Checks for the degenerate case where all y-values are identical. |
| 47 | `        ymax += 1` | Expands the upper vertical bound if all y-values are the same. |
| 48 | `        ymin -= 1` | Expands the lower vertical bound if all y-values are the same. Together with line 47, this prevents division by zero in coordinate scaling. |
| 49 | `    end` | Ends the degenerate-y-range check. |
| 50 | `    xmap(v) = left + (v - xmin) / (xmax - xmin) * (width - left - right)` | Defines an inline mapping from data-space x-values to SVG pixel x-coordinates. |
| 51 | `    ymap(v) = height - bottom - (v - ymin) / (ymax - ymin) * (height - top - bottom)` | Defines an inline mapping from data-space y-values to SVG pixel y-coordinates. The formula reverses the vertical direction because SVG y-coordinates increase downward. |
| 52 | `    open(path, "w") do io` | Opens the output SVG file for writing and binds the file handle to `io`. The `do` block automatically closes the file afterward. |
| 53 | `        println(io, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"$width\" height=\"$height\" viewBox=\"0 0 $width $height\">")` | Writes the opening `<svg>` tag, including canvas dimensions and coordinate system. |
| 54 | `        println(io, "<rect width=\"100%\" height=\"100%\" fill=\"white\"/>")` | Writes a white background rectangle covering the full SVG canvas. |
| 55 | `        println(io, "<text x=\"$(width/2)\" y=\"28\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"18\">$(svg_escape(title))</text>")` | Writes the centered plot title near the top of the SVG. The title is escaped to avoid XML issues. |
| 56 | `        println(io, "<line x1=\"$left\" y1=\"$(height-bottom)\" x2=\"$(width-right)\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")` | Draws the horizontal axis. |
| 57 | `        println(io, "<line x1=\"$left\" y1=\"$top\" x2=\"$left\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")` | Draws the vertical axis. |
| 58 | `        for k in 0:5` | Starts a loop that draws six tick labels and grid lines on each axis. |
| 59 | `            xv = xmin + k * (xmax - xmin) / 5` | Computes the data-space x-value for tick `k`. |
| 60 | `            yv = ymin + k * (ymax - ymin) / 5` | Computes the data-space y-value for tick `k`. |
| 61 | `            println(io, "<text x=\"$(xmap(xv))\" y=\"$(height-bottom+22)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"11\">$(round(xv,digits=2))</text>")` | Writes the x-axis tick label below the horizontal axis, rounded to two decimals. |
| 62 | `            println(io, "<text x=\"$(left-8)\" y=\"$(ymap(yv)+4)\" text-anchor=\"end\" font-family=\"Arial\" font-size=\"11\">$(round(yv,digits=2))</text>")` | Writes the y-axis tick label to the left of the vertical axis, rounded to two decimals. |
| 63 | `            println(io, "<line x1=\"$(xmap(xv))\" y1=\"$top\" x2=\"$(xmap(xv))\" y2=\"$(height-bottom)\" stroke=\"#eee\"/>")` | Draws a light vertical grid line at the current x tick. |
| 64 | `            println(io, "<line x1=\"$left\" y1=\"$(ymap(yv))\" x2=\"$(width-right)\" y2=\"$(ymap(yv))\" stroke=\"#eee\"/>")` | Draws a light horizontal grid line at the current y tick. |
| 65 | `        end` | Ends the tick and grid-line loop. |
| 66 | `        println(io, "<text x=\"$(left + (width-left-right)/2)\" y=\"$(height-18)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(xlabel))</text>")` | Writes the x-axis label centered near the bottom of the figure. |
| 67 | `        println(io, "<text transform=\"translate(18,$(top + (height-top-bottom)/2)) rotate(-90)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(ylabel))</text>")` | Writes the y-axis label, rotated vertically along the left side of the figure. |
| 68 | `        for j in axes(Y, 2)` | Starts a loop over the columns of `Y`, where each column is one line to plot. |
| 69 | `            pts = join(["$(round(xmap(x[i]),digits=2)),$(round(ymap(Y[i,j]),digits=2))" for i in eachindex(x)], " ")` | Converts the data points for series `j` into an SVG polyline point string such as `"x1,y1 x2,y2 ..."`. |
| 70 | `            println(io, "<polyline points=\"$pts\" fill=\"none\" stroke=\"$(colors[mod1(j,length(colors))])\" stroke-width=\"2\"/>")` | Draws the actual line for series `j`, cycling through the color palette if needed. |
| 71 | `            println(io, "<line x1=\"$(width-right+25)\" y1=\"$(top+22*j)\" x2=\"$(width-right+45)\" y2=\"$(top+22*j)\" stroke=\"$(colors[mod1(j,length(colors))])\" stroke-width=\"2\"/>")` | Draws a small colored line segment in the legend for series `j`. |
| 72 | `            println(io, "<text x=\"$(width-right+52)\" y=\"$(top+22*j+4)\" font-family=\"Arial\" font-size=\"12\">$(svg_escape(labels[j]))</text>")` | Writes the legend text for series `j`. |
| 73 | `        end` | Ends the loop over plotted series. |
| 74 | `        println(io, "</svg>")` | Writes the closing SVG tag. |
| 75 | `    end` | Closes the file-writing `do` block, which also closes the output file. |
| 76 | `end` | Ends the `write_svg_lines` function. |
| 77 |  | Blank line before the bar-chart SVG writer. |
| 78 | `function write_svg_bars(path, x, y, title, xlabel, ylabel)` | Starts a function that writes a bar-chart SVG. It is used for the stationary asset distribution. |
| 79 | `    width, height = 820, 520` | Sets the SVG canvas size for the bar chart. |
| 80 | `    left, right, top, bottom = 70, 40, 48, 70` | Sets plot margins. The right margin is smaller here because there is no legend. |
| 81 | `    xmin, xmax = minimum(x), maximum(x)` | Finds the horizontal range of asset values. |
| 82 | `    ymax = maximum(y)` | Finds the maximum mass in the asset distribution, used for vertical scaling. |
| 83 | `    xmap(v) = left + (v - xmin) / (xmax - xmin) * (width - left - right)` | Defines the mapping from asset values to SVG x-coordinates. |
| 84 | `    ymap(v) = height - bottom - v / ymax * (height - top - bottom)` | Defines the mapping from distribution mass to SVG y-coordinates. |
| 85 | `    barw = max(1.0, (width - left - right) / length(x))` | Sets the bar width. The `max` call ensures each bar is at least one pixel wide. |
| 86 | `    open(path, "w") do io` | Opens the bar-chart SVG file for writing. |
| 87 | `        println(io, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"$width\" height=\"$height\" viewBox=\"0 0 $width $height\">")` | Writes the opening SVG tag for the bar chart. |
| 88 | `        println(io, "<rect width=\"100%\" height=\"100%\" fill=\"white\"/>")` | Writes the white background. |
| 89 | `        println(io, "<text x=\"$(width/2)\" y=\"28\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"18\">$(svg_escape(title))</text>")` | Writes the centered bar-chart title. |
| 90 | `        println(io, "<line x1=\"$left\" y1=\"$(height-bottom)\" x2=\"$(width-right)\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")` | Draws the horizontal axis for the bar chart. |
| 91 | `        println(io, "<line x1=\"$left\" y1=\"$top\" x2=\"$left\" y2=\"$(height-bottom)\" stroke=\"#333\"/>")` | Draws the vertical axis for the bar chart. |
| 92 | `        for i in eachindex(x)` | Starts a loop over every asset-grid point. |
| 93 | `            h = height - bottom - ymap(y[i])` | Computes the height of the current bar in pixels. |
| 94 | `            println(io, "<rect x=\"$(xmap(x[i])-barw/2)\" y=\"$(ymap(y[i]))\" width=\"$barw\" height=\"$h\" fill=\"#1f77b4\" opacity=\"0.75\"/>")` | Writes one SVG rectangle for the current asset-bin mass. |
| 95 | `        end` | Ends the bar loop. |
| 96 | `        println(io, "<text x=\"$(left + (width-left-right)/2)\" y=\"$(height-18)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(xlabel))</text>")` | Writes the x-axis label for the bar chart. |
| 97 | `        println(io, "<text transform=\"translate(18,$(top + (height-top-bottom)/2)) rotate(-90)\" text-anchor=\"middle\" font-family=\"Arial\" font-size=\"13\">$(svg_escape(ylabel))</text>")` | Writes the rotated y-axis label for the bar chart. |
| 98 | `        println(io, "</svg>")` | Writes the closing SVG tag. |
| 99 | `    end` | Closes the file-writing block. |
| 100 | `end` | Ends the `write_svg_bars` function. |
| 101 |  | Blank line before the equilibrium-case runner. |
| 102 | `function run_case(phi::Float64, label::String)` | Starts a function that solves one version of the model, identified by its borrowing limit `phi` and output label. |
| 103 | `    params = Parameters(phi=phi, amax=40.0, na=800, tol_vfi=1e-5)` | Creates the model parameter object. It sets the borrowing limit, maximum asset grid point, number of asset-grid points, and value-function tolerance. Other parameters use defaults from `AiyagariModel.jl`. |
| 104 | `    @printf("Solving case %s with phi = %.2f\n", label, phi)` | Prints a status message showing which case is currently being solved. |
| 105 | `    eq = solve_equilibrium(log_l, P, params; n_scan=13, tol_r=5e-4, maxit=30)` | Solves the stationary equilibrium for this case using the loaded income process and parameter object. The keyword arguments control the interest-rate scan, market-clearing tolerance, and bisection iterations. |
| 106 | `    write_results(eq, label; output_dir=OUT)` | Writes numerical outputs for this equilibrium to the `output` folder, including CSV files and TeX summary macros. |
| 107 | `    maybe_make_plots(eq, label)` | Generates the SVG figures for this equilibrium and writes them to the `figures` folder. |
| 108 | `    @printf("  r = %.6f, K = %.6f, asset CV = %.6f\n", eq.r, eq.K_supply, eq.asset_cv)` | Prints the main numerical results to the terminal: equilibrium interest rate, aggregate capital supply, and asset coefficient of variation. |
| 109 | `    return eq` | Returns the solved equilibrium object so it can be reused later in the script. |
| 110 | `end` | Ends the `run_case` function. |
| 111 |  | Blank line before actually solving the cases. |
| 112 | `eq0 = run_case(0.0, "Benchmark")` | Solves the benchmark economy with borrowing constraint `phi = 0` and stores the result in `eq0`. |
| 113 | `eq4 = run_case(4.0, "LooseCredit")` | Solves the loose-borrowing economy with `phi = 4` and stores the result in `eq4`. |
| 114 |  | Blank line before writing the combined results file. |
| 115 | `open(joinpath(OUT, "all_results.csv"), "w") do io` | Opens `output/all_results.csv` for writing. This file summarizes both model cases in one table. |
| 116 | `    println(io, "case,phi,r,w,K_supply,K_demand,asset_mean,asset_std,asset_cv")` | Writes the CSV header row. |
| 117 | `    for (name, eq) in [("Benchmark", eq0), ("LooseCredit", eq4)]` | Starts a loop over the two solved cases, pairing each case name with its equilibrium object. |
| 118 | `        @printf(io, "%s,%.8f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f,%.10f\n",` | Begins a formatted CSV row. The format string controls the number of decimal places for each numeric column. |
| 119 | `                name, eq.params.phi, eq.r, eq.w, eq.K_supply, eq.K_demand,` | Supplies the first part of the row values: case name, borrowing limit, interest rate, wage, capital supply, and capital demand. |
| 120 | `                eq.asset_mean, eq.asset_std, eq.asset_cv)` | Supplies the remaining row values: mean assets, standard deviation of assets, and coefficient of variation. |
| 121 | `    end` | Ends the loop over the two cases. |
| 122 | `end` | Closes the CSV-writing block and therefore closes `all_results.csv`. |
| 123 |  | Blank line before the final terminal message. |
| 124 | `println("Done. CSV/TEX results are in output/ and SVG figures are in figures/.")` | Prints a final completion message telling the user where the generated results and figures are located. |

