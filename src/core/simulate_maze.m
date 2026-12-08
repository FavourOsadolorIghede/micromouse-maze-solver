function rows = simulate_maze(maze, plannerName, view, timingMode, explorationMode)
%SIMULATE_MAZE Run one full test without the GUI.
%   rows = SIMULATE_MAZE(maze, 'floodfill') or SIMULATE_MAZE(maze, 'astar')
%   returns the same result rows the app exports to Excel.
%   view: a view to watch or record the run (default: silent, null_view).
%   timingMode: 'submitted' (default) times planning as in the report;
%       'search' times the search alone. Moves and paths are the same.
%   explorationMode: 'stop-at-goal' (default, as in the report) or
%       'verify-path' (keep exploring until the shortest path is known,
%       then return to the start).
%
%   Example:
%     rows = simulate_maze(maze, 'astar', [], 'search', 'verify-path');

if nargin < 3 || isempty(view)
    view = null_view();
end
if nargin < 4
    timingMode = [];
end
if nargin < 5
    explorationMode = [];
end

data = maze_to_run_data(maze, get_planner(plannerName), timingMode, explorationMode);
meta = make_run_meta(data, 1, 'RunGroup_001', maze.name, maze.type);
[~, rows] = run_trial(data, meta, view);
end
