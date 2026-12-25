#!/usr/bin/env python3
"""Compares Godot binaries with the test project in this folder.

Usage: run_tests.py [--pck FILE] [--rounds N] [--crash-runs N] [--bench-runs N] old=PATH new=PATH ...

A name that starts with "old" is expected to crash, every other name must survive.
With --pck the packed project is placed next to a copy of each binary, for export
templates that refuse `--path`. Prints a Markdown report. The exit code is 1 when an
unexpected result was found.
"""

import argparse
import os
import platform
import shutil
import statistics
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))


def run(cmd, timeout):
    """Returns (exit code or None on a timeout, output)."""
    try:
        done = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
        return done.returncode, done.stdout.decode("utf-8", "replace")
    except subprocess.TimeoutExpired as e:
        return None, (e.stdout or b"").decode("utf-8", "replace")


def prepare(path, pck, folder):
    if not pck:
        return [path, "--headless", "--path", os.path.join(HERE, "project")]
    os.makedirs(folder)
    exe = os.path.join(folder, "test.exe" if path.endswith(".exe") else "test")
    shutil.copy2(path, exe)
    shutil.copy2(pck, os.path.join(folder, "test.pck"))
    return [exe, "--headless"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pck")
    parser.add_argument("--rounds", type=int, default=2000)
    parser.add_argument("--crash-runs", type=int, default=5)
    parser.add_argument("--bench-runs", type=int, default=5)
    parser.add_argument("binaries", nargs="+")
    args = parser.parse_args()

    failed = False
    work = tempfile.mkdtemp()
    commands = {}
    for i, item in enumerate(args.binaries):
        name, path = item.split("=", 1)
        commands[name] = prepare(path, args.pck, os.path.join(work, str(i)))

    print(f"System: {platform.platform()}, {os.cpu_count()} threads, {platform.processor()}\n")
    print("| Build | Version | Runs | Survived | Exit codes |\n|---|---|---|---|---|")
    for name, command in commands.items():
        version = run([command[0], "--version"], 60)[1].strip().splitlines()
        # A build that crashes does so within a few rounds, so one that survives gets the full number.
        codes = []
        survived = 0
        for i in range(args.crash_runs):
            code, output = run(command + ["--", f"rounds={args.rounds}", f"tasks={2 + 2 * (i % 2)}"], 600)
            codes.append("timeout" if code is None else hex(code & 0xFFFFFFFF))
            survived += code == 0 and "RACE_OK" in output and "wrong=0" in output.split("RACE_OK")[-1]
        expected = 0 if name.startswith("old") else args.crash_runs
        failed |= survived != expected
        print(f"| {name} | {version[-1] if version else '?'} | {args.crash_runs} | {survived} | {', '.join(codes)} |")
        sys.stdout.flush()

    times = {name: {} for name in commands}
    for _ in range(args.bench_runs):
        for name, command in commands.items():
            for line in run(command + ["--", "bench"], 300)[1].splitlines():
                if line.startswith("BENCH "):
                    _, row, value = line.split()
                    times[name].setdefault(row, []).append(float(value))
    print(f"\nNanoseconds per operator, median of {args.bench_runs} alternating runs:\n")
    print("| Test | " + " | ".join(commands) + " |\n|---" + "|---" * len(commands) + "|")
    for row in next(iter(times.values())):
        cells = [f"{statistics.median(times[n][row]):.2f}" if row in times[n] else "?" for n in commands]
        print(f"| {row} | " + " | ".join(cells) + " |")
    shutil.rmtree(work, ignore_errors=True)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
