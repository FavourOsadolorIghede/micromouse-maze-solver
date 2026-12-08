function m = max_finite_value(distances)
%MAX_FINITE_VALUE Largest finite entry of a distance map, NaN if none.

finiteVals = distances(~isinf(distances));
if isempty(finiteVals)
    m = NaN;
else
    m = max(finiteVals);
end
end
