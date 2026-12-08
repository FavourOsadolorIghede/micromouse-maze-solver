function [data, raw] = run_speed_run(data, snapshot, view)
%RUN_SPEED_RUN Phase 2: drive the shortest path on the learned map.
%   The path is planned once from the map learned during exploration. If
%   it crosses a wall the robot never sensed, the run stops there.

planner = data.planner;
trailColor = [0.90 0.20 0.80];
phaseTitle = ['Speed run - ' planner.name];

raw = init_phase_metrics();
raw.executed = true;
raw.phase = 'SpeedRun';

n = data.gridSize;
cs = data.cellSize;

data.knownWalls = snapshot.knownWalls;
data.knownMask = snapshot.knownMask;
data.sensedCells = snapshot.sensedCells;
data.visitCount = zeros(n, n);
data.distances = snapshot.distances;

current = data.start;
data.visitCount(current(1), current(2)) = 1;

[x, y] = cell_center(current, cs);
theta = 0;
trailX = x;
trailY = y;

view.status('Speed run phase started.');
tExecution = tic;

[plannedCells, ~, ~, reachable, distanceMap, planTime] = ...
    timed_shortest_path(data, data.start, data.goal, snapshot.knownWalls);
raw.planningTime = raw.planningTime + planTime;

if ~isempty(distanceMap)
    data.distances = distanceMap;
    raw.maxFloodValue = max_finite_value(distanceMap);
end

view.draw(data, phaseTitle, trailX, trailY, [x y theta], trailColor, plannedCells);
view.pause(0.10);

if isequal(current, data.goal)
    raw.goalReached = true;
    raw.terminationReason = 'Success: goal reached';
elseif ~reachable || size(plannedCells, 1) < 2
    raw.terminationReason = 'Blocked: no reachable path in learned map';
else
    for k = 2:size(plannedCells, 1)
        next = plannedCells(k, :);

        if is_move_blocked(current, next, data.walls)
            raw.terminationReason = planner.speedBlockedReason;
            break;
        end

        [targetX, targetY] = cell_center(next, cs);
        segment = differential_drive_control(x, y, theta, targetX, targetY);
        raw.pathLength = raw.pathLength + trajectory_length(segment);

        [trailX, trailY, x, y, theta] = view.animate( ...
            data, segment, trailX, trailY, phaseTitle, trailColor, plannedCells);

        current = next;
        raw.moves = raw.moves + 1;
        data.visitCount(current(1), current(2)) = data.visitCount(current(1), current(2)) + 1;

        view.status(sprintf('Speed run entered (%d,%d)', current(1), current(2)));
        view.pause(0.02);

        if isequal(current, data.goal)
            raw.goalReached = true;
            raw.terminationReason = 'Success: goal reached';
            break;
        end
    end

    if ~raw.goalReached && isempty(raw.terminationReason)
        raw.terminationReason = 'Logical stop';
    end
end

raw.executionTime = toc(tExecution);
raw.revisits = sum(max(data.visitCount(:) - 1, 0));
raw.uniqueCellsVisited = nnz(data.visitCount > 0);

if raw.goalReached
    view.draw(data, 'Speed run complete - goal reached', trailX, trailY, [x y theta], [0.85 0.10 0.75], plannedCells);
else
    view.draw(data, ['Speed run ended - ' raw.terminationReason], trailX, trailY, [x y theta], [0.90 0.50 0.20], plannedCells);
end
end
