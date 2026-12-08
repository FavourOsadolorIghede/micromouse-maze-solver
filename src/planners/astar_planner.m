function planner = astar_planner()
%ASTAR_PLANNER A* search with a Manhattan-distance heuristic.
%   During exploration the robot replans a full A* path from its current
%   cell to the goal on the learned map at every step, then takes only the
%   first move. Unknown walls count as open until sensed.

planner = struct( ...
    'name', 'A*', ...
    'onReset', [], ...
    'nextStep', @next_step, ...
    'afterSense', [], ...
    'shortestPath', @shortest_path, ...
    'speedBlockedReason', 'Blocked: no reachable path in learned map');
end

function [next, plannedCells] = next_step(current, data)
% In 'submitted' timing mode the path length is also simulated here, as in
% the version submitted with the report. In 'search' mode only the search
% runs, because exploration never uses that length.
computeLength = ~is_search_only(data);
[plannedCells, ~, ~, reachable] = astar_search(current, data.goal, data.knownWalls, ...
    data.gridSize, data.cellSize, computeLength);

if reachable && size(plannedCells, 1) >= 2
    next = plannedCells(2, :);
else
    next = [];
    plannedCells = [];
end
end

function [pathCells, moveCount, pathLength, reachable, distances] = shortest_path(startCell, goalCell, walls, n, cs, computeLength)
if nargin < 6
    computeLength = true;
end
[pathCells, moveCount, pathLength, reachable] = astar_search(startCell, goalCell, walls, n, cs, computeLength);
distances = [];   % A* keeps no distance map
end

function [pathCells, moveCount, pathLength, reachable] = astar_search(startCell, goalCell, walls, n, cs, computeLength)
% A* on a 4-connected grid, unit move cost, Manhattan heuristic.
% The open list is a plain array scanned for the lowest f-score (ties:
% lower heuristic, then lower g). Simple, but O(open list) per expansion.
pathCells = [];
moveCount = NaN;
pathLength = NaN;
reachable = false;

if isempty(startCell) || isempty(goalCell)
    return;
end

if isequal(startCell, goalCell)
    pathCells = startCell;
    moveCount = 0;
    pathLength = 0;
    reachable = true;
    return;
end

gScore = inf(n, n);
fScore = inf(n, n);
closedSet = false(n, n);
openMask = false(n, n);
cameFrom = zeros(n, n, 2);

gScore(startCell(1), startCell(2)) = 0;
fScore(startCell(1), startCell(2)) = manhattan(startCell, goalCell);

openList = startCell;
openMask(startCell(1), startCell(2)) = true;

while ~isempty(openList)
    currentIdx = best_open_node(openList, fScore, gScore, goalCell);
    current = openList(currentIdx, :);
    openList(currentIdx, :) = [];
    openMask(current(1), current(2)) = false;

    if isequal(current, goalCell)
        pathCells = reconstruct_path(cameFrom, startCell, goalCell);
        reachable = ~isempty(pathCells);
        break;
    end

    closedSet(current(1), current(2)) = true;
    neighbors = accessible_neighbors(current, walls, closedSet, n);

    for i = 1:size(neighbors, 1)
        nb = neighbors(i, :);
        tentativeG = gScore(current(1), current(2)) + 1;

        if tentativeG < gScore(nb(1), nb(2))
            cameFrom(nb(1), nb(2), :) = current;
            gScore(nb(1), nb(2)) = tentativeG;
            fScore(nb(1), nb(2)) = tentativeG + manhattan(nb, goalCell);

            if ~openMask(nb(1), nb(2))
                openList = [openList; nb]; %#ok<AGROW>
                openMask(nb(1), nb(2)) = true;
            end
        end
    end
end

if ~reachable
    pathCells = [];
    return;
end

moveCount = size(pathCells, 1) - 1;
if computeLength
    pathLength = trajectory_length(cell_path_to_robot_path(pathCells, cs));
end
end

function idx = best_open_node(openList, fScore, gScore, goalCell)
numOpen = size(openList, 1);
scores = zeros(numOpen, 3);

for k = 1:numOpen
    r = openList(k, 1);
    c = openList(k, 2);
    scores(k, 1) = fScore(r, c);
    scores(k, 2) = manhattan([r c], goalCell);
    scores(k, 3) = gScore(r, c);
end

% Lexicographic minimum: lowest f, then lowest h, then lowest g.
order = sortrows([(1:numOpen)' scores], 2:4);
idx = order(1, 1);
end

function pathCells = reconstruct_path(cameFrom, startCell, goalCell)
current = goalCell;
pathCells = current;

while ~isequal(current, startCell)
    parent = squeeze(cameFrom(current(1), current(2), :))';
    if all(parent == 0)
        pathCells = [];
        return;
    end
    current = parent;
    pathCells = [current; pathCells]; %#ok<AGROW>
end
end

function h = manhattan(cellA, cellB)
h = abs(cellA(1) - cellB(1)) + abs(cellA(2) - cellB(2));
end
