extends "res://scripts/farm/ui/art_panel.gd"

## LOJA DO FAZENDEIRO (abre por cima da fazenda).
## Usa a arte assets/ui/loja_painel.png como moldura. Abas, produtos, preços,
## quantidades e botões são criados por código e usam o catálogo do jogo
## (Inventory.ITEMS) e as moedas do jogador (Inventory.coins).
##
## Para criar categorias/produtos novos veja scripts/farm/shop_catalog.gd.
## API usada pela fazenda: open(), close(), visible e o sinal "closed".

const ShopSlot = preload("res://scripts/farm/ui/item_slot.gd")
const DetailView = preload("res://scripts/farm/ui/item_detail_view.gd")
const Layouts = preload("res://scripts/farm/ui/panel_layouts.gd")
const Catalog = preload("res://scripts/farm/shop_catalog.gd")

const GRID_SLOTS := 20
const TABS_PER_PAGE := 4

# Atalhos de quantidade (o último botão é sempre "máximo possível").
const QTY_CHIPS := [1, 5, 10]

var _mode: String = "buy"      # "buy" = comprar, "sell" = vender
var _cat_index: int = 0
var _tab_page: int = 0
var _prod_page: int = 0
var _selected_id: String = ""
var _qty: int = 1
var _msg_text: String = ""
var _msg_error: bool = false

var _title_l: Label = null
var _tab_btns: Array = []
var _tab_prev: Button = null
var _tab_next: Button = null
var _tab_page_l: Label = null
var _slots: Array = []
var _detail = null
var _price_l: Label = null
var _minus_b: Button = null
var _plus_b: Button = null
var _qty_l: Label = null
var _chip_btns: Array = []
var _total_l: Label = null
var _action_b: Button = null
var _buy_b: Button = null
var _sell_b: Button = null
var _prod_prev: Button = null
var _prod_next: Button = null
var _prod_page_l: Label = null
var _msg_l: Label = null
var _coin_l: Label = null


func _layout() -> Dictionary:
	return Layouts.SHOP


func _on_open() -> void:
	_mode = "buy"
	_cat_index = 0
	_tab_page = 0
	_prod_page = 0
	_selected_id = ""
	_qty = 1
	_msg_text = ""
	_msg_error = false


# ----------------------------------------------------------------------------
# Montagem da tela
# ----------------------------------------------------------------------------

func _build_content() -> void:
	var lay: Dictionary = _layout()
	_slots.clear()
	_tab_btns.clear()
	_chip_btns.clear()

	# --- Título (placa de madeira) ---
	_title_l = _make_label(_stage, "LOJA DO FAZENDEIRO", 36.0, COL_GOLD, lay["title"])

	_build_tabs(lay)
	_build_grid(lay)

	# --- Painel direito: produto (em cima) ---
	var top: Rect2 = lay["detail_top"]
	_detail = DetailView.new()
	_stage.add_child(_detail)
	_place(_detail, top)
	_detail.setup(_scale, true)

	_build_buy_controls(lay)
	_build_bar(lay)


func _build_tabs(lay: Dictionary) -> void:
	var xs: Array = lay["tab_xs"]
	var tab_y: float = float(lay["tab_y"])
	var tab_size: Vector2 = lay["tab_size"]
	for k in range(xs.size()):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		_stage.add_child(b)
		_place(b, Rect2(Vector2(float(xs[k]), tab_y), tab_size))
		b.pressed.connect(_on_tab_pressed.bind(k))
		_tab_btns.append(b)

	var pr: Rect2 = lay["tab_pager"]
	_tab_prev = _make_button(_stage, "<", Rect2(pr.position + Vector2(12.0, 4.0), Vector2(70.0, 56.0)), 34.0)
	_tab_prev.pressed.connect(_on_tab_page.bind(-1))
	_tab_page_l = _make_label(_stage, "", 28.0, COL_TEXT, Rect2(pr.position + Vector2(86.0, 4.0), Vector2(pr.size.x - 172.0, 56.0)))
	_tab_next = _make_button(_stage, ">", Rect2(pr.position + Vector2(pr.size.x - 82.0, 4.0), Vector2(70.0, 56.0)), 34.0)
	_tab_next.pressed.connect(_on_tab_page.bind(1))


func _build_grid(lay: Dictionary) -> void:
	var cols: int = int(lay["cols"])
	var origin: Vector2 = lay["grid_origin"]
	var slot_size: Vector2 = lay["slot_size"]
	var pitch: Vector2 = lay["slot_pitch"]
	for i in range(GRID_SLOTS):
		var col: int = i % cols
		var row: int = floori(float(i) / float(cols))
		var b = ShopSlot.new()
		_stage.add_child(b)
		b.setup(i, _scale, not _has_art, 22.0)
		_place(b, Rect2(origin + Vector2(pitch.x * float(col), pitch.y * float(row)), slot_size))
		b.pressed.connect(_on_slot_pressed.bind(i))
		_slots.append(b)


## Parte de baixo do painel direito: preço, quantidade, total e botão de ação.
func _build_buy_controls(lay: Dictionary) -> void:
	var area: Rect2 = lay["detail_bottom"]
	var x0: float = area.position.x + 18.0
	var w: float = area.size.x - 36.0
	var y0: float = area.position.y

	_price_l = _make_label(_stage, "", 30.0, COL_GOLD, Rect2(x0, y0 + 6.0, w, 40.0))

	# Linha  [ - ]  quantidade  [ + ]
	var cx: float = x0 + w * 0.5
	_minus_b = _make_button(_stage, "-", Rect2(cx - 158.0, y0 + 54.0, 76.0, 56.0), 36.0)
	_minus_b.pressed.connect(_on_qty_step.bind(-1))
	_qty_l = _make_label(_stage, "1", 38.0, COL_TEXT, Rect2(cx - 70.0, y0 + 54.0, 140.0, 56.0))
	_plus_b = _make_button(_stage, "+", Rect2(cx + 82.0, y0 + 54.0, 76.0, 56.0), 36.0)
	_plus_b.pressed.connect(_on_qty_step.bind(1))

	# Atalhos x1  x5  x10  MÁX
	var chip_w: float = (w - 3.0 * 9.0) / 4.0
	for i in range(4):
		var label: String = ""
		if i < QTY_CHIPS.size():
			label = "x%d" % int(QTY_CHIPS[i])
		var b := _make_button(_stage, label, Rect2(x0 + float(i) * (chip_w + 9.0), y0 + 118.0, chip_w, 48.0), 26.0)
		b.pressed.connect(_on_chip.bind(i))
		_chip_btns.append(b)

	_total_l = _make_label(_stage, "", 28.0, COL_TEXT, Rect2(x0, y0 + 174.0, w, 36.0))
	_action_b = _make_button(_stage, "COMPRAR", Rect2(x0, y0 + 216.0, w, 58.0), 32.0, "green")
	_action_b.pressed.connect(_on_action)


## Barra de madeira de baixo: comprar/vender, páginas, mensagem e moedas.
func _build_bar(lay: Dictionary) -> void:
	var bar: Rect2 = lay["bar"]
	var x0: float = bar.position.x + 20.0
	var y0: float = bar.position.y + 5.0
	var bh: float = bar.size.y - 10.0

	_buy_b = _make_button(_stage, "COMPRAR", Rect2(x0, y0, 190.0, bh), 27.0, "gold")
	_buy_b.pressed.connect(_set_mode.bind("buy"))
	_sell_b = _make_button(_stage, "VENDER", Rect2(x0 + 200.0, y0, 190.0, bh), 27.0, "wood")
	_sell_b.pressed.connect(_set_mode.bind("sell"))

	_prod_prev = _make_button(_stage, "<", Rect2(x0 + 412.0, y0, 50.0, bh), 28.0)
	_prod_prev.pressed.connect(_on_prod_page.bind(-1))
	_prod_page_l = _make_label(_stage, "", 24.0, COL_TEXT, Rect2(x0 + 464.0, y0, 62.0, bh))
	_prod_next = _make_button(_stage, ">", Rect2(x0 + 528.0, y0, 50.0, bh), 28.0)
	_prod_next.pressed.connect(_on_prod_page.bind(1))

	_msg_l = _make_label(_stage, "", 22.0, COL_GOLD, Rect2(x0 + 596.0, bar.position.y + 2.0, 410.0, bar.size.y - 4.0))
	_msg_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_l.clip_text = false

	_coin_l = _make_label(_stage, "", 30.0, COL_GOLD, Rect2(bar.position.x + bar.size.x - 270.0, bar.position.y + 2.0, 250.0, bar.size.y - 4.0), HORIZONTAL_ALIGNMENT_RIGHT)


# ----------------------------------------------------------------------------
# Dados da tela atual
# ----------------------------------------------------------------------------

func _current_cat_id() -> String:
	var cats: Array = Catalog.categories()
	if cats.is_empty():
		return Catalog.DEFAULT_CATEGORY
	_cat_index = clampi(_cat_index, 0, cats.size() - 1)
	return str(cats[_cat_index]["id"])


func _product_ids() -> Array[String]:
	if _mode == "buy":
		return Catalog.buy_list(_current_cat_id())
	return Catalog.sell_list(_current_cat_id())


func _page_count(total: int) -> int:
	return maxi(1, int(ceil(float(total) / float(GRID_SLOTS))))


func _tab_page_count() -> int:
	return maxi(1, int(ceil(float(Catalog.categories().size()) / float(TABS_PER_PAGE))))


## Quantidade máxima que dá para comprar (ou vender) do produto selecionado.
func _max_qty() -> int:
	if _selected_id == "" or not Inventory.ITEMS.has(_selected_id):
		return 0
	var def: Dictionary = Inventory.ITEMS[_selected_id]
	if _mode == "buy":
		var price: int = int(def.get("buy", 0))
		if price <= 0:
			return 0
		var by_coins: int = floori(float(Inventory.coins) / float(price))
		return maxi(0, mini(by_coins, Inventory.free_space_for(_selected_id)))
	return Inventory.count(_selected_id)


func _unit_price() -> int:
	if _selected_id == "" or not Inventory.ITEMS.has(_selected_id):
		return 0
	var key: String = "buy" if _mode == "buy" else "sell"
	return int(Inventory.ITEMS[_selected_id].get(key, 0))


# ----------------------------------------------------------------------------
# Atualização visual
# ----------------------------------------------------------------------------

func _refresh() -> void:
	if _stage == null:
		return
	var ids: Array[String] = _product_ids()
	var pages: int = _page_count(ids.size())
	_prod_page = clampi(_prod_page, 0, pages - 1)

	# Garante um produto selecionado (o primeiro da página) quando houver algum.
	if not ids.has(_selected_id):
		_selected_id = ""
		var first: int = _prod_page * GRID_SLOTS
		if first < ids.size():
			_selected_id = ids[first]
			_qty = 1

	_coin_l.text = "%s: %d" % [Inventory.CURRENCY_NAME, Inventory.coins]
	_refresh_tabs()
	_refresh_grid(ids, pages)
	_refresh_bar(pages)
	_refresh_detail(ids.size())
	_refresh_message()


func _tab_box(selected: bool) -> StyleBoxFlat:
	var fill := Color(0.94, 0.565, 0.024) if selected else Color(0.54, 0.235, 0.09)
	var border := Color(1.0, 0.82, 0.25) if selected else Color(0.8, 0.41, 0.2)
	var sb: StyleBoxFlat = _box(fill, border, 3.0, 18.0)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	return sb


func _refresh_tabs() -> void:
	var cats: Array = Catalog.categories()
	var tab_pages: int = _tab_page_count()
	_tab_page = clampi(_tab_page, 0, tab_pages - 1)
	for k in range(_tab_btns.size()):
		var b: Button = _tab_btns[k]
		var idx: int = _tab_page * TABS_PER_PAGE + k
		if idx >= cats.size():
			b.visible = false
			continue
		b.visible = true
		var selected: bool = (idx == _cat_index)
		b.text = str(cats[idx]["name"])
		var f: Font = Kit.font()
		if f != null:
			b.add_theme_font_override("font", f)
		b.add_theme_font_size_override("font_size", _fs(27.0))
		var txt := Color(0.25, 0.1, 0.02) if selected else COL_TEXT
		b.add_theme_color_override("font_color", txt)
		b.add_theme_color_override("font_hover_color", txt)
		b.add_theme_color_override("font_pressed_color", txt)
		b.add_theme_color_override("font_outline_color", Color(1.0, 0.9, 0.55, 0.0) if selected else Color(0.0, 0.0, 0.0, 0.85))
		b.add_theme_constant_override("outline_size", 0 if selected else maxi(2, int(round(3.0 * _scale))))
		b.add_theme_stylebox_override("normal", _tab_box(selected))
		b.add_theme_stylebox_override("hover", _tab_box(true if selected else false))
		b.add_theme_stylebox_override("pressed", _tab_box(true))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var multi: bool = tab_pages > 1
	_tab_prev.visible = multi
	_tab_next.visible = multi
	_tab_page_l.visible = multi
	_tab_page_l.text = "%d/%d" % [_tab_page + 1, tab_pages]
	_tab_prev.disabled = _tab_page <= 0
	_tab_next.disabled = _tab_page >= tab_pages - 1


func _refresh_grid(ids: Array[String], _pages: int) -> void:
	for i in range(_slots.size()):
		var slot = _slots[i]
		var idx: int = _prod_page * GRID_SLOTS + i
		if idx < ids.size():
			var id: String = ids[idx]
			var price_text: String = "%d %s" % [_price_for(id), Inventory.CURRENCY_SHORT]
			if _mode == "buy":
				slot.set_content(id, "", price_text)
				slot.set_faded(Inventory.coins < _price_for(id) or not Inventory.can_add(id, 1))
			else:
				slot.set_content(id, "x%d" % Inventory.count(id), price_text)
				slot.set_faded(false)
			slot.set_selected(id == _selected_id)
		else:
			slot.clear()
			slot.set_selected(false)


func _price_for(id: String) -> int:
	var key: String = "buy" if _mode == "buy" else "sell"
	return int(Inventory.ITEMS[id].get(key, 0))


func _refresh_bar(pages: int) -> void:
	_buy_b.add_theme_stylebox_override("normal", _mode_box(_mode == "buy"))
	_buy_b.add_theme_stylebox_override("hover", _mode_box(_mode == "buy"))
	_sell_b.add_theme_stylebox_override("normal", _mode_box(_mode == "sell"))
	_sell_b.add_theme_stylebox_override("hover", _mode_box(_mode == "sell"))
	var multi: bool = pages > 1
	_prod_prev.visible = multi
	_prod_next.visible = multi
	_prod_page_l.visible = multi
	_prod_page_l.text = "%d/%d" % [_prod_page + 1, pages]
	_prod_prev.disabled = _prod_page <= 0
	_prod_next.disabled = _prod_page >= pages - 1


func _mode_box(active: bool) -> StyleBoxFlat:
	var t: Dictionary = TONES["gold"] if active else TONES["wood"]
	return _box(t["bg"], t["border"], 3.0, 14.0)


func _refresh_detail(total_products: int) -> void:
	var has_item: bool = _selected_id != "" and Inventory.ITEMS.has(_selected_id)
	var buy_mode: bool = _mode == "buy"

	if not has_item:
		if buy_mode:
			_detail.show_empty("Sem produtos", "Esta categoria ainda não tem produtos à venda.")
		else:
			_detail.show_empty("Nada para vender", "Você não tem itens desta categoria para vender. Plante e colha para ganhar %s!" % Inventory.CURRENCY_NAME)
		_price_l.text = ""
		_qty_l.text = "-"
		_total_l.text = ""
		_total_l.add_theme_color_override("font_color", COL_TEXT)
		_action_b.text = "COMPRAR" if buy_mode else "VENDER"
		_set_controls_enabled(false, 0)
		return

	var id: String = _selected_id
	var cat_name: String = Catalog.category_name(Catalog.category_of(id))
	_detail.show_item(id, cat_name, "Na mochila: %d" % Inventory.count(id))

	var maxq: int = _max_qty()
	_qty = clampi(_qty, 1, maxi(1, maxq))
	var unit: int = _unit_price()

	if buy_mode:
		_price_l.text = "Preço: %d %s" % [unit, Inventory.CURRENCY_SHORT]
		_action_b.text = "COMPRAR"
	else:
		_price_l.text = "Vale: %d %s cada" % [unit, Inventory.CURRENCY_SHORT]
		_action_b.text = "VENDER"
	_qty_l.text = str(_qty)
	_set_controls_enabled(maxq > 0, maxq)

	if maxq > 0:
		_total_l.text = "Total: %d %s" % [unit * _qty, Inventory.CURRENCY_SHORT]
		_total_l.add_theme_color_override("font_color", COL_TEXT)
	else:
		_total_l.add_theme_color_override("font_color", COL_ERR)
		if buy_mode and Inventory.coins < unit:
			_total_l.text = "%s insuficientes" % Inventory.CURRENCY_NAME
		elif buy_mode:
			_total_l.text = "Mochila cheia!"
		else:
			_total_l.text = "Nada para vender"


func _set_controls_enabled(enabled: bool, maxq: int) -> void:
	_minus_b.disabled = not enabled or _qty <= 1
	_plus_b.disabled = not enabled or _qty >= maxq
	_action_b.disabled = not enabled
	for i in range(_chip_btns.size()):
		var b: Button = _chip_btns[i]
		b.disabled = not enabled
		if i < QTY_CHIPS.size():
			b.text = "x%d" % int(QTY_CHIPS[i])
		else:
			b.text = "MÁX" if _mode == "buy" else "TUDO"


func _refresh_message() -> void:
	_msg_l.text = _msg_text
	_msg_l.add_theme_color_override("font_color", COL_ERR if _msg_error else COL_GOLD)


func _show_msg(text: String, is_error: bool) -> void:
	_msg_text = text
	_msg_error = is_error
	if _stage != null:
		_refresh_message()


# ----------------------------------------------------------------------------
# Ações do jogador
# ----------------------------------------------------------------------------

func _set_mode(mode: String) -> void:
	if _mode == mode:
		return
	_mode = mode
	_prod_page = 0
	_selected_id = ""
	_qty = 1
	_show_msg("", false)
	_refresh()


func _on_tab_pressed(k: int) -> void:
	var idx: int = _tab_page * TABS_PER_PAGE + k
	if idx >= Catalog.categories().size():
		return
	_select_category(idx)


func _on_tab_page(step: int) -> void:
	_tab_page = clampi(_tab_page + step, 0, _tab_page_count() - 1)
	_select_category(_tab_page * TABS_PER_PAGE)


func _select_category(idx: int) -> void:
	_cat_index = idx
	_prod_page = 0
	_selected_id = ""
	_qty = 1
	_show_msg("", false)
	_refresh()


func _on_prod_page(step: int) -> void:
	_prod_page += step
	_selected_id = ""
	_qty = 1
	_refresh()


func _on_slot_pressed(i: int) -> void:
	var ids: Array[String] = _product_ids()
	var idx: int = _prod_page * GRID_SLOTS + i
	if idx >= ids.size():
		return
	if ids[idx] != _selected_id:
		_qty = 1
	_selected_id = ids[idx]
	_show_msg("", false)
	_refresh()


func _on_qty_step(step: int) -> void:
	_qty = clampi(_qty + step, 1, maxi(1, _max_qty()))
	_refresh()


func _on_chip(i: int) -> void:
	var maxq: int = _max_qty()
	if maxq <= 0:
		return
	if i < QTY_CHIPS.size():
		_qty = mini(int(QTY_CHIPS[i]), maxq)
	else:
		_qty = maxq
	_refresh()


func _on_action() -> void:
	if _selected_id == "":
		return
	var id: String = _selected_id
	var amount: int = _qty
	if _mode == "buy":
		var err: String = Inventory.buy_item(id, amount)
		if err == "":
			var cost: int = int(Inventory.ITEMS[id]["buy"]) * amount
			_show_msg("Comprou %d x %s por %d %s." % [amount, Inventory.item_name(id), cost, Inventory.CURRENCY_NAME], false)
		else:
			_show_msg(err, true)
	else:
		var earned: int = Inventory.sell_item(id, amount)
		if earned > 0:
			_show_msg("Vendeu %d x %s e ganhou %d %s." % [amount, Inventory.item_name(id), earned, Inventory.CURRENCY_NAME], false)
		else:
			_show_msg("Não foi possível vender.", true)
	_qty = 1
	_refresh()