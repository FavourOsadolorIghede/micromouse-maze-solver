function neighbors = accessible_neighbors(cell, walls, visited, n)
%ACCESSIBLE_NEIGHBORS Cells reachable in one move (4-connected grid).
%   Order is north, east, south, west. Cells marked true in VISITED are
%   skipped.

neighbors = [];
r = cell(1);
c = cell(2);

if r < n && ~walls(r, c, 1) && ~visited(r+1, c)
    neighbors = [neighbors; r+1, c];
end
if c < n && ~walls(r, c, 2) && ~visited(r, c+1)
    neighbors = [neighbors; r, c+1];
end
if r > 1 && ~walls(r, c, 3) && ~visited(r-1, c)
    neighbors = [neighbors; r-1, c];
end
if c > 1 && ~walls(r, c, 4) && ~visited(r, c-1)
    neighbors = [neighbors; r, c-1];
end
end
