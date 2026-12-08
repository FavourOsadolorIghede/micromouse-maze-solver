function tf = is_move_blocked(current, next, trueWalls)
%IS_MOVE_BLOCKED True if the real maze has a wall between two cells.
%   Used in the speed run, where the path comes from the learned map and
%   may cross a cell the robot never sensed.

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
