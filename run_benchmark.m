function results = run_benchmark(case_name, k_max, overload_factor, n_random_seeds, seed)
% Main entry point for the critical node detection benchmark.
% Runs all six strategies (CoreHD, CI, degree, betweenness, closeness,
% electrical) plus random baseline and sensitivity sweep for a given IEEE case.
%
% Inputs:
%   case_name       - MATPOWER case name (e.g. 'case14', 'case57')
%   k_max           - maximum number of nodes to remove
%   overload_factor - line trip threshold multiplier (default 1.0)
%   n_random_seeds  - number of random attack trials (default 20)
%   seed            - RNG seed (default 42)
%
% Examples:
%   run_benchmark('case14',  10, 1.0, 10, 42);
%   run_benchmark('case57',  15, 1.0, 20, 42);
%   run_benchmark('case118', 20, 1.0, 20, 42);
%   run_benchmark('case300', 12, 1.0, 10, 42);

    if nargin < 1, case_name       = 'case14'; end
    if nargin < 2, k_max           = 10;        end
    if nargin < 3, overload_factor = 1.0;       end
    if nargin < 4, n_random_seeds  = 20;        end
    if nargin < 5, seed            = 42;        end

    rng(seed);

    timestamp = datestr(now, 'yyyymmdd_HHMMSS');
    run_dir   = fullfile('runs', sprintf('%s_%s', case_name, timestamp));
    mkdir(run_dir);

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('  CRITICAL NODE DETECTION BENCHMARK\n');
    fprintf('============================================================\n');
    fprintf('  Case:            %s\n', case_name);
    fprintf('  k_max:           %d\n', k_max);
    fprintf('  Overload factor: %.2f\n', overload_factor);
    fprintf('  Random seeds:    %d\n', n_random_seeds);
    fprintf('  RNG seed:        %d\n', seed);
    fprintf('  Output dir:      %s\n', run_dir);
    fprintf('============================================================\n\n');

    % --- Step 1: Load case and verify baseline DC power flow ---
    fprintf('[1/7] Loading case and running baseline DC power flow...\n');

    mpc = loadcase(case_name);
    mpopt = mpoption('verbose', 0, 'out.all', 0);

    res0 = rundcpf(mpc, mpopt);
    if ~res0.success
        error('Baseline DC power flow failed on %s. Check MATPOWER installation.', case_name);
    end

    nbus       = size(mpc.bus, 1);
    total_load = sum(mpc.bus(:, 3));
    n_branches = sum(mpc.branch(:, 11) == 1);

    fprintf('  Buses: %d | Active branches: %d | Total load: %.2f MW\n', ...
            nbus, n_branches, total_load);
    fprintf('  Baseline DC flow: OK\n\n');

    k_max = min(k_max, nbus - 2);
    k_vals = 1:k_max;

    % --- Step 2: Build graph ---
    fprintf('[2/7] Building graph representation...\n');

    [A, W, ~] = build_graph_from_case(mpc);
    n_edges = nnz(A) / 2;

    fprintf('  Adjacency matrix: %dx%d sparse, %d edges\n', nbus, nbus, n_edges);
    fprintf('  Baseline GCC: %d nodes | Baseline eff. resistance: %.4f\n\n', ...
            compute_gcc_size(A), compute_eff_resistance(A));

    % --- Step 3: Generate removal orders ---
    fprintf('[3/7] Generating node removal orders...\n');
    tic;

    fprintf('  CoreHD...\n');
    ord_corehd = corehd_order(A);

    fprintf('  Collective Influence (ell=2)...\n');
    ord_ci = ci_order(A, 2);

    fprintf('  Centrality baselines...\n');
    base_ords = centrality_baselines(A, W);

    t_gen = toc;
    fprintf('  Node ordering done in %.1f seconds.\n\n', t_gen);

    strategies.corehd      = ord_corehd;
    strategies.ci          = ord_ci;
    strategies.degree      = base_ords.degree;
    strategies.betweenness = base_ords.betweenness;
    strategies.closeness   = base_ords.closeness;
    strategies.electrical  = base_ords.electrical;

    strategy_names = fieldnames(strategies);
    n_strat = length(strategy_names);

    % --- Step 4: Cascade simulation for each strategy ---
    fprintf('[4/7] Running cascade simulations (%d strategies x %d k values)...\n', ...
            n_strat, k_max);
    tic;

    cascade_results = struct();

    for s = 1:n_strat
        sname = strategy_names{s};
        ord   = strategies.(sname);
        fprintf('  Strategy: %s\n', sname);

        yield_v  = zeros(1, k_max);
        island_v = zeros(1, k_max);
        gcc_v    = zeros(1, k_max);
        effR_v   = zeros(1, k_max);

        for ki = 1:k_max
            k = k_vals(ki);
            removed = ord(1:min(k, length(ord)));
            out = cascade_dc(mpc, removed, overload_factor);

            yield_v(ki)  = out.yield;
            island_v(ki) = out.num_islands;
            gcc_v(ki)    = out.gcc_size;
            effR_v(ki)   = out.eff_resistance;
        end

        cascade_results.(sname).yield   = yield_v;
        cascade_results.(sname).islands = island_v;
        cascade_results.(sname).gcc     = gcc_v;
        cascade_results.(sname).effR    = effR_v;

        fprintf('    k=1: yield=%.3f | k=%d: yield=%.3f\n', ...
                yield_v(1), k_max, yield_v(end));
    end

    t_cascade = toc;
    fprintf('  Cascade simulations done in %.1f seconds.\n\n', t_cascade);

    % --- Step 5: Random baseline ---
    fprintf('[5/7] Computing random attack baseline (%d seeds)...\n', n_random_seeds);
    tic;
    random_stats = random_attack_baseline(mpc, k_max, n_random_seeds, overload_factor);
    t_random = toc;
    fprintf('  Random baseline done in %.1f seconds.\n\n', t_random);

    % --- Step 6: Sensitivity sweep ---
    fprintf('[6/7] Running sensitivity sweep for CoreHD...\n');
    tic;
    sweep = sensitivity_sweep(mpc, ord_corehd, k_max, 'CoreHD');
    t_sweep = toc;
    fprintf('  Sensitivity sweep done in %.1f seconds.\n\n', t_sweep);

    % --- Step 7: Plots and tables ---
    fprintf('[7/7] Generating plots and statistics...\n');

    plot_attack_curves(k_vals, cascade_results, strategy_names, ...
                       random_stats, case_name, run_dir);

    saveas(gcf, fullfile(run_dir, sprintf('%s_sensitivity.png', case_name)));

    T = compute_spearman_table(k_vals, cascade_results, strategy_names);
    writetable(T, fullfile(run_dir, sprintf('%s_spearman.csv', case_name)));

    % --- Save all results ---
    results.cascade_results = cascade_results;
    results.random_stats    = random_stats;
    results.sweep           = sweep;
    results.spearman_table  = T;
    results.k_vals          = k_vals;
    results.strategy_names  = strategy_names;
    results.case_name       = case_name;
    results.config.k_max           = k_max;
    results.config.overload_factor = overload_factor;
    results.config.n_random_seeds  = n_random_seeds;
    results.config.seed            = seed;
    results.config.timestamp       = timestamp;
    results.config.nbus            = nbus;
    results.config.n_edges         = n_edges;
    results.config.total_load_MW   = total_load;

    save_path = fullfile(run_dir, sprintf('%s_results.mat', case_name));
    save(save_path, 'results');

    % --- Summary ---
    fprintf('\n============================================================\n');
    fprintf('  BENCHMARK COMPLETE\n');
    fprintf('============================================================\n');
    fprintf('  Results saved to: %s\n', run_dir);
    fprintf('  Total runtime: %.1f seconds\n', t_gen + t_cascade + t_random + t_sweep);
    fprintf('\n  Key results at k=%d:\n', k_max);
    for s = 1:n_strat
        sname = strategy_names{s};
        fprintf('    %-18s yield=%.3f  islands=%d  gcc=%d\n', ...
            sname, ...
            cascade_results.(sname).yield(end), ...
            cascade_results.(sname).islands(end), ...
            cascade_results.(sname).gcc(end));
    end
    fprintf('    %-18s yield=%.3f (random mean)\n', 'Random', random_stats.yield_mean(end));
    fprintf('============================================================\n\n');
end
