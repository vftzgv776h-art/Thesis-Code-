# Thesis Code – Network Robustness & CoreHD Benchmark

This repository contains MATLAB code developed for my final year thesis at TU Dublin.

The project evaluates network dismantling strategies (including CoreHD) and compares them against baseline methods using graph-based and power system metrics.

---

## How to run

1. Download or clone this repository
2. Open MATLAB
3. Set this folder as the current directory
4. Run:

run_benchmark

---

## Main components

### Core algorithm
- corehd_order.m
- find_two_core_nodes.m

### Baseline methods
- random_attack_baseline.m
- centrality_baselines.m
- ci_order.m

### Simulation / modelling
- build_graph_from_case.m
- cascade_dc.m

### Metrics
- compute_gcc_size.m
- compute_num_islands.m
- compute_eff_resistance.m
- compute_spearman_table.m

### Visualisation
- plot_attack_curves.m

### Experiments
- run_benchmark.m
- sensitivity_sweep.m

---

## Notes

- All files should be in the same directory or on the MATLAB path
- Some functions may require input data (not included here if large)
- Tested in MATLAB R20XX

---

## Author

Tom Haren  
Technological University Dublin
