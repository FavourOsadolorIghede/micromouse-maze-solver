function walls = add_boundary_walls(walls)
%ADD_BOUNDARY_WALLS Close the outer edge of an n-by-n maze.
%   Wall layers: 1 = north, 2 = east, 3 = south, 4 = west.
%   Row 1 is the bottom row of the maze, column 1 is the left column.

walls(:, 1, 4) = 1;
walls(:, end, 2) = 1;
walls(1, :, 3) = 1;
walls(end, :, 1) = 1;
end
