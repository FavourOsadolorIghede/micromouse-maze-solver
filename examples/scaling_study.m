%SCALING_STUDY Compare both planners on larger, competition-style mazes.
%   Generates seeded random mazes of 8x8, 12x12 and 16x16 (16x16 is the
%   classic micromouse competition size), with the start in the bottom-left
%   corner and the goal in the centre. Each maze is run with both planners,
%   both timing modes and both exploration modes:
%     timing      'submitted'     as in the report (includes the path-length
%                                 simulation in planning time)
%                 'search'        the search alone
%     exploration 'stop-at-goal'  stop at the first arrival (as in the report)
%                 'verify-path'   keep exploring until the shortest path is
%                                 fully sensed, then return to the start
%   Results are saved to results/scaling_study.csv and summarised below.
%
%   Takes a few minutes. Run from anywhere:
%     run('examples/scaling_study.m')

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')));

sizes = [8 12 16];
mazesPerSize = 10;
planners = {'floodfill', 'astar'};
timingModes = {'submitted', 'search'};
explorationModes = {'stop-at-goal', 'verify-path'};

% Warm up MATLAB's JIT so the first timed run is not penalised.
rng(1);
warm = random_maze(8, 'perfect', 'Start', [1 1], 'Goal', [4 4]);
for p = planners
    simulate_maze(warm, p{1}, [], 'search', 'verify-path');
end

results = table();
for n = sizes
    goal = [n n] / 2;   % one of the four centre cells
    for k = 1:mazesPerSize
        rng(10000 + 100*n + k);
        maze = random_maze(n, 'perfect', 'Start', [1 1], 'Goal', goal);
        maze.name = sprintf('Random_%dx%d_%02d', n, n, k);

        for p = planners
            for t = timingModes
                for e = explorationModes
                    rows = simulate_maze(maze, p{1}, [], t{1}, e{1});
                    results = [results; result_row(n, k, p{1}, t{1}, e{1}, rows)]; %#ok<AGROW>
                end
            end
        end
    end
    fprintf('%dx%d done\n', n, n);
end

outFile = fullfile(root, 'results', 'scaling_study.csv');
writetable(results, outFile);
fprintf('\nSaved %s\n', outFile);

% Summary over the mazes of each size (medians for moves, coverage and
% time). Moves and coverage do not depend on the timing mode, so they come
% from the 'search' runs.
%   Explored:   exploration reached the goal
%   Speed goal: the speed run reached the goal (it stops if the learned-map
%               path runs into a wall the robot never sensed)
%   Optimal:    the speed run reached the goal on the true shortest path
for e = explorationModes
    fprintf('\nExploration mode: %s\n', e{1});
    fprintf('%-6s %-10s %9s %8s %9s %10s %8s %10s %10s\n', 'Size', 'Planner', 'Explored', ...
        'Moves', 'Coverage', 'Speed goal', 'Optimal', 'ms (sub)', 'ms (srch)');
    for n = sizes
        for p = planners
            sel = results.gridSize == n & results.planner == p{1} & results.explorationMode == e{1};
            se = results(sel & results.timingMode == "search", :);
            su = results(sel & results.timingMode == "submitted", :);
            total = height(se);
            fprintf('%-6s %-10s %6d/%-2d %8.0f %8.0f%% %7d/%-2d %5d/%-2d %10.2f %10.2f\n', ...
                sprintf('%dx%d', n, n), p{1}, sum(se.explorationGoalReached), total, ...
                median(se.explorationMoves), 100 * median(se.coverage), ...
                sum(se.speedRunGoalReached), total, sum(se.speedRunOptimal), total, ...
                median(su.explorationPlanningMs), median(se.explorationPlanningMs));
        end
    end
end

function row = result_row(n, k, plannerName, timingMode, explorationMode, rows)
ex = rows.exploration;
s = rows.summary;
speedGoal = ~isempty(rows.speedRun) && rows.speedRun.goalReached;
row = table(n, k, string(plannerName), string(timingMode), string(explorationMode), ...
    ex.goalReached, ex.moves, ex.uniqueCellsVisited / n^2, ...
    speedGoal, s.speedRunMoves, s.trueOptimalMoves, ...
    speedGoal && isequal(s.speedRunMoves, s.trueOptimalMoves), ...
    1000 * ex.planningTime, 1000 * ex.planningTime / max(ex.moves, 1), ...
    'VariableNames', {'gridSize', 'maze', 'planner', 'timingMode', 'explorationMode', ...
    'explorationGoalReached', 'explorationMoves', 'coverage', ...
    'speedRunGoalReached', 'speedRunMoves', 'trueOptimalMoves', ...
    'speedRunOptimal', 'explorationPlanningMs', 'planningMsPerMove'});
end
