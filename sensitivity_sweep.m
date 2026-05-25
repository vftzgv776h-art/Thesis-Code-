function sweep_results = sensitivity_sweep(mpc, removal_order, k_max, strategy_name)
% Runs the cascade at three overload thresholds (0.8, 1.0, 1.2 of RATE_A)
% to check whether results depend on the threshold assumption.

    of_values  = [0.8, 1.0, 1.2];
    of_labels  = {'of08', 'of10', 'of12'};
    of_display = {'80% rating', '100% rating (baseline)', '120% rating'};

    k_vals = 1:min(k_max, length(removal_order));
    sweep_results.k_vals = k_vals;

    for f = 1:length(of_values)
        of = of_values(f);
        label = of_labels{f};
        fprintf('  Sensitivity: overload_factor = %.1f...\n', of);

        yield_v  = zeros(size(k_vals));
        island_v = zeros(size(k_vals));
        gcc_v    = zeros(size(k_vals));
        effR_v   = zeros(size(k_vals));

        for ki = 1:length(k_vals)
            k = k_vals(ki);
            removed = removal_order(1:k);
            out = cascade_dc(mpc, removed, of);

            yield_v(ki)  = out.yield;
            island_v(ki) = out.num_islands;
            gcc_v(ki)    = out.gcc_size;
            effR_v(ki)   = out.eff_resistance;
        end

        sweep_results.(label).yield   = yield_v;
        sweep_results.(label).islands = island_v;
        sweep_results.(label).gcc     = gcc_v;
        sweep_results.(label).effR    = effR_v;
        sweep_results.(label).of      = of;
        sweep_results.(label).display = of_display{f};
    end

    % --- Plot ---
    figure('Name', sprintf('Sensitivity sweep: %s', strategy_name), ...
           'Position', [300 100 700 500]);
    hold on; grid on; box on;

    colours = {[0.2 0.6 1.0], [0.1 0.1 0.1], [1.0 0.3 0.1]};
    styles  = {'--', '-', ':'};

    for f = 1:length(of_values)
        label = of_labels{f};
        plot(k_vals, sweep_results.(label).yield, styles{f}, ...
             'Color', colours{f}, 'LineWidth', 2, ...
             'DisplayName', of_display{f});
    end

    xlabel('Number of buses removed (k)', 'FontSize', 12);
    ylabel('Served load ratio (yield)', 'FontSize', 12);
    title(sprintf('Sensitivity to overload threshold — %s', strategy_name), ...
          'FontSize', 13);
    legend('Location', 'southwest', 'FontSize', 10);
    ylim([0 1.05]);
    set(gca, 'FontSize', 11);

    fprintf('  Sensitivity sweep complete.\n');
end
