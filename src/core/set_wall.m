function walls = set_wall(walls, cell, direction, value)
%SET_WALL Set one wall and the matching wall of the neighbouring cell.
%   direction: 1 = north, 2 = east, 3 = south, 4 = west.

n = size(walls, 1);
r = cell(1);
c = cell(2);
walls(r, c, direction) = value;

[nr, nc, opposite] = neighbour_across(r, c, direction);
if nr >= 1 && nr <= n && nc >= 1 && nc <= n
    walls(nr, nc, opposite) = value;
end
end

function [nr, nc, opposite] = neighbour_across(r, c, direction)
switch direction
    case 1
        nr = r + 1; nc = c; opposite = 3;
    case 2
        nr = r; nc = c + 1; opposite = 4;
    case 3
        nr = r - 1; nc = c; opposite = 1;
    otherwise
        nr = r; nc = c - 1; opposite = 2;
end
end
