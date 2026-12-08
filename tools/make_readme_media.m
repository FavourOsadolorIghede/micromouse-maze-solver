function make_readme_media()
%MAKE_README_MEDIA Build the GIFs and images used in README.md.
%   docs/images/demo_floodfill_maze4.gif    exploration + speed run, 8x8
%   docs/images/exploration_comparison.png  both planners, same maze
%   docs/images/scaling_16x16.png           stop at goal vs verify path
%   docs/images/demo_verify_path_16x16.gif  verify-path run on a 16x16 maze

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')));
addpath(fullfile(root, 'examples'));
outDir = fullfile(root, 'docs', 'images');

mazes = report_mazes();
maze = mazes(4);

make_gif(maze, 'floodfill', fullfile(outDir, 'demo_floodfill_maze4.gif'));
make_comparison(maze, fullfile(outDir, 'exploration_comparison.png'));

% First 16x16 maze of examples/scaling_study.m (same seed).
rng(10000 + 100*16 + 1);
big = random_maze(16, 'perfect', 'Start', [1 1], 'Goal', [8 8]);
make_speed_run_failure(big, 'floodfill', fullfile(outDir, 'scaling_16x16.png'));
make_gif(big, 'floodfill', fullfile(outDir, 'demo_verify_path_16x16.gif'), ...
    'verify-path', 560, [100 100 760 800], 0.06, 2);
end

%% -------------------------------------------------------------------

function make_gif(maze, plannerName, fileName, explorationMode, widthPx, figPos, frameDelay, frameStep)
% frameStep: keep one move in every frameStep (smaller file for big mazes).
if nargin < 4, explorationMode = 'stop-at-goal'; end
if nargin < 5, widthPx = 460; end
if nargin < 6, figPos = [100 100 560 600]; end
if nargin < 7, frameDelay = 0.07; end
if nargin < 8, frameStep = 1; end

fig = new_figure(figPos);
ax = axes(fig);
firstFrame = true;
lastArgs = {};
moveCount = 0;

view = struct();
view.draw = @draw;
view.animate = @animate;
view.status = @(varargin) [];
view.pause = @(varargin) [];

simulate_maze(maze, plannerName, view, [], explorationMode);
close(fig);

    function draw(data, titleText, tx, ty, pose, color, planned)
        lastArgs = {data, tx, ty, pose, color, planned};
        if startsWith(titleText, {'Exploration complete', 'Speed run complete'})
            draw_scene(ax, data, titleText, tx, ty, pose, color, planned);
            capture(1.5);
        end
    end

    function [tx, ty, x, y, theta] = animate(data, segment, tx, ty, titleText, color, planned)
        [tx, ty, x, y, theta] = follow_segment(segment, tx, ty);
        moveCount = moveCount + 1;
        if mod(moveCount, frameStep) == 0
            draw_scene(ax, data, titleText, tx, ty, [x y theta], color, planned);
            capture(frameDelay * frameStep);
        end
    end

    function capture(delay)
        frame = getframe(fig);
        img = imresize(frame.cdata, [NaN widthPx]);
        [im, map] = rgb2ind(img, 32, 'nodither');
        if firstFrame
            imwrite(im, map, fileName, 'gif', 'LoopCount', Inf, 'DelayTime', delay);
            firstFrame = false;
        else
            imwrite(im, map, fileName, 'gif', 'WriteMode', 'append', 'DelayTime', delay);
        end
    end
end

function make_comparison(maze, fileName)
fig = new_figure([100 100 1100 600]);
layout = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
planners = {'floodfill', 'astar'};

for k = 1:2
    [args, rows] = final_exploration_state(maze, planners{k});
    ax = nexttile(layout);
    titleText = sprintf('%s: %d moves to explore (optimal %d)', ...
        rows.summary.algorithm, rows.summary.explorationMoves, rows.summary.trueOptimalMoves);
    draw_scene(ax, args{1}, titleText, args{2}, args{3}, args{4}, args{5}, []);
    ax.Title.FontSize = 12;
end

exportgraphics(fig, fileName, 'Resolution', 110);
close(fig);
end

function make_speed_run_failure(maze, plannerName, fileName)
% (a) Exploration that stops at the goal. (b) Its speed run, which runs
% into a wall the robot never sensed. (c) With 'verify-path' exploration
% the speed run follows the true shortest path.
fig = new_figure([100 100 1650 620]);
layout = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

[ex, rows] = final_state(maze, plannerName, 'stop-at-goal', 'Exploration complete');
ax = nexttile(layout);
draw_scene(ax, ex{1}, {'(a) Stop at goal: exploration', sprintf('%d moves, %.0f%% of cells visited', ...
    rows.exploration.moves, 100 * rows.exploration.uniqueCellsVisited / maze.gridSize^2)}, ...
    ex{2}, ex{3}, ex{4}, ex{5}, []);
ax.Title.FontSize = 12;

sp = final_state(maze, plannerName, 'stop-at-goal', 'Speed run');
ax = nexttile(layout);
if rows.speedRun.goalReached
    detail = sprintf('goal reached in %d moves', rows.speedRun.moves);
else
    detail = sprintf('hits an unseen wall after %d of %d moves', ...
        rows.speedRun.moves, rows.summary.learnedMapOptimalMoves);
end
draw_scene(ax, sp{1}, {'(b) Stop at goal: speed run', detail}, sp{2}, sp{3}, sp{4}, sp{5}, sp{6});
ax.Title.FontSize = 12;

[vp, vrows] = final_state(maze, plannerName, 'verify-path', 'Speed run');
ax = nexttile(layout);
draw_scene(ax, vp{1}, {'(c) Verify path: speed run', sprintf( ...
    'optimal, %d moves (after %d exploration moves)', ...
    vrows.speedRun.moves, vrows.exploration.moves)}, vp{2}, vp{3}, vp{4}, vp{5}, vp{6});
ax.Title.FontSize = 12;

exportgraphics(fig, fileName, 'Resolution', 100);
close(fig);
end

function [args, rows] = final_exploration_state(maze, plannerName)
[args, rows] = final_state(maze, plannerName, 'stop-at-goal', 'Exploration complete');
end

function [args, rows] = final_state(maze, plannerName, explorationMode, titlePrefix)
% Last drawing whose title starts with titlePrefix.
args = {};
view = null_view();
view.draw = @keep_final;
view.animate = @(~, segment, tx, ty, varargin) follow_segment(segment, tx, ty);
rows = simulate_maze(maze, plannerName, view, [], explorationMode);

    function keep_final(data, titleText, tx, ty, pose, color, planned)
        if startsWith(titleText, titlePrefix)
            args = {data, tx, ty, pose, color, planned};
        end
    end
end

function [tx, ty, x, y, theta] = follow_segment(segment, tx, ty)
% Extend the trail with the whole driven segment (keeps the curves).
x = segment(end, 1);
y = segment(end, 2);
theta = segment(end, 3);
tx = [tx, segment(2:end, 1)'];
ty = [ty, segment(2:end, 2)'];
end

function fig = new_figure(position)
fig = figure('Visible', 'off', 'Color', 'w', 'Position', position, 'Theme', 'light');
end
