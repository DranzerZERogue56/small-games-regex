extends Node2D
## Slow dust motes drifting in the window light. Purely decorative.

var _t := 0.0
var _motes: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 16:
		_motes.append({
			"x": rng.randf_range(65.0, 155.0),
			"y": rng.randf_range(120.0, 280.0),
			"s": rng.randf_range(0.15, 0.45),
			"r": rng.randf_range(0.5, 0.9),
			"p": rng.randf_range(0.0, 6.0),
		})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for m in _motes:
		var y: float = fmod(m.y + _t * 5.0 * m.s, 280.0) + 110.0
		var x: float = m.x + sin(_t / 1.4 + m.p) * 5.0 + (y - 110.0) * 0.25
		var a: float = 0.35 + 0.25 * sin(_t / 0.7 + m.p)
		draw_circle(Vector2(x, y), m.r, Color(1, 0.96, 0.84, a))
