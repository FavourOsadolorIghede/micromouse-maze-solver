function mode = exploration_mode(data)
%EXPLORATION_MODE How exploration ends.
%   'stop-at-goal' (default): exploration ends at the first arrival at the
%                  goal, as in the version submitted with the report.
%   'verify-path': the robot keeps exploring until every cell on the
%                  shortest path of its learned map has been sensed, then
%                  returns to the start. The speed run is then always on
%                  the true shortest path.

mode = 'stop-at-goal';
if isfield(data, 'explorationMode') && ~isempty(data.explorationMode)
    mode = data.explorationMode;
end
if ~any(strcmp(mode, {'stop-at-goal', 'verify-path'}))
    error('Unknown exploration mode "%s".', mode);
end
end
