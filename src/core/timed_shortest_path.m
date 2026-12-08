function [pathCells, moveCount, pathLength, reachable, distances, elapsed] = ...
    timed_shortest_path(data, startCell, goalCell, walls)
%TIMED_SHORTEST_PATH Plan a shortest path and time it.
%   In 'submitted' timing mode the timer also covers simulating the robot
%   along the path to measure its length, as in the original code. In
%   'search' mode the length is measured after the timer stops, so elapsed
%   is the search time only. Both modes return the same path and length.

n = data.gridSize;
cs = data.cellSize;
searchOnly = is_search_only(data);

tPlan = tic;
[pathCells, moveCount, pathLength, reachable, distances] = ...
    data.planner.shortestPath(startCell, goalCell, walls, n, cs, ~searchOnly);
elapsed = toc(tPlan);

if searchOnly && reachable
    pathLength = trajectory_length(cell_path_to_robot_path(pathCells, cs));
end
end
