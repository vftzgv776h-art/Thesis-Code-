function removal_order = corehd_order(A)
% CoreHD dismantling: repeatedly remove the highest-degree node from the 2-core.
% More effective than plain degree because we focus on the backbone.
%
% Reference: Zdeborova, Zhang and Zhou, Scientific Reports 2016.

    G      = A;
    n      = size(A, 1);
    removed = false(n, 1);
    removal_order = zeros(n, 1);
    count  = 0;

    while any(~removed)
        core_nodes = find_two_core_nodes(G);

        if ~isempty(core_nodes)
            % highest-degree node within the 2-core subgraph
            sub_deg = full(sum(G(core_nodes, core_nodes), 2));
            [~, idx] = max(sub_deg);
            node_to_remove = core_nodes(idx);
        else
            % 2-core empty — fall back to highest-degree remaining node
            deg = full(sum(G, 2));
            deg(removed) = -Inf;
            [best_deg, node_to_remove] = max(deg);

            if best_deg <= 0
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
