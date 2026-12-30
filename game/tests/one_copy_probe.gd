extends SceneTree
## Only one copy of the game at a time (scripts/ui/one_copy.gd), with two of them in this one process on a port of their own.
##   godot --headless --path game --script res://tests/one_copy_probe.gd
## Prints "ONE COPY: n checks, m failures".

const OneCopy := preload("res://scripts/ui/one_copy.gd")
const TEST_PORT := 47719

class Copy extends OneCopy:
	var closed := false
	func _close() -> void:      # as the program ending would
		closed = true
		for q in _callers:
			(q[0] as StreamPeerTCP).disconnect_from_host()
		_callers.clear()
		_server.stop()

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _copy() -> Copy:
	var c := Copy.new()
	c.port = TEST_PORT
	root.add_child(c)
	return c


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var first := _copy()
	check(await first.alone(), "the first copy is the only one")
	var second := _copy()
	check(not await second.alone(), "the second finds the first")
	for i in 3: await process_frame
	check(root.gui_disable_input, "the first takes no input while the second asks")
	second._other.disconnect_from_host()      # "close this one"
	second.free()
	for i in 10: await process_frame
	check(not root.gui_disable_input and not first.closed, "and does again when the second has gone")
	var third := _copy()
	check(not await third.alone(), "a third finds it too")
	check(await third.close_other() and first.closed, "it closes the first and takes its place")
	first.free()
	var fourth := _copy()
	check(not await fourth.alone(), "and is found by the next")
	fourth.free()
	third.free()
	var stranger := TCPServer.new()      # another program on the port says nothing
	check(stranger.listen(TEST_PORT, "127.0.0.1") == OK, "the port is free again")
	var fifth := _copy()
	check(await fifth.alone(), "another program there doesn't stop the game")
	fifth.free()
	print("ONE COPY: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
