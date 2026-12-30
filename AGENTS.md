# vtebench

A benchmark suite for Linux terminal emulators (VTEs). Its purpose is to let anyone compare the speed, RAM and CPU use of two or more terminals fairly, with one command and the same tests for all of them.

It measures startup, how fast a terminal processes output (plain text, colors, Unicode, long lines and full-screen redraws), its RAM when idle and after the tests, and its CPU time. It does not measure typing delay, smoothness or GPU use.

`README.md` is the guide for users.

## Files
- `compare`: Python. Holds the `TERMINALS` table, matches window sizes, alternates the order each round, measures startup, and prints the results.
- `run_suite.sh`: runs **inside** the terminal being tested. Creates the test files and times each one with hyperfine.
- `send_and_wait.py`: sends one file to the terminal, then waits for the reply to a cursor position query (`ESC[6n`).
- `usage.py`: runs inside the terminal before and after the tests. Reads the RAM (PSS) and CPU time of the terminal and its helpers from `/proc`, without the shell and the tests.
- `data/` and `benchmark_results/`: generated and ignored by Git.

## Rules
1. **Never commit or push.** The user does that by hand.
2. **Treat every terminal the same.** No tests or settings chosen to favor one, including Boxxy.
3. **Don't replace `send_and_wait.py` with `cat`.** `cat` can finish while the terminal still has output queued.
4. **No dependencies** beyond Python's standard library, Bash and hyperfine.
5. **Stay quiet while a test runs.** No live output or animations, they compete for the CPU and GPU.
6. **Leave the user's terminals as they were.** If a test run overwrites a file in `~/.config`, add it to `restore`.
7. **No local paths, user data or secrets** in code or documents.
8. **RAM is PSS, not RSS.** RSS counts shared libraries in full for every process.
9. **No benchmark results in this file.** They go out of date, and belong in `benchmark_results/`.

## Traps
- **Never run two comparisons at once**, or in parallel tool calls. They share `benchmark_results/` and Boxxy Mini's `bench` instance, and the results are worthless.
- **Hidden windows change results.** Some terminals run at a very different speed when covered. Look into large swings before you report numbers.
- `launch` has to start a separate process. Otherwise startup measures a message to a running copy.
- `usage.py` finds the terminal as the child of `compare`. A terminal that hands its window to another process can't be measured this way.
- Ptyxis replaces `$$` in the arguments it is given, so `run_inside` passes its script as a file.
- A window can change size just after it opens, so `run_inside` waits 0.5 s first.
- Ghostty can end up one column off the size it was asked for.
- hyperfine 1.x and 2.x write different JSON. `wall_times` reads both, but only 2.0.0 has been tested.
- `run_suite.sh` keeps existing test files. After changing how one is made, delete `data/`.

## Before you finish
There are no automated tests, and a run opens windows on the user's desktop, so say so first.
- `bash -n run_suite.sh`
- `./compare ghostty kitty --rounds 1 --startup-runs 3`, or any two installed terminals. Check that every row has believable numbers.
- When you add a terminal, test it, and update the list in `README.md`.
- Update `README.md` and this file when a change makes them wrong.
