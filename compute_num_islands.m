function num_islands = compute_num_islands(A)
% Number of connected components (electrical islands).

    n = size(A, 1);
    if n == 0
        num_islands = 0;
        return;
    end

    if nnz(A) == 0
        num_islands = n;
        return;
    end

    G = graph(A | A');
    bins = conncomp(G);
    num_islands = max(bins);
end
