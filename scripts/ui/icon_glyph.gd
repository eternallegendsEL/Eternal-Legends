extends Control
## Ícones vetoriais desenhados por código (não dependem de fonte nem de imagem).

enum Kind { USER, LOCK, MAIL, EYE, EYE_OFF, GOOGLE, USER_PLUS, DIAMOND, SPINNER, ARROW_LEFT }

const DARK := Color(0.07, 0.08, 0.13, 1.0)

var kind: int = Kind.USER:
	set(value):
		kind = value
		queue_redraw()

var color: Color = Color(0.95, 0.9, 0.78, 1.0):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s < 2.0:
		return
	var u: float = s / 44.0
	var c: Vector2 = size * 0.5

	match kind:
		Kind.USER:
			_draw_user(c, u, color)
		Kind.LOCK:
			_draw_lock(c, u)
		Kind.MAIL:
			_draw_mail(c, u)
		Kind.EYE:
			_draw_eye(c, u, false)
		Kind.EYE_OFF:
			_draw_eye(c, u, true)
		Kind.GOOGLE:
			_draw_google(c, u)
		Kind.USER_PLUS:
			_draw_user_plus(c, u)
		Kind.DIAMOND:
			_draw_diamond(c, u)
		Kind.SPINNER:
			_draw_spinner(c, u)
		Kind.ARROW_LEFT:
			_draw_arrow_left(c, u)


func _draw_user(c: Vector2, u: float, col: Color) -> void:
	draw_circle(c + Vector2(0.0, -8.0 * u), 7.5 * u, col)
	var pts := PackedVector2Array()
	for i in range(0, 17):
		var a: float = PI + PI * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * 14.0 * u, 16.0 * u + sin(a) * 13.0 * u))
	draw_colored_polygon(pts, col)


func _draw_user_plus(c: Vector2, u: float) -> void:
	_draw_user(c + Vector2(-6.0 * u, 0.0), u * 0.84, color)
	var p: Vector2 = c + Vector2(14.0 * u, -5.0 * u)
	draw_line(p + Vector2(-6.0 * u, 0.0), p + Vector2(6.0 * u, 0.0), color, 3.4 * u, true)
	draw_line(p + Vector2(0.0, -6.0 * u), p + Vector2(0.0, 6.0 * u), color, 3.4 * u, true)


func _draw_lock(c: Vector2, u: float) -> void:
	draw_arc(Vector2(c.x, c.y - 3.0 * u), 7.5 * u, PI, TAU, 18, color, 3.8 * u, true)
	draw_line(Vector2(c.x - 7.5 * u, c.y - 3.0 * u), Vector2(c.x - 7.5 * u, c.y), color, 3.8 * u)
	draw_line(Vector2(c.x + 7.5 * u, c.y - 3.0 * u), Vector2(c.x + 7.5 * u, c.y), color, 3.8 * u)
	draw_rect(Rect2(c.x - 12.0 * u, c.y - 2.0 * u, 24.0 * u, 18.0 * u), color)
	draw_circle(Vector2(c.x, c.y + 5.0 * u), 2.8 * u, DARK)
	draw_line(Vector2(c.x, c.y + 5.0 * u), Vector2(c.x, c.y + 11.0 * u), DARK, 2.6 * u)


func _draw_mail(c: Vector2, u: float) -> void:
	draw_rect(Rect2(c.x - 14.0 * u, c.y - 10.0 * u, 28.0 * u, 20.0 * u), color, false, 2.8 * u)
	var flap := PackedVector2Array([
		Vector2(c.x - 14.0 * u, c.y - 10.0 * u),
		Vector2(c.x, c.y + 2.0 * u),
		Vector2(c.x + 14.0 * u, c.y - 10.0 * u)
	])
	draw_polyline(flap, color, 2.8 * u, true)


func _draw_eye(c: Vector2, u: float, slashed: bool) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(0, 17):
		var t: float = -1.0 + 2.0 * float(i) / 16.0
		var x: float = t * 17.0 * u
		var h: float = (1.0 - t * t) * 9.5 * u
		top.append(c + Vector2(x, -h))
		bottom.append(c + Vector2(x, h))
	draw_polyline(top, color, 2.8 * u, true)
	draw_polyline(bottom, color, 2.8 * u, true)
	draw_circle(c, 5.5 * u, color)
	draw_circle(c, 2.2 * u, DARK)
	if slashed:
		var a: Vector2 = c + Vector2(-15.0 * u, 14.0 * u)
		var b: Vector2 = c + Vector2(15.0 * u, -14.0 * u)
		draw_line(a, b, Color(DARK.r, DARK.g, DARK.b, 0.95), 7.0 * u, true)
		draw_line(a, b, color, 3.2 * u, true)


func _draw_google(c: Vector2, u: float) -> void:
	var r: float = 14.0 * u
	var w: float = 7.0 * u
	draw_arc(c, r, deg_to_rad(215.0), deg_to_rad(318.0), 20, Color("EA4335"), w, true)
	draw_arc(c, r, deg_to_rad(135.0), deg_to_rad(215.0), 14, Color("FBBC05"), w, true)
	draw_arc(c, r, deg_to_rad(45.0), deg_to_rad(135.0), 16, Color("34A853"), w, true)
	draw_arc(c, r, deg_to_rad(-2.0), deg_to_rad(45.0), 10, Color("4285F4"), w, true)
	draw_line(c + Vector2(-1.0 * u, 0.0), c + Vector2(r + w * 0.5, 0.0), Color("4285F4"), w * 0.9)


func _draw_diamond(c: Vector2, u: float) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, -15.0 * u),
		c + Vector2(10.0 * u, 0.0),
		c + Vector2(0.0, 15.0 * u),
		c + Vector2(-10.0 * u, 0.0)
	])
	draw_colored_polygon(pts, color)
	var inner := PackedVector2Array([
		c + Vector2(0.0, -9.0 * u),
		c + Vector2(4.5 * u, -1.0 * u),
		c + Vector2(0.0, 2.0 * u),
		c + Vector2(-4.5 * u, -1.0 * u)
	])
	draw_colored_polygon(inner, color.lightened(0.55))


func _draw_spinner(c: Vector2, u: float) -> void:
	draw_arc(c, 17.0 * u, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.22), 4.6 * u, true)
	draw_arc(c, 17.0 * u, 0.0, TAU * 0.72, 28, color, 4.6 * u, true)


func _draw_arrow_left(c: Vector2, u: float) -> void:
	var pts := PackedVector2Array([
		c + Vector2(6.0 * u, -11.0 * u),
		c + Vector2(-6.0 * u, 0.0),
		c + Vector2(6.0 * u, 11.0 * u)
	])
	draw_polyline(pts, color, 4.2 * u, true)