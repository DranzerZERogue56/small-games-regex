class_name RegexRunner
extends RefCounted
## Runs a regex and checks it by what it DOES, not by how it is written.
## A challenge is a list of test cases; any pattern that gives the right results passes,
## so [0-9]+ and \d+ are both correct. Godot's RegEx class uses PCRE2.
##
## Challenge format:
##   {"id": "...", "title": "...", "prompt": "...", "cases": [ <case>, ... ]}
## Case types (add "hidden": true to hide the details of a test from the player):
##   {"type": "find_all", "text": "...", "expected": [[start, end], ...]}   or "reference": "<a known-good pattern>"
##   {"type": "validate", "accept": ["..."], "reject": ["..."]}             each string must match in full
##   {"type": "extract",  "text": "...", "group": 1, "expected": ["..."]}   values captured by that group
##   {"type": "replace",  "text": "...", "replacement": "...", "expected": "..."}

const MAX_PATTERN_LENGTH := 300
const MAX_INPUT_LENGTH := 20000
const MAX_MATCHES := 1000


## A plain-words problem with the pattern, or "" if nothing obvious is wrong.
static func friendly_problem(pattern: String) -> String:
	if pattern.strip_edges() == "":
		return "The pattern is empty. Type a pattern to run."
	if pattern.length() > MAX_PATTERN_LENGTH:
		return "That pattern is very long. Keep it under %d characters." % MAX_PATTERN_LENGTH
	var trailing := 0
	var i := pattern.length() - 1
	while i >= 0 and pattern[i] == "\\":
		trailing += 1
		i -= 1
	if trailing % 2 == 1:
		return "A backslash needs a letter after it. Add one to finish the code."
	if pattern[0] in ["+", "*", "?"]:
		return "A %s needs something in front of it. Try typing \\d first." % pattern[0]
	var depth := 0
	var in_class := false
	var escaped := false
	for ch in pattern:
		if escaped:
			escaped = false
			continue
		if ch == "\\":
			escaped = true
			continue
		if in_class:
			if ch == "]":
				in_class = false
			continue
		if ch == "[":
			in_class = true
		elif ch == "(":
			depth += 1
		elif ch == ")":
			depth -= 1
			if depth < 0:
				return "There is a ) with no ( before it."
	if in_class:
		return "A [ was opened but never closed with ]."
	if depth > 0:
		return "A ( was opened but never closed with )."
	return ""


## {"ok": bool, "regex": RegEx or null, "error": String}
static func compile(pattern: String) -> Dictionary:
	var problem := friendly_problem(pattern)
	if problem != "":
		return {"ok": false, "regex": null, "error": problem}
	var re := RegEx.new()
	if re.compile(pattern) != OK:
		return {
			"ok": false,
			"regex": null,
			"error": "That pattern is not valid yet. Check that every bracket and parenthesis is closed.",
		}
	return {"ok": true, "regex": re, "error": ""}


## {"ok": bool, "error": String, "matches": [{"start", "end", "text"}]}. Empty matches are skipped.
static func find_all(pattern: String, text: String) -> Dictionary:
	if text.length() > MAX_INPUT_LENGTH:
		return {"ok": false, "error": "The test text is too long (limit %d characters)." % MAX_INPUT_LENGTH, "matches": []}
	var c := compile(pattern)
	if not c.ok:
		return {"ok": false, "error": c.error, "matches": []}
	var matches: Array = []
	for m in (c.regex as RegEx).search_all(text):
		if m.get_end() == m.get_start():
			continue
		matches.append({"start": m.get_start(), "end": m.get_end(), "text": m.get_string()})
		if matches.size() >= MAX_MATCHES:
			break
	return {"ok": true, "error": "", "matches": matches}


## Does the pattern match the whole string?
static func full_match(pattern: String, s: String) -> bool:
	var c := compile("^(?:" + pattern + ")$")
	if not c.ok:
		return false
	return (c.regex as RegEx).search(s) != null


## Run every case of a challenge. {"ok", "error", "cases": [{"label","passed","detail","hidden"}], "passed", "total"}
static func check(pattern: String, challenge: Dictionary) -> Dictionary:
	var specs: Array = challenge.get("cases", [])
	var c := compile(pattern)
	if not c.ok:
		return {"ok": false, "error": c.error, "cases": [], "passed": 0, "total": specs.size()}
	var results: Array = []
	var passed := 0
	for spec in specs:
		var r := _run_case(pattern, spec)
		if r.passed:
			passed += 1
		results.append(r)
	return {
		"ok": passed == results.size() and results.size() > 0,
		"error": "",
		"cases": results,
		"passed": passed,
		"total": results.size(),
	}


static func _run_case(pattern: String, spec: Dictionary) -> Dictionary:
	var hidden: bool = spec.get("hidden", false)
	var label: String = spec.get("label", spec.get("type", "test"))
	var passed := false
	var detail := ""
	match spec.get("type", ""):
		"find_all":
			var text: String = spec.get("text", "")
			var expected: Array = []
			if spec.has("reference"):
				for m in find_all(spec.reference, text).matches:
					expected.append([m.start, m.end])
			else:
				expected = spec.get("expected", [])
			var found: Array = []
			for m in find_all(pattern, text).matches:
				found.append([m.start, m.end])
			passed = _same_spans(found, expected)
			detail = "Found %d, expected %d." % [found.size(), expected.size()]
		"validate":
			var bad := ""
			for s in spec.get("accept", []):
				if not full_match(pattern, s):
					bad = "Should accept \"%s\"." % s
					break
			if bad == "":
				for s in spec.get("reject", []):
					if full_match(pattern, s):
						bad = "Should reject \"%s\"." % s
						break
			passed = bad == ""
			detail = "All accepted and rejected correctly." if passed else bad
		"extract":
			var c := compile(pattern)
			var got: Array = []
			for m in (c.regex as RegEx).search_all(spec.get("text", "")):
				var v := m.get_string(int(spec.get("group", 0)))
				if v != "":
					got.append(v)
			passed = got == spec.get("expected", [])
			detail = "Captured %s." % str(got)
		"replace":
			var c2 := compile(pattern)
			var out := (c2.regex as RegEx).sub(spec.get("text", ""), spec.get("replacement", ""), true)
			passed = out == spec.get("expected", "")
			detail = "Result: \"%s\"." % out
		_:
			detail = "Unknown test type."
	if hidden:
		detail = "Hidden test: " + ("passed." if passed else "failed.")
	return {"label": label, "passed": passed, "detail": detail, "hidden": hidden}


static func _same_spans(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i][0] != b[i][0] or a[i][1] != b[i][1]:
			return false
	return true
