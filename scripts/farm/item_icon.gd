extends Control

## Ícone 2D de item desenhado por código (não precisa de imagens).
## Uso: var ic := ItemIcon.new(); ic.set_item("tomato")

var item_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_item(id: String) -> void:
	item_id = id
	queue_redraw()


func _draw() -> void:
	if item_id == "" or not Inventory.ITEMS.has(item_id):
		return
	var def: Dictionary = Inventory.ITEMS[item_id]
	var kind: String = str(def.get("icon", ""))
	var tint: Color = def.get("tint", Color.WHITE)
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size * 0.5
	if kind == "tomato":
		_draw_tomato(c, s * 0.34, tint)
	elif kind == "cabbage":
		_draw_cabbage(c, s * 0.34, tint)
	elif kind == "seed":
		_draw_seed(c, s, tint)


func _draw_tomato(c: Vector2, r: float, col: Color) -> void:
	var center: Vector2 = c + Vector2(0.0, r * 0.12)
	draw_circle(center, r, col.darkened(0.3))
	draw_circle(center, r * 0.92, col)
	draw_circle(center + Vector2(-r * 0.32, -r * 0.3), r * 0.2, col.lightened(0.5))
	# folhinhas (estrela verde no topo)
	var top: Vector2 = center + Vector2(0.0, -r * 0.78)
	var pts := PackedVector2Array()
	for i in range(10):
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rad: float = r * 0.5 if i % 2 == 0 else r * 0.2
		pts.append(top + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, Color(0.28, 0.66, 0.22))
	draw_line(top, top + Vector2(r * 0.05, -r * 0.4), Color(0.2, 0.5, 0.15), maxf(2.0, r * 0.08))


func _draw_cabbage(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col.darkened(0.3))
	draw_circle(c, r * 0.92, col)
	draw_arc(c, r * 0.62, PI * 0.15, PI * 1.1, 20, col.lightened(0.4), maxf(2.0, r * 0.08))
	draw_arc(c, r * 0.32, PI * 1.2, PI * 2.0, 16, col.lightened(0.4), maxf(2.0, r * 0.08))
	draw_line(c + Vector2(0.0, -r * 0.9), c + Vector2(0.0, r * 0.9), col.darkened(0.2), maxf(1.5, r * 0.05))


func _draw_seed(c: Vector2, s: float, col: Color) -> void:
	var w: float = s * 0.56
	var h: float = s * 0.7
	var rect := Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	draw_rect(rect, Color(0.94, 0.88, 0.7), true)
	draw_rect(Rect2(rect.position, Vector2(w, h * 0.16)), Color(0.62, 0.45, 0.25), true)
	draw_rect(rect, Color(0.45, 0.3, 0.15), false, maxf(2.0, s * 0.025))
	var mid: Vector2 = c + Vector2(0.0, h * 0.08)
	draw_circle(mid, w * 0.27, col.darkened(0.25))
	draw_circle(mid, w * 0.23, col)
	draw_circle(mid + Vector2(-w * 0.08, -w * 0.08), w * 0.06, col.lightened(0.5))