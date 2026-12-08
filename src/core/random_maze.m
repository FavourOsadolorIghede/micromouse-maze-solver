function maze = random_maze(n, style, varargin)
%RANDOM_MAZE Random n-by-n maze.
%   maze = RANDOM_MAZE(n, style) with a random start and goal cell.
%   style 'perfect': recursive-backtracker maze (one path between cells)
%                    with a few walls knocked out to make loops.
%   style 'sparse':  each internal wall present with probability 0.3, so
%                    the goal may be unreachable (tests the blocked cases).
%
%   Options (name-value):
%     'Start', [r c]   fixed start cell instead of a random one
%     'Goal',  [r c]   fixed goal cell instead of a random one
%     'Loops', k       walls knocked out of a perfect maze
%                      (default round(n^2/6))
%
%   Competition-style example: start in a corner, goal in the centre
%     maze = random_maze(16, 'perfect', 'Start', [1 1], 'Goal', [8 8]);
%
%   Uses the current random number generator: seed it with rng first.

opts = struct('Start', [], 'Goal', [], 'Loops', round(n * n / 6));
for k = 1:2:numel(varargin)
    if ~isfield(opts, varargin{k})
        error('Unknown option "%s".', varargin{k});
    end
    opts.(varargin{k}) = varargin{k + 1};
end

switch style
    case 'perfect'
        walls = ones(n, n, 4);
        visited = false(n, n);
        stack = [randi(n), randi(n)];
        visited(stack(1), stack(2)) = true;
        moves = [1 0 1; 0 1 2; -1 0 3; 0 -1 4];   % dr, dc, wall layer

        while ~isempty(stack)
            cur = stack(end, :);
            options = [];
            for k = 1:4
                nb = cur + moves(k, 1:2);
                if all(nb >= 1) && all(nb <= n) && ~visited(nb(1), nb(2))
                    options(end+1) = k; %#ok<AGROW>
                end
            end
            if isempty(options)
                stack(end, :) = [];
                continue;
            end
            k = options(randi(numel(options)));
            walls = set_wall(walls, cur, moves(k, 3), 0);
            nb = cur + moves(k, 1:2);
            visited(nb(1), nb(2)) = true;
            stack(end+1, :) = nb; %#ok<AGROW>
        end

        for extra = 1:opts.Loops
            cell = [randi(n), randi(n)];
            walls = set_wall(walls, cell, randi(4), 0);
        end

    case 'sparse'
        walls = zeros(n, n, 4);
        for r = 1:n
            for c = 1:n
                if rand < 0.3
                    walls = set_wall(walls, [r c], 1, 1);
                end
                if rand < 0.3
                    walls = set_wall(walls, [r c], 2, 1);
                end
            end
        end

    otherwise
        error('Unknown maze style "%s".', style);
end

walls = add_boundary_walls(walls);

startCell = opts.Start;
if isempty(startCell)
    startCell = [randi(n), randi(n)];
end
goalCell = opts.Goal;
if isempty(goalCell)
    goalCell = [randi(n), randi(n)];
end

maze = struct('name', sprintf('Random_%s_%dx%d', style, n, n), 'type', style, ...
    'gridSize', n, 'walls', walls, 'start', startCell, 'goal', goalCell);
end
