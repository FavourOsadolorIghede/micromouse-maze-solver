function [data, raw, snapshot] = run_exploration(data, view)
%RUN_EXPLORATION Phase 1: drive from start to goal while learning the maze.
%   At every cell the robot senses its four walls, the planner chooses the
%   next cell on the learned map, and the differential-drive model drives
%   there. The run ends at the goal, when no path exists in the learned
%   map, on stagnation, or after n*n*8 steps.
%
%   With data.explorationMode = 'verify-path' the robot keeps exploring
%   after reaching the goal until the shortest path on its map is fully
%   sensed, then returns to the start (see verify_shortest_path below).
%   The default, 'stop-at-goal', is the behaviour of the submitted version.
%
%   Returns the updated state, raw metrics and a snapshot of the learned
%   map that the speed run and benchmark use.

planner = data.planner;
trailColor = [0.10 0.80 0.80];
phaseTitle = ['Exploration - ' planner.name];

raw = init_phase_metrics();
raw.executed = true;
raw.phase = 'Exploration';

n = data.gridSize;
cs = data.cellSize;

data = reset_run_state(data);

current = data.start;
data.visitCount(current(1), current(2)) = 1;
cellHistory = current;

[x, y] = cell_center(current, cs);
theta = 0;
trailX = x;
trailY = y;
plannedCells = [];
maxFloodObserved = NaN;

tExecution = tic;

[data, newCellSensed] = sense_cell(data, current);
raw.cellsSensed = raw.cellsSensed + newCellSensed;
[data, raw, maxFloodObserved] = update_after_sensing(data, raw, maxFloodObserved);

view.draw(data, phaseTitle, trailX, trailY, [x y theta], trailColor, plannedCells);
view.status('Exploration phase started.');
view.pause(0.10);

if isequal(current, data.goal)
    raw.goalReached = true;
    raw.terminationReason = 'Success: goal reached';
else
    maxSteps = n * n * 8;
    stepCount = 0;

    while stepCount < maxSteps
        tPlan = tic;
        [next, plannedCells] = planner.nextStep(current, data);
        raw.planningTime = raw.planningTime + toc(tPlan);

        if isempty(next)
            raw.terminationReason = 'Blocked: no reachable path in known map';
            break;
        end

        [targetX, targetY] = cell_center(next, cs);
        segment = differential_drive_control(x, y, theta, targetX, targetY);
        raw.pathLength = raw.pathLength + trajectory_length(segment);

        stepTitle = sprintf('%s - step %d', phaseTitle, stepCount + 1);
        [trailX, trailY, x, y, theta] = view.animate( ...
            data, segment, trailX, trailY, stepTitle, trailColor, plannedCells);

        current = next;
        stepCount = stepCount + 1;
        raw.moves = raw.moves + 1;
        data.visitCount(current(1), current(2)) = data.visitCount(current(1), current(2)) + 1;
        cellHistory = [cellHistory; current]; %#ok<AGROW>

        [data, newCellSensed] = sense_cell(data, current);
        raw.cellsSensed = raw.cellsSensed + newCellSensed;
        [data, raw, maxFloodObserved] = update_after_sensing(data, raw, maxFloodObserved);

        view.draw(data, stepTitle, trailX, trailY, [x y theta], trailColor, plannedCells);
        view.status(sprintf('Exploration entered (%d,%d)', current(1), current(2)));
        view.pause(0.03);

        if isequal(current, data.goal)
            raw.goalReached = true;
            raw.terminationReason = 'Success: goal reached';
            break;
        end

        if detect_stagnation(cellHistory, data.visitCount, n)
            raw.terminationReason = 'Stagnation: excessive revisits';
            break;
        end
    end

    if ~raw.goalReached && isempty(raw.terminationReason)
        if stepCount >= maxSteps
            raw.terminationReason = 'Timeout: max steps exceeded';
        else
            raw.terminationReason = 'Logical stop';
        end
    end
end

if raw.goalReached && strcmp(exploration_mode(data), 'verify-path')
    robot = struct('cell', current, 'x', x, 'y', y, 'theta', theta, ...
        'trailX', trailX, 'trailY', trailY);
    [data, raw, robot, plannedCells, maxFloodObserved] = verify_shortest_path( ...
        data, raw, robot, maxFloodObserved, view, phaseTitle, trailColor);
    x = robot.x; y = robot.y; theta = robot.theta;
    trailX = robot.trailX; trailY = robot.trailY;
end

raw.executionTime = toc(tExecution);
raw.revisits = sum(max(data.visitCount(:) - 1, 0));
raw.uniqueCellsVisited = nnz(data.visitCount > 0);
raw.maxFloodValue = maxFloodObserved;

snapshot = struct( ...
    'knownWalls', data.knownWalls, ...
    'knownMask', data.knownMask, ...
    'sensedCells', data.sensedCells, ...
    'distances', data.distances);

if raw.goalReached
    view.draw(data, 'Exploration complete - goal reached', trailX, trailY, [x y theta], [0.00 0.70 0.70], plannedCells);
else
    view.draw(data, ['Exploration ended - ' raw.terminationReason], trailX, trailY, [x y theta], [0.90 0.50 0.20], plannedCells);
end
end

function [data, raw, robot, plannedCells, maxFloodObserved] = verify_shortest_path( ...
    data, raw, robot, maxFloodObserved, view, phaseTitle, trailColor)
% Keep exploring after the first arrival at the goal, as real micromice do.
% While the shortest start-to-goal path on the learned map still crosses
% cells the robot has never sensed, drive to the nearest of them. Once every
% cell on that path has been sensed, all its walls are known, so the path
% really exists; and because unknown walls were assumed open, no true path
% can be shorter. The robot then drives back to the start.
% Moves and planning time are added to the exploration totals.

n = data.gridSize;
cs = data.cellSize;
maxSteps = n * n * 8;
target = [];

for step = 1:maxSteps
    [learnedPath, planTime] = plan(data, data.start, data.goal);
    raw.planningTime = raw.planningTime + planTime;

    isUnseen = ~data.sensedCells(sub2ind([n n], learnedPath(:, 1), learnedPath(:, 2)));
    unseen = learnedPath(isUnseen, :);

    if isempty(unseen)
        if isequal(robot.cell, data.start)
            plannedCells = learnedPath;
            return;
        end
        target = data.start;
        stage = 'returning to start';
    else
        if isempty(target) || data.sensedCells(target(1), target(2)) || isequal(target, data.start)
            dist = sum(abs(unseen - robot.cell), 2);
            [~, idx] = min(dist);
            target = unseen(idx, :);
        end
        stage = 'checking the shortest path';
    end

    [route, planTime] = plan(data, robot.cell, target);
    raw.planningTime = raw.planningTime + planTime;
    plannedCells = route;
    if size(route, 1) < 2
        break;   % cannot happen on a reachable maze; kept as a safeguard
    end
    next = route(2, :);

    [targetX, targetY] = cell_center(next, cs);
    segment = differential_drive_control(robot.x, robot.y, robot.theta, targetX, targetY);
    raw.pathLength = raw.pathLength + trajectory_length(segment);

    stepTitle = sprintf('%s - %s', phaseTitle, stage);
    [robot.trailX, robot.trailY, robot.x, robot.y, robot.theta] = view.animate( ...
        data, segment, robot.trailX, robot.trailY, stepTitle, trailColor, plannedCells);

    robot.cell = next;
    raw.moves = raw.moves + 1;
    data.visitCount(next(1), next(2)) = data.visitCount(next(1), next(2)) + 1;

    [data, newCellSensed] = sense_cell(data, next);
    raw.cellsSensed = raw.cellsSensed + newCellSensed;
    [data, raw, maxFloodObserved] = update_after_sensing(data, raw, maxFloodObserved);

    view.draw(data, stepTitle, robot.trailX, robot.trailY, ...
        [robot.x robot.y robot.theta], trailColor, plannedCells);
    view.pause(0.03);
end
plannedCells = [];
end

function [pathCells, elapsed] = plan(data, fromCell, toCell)
% Shortest path on the learned map with the robot's own planner.
tPlan = tic;
pathCells = data.planner.shortestPath(fromCell, toCell, data.knownWalls, ...
    data.gridSize, data.cellSize, false);
elapsed = toc(tPlan);
end

function [data, raw, maxFloodObserved] = update_after_sensing(data, raw, maxFloodObserved)
% Planners that keep a distance map (Dynamic Flood Fill) update it after
% every new sensor reading. This counts as planning time.
if ~isempty(data.planner.afterSense)
    tPlan = tic;
    data = data.planner.afterSense(data);
    raw.planningTime = raw.planningTime + toc(tPlan);
end
maxFloodObserved = max_ignoring_nan(maxFloodObserved, max_finite_value(data.distances));
end

function m = max_ignoring_nan(a, b)
if isnan(a)
    m = b;
elseif isnan(b)
    m = a;
else
    m = max(a, b);
end
end
