function planner = get_planner(name)
%GET_PLANNER Return a planner by name: 'floodfill' or 'astar'.
%
%   Every planner is a struct with the same fields, so the simulator can
%   swap them without changing anything else:
%     name               display name
%     onReset(data)      called when the learned map is cleared ([] = none)
%     nextStep(cur,data) [nextCell, plannedCells] for one exploration move
%     afterSense(data)   update after each new wall reading ([] = none)
%     shortestPath(...)  [cells, moves, pathLength, reachable, distanceMap]
%     speedBlockedReason text logged if the speed run hits an unsensed wall

switch lower(name)
    case {'floodfill', 'dff', 'dynamic flood fill'}
        planner = floodfill_planner();
    case {'astar', 'a*'}
        planner = astar_planner();
    otherwise
        error('micromouse:unknownPlanner', ...
            'Unknown planner "%s". Use ''floodfill'' or ''astar''.', name);
end
end
