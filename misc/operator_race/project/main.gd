extends Node
## Runs the crash test, the speed test (`-- bench`) or the broad thread test (`-- broad`).


func _ready() -> void:
	var test: Node = Node.new()
	var file: String = "res://race.gd"
	for name: String in ["bench", "broad"]:
		if name in OS.get_cmdline_user_args():
			file = "res://%s.gd" % name
	test.set_script(load(file))
	add_child(test)
