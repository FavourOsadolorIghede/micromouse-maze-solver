function simplified_micromouse()
% SIMPLIFIED MICROMOUSE - A* VERSION
% - Single-file MATLAB simulator with GUI, maze editing, exploration, speed run, benchmark, summaries, and Excel export.
% - Planning uses A* on a 4-connected grid with Manhattan heuristic.
% - Exploration uses an optimistic learned-map policy: unknown internal walls are treated as open until sensed.
% - Result schema keeps maxFloodValue for compatibility with Dynamic Flood Fill comparisons; it remains NaN for A*.

    % Create GUI window
    fig = uifigure('Name', 'Micromouse Simulator - A* Two-Phase', ...
        'Position', [100 100 1220 760]);

    % --- INPUT CONTROLS ---
    uilabel(fig, 'Position', [20 705 100 22], 'Text', 'Grid Size (2-16):');
    gridInput = uieditfield(fig, 'numeric', 'Position', [130 705 60 22], ...
        'Value', 4, 'Limits', [2 16], 'RoundFractionalValues', 'on');

    uilabel(fig, 'Position', [20 675 60 22], 'Text', 'Maze ID:');
    mazeIDInput = uieditfield(fig, 'text', 'Position', [85 675 105 22], ...
        'Value', 'Maze_1');

    uilabel(fig, 'Position', [20 645 70 22], 'Text', 'Maze Type:');
    mazeTypeInput = uieditfield(fig, 'text', 'Position', [85 645 105 22], ...
        'Value', 'Open');

    % --- BUTTONS ---
    btnCreate = uibutton(fig, 'Position', [20 595 170 30], 'Text', '1. Create Maze', ...
        'ButtonPushedFcn', @(~,~) createMaze(fig, gridInput));

    btnStart = uibutton(fig, 'Position', [20 555 170 30], 'Text', '2. Set Start', ...
        'Enable', 'off', 'ButtonPushedFcn', @(~,~) setPoint(fig, 'start'));

    btnGoal = uibutton(fig, 'Position', [20 515 170 30], 'Text', '3. Set Goal', ...
        'Enable', 'off', 'ButtonPushedFcn', @(~,~) setPoint(fig, 'goal'));

    btnWalls = uibutton(fig, 'Position', [20 475 170 30], 'Text', '4. Add Walls', ...
        'Enable', 'off', 'ButtonPushedFcn', @(~,~) toggleWalls(fig));

    btnRun = uibutton(fig, 'Position', [20 435 170 30], 'Text', '5. RUN TEST (A*)', ...
        'Enable', 'off', 'BackgroundColor', [0.30 0.70 0.95], ...
        'ButtonPushedFcn', @(~,~) runAStarWorkflow(fig));

    btnExport = uibutton(fig, 'Position', [20 395 170 30], 'Text', 'Export Results to Excel', ...
        'BackgroundColor', [0.95 0.95 0.80], ...
        'ButtonPushedFcn', @(~,~) exportResultsToExcel(fig));

    % Status display
    statusBox = uitextarea(fig, 'Position', [20 50 190 330], 'Editable', 'off');
    statusBox.Value = { ...
        'MICROMOUSE SIMULATOR - A*', ...
        '', ...
        'Workflow:', ...
        '1. Create maze grid', ...
        '2. Set start cell', ...
        '3. Set goal cell', ...
        '4. Add walls by clicking', ...
        '5. Run test', ...
        '   - Exploration phase', ...
        '   - Speed run phase', ...
        '   - True benchmark phase', ...
        '6. Export results'};

    % Plotting area
    ax = uiaxes(fig, 'Position', [240 50 950 680]);
    axis(ax, 'equal');
    grid(ax, 'on');
    title(ax, 'Micromouse Maze');

    % Shared state
    fig.UserData = struct( ...
        'ax', ax, ...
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
        'wallMode', false, ...
        'runStats', [], ...
        'runHistory', struct([]), ...
        'phaseResults', struct([]), ...
        'runGroupCounter', 0, ...
        'lastLearnedMapSnapshot', [], ...
        'mazeIDInput', mazeIDInput, ...
        'mazeTypeInput', mazeTypeInput, ...
        'algorithmName', 'A*', ...
        'buttons', struct('start', btnStart, 'goal', btnGoal, 'walls', btnWalls, ...
                          'run', btnRun, 'export', btnExport), ...
        'status', statusBox);
end

%% ===================================================================
%% PART 1: MAZE CREATION AND SETUP
%% ===================================================================

function createMaze(fig, gridInput)
    data = fig.UserData;
    n = round(gridInput.Value);

    data.gridSize = n;
    data.cellSize = 1.0;
    data.wallMode = false;

    data.walls = zeros(n, n, 4);
    data.walls = addBoundaryWalls(data.walls);

    data = resetRunState(data);

    data.buttons.start.Enable = 'on';
    data.buttons.goal.Enable = 'on';
    data.buttons.walls.Enable = 'on';
    data.buttons.run.Enable = 'off';
    data.buttons.walls.BackgroundColor = [0.96 0.96 0.96];
    fig.WindowButtonDownFcn = [];

    fig.UserData = data;
    drawScene(data, 'Micromouse Maze', [], [], [], [0.2 0.7 0.9], []);
    updateStatus(data, sprintf('Maze created: %dx%d grid', n, n));
end

function walls = addBoundaryWalls(walls)
    n = size(walls, 1);
    walls(:, 1, 4) = 1;
    walls(:, end, 2) = 1;
    walls(1, :, 3) = 1;
    walls(end, :, 1) = 1;
end

%% ===================================================================
%% PART 2: POINT SELECTION
%% ===================================================================

function setPoint(fig, type)
    data = fig.UserData;
    updateStatus(data, ['Click a cell to set ' type ' point...']);
    fig.WindowButtonDownFcn = @(~,~) selectCell(fig, type);
end

function selectCell(fig, type)
    data = fig.UserData;
    pt = get(data.ax, 'CurrentPoint');

    col = floor(pt(1,1) / data.cellSize) + 1;
    row = floor(pt(1,2) / data.cellSize) + 1;

    if row >= 1 && row <= data.gridSize && col >= 1 && col <= data.gridSize
        if strcmp(type, 'start')
            data.start = [row, col];
            updateStatus(data, sprintf('Start set at (%d,%d)', row, col));
        else
            data.goal = [row, col];
            updateStatus(data, sprintf('Goal set at (%d,%d)', row, col));
        end

        data = resetRunState(data);

        if ~isempty(data.start) && ~isempty(data.goal)
            data.buttons.run.Enable = 'on';
        else
            data.buttons.run.Enable = 'off';
        end

        fig.UserData = data;
        drawScene(data, 'Micromouse Maze', [], [], [], [0.2 0.7 0.9], []);
    end

    fig.WindowButtonDownFcn = [];
end

%% ===================================================================
%% PART 3: WALL EDITING
%% ===================================================================

function toggleWalls(fig)
    data = fig.UserData;
    data.wallMode = ~data.wallMode;

    if data.wallMode
        updateStatus(data, 'Click between cells to add/remove walls');
        fig.WindowButtonDownFcn = @(~,~) clickWall(fig);
        data.buttons.walls.BackgroundColor = [1.0 0.8 0.2];
    else
        updateStatus(data, 'Wall editing OFF');
        fig.WindowButtonDownFcn = [];
        data.buttons.walls.BackgroundColor = [0.96 0.96 0.96];
    end

    fig.UserData = data;
end

function clickWall(fig)
    data = fig.UserData;
    pt = get(data.ax, 'CurrentPoint');
    cs = data.cellSize;
    n = data.gridSize;

    x = max(0, min(n * cs, pt(1,1)));
    y = max(0, min(n * cs, pt(1,2)));

    col_line = round(x / cs);
    row_line = round(y / cs);

    dist_v = abs(x / cs - col_line);
    dist_h = abs(y / cs - row_line);

    if dist_v < dist_h && dist_v < 0.2
        if col_line >= 1 && col_line < n
            row_idx = floor(y / cs) + 1;
            if row_idx >= 1 && row_idx <= n
                val = ~data.walls(row_idx, col_line, 2);
                data.walls(row_idx, col_line, 2) = val;
                data.walls(row_idx, col_line + 1, 4) = val;
            end
        end
    elseif dist_h < 0.2
        if row_line >= 1 && row_line < n
            col_idx = floor(x / cs) + 1;
            if col_idx >= 1 && col_idx <= n
                val = ~data.walls(row_line, col_idx, 1);
                data.walls(row_line, col_idx, 1) = val;
                data.walls(row_line + 1, col_idx, 3) = val;
            end
        end
    end

    data = resetRunState(data);
    fig.UserData = data;
    drawScene(data, 'Micromouse Maze', [], [], [], [0.2 0.7 0.9], []);
end

%% ===================================================================
%% PART 4: MAIN WORKFLOW
%% ===================================================================

function runAStarWorkflow(fig)
    data = fig.UserData;

    if isempty(data.start) || isempty(data.goal)
        updateStatus(data, 'Set both start and goal first.');
        return;
    end

    data = resetRunState(data);
    data.buttons.run.Enable = 'off';
    data.buttons.walls.Enable = 'off';
    data.wallMode = false;
    data.buttons.walls.BackgroundColor = [0.96 0.96 0.96];
    fig.WindowButtonDownFcn = [];
    fig.UserData = data;

    runNumber = getNextRunNumber(data);
    data.runGroupCounter = data.runGroupCounter + 1;
    runGroupID = sprintf('RunGroup_%03d', data.runGroupCounter);
    fig.UserData = data;

    meta = buildRunMeta(fig, runNumber, runGroupID);

    updateStatus(data, '================================');
    updateStatus(data, sprintf('Starting overall test #%d', runNumber));
    updateStatus(data, ['Run Group ID: ' runGroupID]);
    updateStatus(data, ['Algorithm: ' meta.algorithm]);

    [data, explorationRaw, learnedSnapshot] = runExplorationPhase(fig, data);
    data.lastLearnedMapSnapshot = learnedSnapshot;
    fig.UserData = data;

    [benchmarkRow, benchmarkInfo] = runTrueBenchmarkPhase(fig, data, meta, learnedSnapshot);

    if explorationRaw.goalReached
        [data, speedRaw] = runSpeedPhase(fig, data, learnedSnapshot);
    else
        speedRaw = initPhaseRawMetrics();
        speedRaw.executed = false;
        speedRaw.goalReached = false;
        speedRaw.terminationReason = '';
    end
    fig.UserData = data;

    explorationKnowledge = computeKnowledgeMetrics(learnedSnapshot.sensedCells, learnedSnapshot.knownMask);
    speedKnowledge = computeKnowledgeMetrics(learnedSnapshot.sensedCells, learnedSnapshot.knownMask);

    explorationRow = buildPhaseResultRow(meta, 'Exploration', 1);
    explorationRow = fillExplorationRow(explorationRow, explorationRaw, explorationKnowledge, benchmarkInfo);

    speedRow = [];
    if speedRaw.executed
        speedRow = buildPhaseResultRow(meta, 'SpeedRun', 2);
        speedRow = fillSpeedRow(speedRow, speedRaw, speedKnowledge, benchmarkInfo);
    end

    summaryRow = buildAggregateResultRow(meta);
    summaryRow = fillAggregateSummary(summaryRow, explorationRow, speedRow, benchmarkInfo);

    phaseRows = explorationRow;
    if ~isempty(speedRow)
        phaseRows(end+1) = speedRow; %#ok<AGROW>
    end
    phaseRows(end+1) = benchmarkRow; %#ok<AGROW>

    saveRunResults(fig, phaseRows, summaryRow);

    data = fig.UserData;
    printOverallSummary(data, explorationRow, speedRow, benchmarkRow, summaryRow);

    data.buttons.walls.Enable = 'on';
    data.buttons.run.Enable = 'on';
    fig.UserData = data;
end

function meta = buildRunMeta(fig, runNumber, runGroupID)
    data = fig.UserData;
    [mazeID, mazeType] = getMazeLabels(fig);

    meta = struct();
    meta.runNumber = runNumber;
    meta.runGroupID = runGroupID;
    meta.timestamp = datestr(now, 31);
    meta.algorithm = data.algorithmName;
    meta.mazeID = mazeID;
    meta.mazeType = mazeType;
    meta.mazeSize = sprintf('%dx%d', data.gridSize, data.gridSize);
    meta.startCell = cellToString(data.start);
    meta.goalCell = cellToString(data.goal);
end

%% ===================================================================
%% PART 5: EXPLORATION PHASE
%% ===================================================================

function [data, raw, learnedSnapshot] = runExplorationPhase(fig, data)
    raw = initPhaseRawMetrics();
    raw.executed = true;
    raw.phase = 'Exploration';
    raw.maxFloodValue = NaN;

    n = data.gridSize;
    cs = data.cellSize;

    data = resetRunState(data);

    current = data.start;
    data.visitCount(current(1), current(2)) = 1;
    cellHistory = current;

    [x, y] = cellCenter(current, cs);
    theta = 0;
    trailX = x;
    trailY = y;
    plannedCells = current;

    tExecution = tic;

    [data, newCellSensed, ~] = senseCurrentCell(data, current);
    raw.cellsSensed = raw.cellsSensed + newCellSensed;
    fig.UserData = data;

    drawScene(data, 'Exploration Phase - A*', trailX, trailY, [x y theta], [0.10 0.80 0.80], plannedCells);
    updateStatus(data, 'Exploration phase started.');
    pause(0.10);

    if isequal(current, data.goal)
        raw.goalReached = true;
        raw.terminationReason = 'Success: goal reached';
    else
        maxSteps = n * n * 8;
        stepCount = 0;

        while stepCount < maxSteps
            tPlan = tic;
            [next, plannedCells] = chooseExplorationStepAStar(current, data.goal, data.knownWalls, n, cs);
            raw.planningTime = raw.planningTime + toc(tPlan);

            if isempty(next)
                raw.terminationReason = 'Blocked: no reachable path in known map';
                break;
            end

            [targetX, targetY] = cellCenter(next, cs);
            segment = differentialDriveControl(x, y, theta, targetX, targetY);

            raw.pathLength = raw.pathLength + computeTrajectoryLength(segment);
            [trailX, trailY, x, y, theta] = animateSegment( ...
                data, segment, trailX, trailY, ...
                sprintf('Exploration Phase - A* - Step %d', stepCount + 1), ...
                [0.10 0.80 0.80], plannedCells);

            current = next;
            stepCount = stepCount + 1;
            raw.moves = raw.moves + 1;
            data.visitCount(current(1), current(2)) = data.visitCount(current(1), current(2)) + 1;
            cellHistory = [cellHistory; current]; %#ok<AGROW>

            [data, newCellSensed, ~] = senseCurrentCell(data, current);
            raw.cellsSensed = raw.cellsSensed + newCellSensed;
            fig.UserData = data;

            drawScene(data, sprintf('Exploration Phase - A* - Step %d', stepCount), ...
                trailX, trailY, [x y theta], [0.10 0.80 0.80], plannedCells);

            updateStatus(data, sprintf('Exploration entered (%d,%d)', current(1), current(2)));
            pause(0.03);

            if isequal(current, data.goal)
                raw.goalReached = true;
                raw.terminationReason = 'Success: goal reached';
                break;
            end

            if detectStagnation(cellHistory, data.visitCount, n)
                raw.goalReached = false;
                raw.terminationReason = 'Stagnation: excessive revisits';
                break;
            end
        end

        if ~raw.goalReached
            if stepCount >= maxSteps && isempty(raw.terminationReason)
                raw.terminationReason = 'Timeout: max steps exceeded';
            elseif isempty(raw.terminationReason)
                raw.terminationReason = 'Logical stop';
            end
        end
    end

    raw.executionTime = toc(tExecution);
    raw.revisits = sum(max(data.visitCount(:) - 1, 0));
    raw.uniqueCellsVisited = nnz(data.visitCount > 0);

    learnedSnapshot = struct( ...
        'knownWalls', data.knownWalls, ...
        'knownMask', data.knownMask, ...
        'sensedCells', data.sensedCells);

    if raw.goalReached
        drawScene(data, 'Exploration Complete - Goal Reached', trailX, trailY, [x y theta], [0.00 0.70 0.70], plannedCells);
    else
        drawScene(data, ['Exploration Ended - ' raw.terminationReason], trailX, trailY, [x y theta], [0.90 0.50 0.20], plannedCells);
    end

    fig.UserData = data;
end

function [next, plannedCells] = chooseExplorationStepAStar(current, goal, knownWalls, n, cs)
    [plannedCells, ~, ~, reachable] = computeAStarPathOnMap(current, goal, knownWalls, n, cs);

    if reachable && size(plannedCells, 1) >= 2
        next = plannedCells(2, :);
    else
        next = [];
        plannedCells = [];
    end
end

%% ===================================================================
%% PART 6: SPEED RUN PHASE
%% ===================================================================

function [data, raw] = runSpeedPhase(fig, data, learnedSnapshot)
    raw = initPhaseRawMetrics();
    raw.executed = true;
    raw.phase = 'SpeedRun';
    raw.maxFloodValue = NaN;

    n = data.gridSize;
    cs = data.cellSize;

    data.knownWalls = learnedSnapshot.knownWalls;
    data.knownMask = learnedSnapshot.knownMask;
    data.sensedCells = learnedSnapshot.sensedCells;
    data.visitCount = zeros(n, n);
    data.distances = [];

    current = data.start;
    data.visitCount(current(1), current(2)) = 1;

    [x, y] = cellCenter(current, cs);
    theta = 0;
    trailX = x;
    trailY = y;
    plannedCells = current;

    updateStatus(data, 'Speed run phase started.');
    tExecution = tic;

    tPlan = tic;
    [plannedCells, ~, ~, reachable] = computeAStarPathOnMap(data.start, data.goal, learnedSnapshot.knownWalls, n, cs);
    raw.planningTime = raw.planningTime + toc(tPlan);

    drawScene(data, 'Speed Run Phase - A* on Learned Map', trailX, trailY, [x y theta], [0.90 0.20 0.80], plannedCells);
    pause(0.10);

    if isequal(current, data.goal)
        raw.goalReached = true;
        raw.terminationReason = 'Success: goal reached';
    elseif ~reachable || size(plannedCells, 1) < 2
        raw.goalReached = false;
        raw.terminationReason = 'Blocked: no reachable path in learned map';
    else
        for k = 2:size(plannedCells, 1)
            next = plannedCells(k, :);

            if isMoveBlockedByTrueMaze(current, next, data.walls)
                raw.goalReached = false;
                raw.terminationReason = 'Blocked: no reachable path in learned map';
                break;
            end

            [targetX, targetY] = cellCenter(next, cs);
            segment = differentialDriveControl(x, y, theta, targetX, targetY);

            raw.pathLength = raw.pathLength + computeTrajectoryLength(segment);
            [trailX, trailY, x, y, theta] = animateSegment( ...
                data, segment, trailX, trailY, ...
                'Speed Run Phase - A* on Learned Map', ...
                [0.90 0.20 0.80], plannedCells);

            current = next;
            raw.moves = raw.moves + 1;
            data.visitCount(current(1), current(2)) = data.visitCount(current(1), current(2)) + 1;
            fig.UserData = data;

            updateStatus(data, sprintf('Speed run entered (%d,%d)', current(1), current(2)));
            pause(0.02);

            if isequal(current, data.goal)
                raw.goalReached = true;
                raw.terminationReason = 'Success: goal reached';
                break;
            end
        end

        if ~raw.goalReached && isempty(raw.terminationReason)
            raw.terminationReason = 'Logical stop';
        end
    end

    raw.executionTime = toc(tExecution);
    raw.revisits = sum(max(data.visitCount(:) - 1, 0));
    raw.uniqueCellsVisited = nnz(data.visitCount > 0);

    if raw.goalReached
        drawScene(data, 'Speed Run Complete - Goal Reached', trailX, trailY, [x y theta], [0.85 0.10 0.75], plannedCells);
    else
        drawScene(data, ['Speed Run Ended - ' raw.terminationReason], trailX, trailY, [x y theta], [0.90 0.50 0.20], plannedCells);
    end

    fig.UserData = data;
end

%% ===================================================================
%% PART 7: TRUE BENCHMARK PHASE
%% ===================================================================

function [benchmarkRow, info] = runTrueBenchmarkPhase(fig, data, meta, learnedSnapshot)
    benchmarkRow = buildPhaseResultRow(meta, 'TrueBenchmark', 3);
    knowledge = computeKnowledgeMetrics(learnedSnapshot.sensedCells, learnedSnapshot.knownMask);

    tExecution = tic;
    tPlan = tic;

    [~, learnedMapOptimalMoves, learnedMapOptimalPathLength, learnedReachable] = ...
        computeAStarPathOnMap(data.start, data.goal, learnedSnapshot.knownWalls, data.gridSize, data.cellSize);

    [~, trueOptimalMoves, trueOptimalPathLength, trueReachable] = ...
        computeAStarPathOnMap(data.start, data.goal, data.walls, data.gridSize, data.cellSize);

    planningTime = toc(tPlan);
    executionTime = toc(tExecution);

    info = struct();
    info.learnedMapOptimalMoves = learnedMapOptimalMoves;
    info.learnedMapOptimalPathLength = learnedMapOptimalPathLength;
    info.learnedMapReachable = learnedReachable;
    info.trueOptimalMoves = trueOptimalMoves;
    info.trueOptimalPathLength = trueOptimalPathLength;
    info.benchmarkReachable = trueReachable;
    info.mapKnowledgeGapMoves = safeSubtract(learnedMapOptimalMoves, trueOptimalMoves);
    info.mapKnowledgeGapPathLength = safeSubtract(learnedMapOptimalPathLength, trueOptimalPathLength);

    benchmarkRow.goalReached = logical(trueReachable);
    if trueReachable
        benchmarkRow.terminationReason = 'Success: goal reached';
    else
        benchmarkRow.terminationReason = 'Logical stop';
    end

    benchmarkRow.moves = NaN;
    benchmarkRow.revisits = NaN;
    benchmarkRow.uniqueCellsVisited = NaN;
    benchmarkRow.pathLength = NaN;
    benchmarkRow.cellsSensed = 0;
    benchmarkRow.maxFloodValue = NaN;
    benchmarkRow.knownCells = knowledge.knownCells;
    benchmarkRow.totalCells = knowledge.totalCells;
    benchmarkRow.cellKnowledgePercent = knowledge.cellKnowledgePercent;
    benchmarkRow.knownWallFacts = knowledge.knownWallFacts;
    benchmarkRow.totalWallFacts = knowledge.totalWallFacts;
    benchmarkRow.wallKnowledgePercent = knowledge.wallKnowledgePercent;
    benchmarkRow.learnedMapOptimalMoves = learnedMapOptimalMoves;
    benchmarkRow.learnedMapOptimalPathLength = learnedMapOptimalPathLength;
    benchmarkRow.trueOptimalMoves = trueOptimalMoves;
    benchmarkRow.trueOptimalPathLength = trueOptimalPathLength;
    benchmarkRow.moveGapVsLearned = NaN;
    benchmarkRow.pathGapVsLearned = NaN;
    benchmarkRow.moveGapVsTrue = NaN;
    benchmarkRow.pathGapVsTrue = NaN;
    benchmarkRow.moveEfficiencyVsLearned = NaN;
    benchmarkRow.pathEfficiencyVsLearned = NaN;
    benchmarkRow.moveEfficiencyVsTrue = NaN;
    benchmarkRow.pathEfficiencyVsTrue = NaN;
    benchmarkRow.planningTime = planningTime;
    benchmarkRow.executionTime = executionTime;
    benchmarkRow.benchmarkReachable = logical(trueReachable);
    benchmarkRow.mapKnowledgeGapMoves = info.mapKnowledgeGapMoves;
    benchmarkRow.mapKnowledgeGapPathLength = info.mapKnowledgeGapPathLength;

    fig.UserData = data;
end

%% ===================================================================
%% PART 8: RESULT ROW BUILDERS
%% ===================================================================

function row = buildPhaseResultRow(meta, phaseName, phaseOrder)
    row = struct( ...
        'runNumber', meta.runNumber, ...
        'runGroupID', meta.runGroupID, ...
        'timestamp', meta.timestamp, ...
        'algorithm', meta.algorithm, ...
        'mazeID', meta.mazeID, ...
        'mazeType', meta.mazeType, ...
        'phase', phaseName, ...
        'phaseOrder', phaseOrder, ...
        'mazeSize', meta.mazeSize, ...
        'startCell', meta.startCell, ...
        'goalCell', meta.goalCell, ...
        'goalReached', false, ...
        'terminationReason', '', ...
        'moves', NaN, ...
        'revisits', NaN, ...
        'uniqueCellsVisited', NaN, ...
        'pathLength', NaN, ...
        'cellsSensed', NaN, ...
        'maxFloodValue', NaN, ...
        'knownCells', NaN, ...
        'totalCells', NaN, ...
        'cellKnowledgePercent', NaN, ...
        'knownWallFacts', NaN, ...
        'totalWallFacts', NaN, ...
        'wallKnowledgePercent', NaN, ...
        'learnedMapOptimalMoves', NaN, ...
        'learnedMapOptimalPathLength', NaN, ...
        'trueOptimalMoves', NaN, ...
        'trueOptimalPathLength', NaN, ...
        'moveGapVsLearned', NaN, ...
        'pathGapVsLearned', NaN, ...
        'moveGapVsTrue', NaN, ...
        'pathGapVsTrue', NaN, ...
        'moveEfficiencyVsLearned', NaN, ...
        'pathEfficiencyVsLearned', NaN, ...
        'moveEfficiencyVsTrue', NaN, ...
        'pathEfficiencyVsTrue', NaN, ...
        'planningTime', NaN, ...
        'executionTime', NaN, ...
        'benchmarkReachable', false, ...
        'mapKnowledgeGapMoves', NaN, ...
        'mapKnowledgeGapPathLength', NaN);
end

function row = fillExplorationRow(row, raw, knowledge, benchmarkInfo)
    row.goalReached = logical(raw.goalReached);
    row.terminationReason = raw.terminationReason;
    row.moves = raw.moves;
    row.revisits = raw.revisits;
    row.uniqueCellsVisited = raw.uniqueCellsVisited;
    row.pathLength = raw.pathLength;
    row.cellsSensed = raw.cellsSensed;
    row.maxFloodValue = NaN;
    row.knownCells = knowledge.knownCells;
    row.totalCells = knowledge.totalCells;
    row.cellKnowledgePercent = knowledge.cellKnowledgePercent;
    row.knownWallFacts = knowledge.knownWallFacts;
    row.totalWallFacts = knowledge.totalWallFacts;
    row.wallKnowledgePercent = knowledge.wallKnowledgePercent;
    row.learnedMapOptimalMoves = benchmarkInfo.learnedMapOptimalMoves;
    row.learnedMapOptimalPathLength = benchmarkInfo.learnedMapOptimalPathLength;
    row.trueOptimalMoves = benchmarkInfo.trueOptimalMoves;
    row.trueOptimalPathLength = benchmarkInfo.trueOptimalPathLength;
    row.moveGapVsLearned = NaN;
    row.pathGapVsLearned = NaN;
    row.moveGapVsTrue = safeSubtract(raw.moves, benchmarkInfo.trueOptimalMoves);
    row.pathGapVsTrue = safeSubtract(raw.pathLength, benchmarkInfo.trueOptimalPathLength);
    row.moveEfficiencyVsLearned = NaN;
    row.pathEfficiencyVsLearned = NaN;
    row.moveEfficiencyVsTrue = safeEfficiency(benchmarkInfo.trueOptimalMoves, raw.moves);
    row.pathEfficiencyVsTrue = safeEfficiency(benchmarkInfo.trueOptimalPathLength, raw.pathLength);
    row.planningTime = raw.planningTime;
    row.executionTime = raw.executionTime;
    row.benchmarkReachable = logical(benchmarkInfo.benchmarkReachable);
    row.mapKnowledgeGapMoves = benchmarkInfo.mapKnowledgeGapMoves;
    row.mapKnowledgeGapPathLength = benchmarkInfo.mapKnowledgeGapPathLength;
end

function row = fillSpeedRow(row, raw, knowledge, benchmarkInfo)
    row.goalReached = logical(raw.goalReached);
    row.terminationReason = raw.terminationReason;
    row.moves = raw.moves;
    row.revisits = raw.revisits;
    row.uniqueCellsVisited = raw.uniqueCellsVisited;
    row.pathLength = raw.pathLength;
    row.cellsSensed = 0;
    row.maxFloodValue = NaN;
    row.knownCells = knowledge.knownCells;
    row.totalCells = knowledge.totalCells;
    row.cellKnowledgePercent = knowledge.cellKnowledgePercent;
    row.knownWallFacts = knowledge.knownWallFacts;
    row.totalWallFacts = knowledge.totalWallFacts;
    row.wallKnowledgePercent = knowledge.wallKnowledgePercent;
    row.learnedMapOptimalMoves = benchmarkInfo.learnedMapOptimalMoves;
    row.learnedMapOptimalPathLength = benchmarkInfo.learnedMapOptimalPathLength;
    row.trueOptimalMoves = benchmarkInfo.trueOptimalMoves;
    row.trueOptimalPathLength = benchmarkInfo.trueOptimalPathLength;
    row.moveGapVsLearned = safeSubtract(raw.moves, benchmarkInfo.learnedMapOptimalMoves);
    row.pathGapVsLearned = safeSubtract(raw.pathLength, benchmarkInfo.learnedMapOptimalPathLength);
    row.moveGapVsTrue = safeSubtract(raw.moves, benchmarkInfo.trueOptimalMoves);
    row.pathGapVsTrue = safeSubtract(raw.pathLength, benchmarkInfo.trueOptimalPathLength);
    row.moveEfficiencyVsLearned = safeEfficiency(benchmarkInfo.learnedMapOptimalMoves, raw.moves);
    row.pathEfficiencyVsLearned = safeEfficiency(benchmarkInfo.learnedMapOptimalPathLength, raw.pathLength);
    row.moveEfficiencyVsTrue = safeEfficiency(benchmarkInfo.trueOptimalMoves, raw.moves);
    row.pathEfficiencyVsTrue = safeEfficiency(benchmarkInfo.trueOptimalPathLength, raw.pathLength);
    row.planningTime = raw.planningTime;
    row.executionTime = raw.executionTime;
    row.benchmarkReachable = logical(benchmarkInfo.benchmarkReachable);
    row.mapKnowledgeGapMoves = benchmarkInfo.mapKnowledgeGapMoves;
    row.mapKnowledgeGapPathLength = benchmarkInfo.mapKnowledgeGapPathLength;
end

function row = buildAggregateResultRow(meta)
    row = struct( ...
        'runNumber', meta.runNumber, ...
        'runGroupID', meta.runGroupID, ...
        'timestamp', meta.timestamp, ...
        'algorithm', meta.algorithm, ...
        'mazeID', meta.mazeID, ...
        'mazeType', meta.mazeType, ...
        'mazeSize', meta.mazeSize, ...
        'startCell', meta.startCell, ...
        'goalCell', meta.goalCell, ...
        'explorationGoalReached', false, ...
        'explorationTerminationReason', '', ...
        'explorationMoves', NaN, ...
        'explorationPathLength', NaN, ...
        'explorationRevisits', NaN, ...
        'explorationUniqueCellsVisited', NaN, ...
        'explorationCellsSensed', NaN, ...
        'explorationKnownCells', NaN, ...
        'explorationCellKnowledgePercent', NaN, ...
        'explorationKnownWallFacts', NaN, ...
        'explorationWallKnowledgePercent', NaN, ...
        'explorationPlanningTime', NaN, ...
        'explorationExecutionTime', NaN, ...
        'speedRunExecuted', false, ...
        'speedRunGoalReached', false, ...
        'speedRunTerminationReason', '', ...
        'speedRunMoves', NaN, ...
        'speedRunPathLength', NaN, ...
        'speedRunRevisits', NaN, ...
        'speedRunUniqueCellsVisited', NaN, ...
        'speedRunPlanningTime', NaN, ...
        'speedRunExecutionTime', NaN, ...
        'trueOptimalMoves', NaN, ...
        'trueOptimalPathLength', NaN, ...
        'learnedMapOptimalMoves', NaN, ...
        'learnedMapOptimalPathLength', NaN, ...
        'mapKnowledgeGapMoves', NaN, ...
        'mapKnowledgeGapPathLength', NaN, ...
        'explorationMoveEfficiencyVsTrue', NaN, ...
        'explorationPathEfficiencyVsTrue', NaN, ...
        'speedRunMoveEfficiencyVsTrue', NaN, ...
        'speedRunPathEfficiencyVsTrue', NaN, ...
        'speedRunMoveEfficiencyVsLearned', NaN, ...
        'speedRunPathEfficiencyVsLearned', NaN, ...
        'totalMoves', NaN, ...
        'totalPathLength', NaN, ...
        'totalPlanningTime', NaN, ...
        'totalExecutionTime', NaN);
end

function row = fillAggregateSummary(row, explorationRow, speedRow, benchmarkInfo)
    row.explorationGoalReached = logical(explorationRow.goalReached);
    row.explorationTerminationReason = explorationRow.terminationReason;
    row.explorationMoves = explorationRow.moves;
    row.explorationPathLength = explorationRow.pathLength;
    row.explorationRevisits = explorationRow.revisits;
    row.explorationUniqueCellsVisited = explorationRow.uniqueCellsVisited;
    row.explorationCellsSensed = explorationRow.cellsSensed;
    row.explorationKnownCells = explorationRow.knownCells;
    row.explorationCellKnowledgePercent = explorationRow.cellKnowledgePercent;
    row.explorationKnownWallFacts = explorationRow.knownWallFacts;
    row.explorationWallKnowledgePercent = explorationRow.wallKnowledgePercent;
    row.explorationPlanningTime = explorationRow.planningTime;
    row.explorationExecutionTime = explorationRow.executionTime;

    row.trueOptimalMoves = benchmarkInfo.trueOptimalMoves;
    row.trueOptimalPathLength = benchmarkInfo.trueOptimalPathLength;
    row.learnedMapOptimalMoves = benchmarkInfo.learnedMapOptimalMoves;
    row.learnedMapOptimalPathLength = benchmarkInfo.learnedMapOptimalPathLength;
    row.mapKnowledgeGapMoves = benchmarkInfo.mapKnowledgeGapMoves;
    row.mapKnowledgeGapPathLength = benchmarkInfo.mapKnowledgeGapPathLength;
    row.explorationMoveEfficiencyVsTrue = explorationRow.moveEfficiencyVsTrue;
    row.explorationPathEfficiencyVsTrue = explorationRow.pathEfficiencyVsTrue;

    if ~isempty(speedRow)
        row.speedRunExecuted = true;
        row.speedRunGoalReached = logical(speedRow.goalReached);
        row.speedRunTerminationReason = speedRow.terminationReason;
        row.speedRunMoves = speedRow.moves;
        row.speedRunPathLength = speedRow.pathLength;
        row.speedRunRevisits = speedRow.revisits;
        row.speedRunUniqueCellsVisited = speedRow.uniqueCellsVisited;
        row.speedRunPlanningTime = speedRow.planningTime;
        row.speedRunExecutionTime = speedRow.executionTime;
        row.speedRunMoveEfficiencyVsTrue = speedRow.moveEfficiencyVsTrue;
        row.speedRunPathEfficiencyVsTrue = speedRow.pathEfficiencyVsTrue;
        row.speedRunMoveEfficiencyVsLearned = speedRow.moveEfficiencyVsLearned;
        row.speedRunPathEfficiencyVsLearned = speedRow.pathEfficiencyVsLearned;
        row.totalMoves = safeSum(explorationRow.moves, speedRow.moves);
        row.totalPathLength = safeSum(explorationRow.pathLength, speedRow.pathLength);
        row.totalPlanningTime = safeSum(explorationRow.planningTime, speedRow.planningTime);
        row.totalExecutionTime = safeSum(explorationRow.executionTime, speedRow.executionTime);
    else
        row.speedRunExecuted = false;
        row.speedRunGoalReached = false;
        row.speedRunTerminationReason = '';
        row.speedRunMoves = NaN;
        row.speedRunPathLength = NaN;
        row.speedRunRevisits = NaN;
        row.speedRunUniqueCellsVisited = NaN;
        row.speedRunPlanningTime = NaN;
        row.speedRunExecutionTime = NaN;
        row.speedRunMoveEfficiencyVsTrue = NaN;
        row.speedRunPathEfficiencyVsTrue = NaN;
        row.speedRunMoveEfficiencyVsLearned = NaN;
        row.speedRunPathEfficiencyVsLearned = NaN;
        row.totalMoves = NaN;
        row.totalPathLength = NaN;
        row.totalPlanningTime = NaN;
        row.totalExecutionTime = NaN;
    end
end

%% ===================================================================
%% PART 9: RUN SAVING / EXPORT
%% ===================================================================

function runNumber = getNextRunNumber(data)
    if isempty(data.runHistory)
        runNumber = 1;
    else
        runNumber = numel(data.runHistory) + 1;
    end
end

function [mazeID, mazeType] = getMazeLabels(fig)
    data = fig.UserData;

    mazeID = strtrim(data.mazeIDInput.Value);
    mazeType = strtrim(data.mazeTypeInput.Value);

    if isempty(mazeID)
        mazeID = 'Maze_Unspecified';
    end
    if isempty(mazeType)
        mazeType = 'Unspecified';
    end
end

function saveRunResults(fig, phaseRows, summaryRow)
    data = fig.UserData;

    data.runStats = summaryRow;

    if isempty(data.phaseResults)
        data.phaseResults = phaseRows;
    else
        data.phaseResults = [data.phaseResults, phaseRows];
    end

    if isempty(data.runHistory)
        data.runHistory = summaryRow;
    else
        data.runHistory(end+1) = summaryRow;
    end

    fig.UserData = data;
end

function exportResultsToExcel(fig)
    data = fig.UserData;

    if isempty(data.phaseResults) || isempty(data.runHistory)
        updateStatus(data, 'Export failed: no phase results or summary results available.');
        return;
    end

    try
        Tphase = struct2table(data.phaseResults);
        phaseOrder = { ...
            'runNumber', ...
            'runGroupID', ...
            'timestamp', ...
            'algorithm', ...
            'mazeID', ...
            'mazeType', ...
            'phase', ...
            'phaseOrder', ...
            'mazeSize', ...
            'startCell', ...
            'goalCell', ...
            'goalReached', ...
            'terminationReason', ...
            'moves', ...
            'revisits', ...
            'uniqueCellsVisited', ...
            'pathLength', ...
            'cellsSensed', ...
            'maxFloodValue', ...
            'knownCells', ...
            'totalCells', ...
            'cellKnowledgePercent', ...
            'knownWallFacts', ...
            'totalWallFacts', ...
            'wallKnowledgePercent', ...
            'learnedMapOptimalMoves', ...
            'learnedMapOptimalPathLength', ...
            'trueOptimalMoves', ...
            'trueOptimalPathLength', ...
            'moveGapVsLearned', ...
            'pathGapVsLearned', ...
            'moveGapVsTrue', ...
            'pathGapVsTrue', ...
            'moveEfficiencyVsLearned', ...
            'pathEfficiencyVsLearned', ...
            'moveEfficiencyVsTrue', ...
            'pathEfficiencyVsTrue', ...
            'planningTime', ...
            'executionTime', ...
            'benchmarkReachable', ...
            'mapKnowledgeGapMoves', ...
            'mapKnowledgeGapPathLength'};
        Tphase = reorderTableColumns(Tphase, phaseOrder);

        Tsummary = struct2table(data.runHistory);
        summaryOrder = { ...
            'runNumber', ...
            'runGroupID', ...
            'timestamp', ...
            'algorithm', ...
            'mazeID', ...
            'mazeType', ...
            'mazeSize', ...
            'startCell', ...
            'goalCell', ...
            'explorationGoalReached', ...
            'explorationTerminationReason', ...
            'explorationMoves', ...
            'explorationPathLength', ...
            'explorationRevisits', ...
            'explorationUniqueCellsVisited', ...
            'explorationCellsSensed', ...
            'explorationKnownCells', ...
            'explorationCellKnowledgePercent', ...
            'explorationKnownWallFacts', ...
            'explorationWallKnowledgePercent', ...
            'explorationPlanningTime', ...
            'explorationExecutionTime', ...
            'speedRunExecuted', ...
            'speedRunGoalReached', ...
            'speedRunTerminationReason', ...
            'speedRunMoves', ...
            'speedRunPathLength', ...
            'speedRunRevisits', ...
            'speedRunUniqueCellsVisited', ...
            'speedRunPlanningTime', ...
            'speedRunExecutionTime', ...
            'trueOptimalMoves', ...
            'trueOptimalPathLength', ...
            'learnedMapOptimalMoves', ...
            'learnedMapOptimalPathLength', ...
            'mapKnowledgeGapMoves', ...
            'mapKnowledgeGapPathLength', ...
            'explorationMoveEfficiencyVsTrue', ...
            'explorationPathEfficiencyVsTrue', ...
            'speedRunMoveEfficiencyVsTrue', ...
            'speedRunPathEfficiencyVsTrue', ...
            'speedRunMoveEfficiencyVsLearned', ...
            'speedRunPathEfficiencyVsLearned', ...
            'totalMoves', ...
            'totalPathLength', ...
            'totalPlanningTime', ...
            'totalExecutionTime'};
        Tsummary = reorderTableColumns(Tsummary, summaryOrder);

        fileName = ['micromouse_astar_results_' datestr(now, 'yyyymmdd_HHMMSS') '.xlsx'];
        writetable(Tphase, fileName, 'Sheet', 'PhaseResults');
        writetable(Tsummary, fileName, 'Sheet', 'RunSummary');

        updateStatus(data, ['Export successful: ' fileName]);
    catch ME
        updateStatus(data, ['Export failed: ' ME.message]);
    end
end

function T = reorderTableColumns(T, orderedVars)
    existingVars = T.Properties.VariableNames;
    keepVars = orderedVars(ismember(orderedVars, existingVars));
    extraVars = existingVars(~ismember(existingVars, keepVars));
    T = T(:, [keepVars, extraVars]);
end

%% ===================================================================
%% PART 10: A* SEARCH HELPERS
%% ===================================================================

function [pathCells, moveCount, pathLength, reachable] = computeAStarPathOnMap(startCell, goalCell, walls, n, cs)
    % A* on a 4-connected grid with unit move cost and Manhattan heuristic.
    % On the learned map, unknown internal walls remain 0 until sensed, so they are treated as open.

    if isempty(startCell) || isempty(goalCell)
        pathCells = [];
        moveCount = NaN;
        pathLength = NaN;
        reachable = false;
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
    fScore(startCell(1), startCell(2)) = heuristicCost(startCell, goalCell);

    openList = startCell;
    openMask(startCell(1), startCell(2)) = true;

    reachable = false;
    pathCells = [];

    while ~isempty(openList)
        currentIdx = getBestOpenNode(openList, fScore, gScore, goalCell);
        current = openList(currentIdx, :);
        openList(currentIdx, :) = [];
        openMask(current(1), current(2)) = false;

        if isequal(current, goalCell)
            reachable = true;
            pathCells = reconstructPath(cameFrom, startCell, goalCell);
            break;
        end

        closedSet(current(1), current(2)) = true;
        neighbors = getAccessibleNeighbors(current, walls, closedSet, n);

        for i = 1:size(neighbors, 1)
            nb = neighbors(i, :);
            tentativeG = gScore(current(1), current(2)) + 1;

            if tentativeG < gScore(nb(1), nb(2))
                cameFrom(nb(1), nb(2), :) = current;
                gScore(nb(1), nb(2)) = tentativeG;
                fScore(nb(1), nb(2)) = tentativeG + heuristicCost(nb, goalCell);

                if ~openMask(nb(1), nb(2))
                    openList = [openList; nb]; %#ok<AGROW>
                    openMask(nb(1), nb(2)) = true;
                end
            end
        end
    end

    if ~reachable || isempty(pathCells)
        pathCells = [];
        moveCount = NaN;
        pathLength = NaN;
        return;
    end

    moveCount = size(pathCells, 1) - 1;
    robotPath = cellPathToRobotPath(pathCells, cs);
    pathLength = computeTrajectoryLength(robotPath);
end

function idx = getBestOpenNode(openList, fScore, gScore, goalCell)
    numOpen = size(openList, 1);
    scores = zeros(numOpen, 3);

    for k = 1:numOpen
        r = openList(k,1);
        c = openList(k,2);
        scores(k,1) = fScore(r, c);
        scores(k,2) = heuristicCost([r c], goalCell);
        scores(k,3) = gScore(r, c);
    end

    idx = minrows(scores);
end

function pathCells = reconstructPath(cameFrom, startCell, goalCell)
    current = goalCell;
    pathCells = current;

    while ~isequal(current, startCell)
        parent = squeeze(cameFrom(current(1), current(2), :))';
        if isempty(parent) || all(parent == 0)
            pathCells = [];
            return;
        end
        current = parent;
        pathCells = [current; pathCells]; %#ok<AGROW>
    end
end

function h = heuristicCost(cellA, cellB)
    h = abs(cellA(1) - cellB(1)) + abs(cellA(2) - cellB(2));
end

function neighbors = getAccessibleNeighbors(cell, walls, visited, n)
    neighbors = [];
    r = cell(1);
    c = cell(2);

    if r < n && ~walls(r, c, 1) && ~visited(r+1, c)
        neighbors = [neighbors; r+1, c]; %#ok<AGROW>
    end
    if c < n && ~walls(r, c, 2) && ~visited(r, c+1)
        neighbors = [neighbors; r, c+1]; %#ok<AGROW>
    end
    if r > 1 && ~walls(r, c, 3) && ~visited(r-1, c)
        neighbors = [neighbors; r-1, c]; %#ok<AGROW>
    end
    if c > 1 && ~walls(r, c, 4) && ~visited(r, c-1)
        neighbors = [neighbors; r, c-1]; %#ok<AGROW>
    end
end

function idx = minrows(A)
    % Returns the index of the lexicographically smallest row.
    if isempty(A)
        idx = [];
        return;
    end
    order = sortrows([(1:size(A,1))' A], 2:size(A,2)+1);
    idx = order(1,1);
end

%% ===================================================================
%% PART 11: METRICS / KNOWLEDGE / SAFETY HELPERS
%% ===================================================================

function raw = initPhaseRawMetrics()
    raw = struct( ...
        'executed', false, ...
        'phase', '', ...
        'goalReached', false, ...
        'terminationReason', '', ...
        'moves', 0, ...
        'revisits', 0, ...
        'uniqueCellsVisited', 0, ...
        'pathLength', 0, ...
        'executionTime', NaN, ...
        'planningTime', 0, ...
        'cellsSensed', 0, ...
        'maxFloodValue', NaN);
end

function knowledge = computeKnowledgeMetrics(sensedCells, knownMask)
    knowledge = struct();
    knowledge.knownCells = nnz(sensedCells);
    knowledge.totalCells = numel(sensedCells);
    knowledge.cellKnowledgePercent = 100 * safeDivideValue(knowledge.knownCells, knowledge.totalCells, false);
    knowledge.knownWallFacts = nnz(knownMask);
    knowledge.totalWallFacts = numel(knownMask);
    knowledge.wallKnowledgePercent = 100 * safeDivideValue(knowledge.knownWallFacts, knowledge.totalWallFacts, false);
end

function out = safeDivideValue(numVal, denVal, zeroZeroIsOne)
    if nargin < 3
        zeroZeroIsOne = false;
    end

    if isnan(numVal) || isnan(denVal)
        out = NaN;
    elseif denVal == 0
        if zeroZeroIsOne && numVal == 0
            out = 1;
        else
            out = NaN;
        end
    else
        out = numVal / denVal;
    end
end

function eff = safeEfficiency(optimalVal, actualVal)
    eff = safeDivideValue(optimalVal, actualVal, true);
end

function c = safeSubtract(a, b)
    if isnan(a) || isnan(b)
        c = NaN;
    else
        c = a - b;
    end
end

function c = safeSum(a, b)
    if isnan(a) || isnan(b)
        c = NaN;
    else
        c = a + b;
    end
end

function txt = cellToString(cellValue)
    if isempty(cellValue)
        txt = '[]';
    else
        txt = sprintf('(%d,%d)', cellValue(1), cellValue(2));
    end
end

function tf = detectStagnation(cellHistory, visitCount, n)
    tf = false;

    totalRevisits = sum(max(visitCount(:) - 1, 0));
    if totalRevisits >= max(6, 2*n*n)
        tf = true;
        return;
    end

    if max(visitCount(:)) >= max(4, n) && size(cellHistory, 1) > n*n
        tf = true;
        return;
    end

    if size(cellHistory, 1) >= 6
        recent = cellHistory(end-5:end, :);
        if size(unique(recent, 'rows'), 1) <= 2
            tf = true;
            return;
        end
    end

    if size(cellHistory, 1) >= 8
        recent8 = cellHistory(end-7:end, :);
        if isequal(recent8(1:4, :), recent8(5:8, :))
            tf = true;
        end
    end
end

%% ===================================================================
%% PART 12: RESET / SENSING / TRUE-MOVE CHECK
%% ===================================================================

function data = resetRunState(data)
    n = data.gridSize;

    data.visitCount = zeros(n, n);
    data.sensedCells = false(n, n);

    data.knownWalls = zeros(n, n, 4);
    data.knownWalls = addBoundaryWalls(data.knownWalls);

    data.knownMask = false(n, n, 4);
    data.knownMask = logical(addBoundaryWalls(double(data.knownMask)));

    data.distances = [];
end

function [data, newlySensedCell, newWallInfoCount] = senseCurrentCell(data, cell)
    r = cell(1);
    c = cell(2);
    n = data.gridSize;

    newlySensedCell = 0;
    if ~data.sensedCells(r, c)
        data.sensedCells(r, c) = true;
        newlySensedCell = 1;
    end

    newWallInfoCount = 0;

    for d = 1:4
        wallVal = data.walls(r, c, d);

        if ~data.knownMask(r, c, d)
            newWallInfoCount = newWallInfoCount + 1;
        end

        data.knownWalls(r, c, d) = wallVal;
        data.knownMask(r, c, d) = true;

        switch d
            case 1
                nr = r + 1; nc = c; od = 3;
            case 2
                nr = r; nc = c + 1; od = 4;
            case 3
                nr = r - 1; nc = c; od = 1;
            case 4
                nr = r; nc = c - 1; od = 2;
        end

        if nr >= 1 && nr <= n && nc >= 1 && nc <= n
            data.knownWalls(nr, nc, od) = wallVal;
            data.knownMask(nr, nc, od) = true;
        end
    end
end

function tf = isMoveBlockedByTrueMaze(current, next, trueWalls)
    r = current(1);
    c = current(2);

    dr = next(1) - current(1);
    dc = next(2) - current(2);

    if dr == 1 && dc == 0
        tf = logical(trueWalls(r, c, 1));
    elseif dr == -1 && dc == 0
        tf = logical(trueWalls(r, c, 3));
    elseif dr == 0 && dc == 1
        tf = logical(trueWalls(r, c, 2));
    elseif dr == 0 && dc == -1
        tf = logical(trueWalls(r, c, 4));
    else
        tf = true;
    end
end

%% ===================================================================
%% PART 13: DRAWING / VISUALIZATION
%% ===================================================================

function drawScene(data, titleText, trailX, trailY, robotPose, trailColor, plannedCells)
    cla(data.ax);
    hold(data.ax, 'on');

    n = data.gridSize;
    cs = data.cellSize;

    if ~isempty(data.sensedCells)
        drawKnownCellShading(data.ax, data.sensedCells, n, cs);
    end

    for i = 0:n
        plot(data.ax, [0 n*cs], [i*cs i*cs], 'k:', 'LineWidth', 0.5);
        plot(data.ax, [i*cs i*cs], [0 n*cs], 'k:', 'LineWidth', 0.5);
    end

    if ~isempty(data.walls)
        drawWalls(data.ax, data.walls, n, cs, [0 0 0], 3.0);
    end

    if ~isempty(data.knownWalls) && ~isempty(data.knownMask)
        drawWalls(data.ax, data.knownWalls .* double(data.knownMask), n, cs, [0.00 0.35 1.00], 3.0);
    end

    if ~isempty(plannedCells)
        drawPlannedPath(data.ax, plannedCells, cs);
    end

    if ~isempty(data.start)
        plotMarker(data.ax, data.start, cs, 'g', 'S');
    end
    if ~isempty(data.goal)
        plotMarker(data.ax, data.goal, cs, 'r', 'G');
    end

    if ~isempty(trailX)
        plot(data.ax, trailX, trailY, '-', 'Color', trailColor, 'LineWidth', 2.5);
    end

    if ~isempty(robotPose)
        drawRobot(data.ax, robotPose);
    end

    xlim(data.ax, [-0.2 n*cs+0.2]);
    ylim(data.ax, [-0.2 n*cs+0.2]);
    axis(data.ax, 'equal');
    title(data.ax, titleText, 'FontSize', 14, 'FontWeight', 'bold');
    drawnow;
end

function drawKnownCellShading(ax, sensedCells, n, cs)
    for i = 1:n
        for j = 1:n
            if sensedCells(i, j)
                rectangle(ax, 'Position', [(j-1)*cs, (i-1)*cs, cs, cs], ...
                    'FaceColor', [0.87 0.96 1.00], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
            end
        end
    end
end

function drawWalls(ax, walls, n, cs, wallColor, lineW)
    for i = 1:n
        for j = 1:n
            x = (j-1) * cs;
            y = (i-1) * cs;

            if walls(i, j, 1)
                plot(ax, [x x+cs], [y+cs y+cs], '-', 'Color', wallColor, 'LineWidth', lineW);
            end
            if walls(i, j, 2)
                plot(ax, [x+cs x+cs], [y y+cs], '-', 'Color', wallColor, 'LineWidth', lineW);
            end
            if walls(i, j, 3)
                plot(ax, [x x+cs], [y y], '-', 'Color', wallColor, 'LineWidth', lineW);
            end
            if walls(i, j, 4)
                plot(ax, [x x], [y y+cs], '-', 'Color', wallColor, 'LineWidth', lineW);
            end
        end
    end
end

function drawPlannedPath(ax, pathCells, cs)
    if size(pathCells, 1) < 2
        return;
    end

    x = (pathCells(:,2) - 0.5) * cs;
    y = (pathCells(:,1) - 0.5) * cs;
    plot(ax, x, y, '--', 'Color', [1.00 0.50 0.00], 'LineWidth', 1.8);
end

function plotMarker(ax, cell, cs, colorVal, label)
    x = (cell(2) - 0.5) * cs;
    y = (cell(1) - 0.5) * cs;
    plot(ax, x, y, 'o', 'MarkerSize', 20, 'MarkerFaceColor', colorVal, 'MarkerEdgeColor', 'k');
    text(ax, x, y, label, 'HorizontalAlignment', 'center', ...
        'FontSize', 14, 'FontWeight', 'bold', 'Color', 'w');
end

function drawRobot(ax, robotPose)
    x = robotPose(1);
    y = robotPose(2);
    theta = robotPose(3);

    robotSize = 0.12;
    angles = [theta, theta + 2.4*pi/3, theta - 2.4*pi/3, theta];
    robotX = x + robotSize * cos(angles);
    robotY = y + robotSize * sin(angles);
    fill(ax, robotX, robotY, 'r', 'EdgeColor', 'k', 'LineWidth', 1.5);
end

%% ===================================================================
%% PART 14: ROBOT KINEMATICS
%% ===================================================================

function [x, y] = cellCenter(cell, cs)
    x = (cell(2) - 0.5) * cs;
    y = (cell(1) - 0.5) * cs;
end

function robotPath = cellPathToRobotPath(cellPath, cs)
    robotPath = [];

    x = (cellPath(1,2) - 0.5) * cs;
    y = (cellPath(1,1) - 0.5) * cs;
    theta = 0;
    robotPath = [x, y, theta];

    for i = 2:size(cellPath, 1)
        targetX = (cellPath(i,2) - 0.5) * cs;
        targetY = (cellPath(i,1) - 0.5) * cs;
        segment = differentialDriveControl(x, y, theta, targetX, targetY);
        robotPath = [robotPath; segment]; %#ok<AGROW>
        x = segment(end, 1);
        y = segment(end, 2);
        theta = segment(end, 3);
    end
end

function trajectory = differentialDriveControl(x0, y0, theta0, xGoal, yGoal)
    dt = 0.02;
    v_max = 2.0;
    omega_max = 8.0;

    x = x0;
    y = y0;
    theta = theta0;
    trajectory = [x, y, theta];

    tolerance = 0.05;

    while sqrt((x - xGoal)^2 + (y - yGoal)^2) > tolerance
        theta_desired = atan2(yGoal - y, xGoal - x);
        theta_error = wrapToPi(theta_desired - theta);

        omega = 6.0 * theta_error;
        omega = max(-omega_max, min(omega_max, omega));

        if abs(theta_error) < 0.3
            v = v_max;
        else
            v = v_max * 0.4;
        end

        x = x + v * cos(theta) * dt;
        y = y + v * sin(theta) * dt;
        theta = wrapToPi(theta + omega * dt);

        trajectory = [trajectory; x, y, theta]; %#ok<AGROW>

        if size(trajectory, 1) > 800
            break;
        end
    end
end

function pathLength = computeTrajectoryLength(trajectory)
    if size(trajectory, 1) < 2
        pathLength = 0;
        return;
    end

    dx = diff(trajectory(:,1));
    dy = diff(trajectory(:,2));
    pathLength = sum(sqrt(dx.^2 + dy.^2));
end

%% ===================================================================
%% PART 15: ANIMATION
%% ===================================================================

function [trailX, trailY, x, y, theta] = animateSegment(data, segment, trailX, trailY, titleText, trailColor, plannedCells)
    skipFrames = 5;

    for i = 2:skipFrames:size(segment, 1)
        x = segment(i, 1);
        y = segment(i, 2);
        theta = segment(i, 3);

        trailX = [trailX, x]; %#ok<AGROW>
        trailY = [trailY, y]; %#ok<AGROW>

        drawScene(data, titleText, trailX, trailY, [x y theta], trailColor, plannedCells);
        pause(0.01);
    end

    x = segment(end, 1);
    y = segment(end, 2);
    theta = segment(end, 3);

    trailX = [trailX, x];
    trailY = [trailY, y];

    drawScene(data, titleText, trailX, trailY, [x y theta], trailColor, plannedCells);
end

%% ===================================================================
%% PART 16: SUMMARY OUTPUT
%% ===================================================================

function printOverallSummary(data, explorationRow, speedRow, benchmarkRow, summaryRow)
    updateStatus(data, '-------------- TEST SUMMARY --------------');
    updateStatus(data, ['Run Number: ' num2str(summaryRow.runNumber)]);
    updateStatus(data, ['Run Group ID: ' summaryRow.runGroupID]);
    updateStatus(data, ['Maze ID: ' summaryRow.mazeID]);
    updateStatus(data, ['Maze Type: ' summaryRow.mazeType]);
    updateStatus(data, ['Algorithm: ' summaryRow.algorithm]);

    updateStatus(data, 'Exploration Summary');
    updateStatus(data, ['Goal reached: ' logicalToYesNo(explorationRow.goalReached)]);
    updateStatus(data, ['Termination reason: ' explorationRow.terminationReason]);
    updateStatus(data, sprintf('Moves: %g', explorationRow.moves));
    updateStatus(data, sprintf('Revisits: %g', explorationRow.revisits));
    updateStatus(data, sprintf('Unique cells visited: %g', explorationRow.uniqueCellsVisited));
    updateStatus(data, sprintf('Path length: %.4f', explorationRow.pathLength));
    updateStatus(data, sprintf('Cells sensed: %g', explorationRow.cellsSensed));
    updateStatus(data, sprintf('Max flood value: %s', numOrNaN(explorationRow.maxFloodValue)));
    updateStatus(data, sprintf('Known cells / total cells: %g / %g', explorationRow.knownCells, explorationRow.totalCells));
    updateStatus(data, sprintf('Cell knowledge percent: %.2f%%', explorationRow.cellKnowledgePercent));
    updateStatus(data, sprintf('Known wall facts / total wall facts: %g / %g', explorationRow.knownWallFacts, explorationRow.totalWallFacts));
    updateStatus(data, sprintf('Wall knowledge percent: %.2f%%', explorationRow.wallKnowledgePercent));
    updateStatus(data, sprintf('Planning time: %.6f s', explorationRow.planningTime));
    updateStatus(data, sprintf('Execution time: %.6f s', explorationRow.executionTime));

    updateStatus(data, 'Speed-Run Summary');
    updateStatus(data, ['Executed: ' logicalToYesNo(summaryRow.speedRunExecuted)]);
    if ~isempty(speedRow)
        updateStatus(data, ['Goal reached: ' logicalToYesNo(speedRow.goalReached)]);
        updateStatus(data, ['Termination reason: ' speedRow.terminationReason]);
        updateStatus(data, sprintf('Moves: %g', speedRow.moves));
        updateStatus(data, sprintf('Revisits: %g', speedRow.revisits));
        updateStatus(data, sprintf('Unique cells visited: %g', speedRow.uniqueCellsVisited));
        updateStatus(data, sprintf('Path length: %.4f', speedRow.pathLength));
        updateStatus(data, sprintf('Max flood value: %s', numOrNaN(speedRow.maxFloodValue)));
        updateStatus(data, sprintf('Planning time: %.6f s', speedRow.planningTime));
        updateStatus(data, sprintf('Execution time: %.6f s', speedRow.executionTime));
    else
        updateStatus(data, 'Goal reached: No');
        updateStatus(data, 'Termination reason: Not executed');
        updateStatus(data, 'Moves: NaN');
        updateStatus(data, 'Revisits: NaN');
        updateStatus(data, 'Unique cells visited: NaN');
        updateStatus(data, 'Path length: NaN');
        updateStatus(data, 'Max flood value: NaN');
        updateStatus(data, 'Planning time: NaN');
        updateStatus(data, 'Execution time: NaN');
    end

    updateStatus(data, 'Benchmark Summary');
    updateStatus(data, sprintf('Learned-map optimal moves: %s', numOrNaN(summaryRow.learnedMapOptimalMoves)));
    updateStatus(data, sprintf('Learned-map optimal path length: %s', numOrNaN(summaryRow.learnedMapOptimalPathLength)));
    updateStatus(data, sprintf('True optimal moves: %s', numOrNaN(summaryRow.trueOptimalMoves)));
    updateStatus(data, sprintf('True optimal path length: %s', numOrNaN(summaryRow.trueOptimalPathLength)));
    updateStatus(data, sprintf('Map knowledge gap in moves: %s', numOrNaN(benchmarkRow.mapKnowledgeGapMoves)));
    updateStatus(data, sprintf('Map knowledge gap in path length: %s', numOrNaN(benchmarkRow.mapKnowledgeGapPathLength)));

    updateStatus(data, 'Efficiency Summary');
    updateStatus(data, sprintf('Exploration move efficiency vs true: %s', numOrNaN(summaryRow.explorationMoveEfficiencyVsTrue)));
    updateStatus(data, sprintf('Exploration path efficiency vs true: %s', numOrNaN(summaryRow.explorationPathEfficiencyVsTrue)));
    updateStatus(data, sprintf('Speed-run move efficiency vs learned: %s', numOrNaN(summaryRow.speedRunMoveEfficiencyVsLearned)));
    updateStatus(data, sprintf('Speed-run path efficiency vs learned: %s', numOrNaN(summaryRow.speedRunPathEfficiencyVsLearned)));
    updateStatus(data, sprintf('Speed-run move efficiency vs true: %s', numOrNaN(summaryRow.speedRunMoveEfficiencyVsTrue)));
    updateStatus(data, sprintf('Speed-run path efficiency vs true: %s', numOrNaN(summaryRow.speedRunPathEfficiencyVsTrue)));
end

function txt = logicalToYesNo(tf)
    if tf
        txt = 'Yes';
    else
        txt = 'No';
    end
end

function txt = numOrNaN(val)
    if isnan(val)
        txt = 'NaN';
    else
        txt = sprintf('%.6f', val);
    end
end

%% ===================================================================
%% UTILITY FUNCTIONS
%% ===================================================================

function updateStatus(data, msg)
    current = data.status.Value;
    if ischar(current)
        current = {current};
    end
    data.status.Value = [current; {msg}];
    drawnow;
    try
        scroll(data.status, 'bottom');
    catch
    end
end

function angle = wrapToPi(angle)
    angle = mod(angle + pi, 2*pi) - pi;
end
