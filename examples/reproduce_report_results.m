%REPRODUCE_REPORT_RESULTS Run both planners on the four report mazes.
%   Prints moves (exploration and speed run), the true optimum and the
%   median exploration planning time over five runs. Move counts are exact
%   and match the report; planning times depend on the computer.

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')));
addpath(fullfile(root, 'examples'));

mazes = report_mazes();
planners = {'floodfill', 'astar'};
repeats = 5;

simulate_maze(mazes(1), 'floodfill');   % warm-up so the first timing is fair
simulate_maze(mazes(1), 'astar');

results = table();
for m = 1:numel(mazes)
    for p = 1:numel(planners)
        times = zeros(repeats, 1);
        for r = 1:repeats
            rows = simulate_maze(mazes(m), planners{p});
            times(r) = rows.summary.explorationPlanningTime;
        end
        s = rows.summary;
        results = [results; table( ...
            string(s.mazeID), string(s.mazeSize), string(s.algorithm), ...
            s.explorationMoves, s.speedRunMoves, s.trueOptimalMoves, ...
            1000 * median(times), ...
            'VariableNames', {'Maze', 'Size', 'Algorithm', 'ExplorationMoves', ...
            'SpeedRunMoves', 'OptimalMoves', 'ExplorationPlanning_ms'})]; %#ok<AGROW>
    end
end

disp(results);
