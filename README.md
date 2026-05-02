# Aiyagari (1994) Problem Set

This folder contains Julia code and a LaTeX report for the ECON 714 Aiyagari incomplete-markets assignment.

Run the replication with:

```powershell
julia --project=. run_aiyagari.jl
```

Main files:

- `src/AiyagariModel.jl`: household problem, stationary distribution, and equilibrium solver.
- `run_aiyagari.jl`: solves the benchmark `phi = 0` and loose borrowing constraint `phi = 4` cases.
- `PS.jl`: short entry point that runs `run_aiyagari.jl`.
- `data/states.csv` and `data/transition_matrix.csv`: income states and Markov transition matrix from the uploaded files.
- `Aiyagari_Report.tex`: written solution and numerical-result template.

The code writes CSV and TeX summary files to `output/` and dependency-free SVG figures to `figures/`.
