function tf = is_search_only(data)
%IS_SEARCH_ONLY True when planning time should cover the search alone.
%   data.timingMode is 'submitted' (default, same timing as the version
%   submitted with the report) or 'search' (the path-length simulation is
%   done outside the timer, so only the search itself is timed).

tf = isfield(data, 'timingMode') && strcmp(data.timingMode, 'search');
end
