extends Control

## Ícone 2D de item desenhado por código (não precisa de imagens).
## Uso: var ic := ItemIcon.new(); ic.set_item("tomato")
##
## Qual desenho aparece? Vem do campo "icon" do item em Inventory.ITEMS:
##   seed, tomato, cabbage, fruit, tool, material, bag
## Se o item não tiver "icon", o desenho é escolhido pela categoria.
## Se o item tiver "texture": "res://...png", essa imagem é usada no lugar.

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
	var tint: Color = def.get("tint", Color.WHITE)
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size * 0.5

	var tex_path: String = str(def.get("texture", ""))
	if tex_path != "" and ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path) as Texture2D
		if tex != null:
			var side: float = s * 0.88
			draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
			return

	var kind: String = str(def.get("icon", ""))
	if kind == "":
		kind = _kind_from_category(Inventory.item_category(item_id))

	if kind == "tomato":
		_draw_tomato(c, s * 0.34, tint)
	elif kind == "cabbage":
		_draw_cabbage(c, s * 0.34, tint)
	elif kind == "seed":
		_draw_seed(c, s, tint)
	elif kind == "fruit":
		_draw_fruit(c, s * 0.34, tint)
	elif kind == "tool":
		_draw_tool(c, s, tint)
	elif kind == "material":
		_draw_material(c, s, tint)
	else:
		_draw_bag(c, s, tint)


func _kind_from_category(cat: String) -> String:
	if cat == "seeds":
		return "seed"
	if cat == "fruits":
		return "fruit"
	if cat == "vegetables":
		return "cabbage"
	if cat == "tools":
		return "tool"
	if cat == "materials":
		return "material"
	return "bag"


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


## Fruta genérica (maçã): corpo, brilho, cabinho e folha.
func _draw_fruit(c: Vector2, r: float, col: Color) -> void:
	var center: Vector2 = c + Vector2(0.0, r * 0.1)
	draw_circle(center + Vector2(-r * 0.22, 0.0), r * 0.82, col.darkened(0.3))
	draw_circle(center + Vector2(r * 0.22, 0.0), r * 0.82, col.darkened(0.3))
	draw_circle(center + Vector2(-r * 0.22, 0.0), r * 0.76, col)
	draw_circle(center + Vector2(r * 0.22, 0.0), r * 0.76, col)
	draw_circle(center + Vector2(-r * 0.45, -r * 0.3), r * 0.16, col.lightened(0.5))
	var top: Vector2 = center + Vector2(0.0, -r * 0.72)
	draw_line(top, top + Vector2(r * 0.08, -r * 0.4), Color(0.4, 0.26, 0.12), maxf(2.0, r * 0.1))
	var leaf := PackedVector2Array([
		top + Vector2(r * 0.1, -r * 0.3),
		top + Vector2(r * 0.55, -r * 0.5),
		top + Vector2(r * 0.4, -r * 0.1),
	])
	draw_colored_polygon(leaf, Color(0.3, 0.66, 0.22))


## Ferramenta genérica (pá/enxada): cabo de madeira e ponta de metal.
func _draw_tool(c: Vector2, s: float, col: Color) -> void:
	var a: Vector2 = c + Vector2(-s * 0.26, s * 0.3)
	var b: Vector2 = c + Vector2(s * 0.2, -s * 0.24)
	draw_line(a, b, Color(0.34, 0.2, 0.1), maxf(4.0, s * 0.09))
	draw_line(a, b, Color(0.62, 0.42, 0.22), maxf(2.0, s * 0.06))
	var head := PackedVector2Array([
		c + Vector2(s * 0.04, -s * 0.34),
		c + Vector2(s * 0.34, -s * 0.34),
		c + Vector2(s * 0.34, -s * 0.04),
		c + Vector2(s * 0.2, -s * 0.18),
	])
	draw_colored_polygon(head, col.darkened(0.25))
	var shine := PackedVector2Array([
		c + Vector2(s * 0.1, -s * 0.3),
		c + Vector2(s * 0.3, -s * 0.3),
		c + Vector2(s * 0.3, -s * 0.12),
	])
	draw_colored_polygon(shine, col.lightened(0.15))


## Material genérico (pilha de tábuas).
func _draw_material(c: Vector2, s: float, col: Color) -> void:
	var wood: Color = col
	if col == Color.WHITE:
		wood = Color(0.7, 0.48, 0.26)
	var w: float = s * 0.6
	var h: float = s * 0.15
	for i in range(3):
		var y: float = c.y - s * 0.24 + float(i) * (h + s * 0.04)
		var rect := Rect2(Vector2(c.x - w * 0.5, y), Vector2(w, h))
		draw_rect(rect, wood.darkened(0.35), true)
		draw_rect(Rect2(rect.position + Vector2(0.0, h * 0.12), Vector2(w, h * 0.7)), wood, true)
		draw_line(rect.position + Vector2(w * 0.2, h * 0.5), rect.position + Vector2(w * 0.75, h * 0.5), wood.darkened(0.2), maxf(1.0, s * 0.012))


## Saquinho genérico (para itens sem desenho próprio).
func _draw_bag(c: Vector2, s: float, col: Color) -> void:
	var bag_col: Color = col
	if col == Color.WHITE:
		bag_col = Color(0.78, 0.62, 0.38)
	var r: float = s * 0.3
	var body: Vector2 = c + Vector2(0.0, s * 0.08)
	draw_circle(body, r, bag_col.darkened(0.3))
	draw_circle(body, r * 0.92, bag_col)
	draw_circle(body + Vector2(-r * 0.3, -r * 0.3), r * 0.18, bag_col.lightened(0.4))
	var neck := PackedVector2Array([
		body + Vector2(-r * 0.32, -r * 0.8),
		body + Vector2(r * 0.32, -r * 0.8),
		body + Vector2(r * 0.18, -r * 1.2),
		body + Vector2(-r * 0.18, -r * 1.2),
	])
	draw_colored_polygon(neck, bag_col.darkened(0.15))
	draw_line(body + Vector2(-r * 0.36, -r * 0.82), body + Vector2(r * 0.36, -r * 0.82), Color(0.5, 0.3, 0.12), maxf(2.0, s * 0.03))