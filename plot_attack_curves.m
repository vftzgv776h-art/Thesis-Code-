function plot_attack_curves(k_vals, results, strategy_names, random_stats, case_name, save_dir)
% Generates the four attack-curve figures: yield, islands, gcc, eff resistance.
% Each plot shows all strategies plus the random baseline as a shaded band.

    if nargin < 6, save_dir = 'runs/'; end
    if ~exist(save_dir, 'dir'), mkdir(save_dir); end

    colours = {
        [0.85, 0.10, 0.10], ...  % CoreHD
        [0.00, 0.45, 0.70], ...  % CI
        [0.90, 0.60, 0.00], ...  % Degree
        [0.35, 0.70, 0.90], ...  % Betweenness
        [0.00, 0.60, 0.50], ...  % Closeness
        [0.80, 0.40, 0.00]       % Electrical
    };
    markers = {'o-', 's-', '^-', 'd-', 'v-', 'p-'};
    linewidths = [2.5, 2.5, 1.5, 1.5, 1.5, 1.5];

    n_strat = length(strategy_names);

    % --- Figure 1: Yield ---
    figure('Name', sprintf('%s: Yield vs k', case_name), 'Position', [100 100 700 500]);
    hold on; grid on; box on;

    draw_random_band(k_vals, random_stats.yield_mean, random_stats.yield_std, 'Random');

    for s = 1:n_strat
        sname = strategy_names{s};
        if ~isfield(results, sname), continue; end
        c = colours{min(s, length(colours))};
        m = markers{min(s, length(markers))};
        lw = linewidths(min(s, length(linewidths)));
        plot(k_vals, results.(sname).yield, m, ...
             'Color', c, 'LineWidth', lw, ...
             'MarkerFaceColor', c, 'MarkerSize', 5, ...
             'DisplayName', format_strategy_name(sname));
    end

    xlabel('Number of buses removed (k)', 'FontSize', 12);
    ylabel('Served load ratio (yield)', 'FontSize', 12);
    title(sprintf('Cascade yield under node attacks — %s', case_name), 'FontSize', 13);
    legend('Location', 'southwest', 'FontSize', 10);
    ylim([0 1.05]);
    xlim([0 max(k_vals)+0.5]);
    set(gca, 'FontSize', 11);
    save_fig(gcf, save_dir, sprintf('%s_yield_vs_k', case_name));

    % --- Figure 2: Islands ---
    figure('Name', sprintf('%s: Islands vs k', case_name), 'Position', [150 100 700 500]);
    hold on; grid on; box on;

    draw_random_band(k_vals, random_stats.islands_mean, random_stats.islands_std, 'Random');

    for s = 1:n_strat
        sname = strategy_names{s};
        if ~isfield(results, sname), continue; end
        c = colours{min(s, length(colours))};
        m = markers{min(s, length(markers))};
        lw = linewidths(min(s, length(linewidths)));
        plot(k_vals, results.(sname).islands, m, ...
             'Color', c, 'LineWidth', lw, ...
             'MarkerFaceColor', c, 'MarkerSize', 5, ...
             'DisplayName', format_strategy_name(sname));
    end

    xlabel('Number of buses removed (k)', 'FontSize', 12);
    ylabel('Number of islands', 'FontSize', 12);
    title(sprintf('Network fragmentation — %s', case_name), 'FontSize', 13);
    legend('Location', 'northwest', 'FontSize', 10);
    xlim([0 max(k_vals)+0.5]);
    set(gca, 'FontSize', 11);
    save_fig(gcf, save_dir, sprintf('%s_islands_vs_k', case_name));

    % --- Figure 3: GCC ---
    figure('Name', sprintf('%s: GCC vs k', case_name), 'Position', [200 100 700 500]);
    hold on; grid on; box on;

    draw_random_band(k_vals, random_stats.gcc_mean, random_stats.gcc_std, 'Random');

    for s = 1:n_strat
        sname = strategy_names{s};
        if ~isfield(results, sname), continue; end
        c = colours{min(s, length(colours))};
        m = markers{min(s, length(markers))};
        lw = linewidths(min(s, length(linewidths)));
        plot(k_vals, results.(sname).gcc, m, ...
             'Color', c, 'LineWidth', lw, ...
             'MarkerFaceColor', c, 'MarkerSize', 5, ...
             'DisplayName', format_strategy_name(sname));
    end

    xlabel('Number of buses removed (k)', 'FontSize', 12);
    ylabel('Giant component size (nodes)', 'FontSize', 12);
    title(sprintf('Giant connected component — %s', case_name), 'FontSize', 13);
    legend('Location', 'southwest', 'FontSize', 10);
    xlim([0 max(k_vals)+0.5]);
    set(gca, 'FontSize', 11);
    save_fig(gcf, save_dir, sprintf('%s_gcc_vs_k', case_name));

    % --- Figure 4: Effective resistance ---
    figure('Name', sprintf('%s: Eff. Resistance vs k', case_name), 'Position', [250 100 700 500]);
    hold on; grid on; box on;

    cap = 1e5;  % cap huge values to keep plot readable
    rand_effR_mean = min(random_stats.effR_mean, cap);
    rand_effR_std  = min(random_stats.effR_std,  cap);
    draw_random_band(k_vals, rand_effR_mean, rand_effR_std, 'Random');

    for s = 1:n_strat
        sname = strategy_names{s};
        if ~isfield(results, sname), continue; end
        c = colours{min(s, length(colours))};
        m = markers{min(s, length(markers))};
        lw = linewidths(min(s, length(linewidths)));
        effR_plot = min(results.(sname).effR, cap);
        plot(k_vals, effR_plot, m, ...
             'Color', c, 'LineWidth', lw, ...
             'MarkerFaceColor', c, 'MarkerSize', 5, ...
             'DisplayName', format_strategy_name(sname));
    end

    xlabel('Number of buses removed (k)', 'FontSize', 12);
    ylabel('Effective graph resistance', 'FontSize', 12);
    title(sprintf('Effective graph resistance — %s', case_name), 'FontSize', 13);
    legend('Location', 'northwest', 'FontSize', 10);
    xlim([0 max(k_vals)+0.5]);
    set(gca, 'FontSize', 11);
    save_fig(gcf, save_dir, sprintf('%s_effR_vs_k', case_name));

    fprintf('All plots saved to: %s\n', save_dir);
end


function draw_random_band(k_vals, mean_vals, std_vals, label)
    upper = mean_vals + std_vals;
    lower = mean_vals - std_vals;

    fill([k_vals, fliplr(k_vals)], [upper, fliplr(lower)], ...
         [0.75 0.75 0.75], 'FaceAlpha', 0.35, 'EdgeColor', 'none', ...
         'DisplayName', [label, ' (±1σ)']);

    plot(k_vals, mean_vals, '--', ...
         'Color', [0.5 0.5 0.5], 'LineWidth', 1.5, ...
         'DisplayName', [label, ' (mean)']);
end


function name_str = format_strategy_name(sname)
    switch sname
        case 'corehd',      name_str = 'CoreHD';
        case 'ci',          name_str = 'Collective Influence (CI)';
        case 'degree',      name_str = 'Degree centrality';
        case 'betweenness', name_str = 'Betweenness centrality';
        case 'closeness',   name_str = 'Closeness centrality';
        case 'electrical',  name_str = 'Electrical centrality';
        otherwise,          name_str = sname;
    end
end


function save_fig(fig, dir, name)
    if ~exist(dir, 'dir'), mkdir(dir); end
    base = fullfile(dir, name);
    saveas(fig, [base, '.fig']);
    saveas(fig, [base, '.png']);
end
