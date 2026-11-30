extends Control
## Ornamentos da moldura dourada: cantos, gema superior e brilho que percorre a borda.
## Redesenha a ~30 fps para manter o custo baixo em celulares.

const GOLD := Color(0.96, 0.74, 0.28, 1.0)
const GOLD_LIGHT := Color(1.0, 0.93, 0.66, 1.0)
const GOLD_DARK := Color(0.42, 0.25, 0.06, 1.0)
const GEM := Color(0.25, 0.62, 1.0, 1.0)
const GEM_LIGHT := Color(0.75, 0.92, 1.0, 1.0)

@export var show_top_gem: bool = true
@export var shimmer_period: float = 7.0

var _t := 0.0
var _accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	_t = randf() * 4.0


func _process(delta: float) -> void:
	_t += delta
	_accum += delta
	if _accum < 0.033:
		return
	_accum = 0.0
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 80.0 or h < 80.0:
		return

	var pulse: float = 0.5 + 0.5 * sin(_t * 1.5)
	draw_rect(Rect2(-4.0, -4.0, w + 8.0, h + 8.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.07 + 0.10 * pulse), false, 6.0)
	draw_rect(Rect2(12.0, 12.0, w - 24.0, h - 24.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.28), false, 1.5)

	_corner(Vector2(0.0, 0.0), 1.0, 1.0)
	_corner(Vector2(w, 0.0), -1.0, 1.0)
	_corner(Vector2(0.0, h), 1.0, -1.0)
	_corner(Vector2(w, h), -1.0, -1.0)

	if show_top_gem:
		_top_gem(Vector2(w * 0.5, 0.0))

	_shimmer(w, h)


func _corner(p: Vector2, sx: float, sy: float) -> void:
	var o: Vector2 = p + Vector2(-5.0 * sx, -5.0 * sy)
	draw_polyline(PackedVector2Array([
		o + Vector2(58.0 * sx, 0.0), o, o + Vector2(0.0, 58.0 * sy)
	]), GOLD, 6.0, true)
	var i: Vector2 = o + Vector2(10.0 * sx, 10.0 * sy)
	draw_polyline(PackedVector2Array([
		i + Vector2(40.0 * sx, 0.0), i, i + Vector2(0.0, 40.0 * sy)
	]), GOLD_LIGHT, 2.0, true)

	var d := PackedVector2Array([
		o + Vector2(0.0, -13.0), o + Vector2(13.0, 0.0),
		o + Vector2(0.0, 13.0), o + Vector2(-13.0, 0.0)
	])
	draw_colored_polygon(d, GOLD)
	var outline := d.duplicate()
	outline.append(d[0])
	draw_polyline(outline, GOLD_DARK, 2.0, true)
	draw_circle(o, 4.0, GEM)


func _top_gem(p: Vector2) -> void:
	for s in [-1.0, 1.0]:
		var a: Vector2 = p + Vector2(s * 30.0, 0.0)
		var b: Vector2 = p + Vector2(s * 130.0, 0.0)
		draw_line(a, b, GOLD, 5.0, true)
		draw_line(a + Vector2(0.0, 9.0), b + Vector2(-s * 36.0, 9.0), GOLD_LIGHT, 2.0, true)

	var outer := PackedVector2Array([
		p + Vector2(0.0, -30.0), p + Vector2(24.0, 0.0),
		p + Vector2(0.0, 30.0), p + Vector2(-24.0, 0.0)
	])
	draw_colored_polygon(outer, GOLD)
	var gem := PackedVector2Array([
		p + Vector2(0.0, -22.0), p + Vector2(15.0, 0.0),
		p + Vector2(0.0, 22.0), p + Vector2(-15.0, 0.0)
	])
	var glint: float = 0.85 + 0.15 * sin(_t * 2.2)
	draw_colored_polygon(gem, Color(GEM.r * glint, GEM.g * glint, GEM.b, 1.0))
	var shine := PackedVector2Array([
		p + Vector2(0.0, -17.0), p + Vector2(7.0, -3.0), p + Vector2(0.0, 1.0)
	])
	draw_colored_polygon(shine, GEM_LIGHT)


func _shimmer(w: float, h: float) -> void:
	var perimeter: float = 2.0 * (w + h)
	var head: float = fposmod(_t / shimmer_period, 1.0) * perimeter
	var steps := 14
	var step_len := 14.0
	for i in range(steps):
		var a: Vector2 = _perimeter_point(head - float(i) * step_len, w, h)
		var b: Vector2 = _perimeter_point(head - float(i + 1) * step_len, w, h)
		var alpha: float = (1.0 - float(i) / float(steps)) * 0.95
		draw_line(a, b, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, alpha), 4.0, true)


func _perimeter_point(d: float, w: float, h: float) -> Vector2:
	var p: float = fposmod(d, 2.0 * (w + h))
	if p < w:
		return Vector2(p, 0.0)
	p -= w
	if p < h:
		return Vector2(w, p)
	p -= h
	if p < w:
		return Vector2(w - p, h)
	p -= w
	return Vector2(0.0, h - p)