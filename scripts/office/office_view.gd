class_name OfficeView
extends Control
## The home office, built from assets/office/manifest.json: one sprite per layer, state groups
## (curtains, lamp, computer), tap targets, and a separate lighting layer on top of the flat pixel art.

signal interaction_requested(action: String)

const ROOM := Vector2(360, 400)
const ASSET_DIR := "res://assets/office/"
const MOTES := preload("res://scripts/office/motes.gd")

var manifest: Dictionary = {}
var state: Dictionary = {}
var _sprites: Dictionary = {}    # sprite file key -> Sprite2D
var _outlines: Dictionary = {}   # sprite file key -> Sprite2D (hover/tap hints)
var _lamp_glow: Sprite2D
var _screen_glow: Sprite2D
var _beam: Polygon2D
var _motes: Node2D
var _dim: ColorRect
var _hint_timer: Timer


func _ready() -> void:
	custom_minimum_size = ROOM
	size = ROOM
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not _load_manifest():
		return
	state = manifest.defaults.duplicate()
	for key in state:
		state[key] = Profile.get_setting(key, state[key])
	_build_layers()
	_build_lighting()
	_hint_timer = Timer.new()
	_hint_timer.one_shot = true
	_hint_timer.timeout.connect(_hide_hints)
	add_child(_hint_timer)
	_apply_state(true)


func _load_manifest() -> bool:
	var f := FileAccess.open(ASSET_DIR + "manifest.json", FileAccess.READ)
	if f == null:
		push_error("OfficeView: manifest.json not found")
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not parsed is Dictionary:
		push_error("OfficeView: manifest.json is not valid")
		return false
	manifest = parsed
	return true


func _sprite_for(key: String) -> Sprite2D:
	var m: Dictionary = manifest.files[key]
	var s := Sprite2D.new()
	s.texture = load(ASSET_DIR + m.file)
	s.centered = false
	s.position = Vector2(m.x, m.y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


func _build_layers() -> void:
	for entry in manifest.order:
		if entry is String:
			var s := _sprite_for(entry)
			add_child(s)
			_sprites[entry] = s
		else:
			for st in entry.states:
				var key: String = entry.states[st]
				var s2 := _sprite_for(key)
				add_child(s2)
				_sprites[key] = s2


func _radial(size_px: int, offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = colors
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size_px
	t.height = size_px
	return t


func _build_lighting() -> void:
	# warm lamp glow
	_lamp_glow = Sprite2D.new()
	_lamp_glow.texture = _radial(256, PackedFloat32Array([0.0, 0.5, 1.0]),
		PackedColorArray([Color(1, 0.84, 0.55, 0.55), Color(1, 0.75, 0.43, 0.18), Color(0.16, 0.08, 0, 0)]))
	_lamp_glow.position = Vector2(32.5, 168)
	_lamp_glow.scale = Vector2(440.0 / 256.0, 440.0 / 256.0)
	add_child(_lamp_glow)
	# green glow from the screen
	_screen_glow = Sprite2D.new()
	_screen_glow.texture = _radial(128, PackedFloat32Array([0.0, 1.0]),
		PackedColorArray([Color(0.47, 1, 0.67, 0.22), Color(0.47, 1, 0.67, 0)]))
	_screen_glow.position = Vector2(117.5, 235)
	_screen_glow.scale = Vector2(150.0 / 128.0, 150.0 / 128.0)
	add_child(_screen_glow)
	# cool light from the window
	_beam = Polygon2D.new()
	_beam.polygon = PackedVector2Array([Vector2(58, 115), Vector2(145, 115), Vector2(235, 350), Vector2(90, 350)])
	var top := Color(0.75, 0.88, 1, 0.26)
	var bottom := Color(0.75, 0.88, 1, 0)
	_beam.vertex_colors = PackedColorArray([top, top, bottom, bottom])
	add_child(_beam)
	_motes = Node2D.new()
	_motes.set_script(MOTES)
	add_child(_motes)
	# edges darker
	var vig := TextureRect.new()
	vig.texture = _radial(128, PackedFloat32Array([0.0, 0.7, 1.0]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.08, 0.03, 0, 0.5)]))
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.size = ROOM
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
	# whole room dims when the lamp is off or the curtains are closed
	_dim = ColorRect.new()
	_dim.color = Color(0.06, 0.03, 0.01, 1)
	_dim.size = ROOM
	_dim.modulate.a = 0.0
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)


func _group_entry(group: String) -> Variant:
	for e in manifest.order:
		if e is Dictionary and e.group == group:
			return e
	return null


func _current_file(entry: Variant) -> String:
	return entry if entry is String else entry.states[state[entry.state_key]]


func _apply_state(instant: bool = false) -> void:
	for entry in manifest.order:
		if entry is Dictionary:
			var active := _current_file(entry)
			for st in entry.states:
				_sprites[entry.states[st]].visible = entry.states[st] == active
	_lamp_glow.visible = state.lamp == "on"
	_screen_glow.visible = state.computer == "on"
	var open: bool = state.curtains == "open"
	_beam.visible = open
	_motes.visible = open
	var target := (0.28 if not open else 0.0) + (0.22 if state.lamp == "off" else 0.0)
	if instant:
		_dim.modulate.a = target
	else:
		create_tween().tween_property(_dim, "modulate:a", target, 0.3)


func _sprite_file_for(it: Dictionary) -> String:
	if it.has("sprite_group"):
		return _current_file(_group_entry(it.sprite_group))
	return it.sprite


func hit_test(p: Vector2) -> Dictionary:
	var list: Array = manifest.interactions.duplicate()
	list.reverse()
	for it in list:
		var m: Dictionary = manifest.files[_sprite_file_for(it)]
		if p.x >= m.x - 4 and p.x < m.x + m.w + 4 and p.y >= m.y - 4 and p.y < m.y + m.h + 4:
			return it
	if p.x >= 42 and p.x <= 152 and p.y >= 30 and p.y <= 165:   # generous window area
		for it in manifest.interactions:
			if it.id == "window":
				return it
	return {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var it := hit_test(event.position)
		if not it.is_empty():
			act(it)


func act(it: Dictionary) -> void:
	if it.type == "toggle":
		var values: Array = it.values
		var key: String = it.toggles
		state[key] = values[1] if state[key] == values[0] else values[0]
		Profile.set_setting(key, state[key])
		_apply_state()
	else:
		interaction_requested.emit(it.action)


## Briefly outline everything that can be tapped (for phones, where there is no hover).
func show_hints() -> void:
	_hide_hints()
	for it in manifest.interactions:
		var keys := [_sprite_file_for(it)]
		if it.id == "window":
			keys = [_current_file(_group_entry("curtains"))]
		var key: String = keys[0] + "_outline"
		if not manifest.files.has(key):
			continue
		var s := _sprite_for(key)
		add_child(s)
		_outlines[key] = s
	_hint_timer.start(1.8)


func _hide_hints() -> void:
	for k in _outlines:
		_outlines[k].queue_free()
	_outlines.clear()
