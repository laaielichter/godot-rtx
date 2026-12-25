# Fix for the GDScript operator race in Godot 4.8

This branch of [laaielichter/godot-rtx](https://github.com/laaielichter/godot-rtx) is Godot 4.8-stable plus one fix. It is an
unofficial build, not made or supported by the Godot project. It was made for laaielichter's own game, with Claude (an AI
agent) writing the code and running the tests. It is therefore **not meant to be sent to godotengine/godot**, whose
[contribution policy](https://godotengine.org/article/contribution-policy-2026/) asks for work written by people.

The bug was reported by cFonzy in [issue 124010](https://github.com/godotengine/godot/issues/124010). The Godot
contributor HolonProduction has an open fix in [PR 124887](https://github.com/godotengine/godot/pull/124887). Use the
official fix once it is released; this branch is only needed until then.

## The bug

A GDScript operator whose operand types are unknown at compile time (`a + b[1]`) looks up its function on the first run
and stores three things in the bytecode: the operand types (the signature), the return type and the function pointer.
`OPCODE_OPERATOR` stored the signature first. A second thread that ran the same line at that moment saw a matching
signature, took the fast path without a lock and called a pointer that was not there yet. The game then ends with an
access violation and no message.

## The fix

One file, `modules/gdscript/gdscript_vm.cpp`:

- The return type and the function pointer are stored first and the signature last, with release order.
- The signature is read with acquire order, so a thread that sees it also sees the other two.
- Debug builds no longer write a marker into the bytecode for `/` and `%`. It had no effect besides being a data race.

It uses `SafeNumeric` on the existing bytecode slot, as `scene/main/node.h` already does, so C++17 is enough. PR 124887
does the same with `std::atomic_ref`, which needs C++20.

Without a fix, scripts can avoid the crash by giving the operands a type, or by running the function once on one thread
before sharing it.

## Testing

`project/` runs freshly compiled functions on several threads at once and checks 32 operators with a known result.
`run_tests.py` compares binaries and also measures the time per operator:

    python3 misc/operator_race/run_tests.py old=path/to/godot new=path/to/fixed/godot

A name that starts with `old` is expected to crash. Export templates refuse `--path`; pack the project first and pass it
with `--pck`. `-- broad` runs many other kinds of code on several threads; use it with a `use_tsan=yes` build to look for similar bugs.
See [RESULTS.md](RESULTS.md) for the measured results.

## Builds

`.github/workflows/operator_race.yml` builds the Windows x86_64 editor and export template with the options of the
official build scripts, tests them against the official 4.8-stable files on Windows and publishes them as a release.
The regular Godot workflows only run by hand on this branch.

Godot is distributed under the MIT license, see `LICENSE.txt`, `COPYRIGHT.txt` and `AUTHORS.md`. The same license applies
to the changes on this branch.
