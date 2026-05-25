function stats = random_attack_baseline(mpc, k_max, n_seeds, overload_factor)
% Random node removal cascade baseline, averaged over n_seeds trials.
% Each seed picks a random node order and runs the cascade.
% Returns mean and std at each k for all four metrics.

    if nargin < 4, overload_factor = 1.0; end

    nbus  = size(mpc.bus, 1);
    k_max = min(k_max, nbus - 1);
    k_vals = 1:k_max;

    yield_mat  = zeros(n_seeds, k_max);
    island_mat = zeros(n_seeds, k_max);
    gcc_mat    = zeros(n_seeds, k_max);
    effR_mat   = zeros(n_seeds, k_max);

    fprintf('  Running %d random attack seeds...\n', n_seeds);

    for s = 1:n_seeds
        rng(s * 1000);  % reproducible per-seed
        rand_order = randperm(nbus);

        for ki = 1:k_max
            k = k_vals(ki);
            removed = rand_order(1:k);
            out = cascade_dc(mpc, removed, overload_factor);

            yield_mat(s, ki)  = out.yield;
            island_mat(s, ki) = out.num_islands;
            gcc_mat(s, ki)    = out.gcc_size;
            effR_mat(s, ki)   = out.eff_resistance;
        end

        if mod(s, 5) == 0
            fprintf('    Completed %d / %d seeds\n', s, n_seeds);
        end
    end

    stats.yield_mean   = mean(yield_mat,  1);
    stats.yield_std    = std(yield_mat,   0, 1);
    stats.islands_mean = mean(island_mat, 1);
    stats.islands_std  = std(island_mat,  0, 1);
    stats.gcc_mean     = mean(gcc_mat,    1);
    stats.gcc_std      = std(gcc_mat,     0, 1);
    stats.effR_mean    = mean(effR_mat,   1);
    stats.effR_std     = std(effR_mat,    0, 1);

    fprintf('  Random baseline complete.\n');
end
