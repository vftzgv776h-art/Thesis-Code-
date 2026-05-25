function gcc_size = compute_gcc_size(A)
% Size of the largest connected component of A.

    n = size(A, 1);
    if n == 0 || nnz(A) == 0
        gcc_size = 1;
        return;
    end

    G = graph(A | A');
    bins = conncomp(G);
    counts = histcounts(bins, 1:(max(bins)+1));
    gcc_size = max(counts);
end
