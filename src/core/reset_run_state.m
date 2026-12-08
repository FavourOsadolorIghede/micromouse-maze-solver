function data = reset_run_state(data)
%RESET_RUN_STATE Forget everything learned: only the outer walls are known.
%   Unknown internal walls are stored as 0 (open). This is the optimistic
%   assumption both planners use until a wall is sensed.

n = data.gridSize;

data.visitCount = zeros(n, n);
data.sensedCells = false(n, n);
data.knownWalls = add_boundary_walls(zeros(n, n, 4));
data.knownMask = logical(add_boundary_walls(zeros(n, n, 4)));
data.distances = [];

% Planners that keep a distance map (flood fill) build it here.
if ~isempty(data.goal) && ~isempty(data.planner.onReset)
    data = data.planner.onReset(data);
end
end
