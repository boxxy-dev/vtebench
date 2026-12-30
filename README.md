# vtebench

Compare the speed, RAM and CPU use of Linux terminals with one command.

It opens each terminal in turn, runs the same tests in all of them, and prints the results side by side:

```bash
./compare boxxy-mini ghostty
```

Works with **Boxxy Mini, Ghostty, Kitty, Alacritty and Ptyxis**. You can [add others](#add-a-terminal).

## Requirements

- Linux with a graphical desktop
- Python 3 (no pip packages)
- [hyperfine](https://github.com/sharkdp/hyperfine)
- At least two of the terminals above
- About 150 MB of disk space for the test files, which are created on the first run. Each new window size adds a little more, and you can delete `data/` at any time

## Usage

```bash
./compare boxxy-mini ghostty kitty        # two or more terminals
./compare ghostty kitty --rounds 3        # more rounds, for steadier results
./compare ghostty kitty --size 140x40     # columns x rows
./compare --help
```

Terminal windows open and close by themselves during a run. For results you can trust:

- Run it from a terminal that you are **not** testing.
- Keep the test windows **visible and uncovered**. Some terminals run at a very different speed when hidden.
- Don't use the computer during the run, and close heavy apps.
- Use the same font, font size and scrollback limit in each terminal. `compare` does not set these.
- Run one comparison at a time.

## What it measures

| Test | What it does |
|---|---|
| Startup and exit | Opens the terminal, runs `true`, and closes it |
| Plain ASCII | Prints 50 MB of plain text |
| Truecolor | Prints 250,000 lines, each with its own colors |
| Unicode | Prints 100,000 lines of emoji, CJK, Arabic, math and box drawing |
| Long lines | Prints 5,000 lines of 2,000 characters |
| Full-screen redraws | Redraws the whole screen 5,000 times |

Every test except startup ends with a question to the terminal (its cursor position). The clock stops when the answer arrives, so the terminal has to process all the output first.

It also measures what each terminal uses:

| Usage | What it is |
|---|---|
| RAM when idle | A new window, about 3 seconds after it opened |
| RAM after tests | The same window, 3 seconds after the last test |
| CPU time in tests | Processor time the terminal used for all tests, including the warmup runs. It can be higher than the time that passed, because terminals use several cores |

These count the terminal and its helper processes, but not the shell or the tests. RAM is PSS, which splits the memory of shared libraries between the programs that use them, so it is lower than what most system monitors show.

**It does not measure** typing delay, smoothness, GPU use, or whether each frame was drawn. A terminal can win here and still feel slower to use.

## Reading the results

- Each cell shows the median time, with the fastest and slowest run in brackets. **Lower is better.**
- A terminal is only named fastest if it leads in every round and by at least 5%. Otherwise the result is "too close to call".
- **`was unstable`** means a terminal's speed changed a lot between rounds, often because its window was covered. Run it again.
- **`window sizes differ`** means the sizes could not be matched. One column makes little difference, but a large gap does.
- **RAM after tests** depends on how much scrollback a terminal keeps, so a higher number isn't always waste. Set the same limit in each terminal to compare it fairly.
- **RAM looks lower** if another window of the same terminal is open, because they share memory. Close it first.
- The speed times include a little Python startup, which is the same for every terminal.

When you share results, include the versions and window sizes printed above the tables, along with your CPU, GPU and desktop. The raw numbers are in `benchmark_results/`, and the next run overwrites them.

## Notes on terminals

- **Boxxy Mini** runs as a separate copy named `bench`, with its own settings instead of yours.
- **Boxxy Mini and Ptyxis** have no option for the window size, so the other terminals are matched to them and `--size` is ignored. If you test both together, their sizes may differ.
- **Ptyxis** overwrites its saved session when it is tested. `compare` puts the old one back at the end. Close Ptyxis before you test it.

## Test one terminal by hand

To test a window you already have open, with your own settings, run this inside it:

```bash
./run_suite.sh my-terminal
```

## Add a terminal

Add an entry to `TERMINALS` in [`compare`](compare). This is the one for Alacritty:

```python
"alacritty": {
    "launch": ["alacritty"],
    "size": ["-o", "window.dimensions.columns={cols}", "-o", "window.dimensions.lines={rows}"],
    "run": ["-e"],
},
```

- The name has to be the command that starts the terminal.
- `launch` has to start a **separate process**. If it opens a window in a running copy, the startup time is wrong.
- `size` sets the window size in columns and rows. Leave it out if the terminal has no such option.
- `run` is what goes before the command to run inside the terminal.

## License

[MIT](LICENSE)
