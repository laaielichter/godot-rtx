extends Node
## Runs the crash test, or the speed test when started with `-- bench`.


func _ready() -> void:
	var test: Node = Node.new()
	test.set_script(load("res://bench.gd" if "bench" in OS.get_cmdline_user_args() else "res://race.gd"))
	add_child(test)
