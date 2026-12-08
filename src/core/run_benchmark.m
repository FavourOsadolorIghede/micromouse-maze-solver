function info = run_benchmark(data, snapshot)
%RUN_BENCHMARK Phase 3: compare the learned map with the true maze.
%   Plans the shortest path on both maps. The difference is the "map
%   knowledge gap": how many extra moves the robot needs because it did not
%   explore every cell.

tExecution = tic;

[~, learnedMoves, learnedLength, learnedReachable, ~, tLearned] = ...
    timed_shortest_path(data, data.start, data.goal, snapshot.knownWalls);

[~, trueMoves, trueLength, trueReachable, ~, tTrue] = ...
    timed_shortest_path(data, data.start, data.goal, data.walls);

info = struct();
info.planningTime = tLearned + tTrue;
info.executionTime = toc(tExecution);
info.learnedMapOptimalMoves = learnedMoves;
info.learnedMapOptimalPathLength = learnedLength;
info.learnedMapReachable = learnedReachable;
info.trueOptimalMoves = trueMoves;
info.trueOptimalPathLength = trueLength;
info.benchmarkReachable = trueReachable;
info.mapKnowledgeGapMoves = safe_subtract(learnedMoves, trueMoves);
info.mapKnowledgeGapPathLength = safe_subtract(learnedLength, trueLength);
end
