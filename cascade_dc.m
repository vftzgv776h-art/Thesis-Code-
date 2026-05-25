function out = cascade_dc(mpc_original, removed_indices, overload_factor)
% DC power flow cascade simulation after removing a set of buses.
% Removes the listed buses, runs rundcpf, trips overloaded lines, repeats.
%
% Inputs:
%   mpc_original    - MATPOWER case struct
%   removed_indices - row indices into mpc.bus to remove
%   overload_factor - line trip threshold (1.0 = trip at RATE_A)
%
% Output struct:
%   out.yield, out.num_islands, out.gcc_size, out.eff_resistance
%   out.iterations, out.converged, out.stable

    if nargin < 3, overload_factor = 1.0; end

    mpc   = mpc_original;
    mpopt = mpoption('verbose', 0, 'out.all', 0);

    % --- Apply node removal ---
    % Set bus type = 4 (isolated), zero load, take gens offline, disconnect branches.
    % Don't delete rows or MATPOWER's branch indexing breaks.
    for idx = removed_indices(:)'
        bus_num = mpc.bus(idx, 1);

        mpc.bus(idx, 2) = 4;   % type 4 = isolated
        mpc.bus(idx, 3) = 0;   % PD = 0
        mpc.bus(idx, 4) = 0;   % QD = 0

        if isfield(mpc, 'gen') && ~isempty(mpc.gen)
            at_bus = mpc.gen(:, 1) == bus_num;
            mpc.gen(at_bus, 8) = 0;  % gen status = off
            mpc.gen(at_bus, 2) = 0;  % PG = 0
        end

        connected = (mpc.branch(:, 1) == bus_num) | (mpc.branch(:, 2) == bus_num);
        mpc.branch(connected, 11) = 0;
    end

    % If we removed the slack bus, promote a new one or rundcpf fails
    bus_types = mpc.bus(:, 2);
    if ~any(bus_types == 3)
        first_active = find(bus_types ~= 4, 1);
        if ~isempty(first_active)
            mpc.bus(first_active, 2) = 3;
        end
    end

    % --- Cascade loop ---
    max_iter  = 30;
    stable    = false;
    converged = true;

    for iter = 1:max_iter
        try
            results = rundcpf(mpc, mpopt);
        catch ME
            warning('cascade_dc: rundcpf error at iter %d: %s', iter, ME.message);
            converged = false;
            break;
        end

        if results.success == 0
            converged = false;
            break;
        end

        % results.branch only has in-service branches.
        % mpc.branch keeps all rows including tripped ones.
        % These arrays have different sizes after lines trip, so align them.
        active_idx = find(mpc.branch(:, 11) == 1);
        n_active_in_mpc     = length(active_idx);
        n_active_in_results = size(results.branch, 1);

        if n_active_in_results == 0
            stable = true;
            break;
        end

        n_check = min(n_active_in_mpc, n_active_in_results);
        active_idx_check = active_idx(1:n_check);

        PF     = abs(results.branch(1:n_check, 14));  % col 14 = real power flow (MW)
        RATE_A = mpc.branch(active_idx_check, 6);     % col 6 = thermal rating (MW)

        overloaded = (RATE_A > 0) & (PF > overload_factor * RATE_A);

        if ~any(overloaded)
            stable = true;
            break;
        end

        mpc.branch(active_idx_check(overloaded), 11) = 0;
    end

    % --- Compute output metrics ---
    surviving_branches = mpc.branch(mpc.branch(:, 11) == 1, :);
    mpc_for_graph = mpc;
    mpc_for_graph.branch = surviving_branches;
    [A_final, ~, ~] = build_graph_from_case(mpc_for_graph);

    orig_load    = sum(mpc_original.bus(:, 3));
    current_load = sum(mpc.bus(mpc.bus(:, 2) ~= 4, 3));

    if orig_load > 0
        out.yield = current_load / orig_load;
    else
        out.yield = 0;
    end

    out.num_islands    = compute_num_islands(A_final);
    out.gcc_size       = compute_gcc_size(A_final);
    out.eff_resistance = compute_eff_resistance(A_final);
    out.iterations     = iter;
    out.converged      = converged;
    out.stable         = stable;
    out.final_case     = mpc;
end
