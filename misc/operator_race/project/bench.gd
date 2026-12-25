extends Node
## Time per untyped operator in nanoseconds. Prints the best of several passes.
const N: int = 1000000
const PASSES: int = 9

func _ready() -> void:
	_row("int_add", _loop.bind(1, 2))
	_row("float_mul", _mul.bind(1.0001, 1.0))
	_row("vector_add", _loop.bind(Vector3.ONE, Vector3.ONE))
	_row("types_change", _mixed)
	_row("empty_loop", _empty)
	get_tree().quit()

func _row(title: String, work: Callable) -> void:
	var best: int = 1 << 60
	for i: int in PASSES:
		var t: int = Time.get_ticks_usec()
		work.call()
		best = mini(best, Time.get_ticks_usec() - t)
	print("BENCH %s %.3f" % [title, best * 1000.0 / (N * 8)])

func _loop(a, b) -> void:
	var x
	for i: int in N:
		x = a + b; x = a + b; x = a + b; x = a + b
		x = a + b; x = a + b; x = a + b; x = a + b

func _mul(a, b) -> void:
	var x
	for i: int in N:
		x = a * b; x = a * b; x = a * b; x = a * b
		x = a * b; x = a * b; x = a * b; x = a * b

func _mixed() -> void:
	var v: Array = [1, 1.5]
	var x
	for i: int in N:
		var a = v[i & 1]
		x = a + a; x = a + a; x = a + a; x = a + a
		x = a + a; x = a + a; x = a + a; x = a + a

func _empty() -> void:
	for i: int in N:
		pass
