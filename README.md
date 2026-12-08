# Micromouse Maze Solver: Dynamic Flood Fill vs A*

A MATLAB simulator of an autonomous micromouse that explores an unknown maze, learns its walls and then races the shortest path to the goal. It compares two path planners, **Dynamic Flood Fill** and **A\***, on the same simulator, mazes and robot model.

Built for my third-year individual project (EG3005, MEng Mechanical Engineering, University of Leicester, 2025–26).

<p align="center">
  <img src="docs/images/demo_floodfill_maze4.gif" width="460" alt="Dynamic Flood Fill exploring an 8x8 maze, then running the shortest path">
</p>

*Dynamic Flood Fill on an 8×8 maze with the goal in the centre. Blue walls are the ones the robot has sensed; the numbers are its current estimate of the distance to the goal.*

## What it does

Each test has three phases, like a real micromouse competition:

1. **Exploration.** The robot starts knowing only the outer walls. In every cell it senses the four walls around it, updates its map and asks the planner for the next move. Walls it has not seen yet are assumed open, so it always heads for the goal optimistically. By default exploration ends at the goal, as in the project; the `'verify-path'` mode keeps exploring until the shortest path is fully known (see [Scaling](#scaling-to-1616)).
2. **Speed run.** Back at the start, it drives the shortest path through the map it learned.
3. **Benchmark.** The learned-map path is compared with the true shortest path through the real maze, to measure how much the incomplete map cost.

The robot moves with a differential-drive (unicycle) model and a proportional heading controller, so turns cost real distance and time.

## Background

In a micromouse competition a small robot has to find its way from a corner of a 16×16 maze to the centre, with no map beforehand, and is scored on its fastest run (IEEE Region 2 rules, 2018). Flood fill is the classic way to do this: every cell holds its distance to the goal, and the robot always moves downhill. Law (2013) compared the standard version, which rebuilds the whole distance map after each new wall, with a modified version that only updates the cells the wall affects. A\* (Hart, Nilsson and Raphael, 1968) comes from general graph search: it uses a heuristic to focus the search towards the goal and still returns a shortest path when the heuristic never overestimates. Tjiharjadi, Wijaya and Setiawan (2017) compared both on a physical maze robot, and D\* Lite (Koenig and Likhachev, 2002) is the usual next step for replanning as the map changes. This project puts the two classic planners side by side on the same simulator, so the only thing that differs between runs is the planner.

<details>
<summary>References</summary>

- Hart, P.E., Nilsson, N.J. and Raphael, B. (1968). A formal basis for the heuristic determination of minimum cost paths. *IEEE Transactions on Systems Science and Cybernetics*, 4(2), 100–107.
- IEEE Region 2 Student Activities Committee (2018). *Micromouse competition rules*.
- Koenig, S. and Likhachev, M. (2002). D\* Lite. *Proceedings of the Eighteenth National Conference on Artificial Intelligence (AAAI-02)*.
- Law, G. (2013). Quantitative comparison of flood fill and modified flood fill algorithms. *International Journal of Computer Theory and Engineering*, 5(3).
- Tjiharjadi, S., Wijaya, M.C. and Setiawan, E. (2017). Optimization maze robot using A\* and flood fill algorithm. *International Journal of Mechanical Engineering and Robotics Research*, 6(5), 366–372.

</details>

## Results on the project mazes

Four hand-built mazes from 4×4 to 8×8, each run three times per planner (24 runs; both planners are deterministic, so repeats gave identical moves).

- Both planners reached the goal in every run, and every speed run drove the true shortest path.
- The learned map was always good enough: the shortest path on it matched the true shortest path in every case, even when not every cell had been visited.
- On Mazes 1 to 3 both planners explored identically. On the 8×8 maze A* reached the goal in fewer moves (78 against 84) but visited fewer cells (84% against 94%), because its heuristic pulls it towards the goal.

| Maze | Type | Size | Exploration moves (DFF / A\*) | Speed-run moves (both) | True optimum |
|---|---|---|---|---|---|
| Maze 1 | Simple | 4×4 | 14 / 14 | 12 | 12 |
| Maze 2 | Moderate | 6×6 | 38 / 38 | 18 | 18 |
| Maze 3 | Dead-ends | 6×6 | 30 / 30 | 20 | 20 |
| Maze 4 | Dense | 8×8 | 84 / 78 | 28 | 28 |

<p align="center">
  <img src="docs/images/exploration_comparison.png" width="900" alt="Exploration paths of both planners on the 8x8 maze">
</p>

Screenshots and the Excel results from the original runs are in [`results/`](results/).

### Planning time, measured fairly

In the project, Dynamic Flood Fill needed between 1.9 and 3.5 times less exploration planning time than A\*. While refactoring the code I found that this comparison was not like-for-like: at every exploration step the A\* version also simulated the robot driving the whole replanned path, to measure its length, and that time was counted as planning. Flood Fill never did this during exploration.

The simulator now has two timing modes. `'submitted'` times planning exactly as the version submitted with the report. `'search'` moves the path-length simulation outside the timer, so only the search is timed. Moves, paths and every other result are identical in both modes, and a test checks this.

Exploration planning time, median of 21 runs (ms):

| Maze | Flood Fill | A\* as submitted | A\* search only |
|---|---|---|---|
| Maze 1 (4×4) | 0.53 | 2.22 | 0.78 |
| Maze 2 (6×6) | 3.17 | 10.71 | 3.44 |
| Maze 3 (6×6) | 2.39 | 6.55 | 2.17 |
| Maze 4 (8×8) | 11.39 | 30.39 | 12.20 |

Flood Fill's time is the same in both modes. Timed fairly, the two planners are close on these small mazes: A\* is between 0.9 and 1.5 times Flood Fill's time, not three times slower. For a single shortest-path query (the speed run), Flood Fill's breadth-first search is still faster than A\* on all four mazes, about 0.07–0.21 ms against 0.12–0.40 ms. Absolute times depend on the machine.

## Scaling to 16×16

The project only tested hand-built mazes up to 8×8, so I added [`examples/scaling_study.m`](examples/scaling_study.m). It generates 10 random mazes at each of 8×8, 12×12 and 16×16 (the competition size), with the start in the bottom-left corner and the goal in the centre. Each maze is run with both planners, both timing modes and two exploration strategies. The raw results are in [`results/scaling_study.csv`](results/scaling_study.csv).

### Stopping at the goal (as in the project)

| Size | Planner | Exploration moves | Cells visited | Speed run reached the goal | Exploration planning, search only (ms) |
|---|---|---|---|---|---|
| 8×8 | Flood Fill | 14 | 23% | 6 of 10 | 5.9 |
| 8×8 | A\* | 14 | 23% | 6 of 10 | 1.8 |
| 12×12 | Flood Fill | 27 | 17% | 2 of 10 | 19.6 |
| 12×12 | A\* | 28 | 18% | 3 of 10 | 5.1 |
| 16×16 | Flood Fill | 58 | 22% | 0 of 10 | 40.8 |
| 16×16 | A\* | 56 | 20% | 2 of 10 | 11.0 |

*Moves, cells visited and times are medians over the 10 mazes.*

Two things change at full size:

- **One trip to the goal is not enough.** Both planners always reached the goal, but by then the robot had seen only about a fifth of the maze. The shortest path on that partial map usually runs through cells it never visited, which it assumes are open, so the speed run hits a wall it never sensed and stops. This never happened on the small project mazes.
- **A\* scales better.** With the search timed on its own, A\* needed about 4 times less exploration planning time than Flood Fill at 16×16 (between 3.7 and 5.3 times over three runs of the study). Flood Fill rebuilds the distance map for the whole maze after every wall reading, while A\* on an optimistic map mostly expands the cells between the robot and the goal. This is the opposite of what the submitted timing suggested.

### Fix: keep exploring until the shortest path is known

Real micromice do not stop at the first arrival. The new `'verify-path'` exploration mode does the same: after reaching the goal, the robot keeps driving to the nearest unvisited cell on the shortest path of its map, replanning after every reading, until every cell on that path has been sensed. Then it returns to the start.

This guarantees an optimal speed run. Once every cell on the path has been sensed, all its walls are known, so the path really exists. And because unknown walls were assumed open, the map can only underestimate distances, so no real path can be shorter.

| Size | Planner | Exploration moves (incl. return to start) | Cells visited | Speed run on the true shortest path |
|---|---|---|---|---|
| 8×8 | Flood Fill | 26 | 30% | 10 of 10 |
| 8×8 | A\* | 26 | 30% | 10 of 10 |
| 12×12 | Flood Fill | 65 | 36% | 10 of 10 |
| 12×12 | A\* | 68 | 34% | 10 of 10 |
| 16×16 | Flood Fill | 97 | 32% | 10 of 10 |
| 16×16 | A\* | 111 | 37% | 10 of 10 |

Every speed run is now optimal, and the robot still needs to see only about a third of a 16×16 maze. A test checks this guarantee on the report mazes and on random mazes up to 16×16.

<p align="center">
  <img src="docs/images/demo_verify_path_16x16.gif" width="560" alt="Flood Fill exploring a 16x16 maze until its shortest path is verified, then running it">
</p>

*Flood Fill with `'verify-path'` on a 16×16 maze: it reaches the goal, goes back to check the unvisited cells on its shortest path, returns to the start and then runs the true shortest path.*

<p align="center">
  <img src="docs/images/scaling_16x16.png" width="1000" alt="Flood Fill on a 16x16 maze: stopping at the goal leads to a blocked speed run, verifying the path gives the optimal one">
</p>

*Flood Fill on one of the 16×16 mazes. Blue walls have been sensed; black walls exist but the robot has not seen them. (a, b) Stopping at the goal: the learned shortest path (orange) cuts through the unexplored bottom of the maze and is blocked after one move. (c) With `'verify-path'` the speed run (pink) takes the true shortest path, 26 moves.*

## Running it

Uses only base MATLAB, no toolboxes. Tested on MATLAB R2026a.

**Interactive app**

```matlab
micromouse_app
```

Create a maze (or load one), click to place the start, goal and walls, choose the algorithm and the exploration mode (**Stop at goal** or **Verify path**) and press **Run test**. Results from every run in the session can be exported to Excel.

**Without the GUI**

```matlab
addpath(genpath('src')); addpath('examples');
mazes = report_mazes();
rows = simulate_maze(mazes(4), 'astar');
rows.summary

% Time the search alone
rows = simulate_maze(mazes(4), 'astar', [], 'search');

% A competition-size random maze, exploring until the shortest path is known
maze = random_maze(16, 'perfect', 'Start', [1 1], 'Goal', [8 8]);
rows = simulate_maze(maze, 'floodfill', [], 'search', 'verify-path');
```

**Reproduce the report results**

```matlab
run('examples/reproduce_report_results.m')
```

**16×16 scaling study** (a few minutes)

```matlab
run('examples/scaling_study.m')
```

**Tests**

```matlab
runtests('tests')
```

The tests check that both planners agree on shortest paths, that the report mazes give the reported move counts, that the `'search'` timing mode changes nothing but timings, that `'verify-path'` always gives an optimal speed run, and that the code behaves exactly like the submitted version on 240 random mazes (every result field except timings).

## Project structure

```
micromouse_app.m          Interactive app (start here)
src/
  core/                   Maze model, random mazes, sensing, and the three test phases
  planners/               floodfill_planner.m, astar_planner.m
  robot/                  Differential-drive model and trajectory length
  results/                Result rows, Excel export, text summary
  viz/                    Drawing and animation
examples/                 The four report mazes, the script that reproduces them,
                          and the 16x16 scaling study
tests/                    Unit tests and the regression test against original/
tools/                    Script that makes the README images
results/                  Screenshots and Excel files from the project runs,
                          and the scaling study CSV
original/                 The two single-file versions submitted with the report
```

Both planners share the same interface (`get_planner`), so the simulator, robot model and metrics are identical for both. Only the decision of where to go next changes. The simulation never draws directly: it talks to a *view*, which is the app, a figure recorder or a silent view for tests.

## How the planners work

**Dynamic Flood Fill** keeps a distance-to-goal value for every cell, computed by a breadth-first search outwards from the goal over the learned map. After every new wall reading the map is rebuilt and the robot moves to the open neighbour with the lowest value, preferring cells it has visited less.

**A\*** searches from the robot's current cell to the goal on the learned map, using the Manhattan distance as the heuristic. It replans the whole path at every step and takes only the first move.

## Limitations and next steps

- **Stop-at-goal by default.** The default keeps the report's behaviour, which fails on most 16×16 mazes. Use `'verify-path'` for larger mazes (see Scaling).
- **Simple verification strategy.** `'verify-path'` always heads for the nearest unvisited cell on the current shortest path. It does not try to minimise the total exploration distance, and the return to the start is counted in the exploration moves.
- **Ideal sensing.** The robot reads walls perfectly, with no sensor noise or wheel slip.
- **Full recomputation.** Flood Fill rebuilds the whole distance map after each reading, instead of updating only the cells affected by the new wall (the modified flood fill in Law, 2013). This is why it falls behind A\* on larger mazes.
- **Simple A\* open list.** The open list is scanned in full to find the next node, without a priority queue.
- **Timing.** The default `'submitted'` mode keeps the report's timing, which favours Flood Fill (see Results). Use `'search'` for a fair comparison. Times are wall-clock and vary between machines and runs.
- **Random test mazes.** The 16×16 study uses generated mazes with loops, not real competition mazes, and only 10 per size.
- **Possible extensions.** Incremental (modified) flood fill, D\* Lite, a smarter order for visiting the unverified cells, sensor noise and diagonal moves.

## License

MIT, see [LICENSE](LICENSE).
