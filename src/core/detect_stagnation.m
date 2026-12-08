function tf = detect_stagnation(cellHistory, visitCount, n)
%DETECT_STAGNATION Stop exploration that is going round in circles.
%   Triggers on too many revisits in total, one cell visited too often,
%   bouncing between two cells, or a repeated four-cell loop.

tf = false;

totalRevisits = sum(max(visitCount(:) - 1, 0));
if totalRevisits >= max(6, 2*n*n)
    tf = true;
    return;
end

if max(visitCount(:)) >= max(4, n) && size(cellHistory, 1) > n*n
    tf = true;
    return;
end

if size(cellHistory, 1) >= 6
    recent = cellHistory(end-5:end, :);
    if size(unique(recent, 'rows'), 1) <= 2
        tf = true;
        return;
    end
end

if size(cellHistory, 1) >= 8
    recent8 = cellHistory(end-7:end, :);
    if isequal(recent8(1:4, :), recent8(5:8, :))
        tf = true;
    end
end
end
