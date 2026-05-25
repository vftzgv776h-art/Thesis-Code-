function orders = centrality_baselines(A, W)
% Computes removal orders for four classical centrality methods:
% degree, betweenness, closeness, and electrical (impedance-weighted betweenness).
% Each output is a node index list sorted by descending centrality.
%
% Inputs:
%   A - binary adjacency (sparse)
%   W - susceptance-weighted adjacency
%
% Output struct fields:
%   orders.degree, orders.betweenness, orders.closeness, orders.electrical

    G_topo = graph(A);   % topology only
    n = size(A, 1);

    % --- Degree ---
    deg_scores = centrality(G_topo, 'degree');
    [~, orders.degree] = sort(deg_scores, 'descend');

    % --- Betweenness (topological) ---
    fprintf('  Computing betweenness centrality...\n');
    bc_scores = centrality(G_topo, 'betweenness');
    [~, orders.betweenness] = sort(bc_scores, 'descend');

    % --- Closeness ---
    cc_scores = centrality(G_topo, 'closeness');
    [~, orders.closeness] = sort(cc_scores, 'descend');

    % --- Electrical centrality (reactance-weighted betweenness) ---
    % Power follows low-impedance paths, not shortest hops, so we use
    % reactance (1/susceptance) as the edge cost.
    fprintf('  Computing electrical centrality...\n');

    W_full = full(W);
    W_full(W_full == 0) = NaN;
    W_react = 1 ./ W_full;            % invert susceptance to get reactance
    W_react(isnan(W_react)) = 0;

    [row, col] = find(triu(A));
    elec_weights = zeros(length(row), 1);
    for i = 1:length(row)
        x_val = W_react(row(i), col(i));
        if x_val > 0
            elec_weights(i) = x_val;
        else
            elec_weights(i) = 1e6;
        end
    end

    G_elec_bw = graph(row, col, elec_weights, n);
    ec_scores = centrality(G_elec_bw, 'betweenness', 'Cost', G_elec_bw.Edges.Weight);
    [~, orders.electrical] = sort(ec_scores, 'descend');

    fprintf('  Baseline centralities done.\n');
end
