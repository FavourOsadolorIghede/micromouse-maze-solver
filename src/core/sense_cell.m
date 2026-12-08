function [data, newlySensedCell, newWallInfoCount] = sense_cell(data, cell)
%SENSE_CELL Read the four walls of the current cell into the learned map.
%   Sensing is ideal: the robot reads the true walls with no noise. Each
%   wall is also written to the neighbouring cell that shares it.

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
