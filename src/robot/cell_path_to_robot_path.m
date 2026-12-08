function robotPath = cell_path_to_robot_path(cellPath, cs)
%CELL_PATH_TO_ROBOT_PATH Simulate the robot driving a list of cells.
%   Starts at the first cell facing east (theta = 0) and chains one
%   differential-drive segment per cell. Used to give planned paths a real
%   driven length, including the extra distance taken in turns.

[x, y] = cell_center(cellPath(1, :), cs);
theta = 0;
robotPath = [x, y, theta];

for i = 2:size(cellPath, 1)
    [targetX, targetY] = cell_center(cellPath(i, :), cs);
    segment = differential_drive_control(x, y, theta, targetX, targetY);
    robotPath = [robotPath; segment]; %#ok<AGROW>
    x = segment(end, 1);
    y = segment(end, 2);
    theta = segment(end, 3);
end
end
