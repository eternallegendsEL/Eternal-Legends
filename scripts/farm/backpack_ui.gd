extends Control

## Painel da MOCHILA (abre por cima da fazenda).
## Mostra os itens guardados, quantidade, detalhes e o dinheiro (Aurins).

const Kit = preload("res://scripts/farm/ui_kit.gd")
const ItemIcon = preload("res://scripts/farm/item_icon.gd")

signal closed

const COLS := 5
const SLOT := 140.0

var _coin_label: Label
var _cap_label: Label
var _slot_btns: Array = []
var _slot_icons: Array = []
var _slot_qty: Array = []
var _selected: int = -1
var _big_icon = null
var _d_name: Label
var _d_desc: Label
var _d_price: Label


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Inventory.changed.connect(_on_changed)


func open() -> void:
	_selected = -1
	visible = true
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close()


func _on_changed() -> void:
	if visible:
		_refresh()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", Kit.box(Kit.DARK, Kit.GOLD, 4, 18, 22.0))
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	# --- Cabeçalho ---
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Kit.label("MOCHILA", 46, Kit.GOLD_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_coin_label = Kit.label("", 38, Kit.GOLD_LIGHT)
	head.add_child(_coin_label)

	# --- Corpo: grade de espaços + detalhes ---
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	root.add_child(body)

	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)

	for i in range(Inventory.MAX_SLOTS):
		var b := Button.new()
		b.custom_minimum_size = Vector2(SLOT, SLOT)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_slot_pressed.bind(i))
		grid.add_child(b)

		var ic := ItemIcon.new()
		b.add_child(ic)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)

		var ql := Label.new()
		ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ql.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		Kit.style_label(ql, 30, Color(1.0, 1.0, 1.0))
		b.add_child(ql)
		ql.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)

		_slot_btns.append(b)
		_slot_icons.append(ic)
		_slot_qty.append(ql)

	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(440.0, 0.0)
	side.add_theme_stylebox_override("panel", Kit.box(Color(0.06, 0.04, 0.03, 0.9), Color(0.5, 0.4, 0.2), 3, 14, 18.0))
	body.add_child(side)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side.add_child(sv)

	_big_icon = ItemIcon.new()
	_big_icon.custom_minimum_size = Vector2(170.0, 170.0)
	_big_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sv.add_child(_big_icon)

	_d_name = Kit.label("", 36, Kit.GOLD_LIGHT)
	_d_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(_d_name)

	_d_desc = Kit.label("", 26, Color(0.95, 0.92, 0.85))
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.custom_minimum_size = Vector2(400.0, 150.0)
	sv.add_child(_d_desc)

	_d_price = Kit.label("", 28, Kit.GOLD_LIGHT)
	sv.add_child(_d_price)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(spacer)

	_cap_label = Kit.label("", 26, Color(0.85, 0.85, 0.85))
	sv.add_child(_cap_label)

	var close_btn := Kit.make_button("FECHAR", Vector2(0.0, 80.0), 34)
	close_btn.pressed.connect(close)
	sv.add_child(close_btn)


func _on_slot_pressed(i: int) -> void:
	if i < Inventory.stacks.size():
		_selected = i
	else:
		_selected = -1
	_refresh()


func _style_slot(i: int) -> void:
	var b: Button = _slot_btns[i]
	var picked: bool = (i == _selected)
	var border: Color = Kit.GOLD_LIGHT if picked else Color(0.5, 0.4, 0.2)
	var width: int = 5 if picked else 3
	b.add_theme_stylebox_override("normal", Kit.box(Color(0.14, 0.09, 0.06, 0.95), border, width, 12, 6.0))
	b.add_theme_stylebox_override("hover", Kit.box(Color(0.22, 0.14, 0.08, 0.97), Kit.GOLD_LIGHT, width, 12, 6.0))
	b.add_theme_stylebox_override("pressed", Kit.box(Color(0.3, 0.19, 0.1, 1.0), Kit.GOLD_LIGHT, 5, 12, 6.0))


func _refresh() -> void:
	_coin_label.text = "%s: %d" % [Inventory.CURRENCY_NAME, Inventory.coins]
	_cap_label.text = "Espaços usados: %d / %d" % [Inventory.stacks.size(), Inventory.MAX_SLOTS]
	if _selected >= Inventory.stacks.size():
		_selected = -1
	for i in range(_slot_btns.size()):
		var icon = _slot_icons[i]
		var ql: Label = _slot_qty[i]
		if i < Inventory.stacks.size():
			var s: Dictionary = Inventory.stacks[i]
			icon.set_item(str(s["id"]))
			ql.text = str(int(s["qty"]))
		else:
			icon.set_item("")
			ql.text = ""
		_style_slot(i)
	_refresh_details()


func _refresh_details() -> void:
	if _selected >= 0 and _selected < Inventory.stacks.size():
		var s: Dictionary = Inventory.stacks[_selected]
		var id: String = str(s["id"])
		var def: Dictionary = Inventory.ITEMS[id]
		_big_icon.set_item(id)
		_d_name.text = "%s  x%d" % [str(def["name"]), int(s["qty"])]
		_d_desc.text = str(def["desc"])
		var sell: int = int(def["sell"])
		if sell > 0:
			_d_price.text = "Vale %d %s cada" % [sell, Inventory.CURRENCY_SHORT]
		else:
			_d_price.text = ""
	else:
		_big_icon.set_item("")
		_d_name.text = "Nenhum item"
		_d_desc.text = "Toque em um item para ver os detalhes. Sementes e colheitas ficam guardadas aqui."
		_d_price.text = ""