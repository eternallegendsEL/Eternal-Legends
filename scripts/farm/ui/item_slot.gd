extends Button

## Um espaço (casinha) da grade: mostra o ícone do item, a quantidade
## e, opcionalmente, uma etiqueta (ex.: preço). A moldura bonita vem da arte
## PNG; aqui só desenhamos o destaque de seleção.
##
## Uso:
##   var s := ItemSlot.new()
##   parent.add_child(s)
##   s.setup(indice, escala, usar_fundo, reserva_embaixo)
##   s.set_content("tomato", "5", "10 Au")

const Kit = preload("res://scripts/farm/ui_kit.gd")
const ItemIcon = preload("res://scripts/farm/item_icon.gd")

const GOLD := Color(1.0, 0.86, 0.35)

var index: int = -1
var item_id: String = ""

var _px: float = 1.0
var _backdrop: bool = false
var _selected: bool = false
var _icon = null
var _qty: Label = null
var _tag: Label = null


func setup(i: int, px_scale: float, backdrop: bool = false, bottom_reserve: float = 0.0) -> void:
	index = i
	_px = px_scale
	_backdrop = backdrop
	focus_mode = Control.FOCUS_NONE
	text = ""

	_icon = ItemIcon.new()
	add_child(_icon)
	var m: float = 10.0 * _px
	_icon.anchor_right = 1.0
	_icon.anchor_bottom = 1.0
	_icon.offset_left = m
	_icon.offset_top = m
	_icon.offset_right = -m
	_icon.offset_bottom = -(m + bottom_reserve * _px)

	_qty = _make_corner_label(HORIZONTAL_ALIGNMENT_RIGHT)
	_tag = _make_corner_label(HORIZONTAL_ALIGNMENT_LEFT)
	_apply_style()


func _make_corner_label(align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	Kit.style_label(l, maxi(10, int(round(24.0 * _px))), Color(1.0, 1.0, 1.0))
	l.add_theme_constant_override("outline_size", maxi(2, int(round(4.0 * _px))))
	add_child(l)
	var m: float = 8.0 * _px
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = m
	l.offset_top = m
	l.offset_right = -m
	l.offset_bottom = -m * 0.6
	return l


## Coloca um item no espaço. Passe "" para deixar vazio.
func set_content(id: String, qty_text: String = "", tag_text: String = "") -> void:
	item_id = id
	if _icon != null:
		_icon.set_item(id)
	if _qty != null:
		_qty.text = qty_text
	if _tag != null:
		_tag.text = tag_text
		_tag.add_theme_color_override("font_color", GOLD)


func clear() -> void:
	set_content("", "", "")
	set_faded(false)


func is_empty() -> bool:
	return item_id == ""


## Deixa o item meio apagado (ex.: sem dinheiro para comprar).
func set_faded(faded: bool) -> void:
	if _icon != null:
		_icon.modulate = Color(1.0, 1.0, 1.0, 0.45) if faded else Color(1.0, 1.0, 1.0, 1.0)


func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	_apply_style()


func _apply_style() -> void:
	var radius: int = int(round(16.0 * _px))
	var bw: int = maxi(2, int(round(4.0 * _px)))
	var base_bg := Color(0.0, 0.0, 0.0, 0.0)
	if _backdrop:
		base_bg = Color(0.14, 0.08, 0.05, 0.9)
	var normal_bg: Color = base_bg
	var border := Color(0.0, 0.0, 0.0, 0.0)
	var width: int = 0
	if _selected:
		normal_bg = Color(1.0, 0.86, 0.35, 0.16)
		border = GOLD
		width = bw
	add_theme_stylebox_override("normal", _box(normal_bg, border, width, radius))
	add_theme_stylebox_override("hover", _box(Color(1.0, 0.86, 0.35, 0.2), GOLD, bw, radius))
	add_theme_stylebox_override("pressed", _box(Color(1.0, 0.86, 0.35, 0.32), GOLD, bw, radius))
	add_theme_stylebox_override("disabled", _box(base_bg, Color(0.0, 0.0, 0.0, 0.0), 0, radius))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb