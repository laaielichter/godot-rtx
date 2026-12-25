extends Node
## Lets many threads run the same fresh functions for the first time at the same moment (Godot issue 124010).
## Also runs operators with a known result, to catch a mistake in a fix.
## Output: RACE_OK rounds=.. wrong=..   A crash means the process ends without that line.
const LINES: int = 400
var target: Object = null
var results: PackedInt64Array = PackedInt64Array()
var gate: int = 0
var lock: Mutex = Mutex.new()
var tasks: int = 0

func _ready() -> void:
	var rounds: int = 200
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("rounds="): rounds = a.trim_prefix("rounds=").to_int()
	tasks = maxi(2, OS.get_processor_count() - 2)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("tasks="): tasks = a.trim_prefix("tasks=").to_int()
	var lines: PackedStringArray = PackedStringArray(["extends RefCounted", "func f(a, b):", "\tvar s = 0"])
	for i: int in LINES: lines.append("\ts = s + (a + b)")
	lines.append("\treturn s")
	var source: String = "\n".join(lines)
	var wrong: int = _known()
	_report("KNOWN wrong=" + str(wrong))
	for r: int in rounds:
		var g: GDScript = GDScript.new()
		g.source_code = source + "\n# " + str(r)
		if g.reload() != OK:
			_report("RACE_BUILD_ERROR"); get_tree().quit(2); return
		target = g.new()
		results.resize(tasks); results.fill(-1); gate = 0
		var t: int = WorkerThreadPool.add_group_task(_task, tasks, tasks, true)
		WorkerThreadPool.wait_for_group_task_completion(t)
		for v: int in results:
			if v != LINES * 5: wrong += 1
		if r % 50 == 0: _report("round " + str(r))
	_report("RACE_OK rounds=" + str(rounds) + " tasks=" + str(tasks) + " wrong=" + str(wrong))
	get_tree().quit(0 if wrong == 0 else 1)

func _task(i: int) -> void:
	lock.lock(); gate += 1; lock.unlock()
	var end: int = Time.get_ticks_usec() + 20000
	while _started() < tasks and Time.get_ticks_usec() < end: pass
	results[i] = target.call("f", 2, 3)

func _started() -> int:
	lock.lock(); var n: int = gate; lock.unlock()
	return n

func _report(t: String) -> void:
	print(t)
	var p: String = OS.get_executable_path().get_base_dir().path_join("result.txt")
	var f: FileAccess = FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE)
	if f != null: f.seek_end(); f.store_line(t); f.close()

## Operators with a known result: first run, cached run, other types, then the first types again.
func _known() -> int:
	var v3: Vector3 = Vector3(1, 2, 3)
	var table: Array = [
		["a + b", 7, 5, 12], ["a - b", 7, 5, 2], ["a * b", 7, 5, 35], ["a / b", 7, 2, 3], ["a % b", 7, 5, 2],
		["a & b", 6, 3, 2], ["a | b", 6, 3, 7], ["a ^ b", 6, 3, 5], ["a << b", 3, 2, 12], ["a >> b", 12, 2, 3], ["a ** b", 2, 10, 1024],
		["a + b", 1.5, 2, 3.5], ["a / b", 1.0, 4, 0.25], ["a - b", 1, 0.5, 0.5], ["a == b", 2, 2, true], ["a != b", 2, 2, false],
		["a < b", 1, 2, true], ["a >= b", 1, 2, false], ["a == b", "x", "x", true], ["a + b", "ab", "cd", "abcd"], ["a % b", "n%d", 4, "n4"],
		["a and b", true, false, false], ["a or b", true, false, true], ["a in b", 2, [1, 2], true], ["a + b", [1], [2], [1, 2]],
		["a + b", v3, v3, Vector3(2, 4, 6)], ["a * b", v3, 2.0, Vector3(2, 4, 6)], ["a * b", 2, v3, Vector3(2, 4, 6)], ["a - b", v3, v3, Vector3.ZERO],
		["a * b", Transform3D(Basis.IDENTITY, v3), Vector3.ZERO, v3], ["a == b", v3, v3, true], ["a + b", Color(0, 0, 0, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1)],
	]
	var wrong: int = 0
	for row: Array in table:
		var g: GDScript = GDScript.new()
		g.source_code = "extends RefCounted\nfunc f(a, b):\n\tvar u = " + str(row[0]) + "\n\treturn u\n"
		if g.reload() != OK: wrong += 1; continue
		var o: Object = g.new()
		for pass_nr: int in 2:
			if not _same(o.call("f", row[1], row[2]), row[3]): wrong += 1; _report("WRONG " + str(row))
		# the same line with other types
		for other: Array in table:
			if other[0] == row[0] and not _same(o.call("f", other[1], other[2]), other[3]): wrong += 1; _report("WRONG after type change " + str(other))
		if not _same(o.call("f", row[1], row[2]), row[3]): wrong += 1; _report("WRONG back " + str(row))
	return wrong

func _same(x: Variant, y: Variant) -> bool:
	return typeof(x) == typeof(y) and x == y
