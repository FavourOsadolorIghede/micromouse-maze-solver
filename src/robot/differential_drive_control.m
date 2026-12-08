function trajectory = differential_drive_control(x0, y0, theta0, xGoal, yGoal)
%DIFFERENTIAL_DRIVE_CONTROL Drive a unicycle model to a target point.
%   Proportional heading control: turn rate = 6 x heading error, limited
%   to 8 rad/s. Full speed (2 cells/s) when the heading error is below
%   0.3 rad, 40% speed otherwise. Euler integration with dt = 0.02 s.
%   Stops within 0.05 cells of the target (or after 800 steps).
%
%   Returns an N-by-3 array of [x y theta] poses.

dt = 0.02;
v_max = 2.0;
omega_max = 8.0;
k_heading = 6.0;
tolerance = 0.05;
maxSteps = 800;

x = x0;
y = y0;
theta = theta0;
trajectory = [x, y, theta];

while sqrt((x - xGoal)^2 + (y - yGoal)^2) > tolerance
    theta_desired = atan2(yGoal - y, xGoal - x);
    theta_error = wrap_to_pi(theta_desired - theta);

    omega = k_heading * theta_error;
    omega = max(-omega_max, min(omega_max, omega));

    if abs(theta_error) < 0.3
        v = v_max;
    else
        v = v_max * 0.4;
    end

    x = x + v * cos(theta) * dt;
    y = y + v * sin(theta) * dt;
    theta = wrap_to_pi(theta + omega * dt);

    trajectory = [trajectory; x, y, theta]; %#ok<AGROW>

    if size(trajectory, 1) > maxSteps
        break;
    end
end
end
