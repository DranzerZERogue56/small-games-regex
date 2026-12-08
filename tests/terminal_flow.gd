extends Node
## Drives the real terminal screen: type, save, "close the app", reopen, switch files, run a challenge.
## Run:  godot --headless --path . tests/terminal_flow.tscn      (exits 1 on any failure)
## It is a scene, not a -s script, so the Profile and CodeFiles autoloads are available.

var failures := 0
var checks := 0


func expect(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", label)
	else:
		failures += 1
		print("  FAIL ", label)


func _ready() -> void:
	print("Terminal flow")
	var code_files: Node = get_tree().root.get_node("CodeFiles")
	code_files.dir = "user://test_terminal"
	DirAccess.make_dir_recursive_absolute(code_files.dir)
	for n in code_files.list():
		code_files.delete(n)
	get_tree().root.get_node("Profile").data["terminal"] = {"last_file": ""}

	# 1. first open creates a file; typing saves it
	var t1 := TerminalView.new()
	add_child(t1)
	await get_tree().process_frame
	expect(code_files.list().size() == 1, "first open creates a starter file")
	t1._pattern.text = "# numbers\n\\d+"
	t1._input.text = "a1 b22 c333"
	t1._on_text_changed()
	t1.flush()
	expect(not t1._dirty, "flush() saves the open file")
	var first: String = t1._current

	# 2. a second file, and switching between them
	t1._on_new()
	var second: String = t1._current
	expect(second != first and code_files.list().size() == 2, "New makes a second file")
	t1._pattern.text = "[a-z]"
	t1._on_text_changed()
	t1.flush()
	t1._open(first)
	var restored: bool = t1._pattern.text == "# numbers\n\\d+" and t1._input.text == "a1 b22 c333"
	expect(restored, "switching back restores that file's pattern and test text")

	# 3. "close the app" and reopen: the last open file is back with its text
	t1._open(second)
	t1.queue_free()
	await get_tree().process_frame
	var t2 := TerminalView.new()
	add_child(t2)
	await get_tree().process_frame
	var reopened: bool = t2._current == second and t2._pattern.text == "[a-z]"
	expect(reopened, "after a restart the last open file reopens with its code")

	# 4. run in free play
	t2._open(first)
	t2._on_run()
	expect(t2._result.text.contains("3 matches"), "Run reports the number of matches")

	# 5. challenge: more than one solution passes
	t2._challenge_picker.select(1)
	t2._on_challenge_picked(1)
	for good in ["\\d+", "[0-9]+", "(\\d)+"]:
		t2._pattern.text = good
		t2._on_run()
		expect(t2._result.text.contains("Correct!"), "challenge accepts %s" % good)
	t2._pattern.text = "\\d"
	t2._on_run()
	expect(t2._result.text.contains("Not yet"), "challenge rejects \\d")
	t2._pattern.text = "\\"
	t2._on_run()
	expect(t2._result.text.contains("backslash"), "a broken pattern shows a friendly message")

	# 6. error handling: saving to a missing folder reports the problem and keeps the work on screen
	code_files.dir = "user://no_such_folder/deeper"
	t2._pattern.text = "keep me"
	t2._on_text_changed()
	t2.flush()
	var reported: bool = t2._dirty and t2._status.text.begins_with("Could not save")
	expect(reported, "a failed save is reported and the work stays on screen")
	expect(t2._pattern.text == "keep me", "failed save does not lose the text")
	code_files.dir = "user://test_terminal"

	for n in code_files.list():
		code_files.delete(n)
	print("")
	print("%d checks, %d failed." % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
