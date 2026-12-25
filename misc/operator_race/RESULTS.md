# Results

A build that is not fixed crashes; the exit code is the signal (`0xfffffff5` is signal 11 on Linux). Every fixed run did
2000 rounds (1000 for the upstream fix), alternating between 2 and 4 threads.

## Linux, 25 December 2026

Small release builds (GCC 13, `modules_enabled_by_default=no module_gdscript_enabled=yes disable_3d=yes`), run on a virtual
machine. Differences in speed of up to about 1 ns also occur between runs of the same binary.

### This branch against 4.8-stable

System: Linux-6.18.44-fc-v5705-x86_64-with-glibc2.39, 4 threads, x86_64

| Build | Version | Runs | Survived | Exit codes |
|---|---|---|---|---|
| old | 4.8.stable.custom_build.6b1d9928d | 6 | 0 | 0xfffffff5, 0xfffffff5, 0xfffffff5, 0xfffffff5, 0xfffffff5, 0xfffffff5 |
| new | 4.8.stable.custom_build.6b1d9928d | 6 | 6 | 0x0, 0x0, 0x0, 0x0, 0x0, 0x0 |

Nanoseconds per operator, median of 5 alternating runs:

| Test | old | new |
|---|---|---|
| int_add | 9.67 | 10.26 |
| float_mul | 10.49 | 9.22 |
| vector_add | 12.68 | 13.04 |
| types_change | 15.01 | 14.74 |
| empty_loop | 0.53 | 0.54 |

### Upstream PR 124887 against the commit before it

| Build | Version | Runs | Survived | Exit codes |
|---|---|---|---|---|
| old_master | 4.8.dev.custom_build.661972812 | 4 | 0 | 0xfffffff5, 0xfffffff5, 0xfffffff5, 0xfffffff5 |
| pr124887 | 4.8.dev.custom_build.79043e726 | 4 | 4 | 0x0, 0x0, 0x0, 0x0 |

Nanoseconds per operator, median of 3 alternating runs:

| Test | old_master | pr124887 |
|---|---|---|
| int_add | 10.70 | 10.14 |
| float_mul | 10.65 | 10.61 |
| vector_add | 12.13 | 13.07 |
| types_change | 14.92 | 14.93 |
| empty_loop | 0.54 | 0.50 |

### ThreadSanitizer

`target=template_debug use_tsan=yes`, crash test (`rounds=5 tasks=4`) and broad test (`-- broad`).

- 4.8-stable: data races reported in `GDScriptFunction::call` in every run.
- This branch: no reports. The broad test covers `match`, inner classes, lambdas, arrays, dictionaries, signals, casts,
  utility functions and object creation. That is no proof that the rest of the engine is free of such bugs.

## Windows, 25 December 2026

Run on a GitHub Actions machine. The first two compare the builds of the
[release](https://github.com/laaielichter/godot-rtx/releases/tag/4.8-stable-operator-race-fix) with the official
4.8-stable files. Untyped operators in the fixed template take up to about 0.4 ns longer; the upstream fix shows the
same. Everything ran with `--headless`: the editor window and rendering were not tested.

### Editor

System: Windows-2025Server-10.0.26100-SP0, 4 threads, AMD64 Family 25 Model 17 Stepping 1, AuthenticAMD

| Build | Version | Runs | Survived | Exit codes |
|---|---|---|---|---|
| old | 4.8.stable.official.6b1d9928d | 5 | 0 | 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005 |
| new | 4.8.stable.operator_race_fix.bde8f2f2e | 5 | 5 | 0x0, 0x0, 0x0, 0x0, 0x0 |

Nanoseconds per operator, median of 5 alternating runs:

| Test | old | new |
|---|---|---|
| int_add | 11.41 | 11.61 |
| float_mul | 11.36 | 11.46 |
| vector_add | 15.95 | 16.22 |
| types_change | 16.51 | 16.48 |
| empty_loop | 0.66 | 0.66 |

### Export template

System: Windows-2025Server-10.0.26100-SP0, 4 threads, AMD64 Family 25 Model 17 Stepping 1, AuthenticAMD

| Build | Version | Runs | Survived | Exit codes |
|---|---|---|---|---|
| old | 4.8.stable.official.6b1d9928d | 5 | 0 | 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005 |
| new | 4.8.stable.operator_race_fix.bde8f2f2e | 5 | 5 | 0x0, 0x0, 0x0, 0x0, 0x0 |

Nanoseconds per operator, median of 5 alternating runs:

| Test | old | new |
|---|---|---|
| int_add | 10.81 | 11.24 |
| float_mul | 10.73 | 11.00 |
| vector_add | 12.19 | 12.11 |
| types_change | 13.54 | 13.77 |
| empty_loop | 0.61 | 0.61 |

### Upstream PR 124887

System: Windows-2025Server-10.0.26100-SP0, 4 threads, AMD64 Family 25 Model 17 Stepping 1, AuthenticAMD

| Build | Version | Runs | Survived | Exit codes |
|---|---|---|---|---|
| old | 4.8.dev.upstream-before.661972812 | 5 | 0 | 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005, 0xc0000005 |
| pr124887 | 4.8.dev.upstream-pr124887.79043e726 | 5 | 5 | 0x0, 0x0, 0x0, 0x0, 0x0 |

Nanoseconds per operator, median of 5 alternating runs:

| Test | old | pr124887 |
|---|---|---|
| int_add | 10.59 | 11.14 |
| float_mul | 10.43 | 11.00 |
| vector_add | 11.89 | 12.37 |
| types_change | 13.48 | 13.71 |
| empty_loop | 0.61 | 0.61 |
