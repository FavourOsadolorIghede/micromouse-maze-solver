function pathLength = trajectory_length(trajectory)
%TRAJECTORY_LENGTH Total distance along an N-by-3 [x y theta] trajectory.

if size(trajectory, 1) < 2
    pathLength = 0;
    return;
end

dx = diff(trajectory(:, 1));
dy = diff(trajectory(:, 2));
pathLength = sum(sqrt(dx.^2 + dy.^2));
end
