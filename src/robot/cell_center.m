function [x, y] = cell_center(cell, cs)
%CELL_CENTER Centre of a cell in maze coordinates ([row col] -> x, y).

x = (cell(2) - 0.5) * cs;
y = (cell(1) - 0.5) * cs;
end
