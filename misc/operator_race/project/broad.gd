extends Node
## Runs many kinds of untyped code for the first time on several threads at once.
## Meant for a build with `use_tsan=yes`, to find other places with the same kind of bug.
const SRC := """extends RefCounted
enum Kind { A, B, C }
const K := 3
signal done(x)
class Inner:
	var v = 1
	func add(o): return v + o
var member = 5
var typed: int = 2
func f(a, q):
	var s = 0
	for i in 3:
		match i:
			Kind.A: s += a
			Kind.B: s += q[0]
			K: s += 1
			_: s += 2
	match q:
		[var x, ..]: s += x
	var b = Inner.new()
	s += b.add(a)
	var l = func(z): return z * a + member
	s += l.call(2)
	var d = {"k": a, 1: Vector3(1, 2, 3)}
	s += d["k"] + int(d[1].x) + d.k
	s += clampi(a, 0, 9) + absi(-a) + maxi(a, 2) + str(a).length() + len(q)
	var t: Array[int] = [1, 2]
	t.append(a)
	for w in t: s += w
	for w in q: s += w
	for w in d: s += 1
	var p = PackedVector3Array([Vector3.ONE])
	s += int(p[0].x)
	if b is RefCounted: s += 1
	var n = b as RefCounted
	if n != null: s += 1
	var c = Color.RED
	c.g = 0.5
	var tr = Transform3D(Basis.IDENTITY, Vector3(a, 0, 0))
	s += int((tr * Vector3.ZERO).x)
	s += typed * a
	var txt = "%d-%s" % [a, "x"]
	s += txt.length()
	s += -a if not q.is_empty() else 0
	var o = Object.new()
	o.set_meta("m", a)
	s += o.get_meta("m")
	o.free()
	var m = Node.new()
	s += 1 if m.has_method("add_child") else 0
	m.free()
	done.emit(0) if s < 0 else null
	var st = s % 1000
	st = st / 1
	return st
"""
var targets: Array = []
var out: Array = []
func _ready() -> void:
	var wrong := 0
	for r in 60:
		var g := GDScript.new()
		g.source_code = SRC + "# %d\n" % r
		if g.reload() != OK:
			print("BROAD_BUILD_ERROR"); get_tree().quit(2); return
		targets = []; out = []
		for i in 4: targets.append(g.new())
		out.resize(4)
		var t := WorkerThreadPool.add_group_task(_task, 4, 4, true)
		WorkerThreadPool.wait_for_group_task_completion(t)
		for u in out:
			if u != out[0] or u == null: wrong += 1
	print("BROAD_OK wrong=", wrong, " value=", out[0])
	get_tree().quit()
func _task(i: int) -> void:
	out[i] = targets[i].f(4, [7, 8])
