function T = compute_spearman_table(k_vals, results, strategy_names)
% Spearman rank correlation between k and each metric, for each strategy.
% Spearman = Pearson on rank-transformed data, so no toolbox needed.
%
% Expected signs:
%   yield   -> rho near -1  (drops with k)
%   islands -> rho near +1  (rises with k)
%   gcc     -> rho near -1
%   effR    -> rho near +1

    n_strat = length(strategy_names);

    strat_col   = cell(n_strat, 1);
    rho_yield   = zeros(n_strat, 1);
    rho_islands = zeros(n_strat, 1);
    rho_gcc     = zeros(n_strat, 1);
    rho_effR    = zeros(n_strat, 1);

    k_col  = k_vals(:);
    k_rank = manual_rank(k_col);

    for s = 1:n_strat
        sname = strategy_names{s};
        strat_col{s} = sname;

        if ~isfield(results, sname)
            rho_yield(s)   = NaN;
            rho_islands(s) = NaN;
            rho_gcc(s)     = NaN;
            rho_effR(s)    = NaN;
            continue;
        end

        rho_yield(s)   = pearson_corr(k_rank, manual_rank(results.(sname).yield(:)));
        rho_islands(s) = pearson_corr(k_rank, manual_rank(results.(sname).islands(:)));
        rho_gcc(s)     = pearson_corr(k_rank, manual_rank(results.(sname).gcc(:)));

        effR_vals = min(results.(sname).effR(:), 1e8);
        rho_effR(s) = pearson_corr(k_rank, manual_rank(effR_vals));
    end

    T = table(strat_col, rho_yield, rho_islands, rho_gcc, rho_effR, ...
              'VariableNames', {'Strategy', 'rho_yield', 'rho_islands', ...
                                'rho_gcc', 'rho_effR'});

    fprintf('\n=== Spearman Rank Correlation Table ===\n');
    fprintf('%-20s %12s %12s %12s %12s\n', ...
            'Strategy', 'rho_yield', 'rho_islands', 'rho_gcc', 'rho_effR');
    fprintf('%s\n', repmat('-', 1, 72));
    for s = 1:n_strat
        fprintf('%-20s %12.3f %12.3f %12.3f %12.3f\n', ...
            strat_col{s}, rho_yield(s), rho_islands(s), rho_gcc(s), rho_effR(s));
    end
    fprintf('\n');
end


function r = manual_rank(x)
% Rank transform with average-rank tie handling.
% e.g. [10 30 20 30] -> [1 3.5 2 3.5]

    x = x(:);
    n = numel(x);
    r = zeros(n, 1);

    [x_sorted, sort_idx] = sort(x);

    i = 1;
    while i <= n
        j = i;
        while j < n && x_sorted(j+1) == x_sorted(i)
            j = j + 1;
        end
        avg_rank = (i + j) / 2;
        r(sort_idx(i:j)) = avg_rank;
        i = j + 1;
    end
end


function rho = pearson_corr(x, y)
% Standard Pearson r. On ranked data this equals Spearman rho.

    x = x(:);
    y = y(:);

    if std(x) == 0 || std(y) == 0
        rho = 0;
        return;
    end

    x_dm = x - mean(x);
    y_dm = y - mean(y);

    rho = sum(x_dm .* y_dm) / sqrt(sum(x_dm.^2) * sum(y_dm.^2));
    rho = max(-1, min(1, rho));  % floating point clamp
end
