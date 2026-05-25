function core_nodes = find_two_core_nodes(A)
% Returns nodes in the 2-core of A (every node has degree >= 2).
% Iteratively strips leaf nodes until none remain.

    G  = A;
    n  = size(A, 1);
    in = true(n, 1);

    changed = true;
    while changed
        changed = false;
        deg = full(sum(G, 2));

        strip = find(in & deg < 2);
        if ~isempty(strip)
            G(strip, :) = 0;
            G(:, strip) = 0;
            in(strip)   = false;
            changed     = true;
        end
    end

    core_nodes = find(in);
end
