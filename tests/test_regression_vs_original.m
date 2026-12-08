function tests = test_regression_vs_original
%TEST_REGRESSION_VS_ORIGINAL The refactored code must behave exactly like
%the submitted single-file versions in original/.
%
%   Both versions run on the same random mazes (fixed seeds). Every result
%   field must match exactly, apart from timings, which vary between runs.
%   Run with:  runtests('tests')

tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.TestData.paths = {genpath(fullfile(root, 'src')), fullfile(root, 'tests', 'helpers')};
addpath(testCase.TestData.paths{:});
end

function teardownOnce(testCase)
rmpath(testCase.TestData.paths{:});
end

function test_floodfill_matches_original(testCase)
compare_on_random_mazes(testCase, 'floodfill', 1000);
end

function test_astar_matches_original(testCase)
compare_on_random_mazes(testCase, 'astar', 2000);
end

%% -------------------------------------------------------------------

function compare_on_random_mazes(testCase, plannerName, seedBase)
orig = original_engine(plannerName);
planner = get_planner(plannerName);
styles = {'perfect', 'sparse'};
mazesPerStyle = 60;
outcomes = {};

for s = 1:numel(styles)
    for k = 1:mazesPerStyle
        rng(seedBase + 100*s + k);
        n = randi([2 10]);
        maze = random_maze(n, styles{s});

        data = maze_to_run_data(maze, planner);
        meta = make_run_meta(data, 1, 'RunGroup_001', maze.name, maze.type);

        [~, newRows] = run_trial(data, meta, null_view());
        oldRows = run_original(orig, maze, meta);

        label = sprintf('%s maze %d (%s, %dx%d)', plannerName, k, styles{s}, n, n);
        assert_rows_equal(testCase, newRows.exploration, oldRows.exploration, [label ' exploration']);
        assert_rows_equal(testCase, newRows.speedRun, oldRows.speedRun, [label ' speed run']);
        assert_rows_equal(testCase, newRows.benchmark, oldRows.benchmark, [label ' benchmark']);
        assert_rows_equal(testCase, newRows.summary, oldRows.summary, [label ' summary']);
        outcomes{end+1} = newRows.exploration.terminationReason; %#ok<AGROW>
    end
end

% The random set must cover success and failure cases, or the test is weak.
verifyTrue(testCase, any(strcmp(outcomes, 'Success: goal reached')));
verifyTrue(testCase, any(~strcmp(outcomes, 'Success: goal reached')));
end

function rows = run_original(orig, maze, meta)
n = maze.gridSize;
data = struct('gridSize', n, 'cellSize', 1.0, 'start', maze.start, 'goal', maze.goal, ...
    'walls', maze.walls, 'knownWalls', [], 'knownMask', [], 'distances', [], ...
    'visitCount', [], 'sensedCells', []);
data = orig.resetRunState(data);
fig = struct('UserData', data);

[data, explorationRaw, snapshot] = orig.runExplorationPhase(fig, data);
[benchmarkRow, info] = orig.runTrueBenchmarkPhase(fig, data, meta, snapshot);

if explorationRaw.goalReached
    [~, speedRaw] = orig.runSpeedPhase(fig, data, snapshot);
else
    speedRaw = orig.initPhaseRawMetrics();
end

knowledge = orig.computeKnowledgeMetrics(snapshot.sensedCells, snapshot.knownMask);
rows.exploration = orig.fillExplorationRow(orig.buildPhaseResultRow(meta, 'Exploration', 1), ...
    explorationRaw, knowledge, info);
rows.speedRun = [];
if speedRaw.executed
    rows.speedRun = orig.fillSpeedRow(orig.buildPhaseResultRow(meta, 'SpeedRun', 2), ...
        speedRaw, knowledge, info);
end
rows.benchmark = benchmarkRow;
rows.summary = orig.fillAggregateSummary(orig.buildAggregateResultRow(meta), ...
    rows.exploration, rows.speedRun, info);
end

function assert_rows_equal(testCase, newRow, oldRow, label)
if isempty(oldRow)
    verifyEmpty(testCase, newRow, label);
    return;
end

timingFields = {'planningTime', 'executionTime', ...
    'explorationPlanningTime', 'explorationExecutionTime', ...
    'speedRunPlanningTime', 'speedRunExecutionTime', ...
    'totalPlanningTime', 'totalExecutionTime'};

verifyEqual(testCase, sort(fieldnames(newRow)), sort(fieldnames(oldRow)), [label ': fields']);
names = setdiff(fieldnames(oldRow), timingFields);
for i = 1:numel(names)
    verifyTrue(testCase, isequaln(newRow.(names{i}), oldRow.(names{i})), ...
        sprintf('%s: field %s differs', label, names{i}));
end
end
