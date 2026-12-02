extends Control

## Informações do item selecionado: imagem, nome, categoria, quantidade,
## descrição e uma linha de rodapé (ex.: preço). Tudo é texto/desenho de código.
##
## Uso:
##   var v := ItemDetailView.new()
##   parent.add_child(v)          # depois de definir position e size
##   v.setup(escala, horizontal)  # horizontal = true  -> ícone ao lado do nome
##                                # horizontal = false -> ícone grande em cima
##   v.show_item("tomato", "Vegetais", "Quantidade: 3", "Vale 10 Au cada")
##   v.show_empty("Nenhum item", "Toque em um item...")

const Kit = preload("res://scripts/farm/ui_kit.gd")
const ItemIcon = preload("res://scripts/farm/item_icon.gd")

const COL_NAME := Color(1.0, 0.86, 0.35)
const COL_CAT := Color(0.86, 0.76, 0.55)
const COL_QTY := Color(1.0, 0.95, 0.75)
const COL_DESC := Color(0.96, 0.92, 0.84)
const COL_FOOT := Color(1.0, 0.86, 0.35)

var _s: float = 1.0
var _icon = null
var _name_l: Label = null
var _cat_l: Label = null
var _qty_l: Label = null
var _desc_l: Label = null
var _foot_l: Label = null


func setup(px_scale: float, horizontal: bool) -> void:
	_s = px_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", int(round(6.0 * _s)))
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_icon = ItemIcon.new()

	if horizontal:
		var side: float = minf(size.y * 0.5, size.x * 0.32)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", int(round(12.0 * _s)))
		root.add_child(head)

		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(side, side)
		head.add_child(holder)
		holder.add_child(_icon)
		_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		var texts := VBoxContainer.new()
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texts.add_theme_constant_override("separation", int(round(2.0 * _s)))
		head.add_child(texts)
		_name_l = _label(texts, 32.0, COL_NAME, HORIZONTAL_ALIGNMENT_LEFT)
		_cat_l = _label(texts, 22.0, COL_CAT, HORIZONTAL_ALIGNMENT_LEFT)
		_qty_l = _label(texts, 26.0, COL_QTY, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var side2: float = minf(size.x * 0.52, size.y * 0.34)
		var holder2 := Control.new()
		holder2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder2.custom_minimum_size = Vector2(side2, side2)
		holder2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		root.add_child(holder2)
		holder2.add_child(_icon)
		_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		_name_l = _label(root, 34.0, COL_NAME, HORIZONTAL_ALIGNMENT_CENTER)
		_cat_l = _label(root, 22.0, COL_CAT, HORIZONTAL_ALIGNMENT_CENTER)
		_qty_l = _label(root, 28.0, COL_QTY, HORIZONTAL_ALIGNMENT_CENTER)

	var sep := ColorRect.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.color = Color(0.9, 0.62, 0.15, 0.55)
	sep.custom_minimum_size = Vector2(0.0, maxf(2.0, 2.0 * _s))
	root.add_child(sep)

	var desc_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	_desc_l = _label(root, 24.0, COL_DESC, desc_align)
	_desc_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_foot_l = _label(root, 26.0, COL_FOOT, HORIZONTAL_ALIGNMENT_CENTER)
	_foot_l.visible = false
	_cat_l.visible = false
	_qty_l.visible = false


func _label(parent: Control, font_art: float, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.style_label(l, maxi(8, int(round(font_art * _s))), color)
	l.add_theme_constant_override("outline_size", maxi(2, int(round(4.0 * _s))))
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(10.0, 0.0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


func _set_text(l: Label, text: String) -> void:
	l.text = text
	l.visible = text != ""


func show_item(id: String, cat_text: String, qty_text: String, foot_text: String = "") -> void:
	if _icon == null or not Inventory.ITEMS.has(id):
		show_empty("", "")
		return
	var def: Dictionary = Inventory.ITEMS[id]
	_icon.set_item(id)
	_name_l.text = str(def.get("name", id))
	_set_text(_cat_l, cat_text)
	_set_text(_qty_l, qty_text)
	_desc_l.text = str(def.get("desc", ""))
	_set_text(_foot_l, foot_text)


func show_empty(title: String, message: String) -> void:
	if _icon == null:
		return
	_icon.set_item("")
	_name_l.text = title
	_set_text(_cat_l, "")
	_set_text(_qty_l, "")
	_desc_l.text = message
	_set_text(_foot_l, "")