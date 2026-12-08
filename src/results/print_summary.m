function print_summary(status, rows)
%PRINT_SUMMARY Write a readable test summary through a status function.
%   status is a function handle that takes one line of text, for example
%   view.status or @disp.

s = rows.summary;
e = rows.exploration;
sp = rows.speedRun;

status('-------------- TEST SUMMARY --------------');
status(['Run number: ' num2str(s.runNumber)]);
status(['Maze ID: ' s.mazeID ' (' s.mazeType ', ' s.mazeSize ')']);
status(['Algorithm: ' s.algorithm]);

status('Exploration');
status(['  Goal reached: ' yes_no(e.goalReached)]);
status(['  Termination: ' e.terminationReason]);
status(sprintf('  Moves: %g (optimal %g)', e.moves, s.trueOptimalMoves));
status(sprintf('  Revisits: %g', e.revisits));
status(sprintf('  Path length: %.4f', e.pathLength));
status(sprintf('  Cells known: %g / %g (%.2f%%)', e.knownCells, e.totalCells, e.cellKnowledgePercent));
status(sprintf('  Wall facts known: %.2f%%', e.wallKnowledgePercent));
status(sprintf('  Max flood value: %s', num_or_nan(e.maxFloodValue)));
status(sprintf('  Planning time: %.6f s', e.planningTime));
status(sprintf('  Execution time: %.6f s', e.executionTime));

status('Speed run');
if isempty(sp)
    status('  Not executed (exploration did not reach the goal)');
else
    status(['  Goal reached: ' yes_no(sp.goalReached)]);
    status(['  Termination: ' sp.terminationReason]);
    status(sprintf('  Moves: %g', sp.moves));
    status(sprintf('  Path length: %.4f', sp.pathLength));
    status(sprintf('  Planning time: %.6f s', sp.planningTime));
    status(sprintf('  Execution time: %.6f s', sp.executionTime));
end

status('Benchmark');
status(sprintf('  Learned-map optimal moves: %s', num_or_nan(s.learnedMapOptimalMoves)));
status(sprintf('  True optimal moves: %s', num_or_nan(s.trueOptimalMoves)));
status(sprintf('  Map knowledge gap (moves): %s', num_or_nan(s.mapKnowledgeGapMoves)));

status('Efficiency (optimal / actual)');
status(sprintf('  Exploration moves vs true: %s', num_or_nan(s.explorationMoveEfficiencyVsTrue)));
status(sprintf('  Speed run moves vs true: %s', num_or_nan(s.speedRunMoveEfficiencyVsTrue)));
status(sprintf('  Speed run path vs learned: %s', num_or_nan(s.speedRunPathEfficiencyVsLearned)));
end

function txt = yes_no(tf)
if tf
    txt = 'Yes';
else
    txt = 'No';
end
end

function txt = num_or_nan(val)
if isnan(val)
    txt = 'NaN';
else
    txt = sprintf('%.4g', val);
end
end
