extends Control

## Painel da LOJA DO FAZENDEIRO: compra sementes e vende colheitas.
## Tudo é pago/recebido em Aurins (moeda do jogo) e vai direto para a mochila.

const Kit = preload("res://scripts/farm/ui_kit.gd")
const ItemIcon = preload("res://scripts/farm/item_icon.gd")

signal closed

# Itens que a loja vende (na ordem da vitrine).
const BUY_LIST := ["seed_tomato", "seed_cabbage"]

var _tab: String = "buy"
var _coin_label: Label
var _list: VBoxContainer
var _msg: Label
var _tab_buy: Button
var _tab_sell: Button


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Inventory.changed.connect(_on_changed)


func open() -> void:
	_tab = "buy"
	_msg.text = ""
	visible = true
	_rebuild()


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
		_rebuild()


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

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Kit.label("LOJA DO FAZENDEIRO", 46, Kit.GOLD_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_coin_label = Kit.label("", 38, Kit.GOLD_LIGHT)
	head.add_child(_coin_label)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	root.add_child(tabs)
	_tab_buy = Kit.make_button("COMPRAR", Vector2(300.0, 80.0), 34)
	_tab_buy.pressed.connect(_set_tab.bind("buy"))
	tabs.add_child(_tab_buy)
	_tab_sell = Kit.make_button("VENDER", Vector2(300.0, 80.0), 34)
	_tab_sell.pressed.connect(_set_tab.bind("sell"))
	tabs.add_child(_tab_sell)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1180.0, 440.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_list)

	_msg = Kit.label("", 28, Kit.GOLD_LIGHT)
	_msg.custom_minimum_size = Vector2(0.0, 40.0)
	root.add_child(_msg)

	var close_btn := Kit.make_button("FECHAR", Vector2(0.0, 80.0), 34)
	close_btn.pressed.connect(close)
	root.add_child(close_btn)


func _set_tab(tab: String) -> void:
	_tab = tab
	_msg.text = ""
	_rebuild()


func _style_tabs() -> void:
	for pair in [[_tab_buy, "buy"], [_tab_sell, "sell"]]:
		var b: Button = pair[0]
		if _tab == str(pair[1]):
			b.add_theme_stylebox_override("normal", Kit.box(Color(0.38, 0.24, 0.08, 0.97), Color(1.0, 0.88, 0.4), 6, 14))
			b.add_theme_stylebox_override("hover", Kit.box(Color(0.42, 0.27, 0.1, 1.0), Color(1.0, 0.92, 0.5), 6, 14))
		else:
			b.add_theme_stylebox_override("normal", Kit.box(Color(0.16, 0.10, 0.06, 0.95), Color(0.55, 0.43, 0.2), 3, 14))
			b.add_theme_stylebox_override("hover", Kit.box(Color(0.24, 0.15, 0.08, 0.97), Kit.GOLD_LIGHT, 3, 14))


func _rebuild() -> void:
	_coin_label.text = "%s: %d" % [Inventory.CURRENCY_NAME, Inventory.coins]
	_style_tabs()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _tab == "buy":
		_build_buy_rows()
	else:
		_build_sell_rows()


## Cria uma linha (ícone + nome/descrição + preço) e devolve o HBox para colocar os botões.
func _add_row(id: String, sub_text: String, price_text: String) -> HBoxContainer:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("panel", Kit.box(Color(0.06, 0.04, 0.03, 0.9), Color(0.5, 0.4, 0.2), 3, 14, 12.0))
	_list.add_child(row)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	row.add_child(hb)

	var ic := ItemIcon.new()
	ic.custom_minimum_size = Vector2(100.0, 100.0)
	hb.add_child(ic)
	ic.set_item(id)

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(tv)
	tv.add_child(Kit.label(Inventory.item_name(id), 34, Kit.GOLD_LIGHT))
	var sub := Kit.label(sub_text, 24, Color(0.92, 0.9, 0.85))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(400.0, 0.0)
	tv.add_child(sub)

	var pl := Kit.label(price_text, 30, Kit.GOLD_LIGHT)
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(pl)
	return hb


func _build_buy_rows() -> void:
	for id in BUY_LIST:
		var item_id: String = str(id)
		var def: Dictionary = Inventory.ITEMS[item_id]
		var price: int = int(def["buy"])
		var hb := _add_row(item_id, str(def["desc"]), "%d %s" % [price, Inventory.CURRENCY_SHORT])
		for amount in [1, 5]:
			var qty: int = int(amount)
			var b := Kit.make_button("COMPRAR %d" % qty, Vector2(230.0, 84.0), 28)
			b.disabled = Inventory.coins < price * qty or not Inventory.can_add(item_id, qty)
			b.pressed.connect(_on_buy.bind(item_id, qty))
			hb.add_child(b)


func _build_sell_rows() -> void:
	var totals: Dictionary = Inventory.totals()
	var shown: int = 0
	for id in totals.keys():
		var item_id: String = str(id)
		var each: int = int(Inventory.ITEMS[item_id]["sell"])
		if each <= 0:
			continue
		shown += 1
		var have: int = int(totals[item_id])
		var hb := _add_row(item_id, "Na mochila: %d" % have, "%d %s cada" % [each, Inventory.CURRENCY_SHORT])
		var b1 := Kit.make_button("VENDER 1", Vector2(230.0, 84.0), 28)
		b1.pressed.connect(_on_sell.bind(item_id, 1))
		hb.add_child(b1)
		var b2 := Kit.make_button("TUDO (+%d)" % (each * have), Vector2(260.0, 84.0), 28)
		b2.pressed.connect(_on_sell.bind(item_id, have))
		hb.add_child(b2)
	if shown == 0:
		var empty := Kit.label("Você não tem nada para vender. Plante e colha para ganhar %s!" % Inventory.CURRENCY_NAME, 30, Color(0.92, 0.9, 0.85))
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(1000.0, 0.0)
		_list.add_child(empty)


func _on_buy(item_id: String, amount: int) -> void:
	var err: String = Inventory.buy_item(item_id, amount)
	if err == "":
		var cost: int = int(Inventory.ITEMS[item_id]["buy"]) * amount
		_show_msg("Comprou %d x %s por %d %s." % [amount, Inventory.item_name(item_id), cost, Inventory.CURRENCY_NAME], false)
	else:
		_show_msg(err, true)


func _on_sell(item_id: String, amount: int) -> void:
	var earned: int = Inventory.sell_item(item_id, amount)
	if earned > 0:
		_show_msg("Vendeu %d x %s e ganhou %d %s." % [amount, Inventory.item_name(item_id), earned, Inventory.CURRENCY_NAME], false)
	else:
		_show_msg("Não foi possível vender.", true)


func _show_msg(text: String, is_error: bool) -> void:
	_msg.text = text
	var col: Color = Kit.ERROR_COLOR if is_error else Kit.GOLD_LIGHT
	_msg.add_theme_color_override("font_color", col)