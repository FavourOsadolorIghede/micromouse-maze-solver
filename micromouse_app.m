function micromouse_app()
%MICROMOUSE_APP Interactive micromouse maze simulator.
%   Build a maze with the mouse, pick Dynamic Flood Fill or A*, and run a
%   full test: exploration, speed run and benchmark against the true maze.
%   Results from every run in the session can be exported to Excel.
%
%   Workflow:
%     1. Create maze (or Load maze)
%     2. Set start and goal by clicking a cell
%     3. Add walls by clicking between cells
%     4. Run test, then Export results

root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root, 'src')));

fig = uifigure('Name', 'Micromouse Simulator', 'Position', [100 100 1220 760]);

% --- Inputs ---
uilabel(fig, 'Position', [20 705 105 22], 'Text', 'Grid size (2-16):');
gridInput = uieditfield(fig, 'numeric', 'Position', [130 705 60 22], ...
    'Value', 4, 'Limits', [2 16], 'RoundFractionalValues', 'on');

uilabel(fig, 'Position', [20 675 60 22], 'Text', 'Maze ID:');
mazeIDInput = uieditfield(fig, 'text', 'Position', [85 675 105 22], 'Value', 'Maze_1');

uilabel(fig, 'Position', [20 645 65 22], 'Text', 'Maze type:');
mazeTypeInput = uieditfield(fig, 'text', 'Position', [85 645 105 22], 'Value', 'Open');

uilabel(fig, 'Position', [20 615 65 22], 'Text', 'Algorithm:');
plannerInput = uidropdown(fig, 'Position', [85 615 105 22], ...
    'Items', {'Dynamic Flood Fill', 'A*'}, 'ItemsData', {'floodfill', 'astar'}, ...
    'Value', 'floodfill', 'ValueChangedFcn', @(src, ~) change_planner(fig, src.Value));

uilabel(fig, 'Position', [20 585 65 22], 'Text', 'Explore:');
uidropdown(fig, 'Position', [85 585 105 22], ...
    'Items', {'Stop at goal', 'Verify path'}, 'ItemsData', {'stop-at-goal', 'verify-path'}, ...
    'Value', 'stop-at-goal', 'Tooltip', ...
    'Verify path: after reaching the goal, keep exploring until the shortest path is fully sensed', ...
    'ValueChangedFcn', @(src, ~) change_exploration_mode(fig, src.Value));

% --- Buttons ---
uibutton(fig, 'Position', [20 540 170 30], 'Text', '1. Create maze', ...
    'ButtonPushedFcn', @(~,~) create_maze(fig, gridInput));
btnStart = uibutton(fig, 'Position', [20 503 170 30], 'Text', '2. Set start', ...
    'Enable', 'off', 'ButtonPushedFcn', @(~,~) pick_cell(fig, 'start'));
btnGoal = uibutton(fig, 'Position', [20 466 170 30], 'Text', '3. Set goal', ...
    'Enable', 'off', 'ButtonPushedFcn', @(~,~) pick_cell(fig, 'goal'));
btnWalls = uibutton(fig, 'Position', [20 429 170 30], 'Text', '4. Add walls', ...
    'Enable', 'off', 'ButtonPushedFcn', @(~,~) toggle_wall_mode(fig));
btnRun = uibutton(fig, 'Position', [20 392 170 30], 'Text', '5. Run test', ...
    'Enable', 'off', 'BackgroundColor', [0.30 0.70 0.95], ...
    'ButtonPushedFcn', @(~,~) run_test(fig));
btnExport = uibutton(fig, 'Position', [20 355 170 30], 'Text', 'Export results to Excel', ...
    'BackgroundColor', [0.95 0.95 0.80], 'ButtonPushedFcn', @(~,~) export_results(fig));
btnSave = uibutton(fig, 'Position', [20 318 82 30], 'Text', 'Save maze', ...
    'Enable', 'off', 'ButtonPushedFcn', @(~,~) save_maze(fig));
uibutton(fig, 'Position', [108 318 82 30], 'Text', 'Load maze', ...
    'ButtonPushedFcn', @(~,~) load_maze(fig, gridInput));

statusBox = uitextarea(fig, 'Position', [20 50 190 255], 'Editable', 'off');
statusBox.Value = {'MICROMOUSE SIMULATOR', '', ...
    '1. Create or load a maze', '2. Set start cell', '3. Set goal cell', ...
    '4. Add walls by clicking', '5. Run test:', ...
    '   exploration, speed run,', '   benchmark', '6. Export results'};

ax = uiaxes(fig, 'Position', [240 50 950 680]);
axis(ax, 'equal');
title(ax, 'Micromouse maze');

fig.UserData = struct( ...
    'ax', ax, ...
    'view', gui_view(ax, statusBox), ...
    'gridSize', 4, ...
    'cellSize', 1.0, ...
    'start', [], ...
    'goal', [], ...
    'walls', [], ...
    'knownWalls', [], ...
    'knownMask', [], ...
    'distances', [], ...
    'visitCount', [], ...
    'sensedCells', [], ...
    'planner', get_planner(plannerInput.Value), ...
    'timingMode', 'submitted', ...
    'explorationMode', 'stop-at-goal', ...
    'wallMode', false, ...
    'phaseResults', struct([]), ...
    'runHistory', struct([]), ...
    'mazeIDInput', mazeIDInput, ...
    'mazeTypeInput', mazeTypeInput, ...
    'buttons', struct('start', btnStart, 'goal', btnGoal, 'walls', btnWalls, ...
                      'run', btnRun, 'export', btnExport, 'save', btnSave));
end

%% ===================================================================
%% Maze editing
%% ===================================================================

function create_maze(fig, gridInput)
data = fig.UserData;
n = round(gridInput.Value);

data.gridSize = n;
data.walls = add_boundary_walls(zeros(n, n, 4));
data.start = [];
data.goal = [];
data = leave_wall_mode(fig, data);
data = reset_run_state(data);
data = update_buttons(data);

fig.UserData = data;
redraw(data);
data.view.status(sprintf('Maze created: %dx%d grid', n, n));
end

function pick_cell(fig, type)
data = fig.UserData;
data = leave_wall_mode(fig, data);
fig.UserData = data;
data.view.status(['Click a cell to set the ' type '...']);
fig.WindowButtonDownFcn = @(~,~) select_cell(fig, type);
end

function select_cell(fig, type)
data = fig.UserData;
pt = get(data.ax, 'CurrentPoint');
col = floor(pt(1,1) / data.cellSize) + 1;
row = floor(pt(1,2) / data.cellSize) + 1;

if row >= 1 && row <= data.gridSize && col >= 1 && col <= data.gridSize
    data.(type) = [row, col];
    data.view.status(sprintf('%s set at (%d,%d)', capitalise(type), row, col));
    data = reset_run_state(data);
    data = update_buttons(data);
    fig.UserData = data;
    redraw(data);
end

fig.WindowButtonDownFcn = [];
end

function toggle_wall_mode(fig)
data = fig.UserData;
if data.wallMode
    data = leave_wall_mode(fig, data);
    data.view.status('Wall editing off');
else
    data.wallMode = true;
    data.buttons.walls.BackgroundColor = [1.0 0.8 0.2];
    fig.WindowButtonDownFcn = @(~,~) click_wall(fig);
    data.view.status('Click between cells to add or remove walls');
end
fig.UserData = data;
end

function data = leave_wall_mode(fig, data)
data.wallMode = false;
data.buttons.walls.BackgroundColor = [0.96 0.96 0.96];
fig.WindowButtonDownFcn = [];
end

function click_wall(fig)
data = fig.UserData;
pt = get(data.ax, 'CurrentPoint');
cs = data.cellSize;
n = data.gridSize;

x = max(0, min(n*cs, pt(1,1)));
y = max(0, min(n*cs, pt(1,2)));
colLine = round(x / cs);
rowLine = round(y / cs);
distV = abs(x/cs - colLine);
distH = abs(y/cs - rowLine);

if distV < distH && distV < 0.2
    % Vertical wall: east side of the cell to its left.
    rowIdx = floor(y/cs) + 1;
    if colLine >= 1 && colLine < n && rowIdx >= 1 && rowIdx <= n
        cell = [rowIdx, colLine];
        data.walls = set_wall(data.walls, cell, 2, ~data.walls(rowIdx, colLine, 2));
    end
elseif distH < 0.2
    % Horizontal wall: north side of the cell below it.
    colIdx = floor(x/cs) + 1;
    if rowLine >= 1 && rowLine < n && colIdx >= 1 && colIdx <= n
        cell = [rowLine, colIdx];
        data.walls = set_wall(data.walls, cell, 1, ~data.walls(rowLine, colIdx, 1));
    end
end

data = reset_run_state(data);
fig.UserData = data;
redraw(data);
end

function change_planner(fig, plannerName)
data = fig.UserData;
data.planner = get_planner(plannerName);
if ~isempty(data.walls)
    data = reset_run_state(data);
    redraw(data);
end
fig.UserData = data;
data.view.status(['Algorithm: ' data.planner.name]);
end

function change_exploration_mode(fig, mode)
data = fig.UserData;
data.explorationMode = mode;
fig.UserData = data;
if strcmp(mode, 'verify-path')
    data.view.status('Exploration continues until the shortest path is fully sensed.');
else
    data.view.status('Exploration stops at the goal (as in the report).');
end
end

%% ===================================================================
%% Running and exporting
%% ===================================================================

function run_test(fig)
data = fig.UserData;
if isempty(data.start) || isempty(data.goal)
    data.view.status('Set both start and goal first.');
    return;
end

data = leave_wall_mode(fig, data);
set_editing_enabled(data, 'off');

runNumber = numel(data.runHistory) + 1;
[mazeID, mazeType] = maze_labels(data);
meta = make_run_meta(data, runNumber, sprintf('RunGroup_%03d', runNumber), mazeID, mazeType);

data.view.status('================================');
data.view.status(sprintf('Starting test #%d with %s', runNumber, meta.algorithm));

[data, rows] = run_trial(data, meta, data.view);

if isempty(data.phaseResults)
    data.phaseResults = rows.phases;
    data.runHistory = rows.summary;
else
    data.phaseResults = [data.phaseResults, rows.phases];
    data.runHistory(end+1) = rows.summary;
end

print_summary(data.view.status, rows);
set_editing_enabled(data, 'on');
fig.UserData = data;
end

function export_results(fig)
data = fig.UserData;
if isempty(data.runHistory)
    data.view.status('Nothing to export yet: run a test first.');
    return;
end

fileName = ['micromouse_results_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss')) '.xlsx'];
try
    export_results_excel(data.phaseResults, data.runHistory, fileName);
    data.view.status(['Exported: ' fileName]);
catch ME
    data.view.status(['Export failed: ' ME.message]);
end
end

function save_maze(fig)
data = fig.UserData;
[mazeID, mazeType] = maze_labels(data);
[file, folder] = uiputfile('*.mat', 'Save maze', [mazeID '.mat']);
figure(fig);
if isequal(file, 0)
    return;
end
maze = struct('name', mazeID, 'type', mazeType, 'gridSize', data.gridSize, ...
    'walls', data.walls, 'start', data.start, 'goal', data.goal); %#ok<NASGU>
save(fullfile(folder, file), 'maze');
data.view.status(['Maze saved: ' file]);
end

function load_maze(fig, gridInput)
data = fig.UserData;
[file, folder] = uigetfile('*.mat', 'Load maze');
figure(fig);
if isequal(file, 0)
    return;
end

loaded = load(fullfile(folder, file), 'maze');
maze = loaded.maze;
data.gridSize = maze.gridSize;
data.walls = maze.walls;
data.start = maze.start;
data.goal = maze.goal;
gridInput.Value = maze.gridSize;
data.mazeIDInput.Value = maze.name;
data.mazeTypeInput.Value = maze.type;

data = leave_wall_mode(fig, data);
data = reset_run_state(data);
data = update_buttons(data);
fig.UserData = data;
redraw(data);
data.view.status(['Maze loaded: ' file]);
end

%% ===================================================================
%% Helpers
%% ===================================================================

function redraw(data)
if isempty(data.distances)
    titleText = 'Micromouse maze';
else
    titleText = 'Flood fill distances (no internal walls known yet)';
end
draw_scene(data.ax, data, titleText, [], [], [], [0.2 0.7 0.9], []);
end

function data = update_buttons(data)
hasMaze = ~isempty(data.walls);
data.buttons.start.Enable = on_off(hasMaze);
data.buttons.goal.Enable = on_off(hasMaze);
data.buttons.walls.Enable = on_off(hasMaze);
data.buttons.save.Enable = on_off(hasMaze);
data.buttons.run.Enable = on_off(hasMaze && ~isempty(data.start) && ~isempty(data.goal));
end

function set_editing_enabled(data, state)
data.buttons.run.Enable = state;
data.buttons.walls.Enable = state;
data.buttons.start.Enable = state;
data.buttons.goal.Enable = state;
end

function [mazeID, mazeType] = maze_labels(data)
mazeID = strtrim(data.mazeIDInput.Value);
mazeType = strtrim(data.mazeTypeInput.Value);
if isempty(mazeID)
    mazeID = 'Maze_Unspecified';
end
if isempty(mazeType)
    mazeType = 'Unspecified';
end
end

function txt = on_off(tf)
if tf
    txt = 'on';
else
    txt = 'off';
end
end

function txt = capitalise(txt)
txt(1) = upper(txt(1));
end
