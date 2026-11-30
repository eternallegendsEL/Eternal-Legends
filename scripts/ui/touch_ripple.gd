extends Control
## Onda dourada que nasce no ponto tocado do botão e se desfaz rapidamente.

const DURATION := 0.45

var origin: Vector2 = Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_t / DURATION, 0.0, 1.0)
	var radius: float = lerpf(12.0, maxf(size.x, size.y) * 0.75, ease(k, 0.4))
	draw_circle(origin, radius, Color(1.0, 0.84, 0.38, 0.32 * (1.0 - k)))