class_name TerminalView
extends Control
## The terminal: write a regex, run it on test text, see what it matches, and optionally check it
## against a challenge. Work is saved to files in user://code and reopens exactly as left, even
## after the app is closed. Nothing forces one solution: a challenge passes whenever the results are right.

signal closed

const SAVE_DELAY := 0.6

var _file_picker: OptionButton
var _status: Label
var _pattern: TextEdit
var _input: TextEdit
var _result: RichTextLabel
var _challenge_picker: OptionButton
var _challenge_prompt: Label
var _confirm: ConfirmationDialog
var _save_timer: Timer
var _names: PackedStringArray = []
var _current := ""
var _loading := false
var _dirty := false
var _challenges: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_challenges()
	_build_ui()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)
	_refresh_files()
	var last: String = Profile.data.get("terminal", {}).get("last_file", "")
	if last != "" and CodeFiles.exists(last):
		_open(last)
	elif _names.size() > 0:
		_open(_names[0])
	else:
		_open(CodeFiles.create("pattern"))
		_refresh_files()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()


func _load_challenges() -> void:
	var f := FileAccess.open("res://levels/terminal_challenges.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Array:
		_challenges = parsed


func _label(text: String, size: int = 13, color: Color = Color(0.96, 0.91, 0.81)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(handler)
	return b


func _editor(min_h: int, placeholder: String) -> TextEdit:
	var t := TextEdit.new()
	t.custom_minimum_size = Vector2(0, min_h)
	t.placeholder_text = placeholder
	t.add_theme_font_size_override("font_size", 15)
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.text_changed.connect(_on_text_changed)
	return t


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.23, 0.165, 0.13)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)

	var top := HBoxContainer.new()
	var title := _label("Terminal", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(_button("Close", func(): flush(); closed.emit()))
	col.add_child(top)

	var files := HBoxContainer.new()
	_file_picker = OptionButton.new()
	_file_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_file_picker.item_selected.connect(func(i: int): _open(_names[i]))
	files.add_child(_file_picker)
	files.add_child(_button("New", _on_new))
	files.add_child(_button("Rename", _on_rename))
	files.add_child(_button("Delete", _on_delete))
	col.add_child(files)

	_status = _label("", 11, Color(0.8, 0.72, 0.55))
	col.add_child(_status)

	col.add_child(_label("Pattern  (lines starting with # are notes)"))
	_pattern = _editor(70, "Type a regex, for example  \\d+")
	col.add_child(_pattern)

	col.add_child(_label("Test text"))
	_input = _editor(100, "Paste or type the text to search")
	col.add_child(_input)

	var run_row := HBoxContainer.new()
	var run := _button("Run", _on_run)
	run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_row.add_child(run)
	_challenge_picker = OptionButton.new()
	_challenge_picker.add_item("Free play")
	for c in _challenges:
		_challenge_picker.add_item(c.title)
	_challenge_picker.item_selected.connect(_on_challenge_picked)
	run_row.add_child(_challenge_picker)
	col.add_child(run_row)

	_challenge_prompt = _label("", 12, Color(1, 0.84, 0.33))
	_challenge_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_challenge_prompt)

	_result = RichTextLabel.new()
	_result.bbcode_enabled = true
	_result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result.scroll_following = false
	_result.add_theme_font_size_override("normal_font_size", 14)
	col.add_child(_result)

	_confirm = ConfirmationDialog.new()
	_confirm.confirmed.connect(_on_delete_confirmed)
	add_child(_confirm)


# ---- files ----------------------------------------------------------------

func _refresh_files() -> void:
	_names = CodeFiles.list()
	_file_picker.clear()
	for n in _names:
		_file_picker.add_item(n)
	var idx := _names.find(_current)
	if idx >= 0:
		_file_picker.select(idx)


func _open(file_name: String) -> void:
	flush()
	_current = file_name
	_loading = true
	_pattern.text = CodeFiles.read(file_name)
	_input.text = CodeFiles.read_input(file_name)
	_loading = false
	Profile.data["terminal"] = {"last_file": file_name}
	Profile.save()
	_refresh_files()
	_set_status("Opened %s" % file_name)
	_result.text = ""


func _on_new() -> void:
	flush()
	var n := CodeFiles.create("pattern")
	_refresh_files()
	_open(n)


func _on_rename() -> void:
	var dlg := AcceptDialog.new()
	dlg.title = "Rename file"
	var edit := LineEdit.new()
	edit.text = _current
	dlg.add_child(edit)
	dlg.confirmed.connect(func():
		flush()
		var renamed := CodeFiles.rename_file(_current, edit.text)
		if renamed == "":
			_set_status("Could not rename: that name is taken or not allowed.", true)
		else:
			_current = renamed
			Profile.data["terminal"] = {"last_file": renamed}
			Profile.save()
			_refresh_files()
			_set_status("Renamed to %s" % renamed)
		dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered(Vector2i(300, 110))


func _on_delete() -> void:
	_confirm.dialog_text = "Delete \"%s\"? This cannot be undone." % _current
	_confirm.popup_centered()


func _on_delete_confirmed() -> void:
	CodeFiles.delete(_current)
	_dirty = false
	_refresh_files()
	if _names.size() > 0:
		_open(_names[0])
	else:
		_open(CodeFiles.create("pattern"))


func _on_text_changed() -> void:
	if _loading:
		return
	_dirty = true
	_set_status("Unsaved changes...")
	_save_timer.start(SAVE_DELAY)


## Write the open file now. Called on a short delay after typing, when switching files and on close or pause.
func flush() -> void:
	if not _dirty or _current == "":
		return
	var ok := CodeFiles.write(_current, _pattern.text) and CodeFiles.write_input(_current, _input.text)
	if ok:
		_dirty = false
		_set_status("Saved")
	else:
		_set_status("Could not save! Your work is still on screen; copy it somewhere safe.", true)


func _set_status(text: String, error: bool = false) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", Color(1, 0.55, 0.45) if error else Color(0.8, 0.72, 0.55))


# ---- running --------------------------------------------------------------

func _on_challenge_picked(i: int) -> void:
	if i == 0:
		_challenge_prompt.text = ""
		return
	var c: Dictionary = _challenges[i - 1]
	_challenge_prompt.text = c.prompt
	if _input.text.strip_edges() == "":
		_loading = true
		_input.text = c.get("text", "")
		_loading = false
		_on_text_changed()


func _escape(s: String) -> String:
	return s.replace("[", "[lb]")


func _highlight(text: String, matches: Array) -> String:
	var out := ""
	var pos := 0
	for m in matches:
		out += _escape(text.substr(pos, m.start - pos))
		out += "[bgcolor=#ffd54a][color=#3a2a1c]%s[/color][/bgcolor]" % _escape(text.substr(m.start, m.end - m.start))
		pos = m.end
	return out + _escape(text.substr(pos))


func _on_run() -> void:
	flush()
	var pattern := CodeFiles.pattern_of(_pattern.text)
	var text := _input.text
	var found := RegexRunner.find_all(pattern, text)
	var out := ""
	if not found.ok:
		out = "[color=#ff8c78]%s[/color]" % _escape(found.error)
	else:
		var n: int = found.matches.size()
		out = "[b]%d match%s[/b]\n%s" % [n, "" if n == 1 else "es", _highlight(text, found.matches)]
		if found.matches.size() > 0:
			var list: Array = []
			for m in found.matches:
				list.append("\"" + m.text + "\"")
			out += "\n\n[color=#c9b98f]Matched: %s[/color]" % _escape(", ".join(list))
	var idx := _challenge_picker.selected
	if idx > 0:
		var res := RegexRunner.check(pattern, _challenges[idx - 1])
		if res.error == "":
			out += "\n\n[b]%s[/b]  (%d of %d tests)" % ["Correct!" if res.ok else "Not yet", res.passed, res.total]
			for c in res.cases:
				var mark := "[color=#7be06f]✔[/color]" if c.passed else "[color=#ff8c78]✘[/color]"
				out += "\n%s  %s: %s" % [mark, _escape(c.label), _escape(c.detail)]
	_result.text = out
