function fns = original_engine(which)
%ORIGINAL_ENGINE Load the submitted single-file version without its GUI.
%   fns = ORIGINAL_ENGINE('floodfill') or ORIGINAL_ENGINE('astar') returns
%   a struct of handles to the original local functions, so the tests can
%   run the code exactly as submitted and compare it with the refactor.
%
%   A patched copy is written to tempdir: drawing, status messages, pauses
%   and animation become no-ops. Nothing else in the file is changed.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
switch which
    case 'floodfill'
        source = fullfile(root, 'original', 'micromouse_floodfill_submitted.m');
    case 'astar'
        source = fullfile(root, 'original', 'micromouse_astar_submitted.m');
    otherwise
        error('Unknown original engine "%s".', which);
end

engineName = ['original_engine_' which];
code = fileread(source);

% Rename the GUI entry point and the graphics functions out of the way.
code = regexprep(code, 'function\s+simplified_micromouse\(\)', ...
    'function simplified_micromouse_gui_unused()', 'once');
code = regexprep(code, 'function\s+drawScene\(', 'function drawScene_unused(', 'once');
code = regexprep(code, 'function\s+updateStatus\(', 'function updateStatus_unused(', 'once');
code = regexprep(code, 'function\s+\[trailX, trailY, x, y, theta\]\s*=\s*animateSegment\(', ...
    'function [trailX, trailY, x, y, theta] = animateSegment_unused(', 'once');

header = strjoin({ ...
    ['function fns = ' engineName '()'], ...
    'handles = localfunctions;', ...
    'fns = struct();', ...
    'for k = 1:numel(handles)', ...
    '    fns.(func2str(handles{k})) = handles{k};', ...
    'end', ...
    'end', ''}, newline);

stubs = strjoin({'', ...
    'function drawScene(varargin)', 'end', ...
    'function updateStatus(varargin)', 'end', ...
    'function pause(varargin)', 'end', ...
    'function [trailX, trailY, x, y, theta] = animateSegment(~, segment, trailX, trailY, varargin)', ...
    'x = segment(end, 1); y = segment(end, 2); theta = segment(end, 3);', ...
    'trailX = [trailX, x]; trailY = [trailY, y];', ...
    'end', ''}, newline);

folder = fullfile(tempdir, 'micromouse_original_engines');
if ~exist(folder, 'dir')
    mkdir(folder);
end
fid = fopen(fullfile(folder, [engineName '.m']), 'w');
fwrite(fid, [header code stubs]);
fclose(fid);

addpath(folder);
clear(engineName);
rehash;
fns = feval(engineName);
end
