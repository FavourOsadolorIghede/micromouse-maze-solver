function view = null_view()
%NULL_VIEW Headless view: no drawing, no pauses, no messages.
%   Used for tests and batch runs. The robot still drives the full
%   differential-drive trajectory; only the animation is skipped.

view = struct();
view.draw = @do_nothing;
view.pause = @do_nothing;
view.status = @do_nothing;
view.animate = @jump_to_end;
end

function do_nothing(varargin)
end

function [trailX, trailY, x, y, theta] = jump_to_end(~, segment, trailX, trailY, varargin)
x = segment(end, 1);
y = segment(end, 2);
theta = segment(end, 3);
trailX = [trailX, x];
trailY = [trailY, y];
end
