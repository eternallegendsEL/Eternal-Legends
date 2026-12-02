extends "res://scripts/farm/ui/art_panel.gd"

## MOCHILA (abre por cima da fazenda).
## Usa a arte assets/ui/mochila_painel.png como moldura. Todo o resto
## (itens, textos, contador, botão de fechar) é criado por código.
## Lê o inventário do jogador direto do autoload "Inventory".
##
## API usada pela fazenda: open(), close(), visible e o sinal "closed".

const BackpackSlot = preload("res://scripts/farm/ui/item_slot.gd")
const DetailView = preload("res://scripts/farm/ui/item_detail_view.gd")
const Layouts = preload("res://scripts/farm/ui/panel_layouts.gd")
const Catalog = preload("res://scripts/farm/shop_catalog.gd")

# Quantos espaços a arte desenha (5 x 4). O limite real vem de Inventory.MAX_SLOTS.
const GRID_SLOTS := 20

var _slots: Array = []
var _detail = null
var _title_l: Label = null
var _space_l: Label = null
var _coin_l: Label = null
var _selected: int = -1


func _layout() -> Dictionary:
	return Layouts.BACKPACK


func _on_open() -> void:
	_selected = 0 if Inventory.stacks.size() > 0 else -1


func _build_content() -> void:
	var lay: Dictionary = _layout()
	_slots.clear()

	# --- Título (placa de couro) ---
	_title_l = _make_label(_stage, "MOCHILA", 46.0, COL_GOLD, lay["title"])

	# --- Grade de 20 espaços ---
	var cols: int = int(lay["cols"])
	var origin: Vector2 = lay["grid_origin"]
	var slot_size: Vector2 = lay["slot_size"]
	var pitch: Vector2 = lay["slot_pitch"]
	for i in range(GRID_SLOTS):
		var col: int = i % cols
		var row: int = floori(float(i) / float(cols))
		var b = BackpackSlot.new()
		_stage.add_child(b)
		b.setup(i, _scale, not _has_art, 0.0)
		_place(b, Rect2(origin + Vector2(pitch.x * float(col), pitch.y * float(row)), slot_size))
		b.pressed.connect(_on_slot_pressed.bind(i))
		_slots.append(b)

	# --- Painel de detalhes (lado direito) ---
	var dr: Rect2 = lay["detail"]
	var inner := Rect2(dr.position + Vector2(14.0, 14.0), dr.size - Vector2(28.0, 28.0))
	_detail = DetailView.new()
	_stage.add_child(_detail)
	_place(_detail, inner)
	_detail.setup(_scale, false)

	# --- Rodapé (tira de couro): espaços usados e moedas ---
	var f: Rect2 = lay["footer"]
	_space_l = _make_label(_stage, "", 24.0, COL_TEXT, Rect2(f.position + Vector2(24.0, 0.0), Vector2(f.size.x * 0.5, f.size.y)), HORIZONTAL_ALIGNMENT_LEFT)
	_coin_l = _make_label(_stage, "", 24.0, COL_GOLD, Rect2(f.position + Vector2(f.size.x * 0.5, 0.0), Vector2(f.size.x * 0.5 - 24.0, f.size.y)), HORIZONTAL_ALIGNMENT_RIGHT)


func _on_slot_pressed(i: int) -> void:
	if i < Inventory.stacks.size():
		_selected = i
	else:
		_selected = -1
	_refresh()


func _refresh() -> void:
	if _stage == null:
		return
	var used: int = Inventory.used_slots()
	_space_l.text = "Espaços: %d / %d" % [used, Inventory.MAX_SLOTS]
	var full: bool = used >= Inventory.MAX_SLOTS
	_space_l.add_theme_color_override("font_color", COL_ERR if full else COL_TEXT)
	_coin_l.text = "%s: %d" % [Inventory.CURRENCY_NAME, Inventory.coins]

	if _selected >= Inventory.stacks.size():
		_selected = Inventory.stacks.size() - 1

	for i in range(_slots.size()):
		var slot = _slots[i]
		if i < Inventory.stacks.size():
			var s: Dictionary = Inventory.stacks[i]
			slot.set_content(str(s["id"]), str(int(s["qty"])), "")
		else:
			slot.clear()
		slot.set_selected(i == _selected)
	_refresh_details()


func _refresh_details() -> void:
	if _selected >= 0 and _selected < Inventory.stacks.size():
		var s: Dictionary = Inventory.stacks[_selected]
		var id: String = str(s["id"])
		var def: Dictionary = Inventory.ITEMS[id]
		var sell: int = int(def.get("sell", 0))
		var foot: String = ""
		if sell > 0:
			foot = "Vale %d %s cada" % [sell, Inventory.CURRENCY_SHORT]
		_detail.show_item(id, Catalog.category_name(Catalog.category_of(id)), "Quantidade: %d" % int(s["qty"]), foot)
	else:
		_detail.show_empty("Nenhum item", "Toque em um item para ver os detalhes. Sementes, colheitas e outros itens ficam guardados aqui.")