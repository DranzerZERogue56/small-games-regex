extends SceneTree
## Plain test runner (no plugin needed). Run:  godot --headless --path . -s tests/run_tests.gd
## Exits with code 1 if any test fails, so CI can use it as the test command.

var failures := 0
var checks := 0


func _init() -> void:
	test_regex_runner()
	test_code_files()
	test_level_data()
	print("")
	if failures == 0:
		print("All %d checks passed." % checks)
	else:
		print("%d of %d checks FAILED." % [failures, checks])
	quit(1 if failures > 0 else 0)


func expect(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", label)
	else:
		failures += 1
		print("  FAIL ", label)


func test_regex_runner() -> void:
	print("RegexRunner")
	var text := "ORDER 4821\n2 x TEA     6.50\nTABLE 12"
	var a := RegexRunner.find_all("\\d+", text)
	var b := RegexRunner.find_all("[0-9]+", text)
	expect(a.ok and a.matches.size() == 5, "\\d+ finds 5 whole numbers")
	expect(str(a.matches) == str(b.matches), "[0-9]+ gives the same result as \\d+ (many ways to solve it)")
	expect(RegexRunner.find_all("\\d", text).matches.size() == 10, "\\d finds 10 single digits")

	var challenge := {"cases": [{"type": "find_all", "text": text, "reference": "\\d+"}]}
	expect(RegexRunner.check("\\d+", challenge).ok, "challenge accepts \\d+")
	expect(RegexRunner.check("[0-9]+", challenge).ok, "challenge accepts [0-9]+")
	expect(RegexRunner.check("(\\d)+", challenge).ok, "challenge accepts (\\d)+")
	expect(not RegexRunner.check("\\d", challenge).ok, "challenge rejects \\d (single digits)")

	var zip := {"cases": [{"type": "validate", "accept": ["12345", "90210"], "reject": ["1234", "123456", "12a45", ""]}]}
	expect(RegexRunner.check("\\d{5}", zip).ok, "zip: \\d{5} passes (matched in full)")
	expect(RegexRunner.check("^[0-9]{5}$", zip).ok, "zip: ^[0-9]{5}$ passes")
	expect(not RegexRunner.check("\\d+", zip).ok, "zip: \\d+ fails")

	var dates := "2026-12-07 and 2027-01-02"
	var extract := {"cases": [{"type": "extract", "text": dates, "group": 1, "expected": ["2026", "2027"]}]}
	expect(RegexRunner.check("(\\d{4})-\\d{2}-\\d{2}", extract).ok, "extract: year captured")
	var replace := {"cases": [{"type": "replace", "text": "a  b   c", "replacement": " ", "expected": "a b c"}]}
	expect(RegexRunner.check("\\s+", replace).ok, "replace: collapse spaces")

	var hidden := {"cases": [{"type": "validate", "accept": ["12345"], "reject": ["x"], "hidden": true}]}
	var detail: String = RegexRunner.check("\\d{5}", hidden).cases[0].detail
	expect(detail.begins_with("Hidden test"), "hidden tests do not reveal details")

	expect(RegexRunner.find_all("\\", text).error.contains("backslash"), "friendly error: lone backslash")
	expect(RegexRunner.find_all("+\\d", text).error.contains("in front"), "friendly error: leading +")
	expect(RegexRunner.find_all("(ab", text).error.contains("never closed"), "friendly error: open parenthesis")
	expect(RegexRunner.find_all("[a-z", text).error.contains("never closed"), "friendly error: open bracket")
	expect(RegexRunner.find_all("a)", text).error.contains("no ("), "friendly error: stray )")
	expect(RegexRunner.find_all("", text).error.contains("empty"), "friendly error: empty pattern")
	var long_text := "x".repeat(RegexRunner.MAX_INPUT_LENGTH + 1)
	expect(RegexRunner.find_all("\\d", long_text).error.contains("too long"), "input length limit")
	expect(not RegexRunner.check("\\", challenge).ok, "check() reports errors instead of crashing")


func test_code_files() -> void:
	print("CodeFiles")
	var cf: Node = load("res://scripts/core/code_files.gd").new()
	cf.dir = "user://test_code"
	DirAccess.make_dir_recursive_absolute(cf.dir)
	for n in cf.list():
		cf.delete(n)
	var n1: String = cf.create("my pattern")
	expect(n1 == "my pattern", "create keeps a clean name")
	expect(cf.create("my pattern") == "my pattern 2", "create makes names unique")
	expect(cf.sanitize("../evil/..\\name") == "___evil____name", "sanitize removes path characters")
	expect(cf.write(n1, "# note\n\\d+\n"), "write succeeds")
	expect(cf.read(n1) == "# note\n\\d+\n", "read returns what was written (survives close and reopen)")
	expect(cf.pattern_of(cf.read(n1)) == "\\d+", "pattern_of skips comments and blanks")
	cf.write_input(n1, "a1 b22")
	expect(cf.read_input(n1) == "a1 b22", "test text is saved too")
	expect(cf.list().size() == 2, "list shows both files")
	var renamed: String = cf.rename_file(n1, "renamed")
	expect(renamed == "renamed" and cf.read("renamed") == "# note\n\\d+\n", "rename keeps the content")
	expect(cf.rename_file("renamed", "my pattern 2") == "", "rename refuses an existing name")
	expect(cf.delete("renamed") and not cf.exists("renamed"), "delete removes the file")
	for n in cf.list():
		cf.delete(n)
	cf.free()


func test_level_data() -> void:
	print("Level data")
	var f := FileAccess.open("res://levels/level_01.json", FileAccess.READ)
	expect(f != null, "level_01.json opens")
	if f == null:
		return
	var level: Variant = JSON.parse_string(f.get_as_text())
	expect(level is Dictionary and level.lessons.size() == 3, "level 1 has 3 lessons")
	for ls in level.lessons:
		for step in ls.steps:
			var r := RegexRunner.find_all(step.reference, ls.text)
			expect(r.ok and r.matches.size() > 0, "%s / %s: reference pattern finds matches" % [ls.id, step.id])
