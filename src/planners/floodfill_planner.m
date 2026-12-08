function planner = floodfill_planner()
%FLOODFILL_PLANNER Dynamic Flood Fill.
%   Keeps a distance-to-goal map built by breadth-first search from the
%   goal over the learned map. After every new wall reading the whole map
%   is rebuilt, and the robot moves to the open neighbour with the lowest
%   distance (ties go to the cell visited least).

planner = struct( ...
    'name', 'Dynamic Flood Fill', ...
    'onReset', @update_distances, ...
    'nextStep', @next_step, ...
    'afterSense', @update_distances, ...
    'shortestPath', @shortest_path, ...
    'speedBlockedReason', 'Logical stop');
end

function data = update_distances(data)
data.distances = flood_fill(data.goal, data.knownWalls, data.gridSize);
end

function [next, plannedCells] = next_step(current, data)
next = choose_next_cell(current, data.knownWalls, data.distances, data.visitCount, data.gridSize);
plannedCells = [];
end

function distances = flood_fill(goal, walls, n)
% Breadth-first search outwards from the goal: distance = moves to goal.
distances = inf(n, n);
distances(goal(1), goal(2)) = 0;

queue = goal;
head = 1;

while head <= size(queue, 1)
    current = queue(head, :);
    head = head + 1;

    currentDist = distances(current(1), current(2));
    neighbors = accessible_neighbors(current, walls, false(n, n), n);

    for i = 1:size(neighbors, 1)
        nb = neighbors(i, :);
        if isinf(distances(nb(1), nb(2)))
            distances(nb(1), nb(2)) = currentDist + 1;
            queue = [queue; nb]; %#ok<AGROW>
        end
    end
end
end

function next = choose_next_cell(current, knownWalls, distances, visitCount, n)
neighbors = accessible_neighbors(current, knownWalls, false(n, n), n);

next = [];
bestDist = inf;
bestVisits = inf;

for i = 1:size(neighbors, 1)
    nb = neighbors(i, :);
    d = distances(nb(1), nb(2));
    v = visitCount(nb(1), nb(2));

    if isinf(d)
        continue;
    end

    if d < bestDist || (d == bestDist && v < bestVisits)
        bestDist = d;
        bestVisits = v;
        next = nb;
    end
end
end

function [pathCells, moveCount, pathLength, reachable, distances] = shortest_path(startCell, goalCell, walls, n, cs, computeLength)
% Flood fill from the goal, then follow the parent links from the start.
if nargin < 6
    computeLength = true;
end
distances = inf(n, n);
parents = zeros(n, n, 2);

distances(goalCell(1), goalCell(2)) = 0;
queue = goalCell;
head = 1;

while head <= size(queue, 1)
    current = queue(head, :);
    head = head + 1;

    currentDist = distances(current(1), current(2));
    neighbors = accessible_neighbors(current, walls, false(n, n), n);

    for i = 1:size(neighbors, 1)
        nb = neighbors(i, :);
        if isinf(distances(nb(1), nb(2)))
            distances(nb(1), nb(2)) = currentDist + 1;
            parents(nb(1), nb(2), :) = current;
            queue = [queue; nb]; %#ok<AGROW>
        end
    end
end

pathCells = [];
moveCount = NaN;
pathLength = NaN;
reachable = false;

if isinf(distances(startCell(1), startCell(2)))
    return;
end

current = startCell;
pathCells = current;

while ~isequal(current, goalCell)
    next = squeeze(parents(current(1), current(2), :))';
    if all(next == 0)
        pathCells = [];
        return;
    end
    current = next;
    pathCells = [pathCells; current]; %#ok<AGROW>
end

reachable = true;
moveCount = distances(startCell(1), startCell(2));
if computeLength
    pathLength = trajectory_length(cell_path_to_robot_path(pathCells, cs));
end
end
