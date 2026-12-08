function [trailX, trailY, x, y, theta] = animate_segment(drawFcn, pauseFcn, data, segment, trailX, trailY, titleText, trailColor, plannedCells, skipFrames)
%ANIMATE_SEGMENT Play one driven segment, extending the trail.
%   Draws every SKIPFRAMES-th pose of the segment, then the final pose.

if nargin < 10
    skipFrames = 5;
end

for i = 2:skipFrames:size(segment, 1)
    x = segment(i, 1);
    y = segment(i, 2);
    theta = segment(i, 3);
    trailX = [trailX, x]; %#ok<AGROW>
    trailY = [trailY, y]; %#ok<AGROW>
    drawFcn(data, titleText, trailX, trailY, [x y theta], trailColor, plannedCells);
    pauseFcn(0.01);
end

x = segment(end, 1);
y = segment(end, 2);
theta = segment(end, 3);
trailX = [trailX, x];
trailY = [trailY, y];
drawFcn(data, titleText, trailX, trailY, [x y theta], trailColor, plannedCells);
end
