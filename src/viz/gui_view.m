function view = gui_view(ax, statusBox)
%GUI_VIEW View that animates the run in the app and logs to its text box.
%
%   A "view" is how the simulation talks to the outside world. It has four
%   functions: draw, animate, status and pause. The simulation code never
%   touches graphics directly, so the same code runs in the app, headless
%   in tests (null_view) or while recording a GIF (figure_view).

view = struct();
view.draw = @(data, t, tx, ty, pose, color, planned) ...
    draw_scene(ax, data, t, tx, ty, pose, color, planned);
view.pause = @(seconds) pause(seconds);
view.animate = @(data, seg, tx, ty, t, color, planned) ...
    animate_segment(view.draw, view.pause, data, seg, tx, ty, t, color, planned);
view.status = @(msg) append_status(statusBox, msg);
end

function append_status(statusBox, msg)
current = statusBox.Value;
if ischar(current)
    current = {current};
end
statusBox.Value = [current; {msg}];
drawnow;
try
    scroll(statusBox, 'bottom');
catch
end
end
