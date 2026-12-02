extends Control
## Barra de progresso em madeira para a tela de carregamento da fazendinha.
## Enchimento verde com brilho em movimento e um brotinho que acompanha o progresso.
## Use: bar.value = 0.0 .. 1.0

const BAR_HEIGHT := 58.0
const SPROUT_SPACE := 36.0

var value := 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()

var _t := 0.0
var _frame: StyleBoxFlat
var _trough: StyleBoxFlat
var _fill: StyleBoxFlat
var _fill_light: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, BAR_HEIGHT + SPROUT_SPACE)

	_frame = _make_box(Color(0.38, 0.22, 0.09), Color(0.96, 0.77, 0.28), 4, 30)
	_frame.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_frame.shadow_size = 8
	_frame.shadow_offset = Vector2(0.0, 4.0)

	_trough = _make_box(Color(0.10, 0.06, 0.03), Color(0.0, 0.0, 0.0, 0.7), 2, 22)
	_fill = _make_box(Color(0.33, 0.62, 0.14), Color(0.20, 0.42, 0.08), 2, 17)
	_fill_light = _make_box(Color(0.66, 0.90, 0.32, 0.85), Color(0.0, 0.0, 0.0, 0.0), 0, 8)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _make_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb


func _draw() -> void:
	if _frame == null:
		return

	var bar := Rect2(0.0, size.y - BAR_HEIGHT, size.x, BAR_HEIGHT)
	draw_style_box(_frame, bar)

	# Pregos nas pontas da madeira.
	var rivet_y := bar.position.y + bar.size.y * 0.5
	draw_circle(Vector2(bar.position.x + 17.0, rivet_y), 4.5, Color(0.98, 0.82, 0.38))
	draw_circle(Vector2(bar.end.x - 17.0, rivet_y), 4.5, Color(0.98, 0.82, 0.38))

	var inner := bar.grow(-9.0)
	draw_style_box(_trough, inner)

	if value <= 0.0:
		return

	var fill_w := maxf(inner.size.x * value, inner.size.y)
	var fill_rect := Rect2(
		inner.position + Vector2(3.0, 3.0),
		Vector2(maxf(fill_w - 6.0, 0.0), inner.size.y - 6.0)
	)

	if fill_rect.size.x > 4.0:
		draw_style_box(_fill, fill_rect)

		if fill_rect.size.x > 24.0:
			var light_rect := Rect2(
				fill_rect.position + Vector2(8.0, 4.0),
				Vector2(fill_rect.size.x - 16.0, fill_rect.size.y * 0.34)
			)
			draw_style_box(_fill_light, light_rect)

			# Faixa de brilho que passa pela barra.
			var sweep_w := 46.0
			var travel := fill_rect.size.x + sweep_w + 160.0
			var sx := fill_rect.position.x - sweep_w + fposmod(_t * 230.0, travel)
			var a := maxf(sx, fill_rect.position.x + 14.0)
			var b := minf(sx + sweep_w, fill_rect.end.x - 14.0)
			if b > a:
				draw_rect(
					Rect2(a, fill_rect.position.y + 6.0, b - a, fill_rect.size.y - 12.0),
					Color(1.0, 1.0, 1.0, 0.22)
				)

	var tip_x := clampf(
		inner.position.x + fill_w - 6.0,
		inner.position.x + 16.0,
		inner.end.x - 16.0
	)
	_draw_sprout(Vector2(tip_x, bar.position.y + 4.0))


func _draw_sprout(base: Vector2) -> void:
	var sway := sin(_t * 2.2) * 0.12
	draw_set_transform(base, sway, Vector2.ONE)

	draw_line(Vector2(0.0, 0.0), Vector2(0.0, -15.0), Color(0.28, 0.52, 0.11), 4.0)

	var right_leaf := PackedVector2Array([
		Vector2(0.0, -12.0), Vector2(9.0, -28.0), Vector2(25.0, -30.0), Vector2(22.0, -15.0)
	])
	var left_leaf := PackedVector2Array([
		Vector2(0.0, -12.0), Vector2(-9.0, -28.0), Vector2(-25.0, -30.0), Vector2(-22.0, -15.0)
	])

	draw_colored_polygon(right_leaf, Color(0.55, 0.86, 0.25))
	draw_colored_polygon(left_leaf, Color(0.47, 0.78, 0.20))

	var right_line := PackedVector2Array(right_leaf)
	right_line.append(right_leaf[0])
	draw_polyline(right_line, Color(0.17, 0.36, 0.07), 2.0)

	var left_line := PackedVector2Array(left_leaf)
	left_line.append(left_leaf[0])
	draw_polyline(left_line, Color(0.17, 0.36, 0.07), 2.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)