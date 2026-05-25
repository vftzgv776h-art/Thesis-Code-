function [A, W, bus_map] = build_graph_from_case(mpc)
% Converts a MATPOWER case into adjacency + susceptance-weighted matrices.
% Bus numbers in MATPOWER aren't always 1..N so we use a map to remap them.
%
% Outputs:
%   A       - binary adjacency (sparse)
%   W       - susceptance-weighted adjacency (1/x per edge)
%   bus_map - MATPOWER bus number -> internal index

    bus_nums = mpc.bus(:, 1);
    nbus     = length(bus_nums);

    % map bus numbers to clean indices 1..N
    bus_map = containers.Map(num2cell(bus_nums'), num2cell(1:nbus));

    branch  = mpc.branch;
    nbranch = size(branch, 1);

    from_idx = zeros(nbranch, 1);
    to_idx   = zeros(nbranch, 1);
    weights  = zeros(nbranch, 1);

    for i = 1:nbranch
        fb = branch(i, 1);
        tb = branch(i, 2);

        if ~isKey(bus_map, fb) || ~isKey(bus_map, tb)
            continue;
        end

        fi = bus_map(fb);
        ti = bus_map(tb);
        if fi == ti, continue; end  % skip self-loop

        x = branch(i, 4);  % reactance
        if x == 0
            w = 0;
        else
            w = 1 / max(abs(x), 1e-6);  % susceptance, guard against divide-by-zero
        end

        from_idx(i) = fi;
        to_idx(i)   = ti;
        weights(i)  = w;
    end

    valid    = from_idx > 0;
    from_idx = from_idx(valid);
    to_idx   = to_idx(valid);
    weights  = weights(valid);

    % symmetric sparse matrices (both directions)
    A = sparse([from_idx; to_idx], [to_idx; from_idx], ...
               ones(2*length(from_idx), 1), nbus, nbus);
    A = min(A, 1);  % handle parallel lines

    W = sparse([from_idx; to_idx], [to_idx; from_idx], ...
               [weights; weights], nbus, nbus);
end
