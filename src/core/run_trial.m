function [data, rows] = run_trial(data, meta, view)
%RUN_TRIAL One full test: exploration, benchmark, then speed run.
%   The speed run only happens if exploration reached the goal.
%   ROWS holds the result rows (see build_result_rows) and the raw phase
%   outputs in rows.raw.

[data, explorationRaw, snapshot] = run_exploration(data, view);
benchmarkInfo = run_benchmark(data, snapshot);

if explorationRaw.goalReached
    [data, speedRaw] = run_speed_run(data, snapshot, view);
else
    speedRaw = init_phase_metrics();
end

rows = build_result_rows(meta, explorationRaw, speedRaw, benchmarkInfo, snapshot);
rows.raw = struct( ...
    'exploration', explorationRaw, ...
    'speedRun', speedRaw, ...
    'benchmark', benchmarkInfo, ...
    'snapshot', snapshot);
end
