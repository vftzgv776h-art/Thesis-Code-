function Reff = compute_eff_resistance(A)
% Effective graph resistance (Kirchhoff index): Reff = n * trace(L+)
% where L+ is the pseudoinverse of the graph Laplacian L = D - A.
%
% For disconnected graphs we compute Reff on the giant component and
% scale by the number of components, so the metric stays informative
% as the network fragments.

    n = size(A, 1);
    if n <= 1, Reff = 0; return; end

    A = (A | A');
    A = double(A);
    A = A - diag(diag(A));  % no self-loops

    G    = graph(A);
    bins = conncomp(G);
    n_components = max(bins);

    if n_components == 1
        Reff = reff_of_subgraph(A);
    else
        comp_sizes = histcounts(bins, 1:(n_components+1));
        [~, gcc_id] = max(comp_sizes);
        gcc_nodes = find(bins == gcc_id);
        A_gcc = A(gcc_nodes, gcc_nodes);
        Reff = reff_of_subgraph(A_gcc) * n_components;
    end

    Reff = max(Reff, 0);
end


function Reff = reff_of_subgraph(A_sub)
% Kirchhoff index of a guaranteed-connected subgraph.

    n = size(A_sub, 1);
    if n <= 1, Reff = 0; return; end

    deg = full(sum(A_sub, 2));
    L   = spdiags(deg, 0, n, n) - sparse(A_sub);

    if n <= 200
        Lp = pinv(full(L));
        Reff = n * trace(Lp);
    else
        % regularised sparse solve for larger graphs
        epsilon = 1e-6;
        L_reg = L + epsilon * speye(n);
        try
            Lp_approx = L_reg \ speye(n);
            Reff = n * trace(full(Lp_approx));
        catch
            warning('compute_eff_resistance: sparse solve failed, using degree approx');
            Reff = n * sum(1 ./ max(deg, 1));
        end
    end

    Reff = max(Reff, 0);
end
