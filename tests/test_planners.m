function tests = test_planners
%TEST_PLANNERS Checks on the planners and on the report mazes.
%   Run with:  runtests('tests')

tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.TestData.paths = {genpath(fullfile(root, 'src')), fullfile(root, 'examples')};
addpath(testCase.TestData.paths{:});
end

function teardownOnce(testCase)
rmpath(testCase.TestData.paths{:});
end

function test_both_planners_find_equally_short_paths(testCase)
% Flood fill (BFS) and A* must agree on the shortest number of moves.
ff = get_planner('floodfill');
as = get_planner('astar');
for k = 1:100
    rng(3000 + k);
    n = randi([2 12]);
    maze = random_maze(n, 'sparse');
    [~, ffMoves, ~, ffReach] = ff.shortestPath(maze.start, maze.goal, maze.walls, n, 1);
    [~, asMoves, ~, asReach] = as.shortestPath(maze.start, maze.goal, maze.walls, n, 1);
    verifyEqual(testCase, asReach, ffReach);
    verifyTrue(testCase, isequaln(asMoves, ffMoves));
end
end

function test_paths_never_cross_walls(testCase)
as = get_planner('astar');
for k = 1:50
    rng(4000 + k);
    n = randi([3 12]);
    maze = random_maze(n, 'perfect');
    cells = as.shortestPath(maze.start, maze.goal, maze.walls, n, 1);
    for i = 2:size(cells, 1)
        verifyFalse(testCase, is_move_blocked(cells(i-1, :), cells(i, :), maze.walls));
    end
end
end

function test_report_mazes_reproduce_report_move_counts(testCase)
% Exploration and speed-run moves reported in the project (one run each).
expected = struct( ...
    'floodfill', [14 12; 38 18; 30 20; 84 28], ...
    'astar',     [14 12; 38 18; 30 20; 78 28]);
mazes = report_mazes();
for planner = {'floodfill', 'astar'}
    for m = 1:numel(mazes)
        rows = simulate_maze(mazes(m), planner{1});
        verifyEqual(testCase, [rows.summary.explorationMoves rows.summary.speedRunMoves], ...
            expected.(planner{1})(m, :), sprintf('%s on %s', planner{1}, mazes(m).name));
        verifyEqual(testCase, rows.summary.speedRunMoves, rows.summary.trueOptimalMoves);
    end
end
end

function test_search_timing_mode_changes_only_timings(testCase)
% 'search' mode moves the path-length simulation out of the timer. Every
% result except the timings must stay exactly the same.
timingFields = {'planningTime', 'executionTime', ...
    'explorationPlanningTime', 'explorationExecutionTime', ...
    'speedRunPlanningTime', 'speedRunExecutionTime', ...
    'totalPlanningTime', 'totalExecutionTime', 'timestamp'};
mazes = report_mazes();
for k = 1:20
    rng(5000 + k);
    n = randi([4 16]);
    mazes(end+1) = random_maze(n, 'perfect', ...
        'Start', [1 1], 'Goal', ceil([n n] / 2)); %#ok<AGROW>
end
for planner = {'floodfill', 'astar'}
    for m = 1:numel(mazes)
        a = simulate_maze(mazes(m), planner{1}, [], 'submitted');
        b = simulate_maze(mazes(m), planner{1}, [], 'search');
        for part = {'exploration', 'speedRun', 'benchmark', 'summary'}
            ra = a.(part{1});
            rb = b.(part{1});
            if isempty(ra)
                verifyEmpty(testCase, rb);
                continue;
            end
            names = setdiff(fieldnames(ra), timingFields);
            for i = 1:numel(names)
                verifyTrue(testCase, isequaln(ra.(names{i}), rb.(names{i})), ...
                    sprintf('%s, %s, %s.%s', planner{1}, mazes(m).name, part{1}, names{i}));
            end
        end
    end
end
end

function test_verify_path_gives_optimal_speed_run(testCase)
% After 'verify-path' exploration the speed run must always reach the goal
% on the true shortest path, including on competition-size mazes.
mazes = report_mazes();
for k = 1:12
    rng(6000 + k);
    n = randi([8 16]);
    mazes(end+1) = random_maze(n, 'perfect', ...
        'Start', [1 1], 'Goal', ceil([n n] / 2)); %#ok<AGROW>
end
for planner = {'floodfill', 'astar'}
    for m = 1:numel(mazes)
        label = sprintf('%s on %s', planner{1}, mazes(m).name);
        rows = simulate_maze(mazes(m), planner{1}, [], 'search', 'verify-path');
        verifyTrue(testCase, rows.exploration.goalReached, label);
        verifyTrue(testCase, rows.speedRun.goalReached, label);
        verifyEqual(testCase, rows.speedRun.moves, rows.summary.trueOptimalMoves, label);
        verifyEqual(testCase, rows.benchmark.mapKnowledgeGapMoves, 0, label);
    end
end
end

function test_verify_path_unreachable_goal(testCase)
% With an unreachable goal the extra exploration never starts.
maze = new_maze(4, 'Start', [1 1], 'Goal', [4 4], ...
    'NorthWalls', [3 4], 'EastWalls', [4 3]);
rows = simulate_maze(maze, 'astar', [], [], 'verify-path');
verifyFalse(testCase, rows.exploration.goalReached);
verifyEmpty(testCase, rows.speedRun);
end

function test_competition_maze_options(testCase)
rng(1);
maze = random_maze(16, 'perfect', 'Start', [1 1], 'Goal', [8 8]);
verifyEqual(testCase, maze.start, [1 1]);
verifyEqual(testCase, maze.goal, [8 8]);
verifyEqual(testCase, size(maze.walls), [16 16 4]);
end

function test_unreachable_goal_is_reported(testCase)
% Goal boxed in by walls: exploration must stop and the speed run must not run.
maze = new_maze(4, 'Start', [1 1], 'Goal', [4 4], ...
    'NorthWalls', [3 4], 'EastWalls', [4 3]);
for planner = {'floodfill', 'astar'}
    rows = simulate_maze(maze, planner{1});
    verifyFalse(testCase, rows.exploration.goalReached);
    verifyEmpty(testCase, rows.speedRun);
    verifyFalse(testCase, rows.benchmark.benchmarkReachable);
end
end
