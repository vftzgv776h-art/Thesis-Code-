function removal_order = ci_order(A, ell)
% Collective Influence dismantling at radius ell.
% CI_ell(i) = (deg(i)-1) * sum of (deg(j)-1) for j at distance exactly ell.
% Greedy adaptive removal: recompute CI after each removal.
%
% Reference: Morone & Makse, Nature 2015.

    if nargin < 2, ell = 2; end

    G      = A;
    n      = size(A, 1);
    removed = false(n, 1);
    removal_order = zeros(n, 1);
    count  = 0;

    while true
        active = find(~removed);
        if isempty(active), break; end

        deg = full(sum(G, 2));
        ci_scores = zeros(n, 1);

        for i = active'
            if deg(i) == 0, continue; end

            dist_ell_nodes = get_nodes_at_distance(G, i, ell);
            excess_i     = deg(i) - 1;
            excess_bound = sum(max(deg(dist_ell_nodes) - 1, 0));
            ci_scores(i) = excess_i * excess_bound;
        end

        ci_scores(removed) = -1;
        [best_ci, node_to_remove] = max(ci_scores);

        % If CI is all zero (graph is mostly trees/isolates), fall back to degree
        if best_ci <= 0
            deg_copy = deg;
            deg_copy(removed) = -1;
            [best_deg, node_to_remove] = max(deg_copy);

            if best_deg <= 0
                % nothing left to attack — dump remaining nodes
                leftover = find(~removed);
                for i = 1:length(leftover)
                    count = count + 1;
                    removal_order(count) = leftover(i);
                end
                break;
            end
        end

        count = count + 1;
        removal_order(count) = node_to_remove;
        removed(node_to_remove) = true;
        G(node_to_remove, :) = 0;
        G(:, node_to_remove) = 0;
    end

    removal_order = removal_order(1:count);
end


function target_nodes = get_nodes_at_distance(A, src, ell)
% BFS to find all nodes at exactly distance ell from src.

    n    = size(A, 1);
    dist = -ones(n, 1);
    dist(src) = 0;
    queue = src;

    while ~isempty(queue)
        v = queue(1);
        queue(1) = [];

        if dist(v) >= ell, continue; end

        nbrs = find(A(v, :));
        for nb = nbrs
            if dist(nb) == -1
                dist(nb) = dist(v) + 1;
                queue(end+1) = nb; %#ok<AGROW>
            end
        end
    end

    target_nodes = find(dist == ell);
end
