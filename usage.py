#!/usr/bin/env python3
"""Print the RAM and CPU time of the terminal this runs in, as JSON.

Usage: usage.py <launcher_pid> <shell_pid> <settle_seconds>

The terminal is the child of the launcher, with all of its helpers. The shell
inside the terminal, and everything started from it, is left out.
"""
import json
import os
import sys
import time


def processes():
    """Return {pid: (parent pid, CPU seconds)} for every process."""
    found = {}
    ticks = os.sysconf("SC_CLK_TCK")
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/stat") as f:
                fields = f.read().rpartition(")")[2].split()
        except OSError:
            continue
        found[int(entry)] = (int(fields[1]), (int(fields[11]) + int(fields[12])) / ticks)
    return found


def terminal_pids(table, launcher, shell):
    root = shell
    while table[root][0] != launcher:
        root = table[root][0]
        if root not in table:
            sys.exit("Could not find the terminal's process.")
    children = {}
    for pid, (parent, _) in table.items():
        children.setdefault(parent, []).append(pid)
    pids, queue = [], [root]
    while queue:
        pid = queue.pop()
        if pid != shell:
            pids.append(pid)
            queue += children.get(pid, [])
    return pids


def pss(pid):
    try:
        with open(f"/proc/{pid}/smaps_rollup") as f:
            for line in f:
                if line.startswith("Pss:"):
                    return int(line.split()[1]) * 1024
    except (FileNotFoundError, ProcessLookupError):
        pass
    return 0  # A helper that exited in the meantime.


def cpu_seconds(launcher, shell):
    table = processes()
    return sum(table[pid][1] for pid in terminal_pids(table, launcher, shell))


def main():
    launcher, shell = int(sys.argv[1]), int(sys.argv[2])
    before = cpu_seconds(launcher, shell)
    time.sleep(float(sys.argv[3]))
    pids = terminal_pids(processes(), launcher, shell)
    print(json.dumps({
        "cpu_before_settling": before,
        "cpu_after_settling": cpu_seconds(launcher, shell),
        "pss_bytes": sum(pss(pid) for pid in pids),
        "processes": len(pids),
    }))


if __name__ == "__main__":
    main()
