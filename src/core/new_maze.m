function maze = new_maze(n, varargin)
%NEW_MAZE Create a maze struct, optionally with internal walls.
%   maze = NEW_MAZE(n) returns an empty n-by-n maze (outer walls only).
%
%   maze = NEW_MAZE(n, 'Start', [r c], 'Goal', [r c], ...
%                   'NorthWalls', [r c; ...], 'EastWalls', [r c; ...], ...
%                   'Name', 'Maze_1', 'Type', 'Open')
%   adds a wall on the north (or east) side of every listed cell. Both
%   sides of each wall are set, so the maze stays consistent.

p = inputParser;
addParameter(p, 'Start', []);
addParameter(p, 'Goal', []);
addParameter(p, 'NorthWalls', zeros(0, 2));
addParameter(p, 'EastWalls', zeros(0, 2));
addParameter(p, 'Name', 'Maze');
addParameter(p, 'Type', 'Unspecified');
parse(p, varargin{:});
opt = p.Results;

walls = add_boundary_walls(zeros(n, n, 4));
for k = 1:size(opt.NorthWalls, 1)
    walls = set_wall(walls, opt.NorthWalls(k, :), 1, 1);
end
for k = 1:size(opt.EastWalls, 1)
    walls = set_wall(walls, opt.EastWalls(k, :), 2, 1);
end

maze = struct( ...
    'name', opt.Name, ...
    'type', opt.Type, ...
    'gridSize', n, ...
    'walls', walls, ...
    'start', opt.Start, ...
    'goal', opt.Goal);
end
