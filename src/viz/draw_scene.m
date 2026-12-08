function draw_scene(ax, data, titleText, trailX, trailY, robotPose, trailColor, plannedCells)
%DRAW_SCENE Draw the maze, what the robot knows, its plan and its trail.
%   Black lines: true walls. Blue lines: walls the robot has sensed.
%   Flood fill: cells shaded and numbered by distance to the goal.
%   A*: sensed cells shaded, current plan as an orange dashed line.

cla(ax);
hold(ax, 'on');

n = data.gridSize;
cs = data.cellSize;

if ~isempty(data.distances)
    draw_distance_shading(ax, data.distances, n, cs);
elseif ~isempty(data.sensedCells)
    draw_known_cells(ax, data.sensedCells, n, cs);
end

for i = 0:n
    plot(ax, [0 n*cs], [i*cs i*cs], 'k:', 'LineWidth', 0.5);
    plot(ax, [i*cs i*cs], [0 n*cs], 'k:', 'LineWidth', 0.5);
end

if ~isempty(data.walls)
    draw_walls(ax, data.walls, n, cs, [0 0 0], 2.3);
end

if ~isempty(data.knownWalls) && ~isempty(data.knownMask)
    draw_walls(ax, data.knownWalls .* double(data.knownMask), n, cs, [0.00 0.35 1.00], 3.0);
end

if ~isempty(plannedCells)
    draw_planned_path(ax, plannedCells, cs);
end

if ~isempty(data.start)
    plot_marker(ax, data.start, cs, 'g', 'S');
end
if ~isempty(data.goal)
    plot_marker(ax, data.goal, cs, 'r', 'G');
end

if ~isempty(data.distances)
    draw_distance_numbers(ax, data.distances, n, cs);
end

if ~isempty(trailX)
    plot(ax, trailX, trailY, '-', 'Color', trailColor, 'LineWidth', 2.5);
end

if ~isempty(robotPose)
    draw_robot(ax, robotPose);
end

xlim(ax, [-0.2 n*cs+0.2]);
ylim(ax, [-0.2 n*cs+0.2]);
axis(ax, 'equal');
title(ax, titleText, 'FontSize', 14, 'FontWeight', 'bold');
drawnow;
end

function draw_walls(ax, walls, n, cs, wallColor, lineW)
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

function draw_distance_shading(ax, distances, n, cs)
finiteVals = distances(~isinf(distances));
if isempty(finiteVals)
    return;
end
maxDist = max(max(finiteVals), 1);

for i = 1:n
    for j = 1:n
        if ~isinf(distances(i, j))
            intensity = 1 - distances(i, j) / maxDist;
            rectangle(ax, 'Position', [(j-1)*cs, (i-1)*cs, cs, cs], ...
                'FaceColor', [1, 0.85 + 0.15*intensity, 0.85 + 0.15*intensity], ...
                'FaceAlpha', 0.35, 'EdgeColor', 'none');
        end
    end
end
end

function draw_distance_numbers(ax, distances, n, cs)
fontSize = min(15, 120 / n);
for i = 1:n
    for j = 1:n
        if isinf(distances(i, j))
            label = 'X';
        else
            label = num2str(distances(i, j));
        end
        text(ax, (j-0.5)*cs, (i-0.5)*cs, label, ...
            'HorizontalAlignment', 'center', ...
            'FontSize', fontSize, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1]);
    end
end
end

function draw_known_cells(ax, sensedCells, n, cs)
for i = 1:n
    for j = 1:n
        if sensedCells(i, j)
            rectangle(ax, 'Position', [(j-1)*cs, (i-1)*cs, cs, cs], ...
                'FaceColor', [0.87 0.96 1.00], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
        end
    end
end
end

function draw_planned_path(ax, pathCells, cs)
if size(pathCells, 1) < 2
    return;
end
x = (pathCells(:, 2) - 0.5) * cs;
y = (pathCells(:, 1) - 0.5) * cs;
plot(ax, x, y, '--', 'Color', [1.00 0.50 0.00], 'LineWidth', 1.8);
end

function plot_marker(ax, cell, cs, colorVal, label)
[x, y] = cell_center(cell, cs);
plot(ax, x, y, 'o', 'MarkerSize', 20, 'MarkerFaceColor', colorVal, 'MarkerEdgeColor', 'k');
text(ax, x, y, label, 'HorizontalAlignment', 'center', ...
    'FontSize', 14, 'FontWeight', 'bold', 'Color', 'w');
end

function draw_robot(ax, robotPose)
x = robotPose(1);
y = robotPose(2);
theta = robotPose(3);

robotSize = 0.12;
angles = [theta, theta + 2.4*pi/3, theta - 2.4*pi/3, theta];
fill(ax, x + robotSize * cos(angles), y + robotSize * sin(angles), 'r', ...
    'EdgeColor', 'k', 'LineWidth', 1.5);
end
