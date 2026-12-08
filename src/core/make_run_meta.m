function meta = make_run_meta(data, runNumber, runGroupID, mazeID, mazeType)
%MAKE_RUN_META Labels stored with every result row.

meta = struct();
meta.runNumber = runNumber;
meta.runGroupID = runGroupID;
meta.timestamp = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
meta.algorithm = data.planner.name;
meta.mazeID = mazeID;
meta.mazeType = mazeType;
meta.mazeSize = sprintf('%dx%d', data.gridSize, data.gridSize);
meta.startCell = cell_to_string(data.start);
meta.goalCell = cell_to_string(data.goal);
end

function txt = cell_to_string(cellValue)
if isempty(cellValue)
    txt = '[]';
else
    txt = sprintf('(%d,%d)', cellValue(1), cellValue(2));
end
end
