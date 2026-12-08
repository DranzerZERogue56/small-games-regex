extends Control
## Home screen: the office on top, a note and a button below. Tapping the computer, filing cabinet or
## duck opens a panel; the computer's panel leads to the terminal. Lesson running is not built yet.
##
## Developer helpers (run the project with  -- <args>):
##   --open=computer|terminal|records|notes   open that screen at start
##   --shot=<file.png>                        save a screenshot after a moment and quit

const BG := Color(0.113, 0.082, 0.063)
const PAPER := Color(0.984, 0.965, 0.918)
const INK := Color(0.227, 0.165, 0.11)

var office: OfficeView
var _banner: Label
var _panel: PanelContainer
var _terminal: TerminalView


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	office = OfficeView.new()
	office.position = Vector2.ZERO
	office.interaction_requested.connect(_on_interaction)
	add_child(office)

	var below := VBoxContainer.new()
	below.position = Vector2(8, 410)
	below.size = Vector2(344, 360)
	below.add_theme_constant_override("separation", 8)
	add_child(below)
	_banner = Label.new()
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_theme_font_size_override("font_size", 14)
	_banner.add_theme_color_override("font_color", Color(0.96, 0.91, 0.81))
	below.add_child(_banner)
	var hint := Button.new()
	hint.text = "Show what's tappable"
	hint.pressed.connect(office.show_hints)
	below.add_child(hint)
	var open_terminal := Button.new()
	open_terminal.text = "Open terminal"
	open_terminal.pressed.connect(open_terminal_view)
	below.add_child(open_terminal)
	var note := Label.new()
	note.text = "Work in progress: the lesson runner is not built yet."
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(0.72, 0.65, 0.53))
	below.add_child(note)
	_update_banner()
	_handle_dev_args()


func _update_banner() -> void:
	_banner.text = (
		"Tap the computer for tasks and the terminal, the filing cabinet for records, "
		+ "the duck for notes. The lamp and curtains are yours to play with."
	)


func _on_interaction(action: String) -> void:
	match action:
		"open_tasks":
			_show_computer_menu()
		"open_records":
			_show_records()
		"open_notes":
			_show_notes()


# ---- panels ---------------------------------------------------------------

func _open_panel(title: String) -> VBoxContainer:
	close_panel()
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	style.border_color = Color(0.81, 0.73, 0.55)
	style.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 8
	_panel.offset_right = -8
	_panel.offset_bottom = -8
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", INK)
	box.add_child(t)
	return box


func _ink_label(text: String, size: int = 13) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	return l


func close_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null


func _close_button(box: VBoxContainer) -> void:
	var b := Button.new()
	b.text = "Close"
	b.pressed.connect(close_panel)
	box.add_child(b)


func _show_computer_menu() -> void:
	var box := _open_panel("Computer")
	var tasks := Button.new()
	tasks.text = "Tasks"
	tasks.pressed.connect(_show_tasks)
	box.add_child(tasks)
	var term := Button.new()
	term.text = "Terminal"
	term.pressed.connect(func(): close_panel(); open_terminal_view())
	box.add_child(term)
	_close_button(box)


func _show_tasks() -> void:
	var box := _open_panel("Tasks")
	var f := FileAccess.open("res://levels/level_01.json", FileAccess.READ)
	if f != null:
		var level: Variant = JSON.parse_string(f.get_as_text())
		if level is Dictionary:
			box.add_child(_ink_label("Level %d: %s  (%s)" % [level.id, level.name, level.idea], 13))
			for ls in level.lessons:
				box.add_child(_ink_label("%s  %s" % [ls.id, ls.title], 13))
	box.add_child(_ink_label("The lesson runner is the next thing to build.", 12))
	_close_button(box)


func _show_records() -> void:
	var box := _open_panel("Saved records")
	var records: Dictionary = Profile.data.get("records", {})
	if records.is_empty():
		box.add_child(_ink_label("Nothing filed yet. Your fastest and most efficient solutions will be kept here."))
	else:
		for id in records:
			box.add_child(_ink_label("%s: %s" % [id, str(records[id])]))
	_close_button(box)


func _show_notes() -> void:
	var box := _open_panel("Notes & ideas")
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(0, 150)
	edit.text = Profile.data.get("notes", "")
	edit.placeholder_text = "Patterns to remember, ideas, questions..."
	box.add_child(edit)
	var save := Button.new()
	save.text = "Save"
	save.pressed.connect(func(): Profile.data["notes"] = edit.text; Profile.save(); close_panel())
	box.add_child(save)


# ---- terminal -------------------------------------------------------------

func open_terminal_view() -> void:
	if _terminal != null:
		return
	_terminal = TerminalView.new()
	_terminal.closed.connect(func(): _terminal.queue_free(); _terminal = null)
	add_child(_terminal)


# ---- developer helpers ----------------------------------------------------

func _handle_dev_args() -> void:
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--open="):
			match arg.trim_prefix("--open="):
				"computer": _show_computer_menu()
				"terminal": open_terminal_view()
				"records": _show_records()
				"notes": _show_notes()
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	if shot != "":
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()
