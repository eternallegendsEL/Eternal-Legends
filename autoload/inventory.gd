extends Node

## Mochila e moeda do jogo (autoload "Inventory").
## Moeda do jogo: "Aurins" (símbolo Au). Para trocar o nome, mude CURRENCY_NAME.
## Salva em user://inventory_<uid>.cfg (um arquivo por jogador).

signal changed

const CURRENCY_NAME := "Aurins"
const CURRENCY_SHORT := "Au"
const MAX_SLOTS := 20
const STACK_MAX := 99
const START_COINS := 50
const START_ITEMS := {"seed_tomato": 3}
const SAVE_PATH := "user://inventory_%s.cfg"

# Catálogo de itens. "buy" = preço na loja (0 = não vende na loja), "sell" = quanto a loja paga.
# Para criar um item novo, basta adicionar uma entrada aqui.
# "category" define a aba da loja: seeds, fruits, vegetables, tools, materials ou other
# (veja as categorias em scripts/farm/shop_catalog.gd).
# "icon" escolhe o desenho: seed, tomato, cabbage, fruit, tool, material ou bag.
# Opcional: "texture": "res://caminho/da_imagem.png" usa uma imagem como ícone.
#
# MODELO PARA COPIAR (tire o # do começo de cada linha para ativar):
#	"hoe": {
#		"name": "Enxada",
#		"desc": "Ferramenta para preparar a terra.",
#		"category": "tools", "icon": "tool", "tint": Color(0.7, 0.7, 0.75), "buy": 40, "sell": 15
#	},
const ITEMS := {
	"seed_tomato": {
		"name": "Semente de Tomate",
		"desc": "Plante em um canteiro vazio. Cresce em 45 segundos e rende 3 tomates.",
		"category": "seeds", "icon": "seed", "tint": Color(0.86, 0.2, 0.15), "buy": 10, "sell": 4
	},
	"tomato": {
		"name": "Tomate",
		"desc": "Tomate fresco da sua horta. Venda na loja por Aurins.",
		"category": "vegetables", "icon": "tomato", "tint": Color(0.86, 0.2, 0.15), "buy": 0, "sell": 10
	},
	"seed_cabbage": {
		"name": "Semente de Repolho",
		"desc": "Plante em um canteiro vazio. Cresce em 20 segundos e rende 1 repolho.",
		"category": "seeds", "icon": "seed", "tint": Color(0.45, 0.75, 0.3), "buy": 5, "sell": 2
	},
	"cabbage": {
		"name": "Repolho",
		"desc": "Repolho crocante. Venda na loja por Aurins.",
		"category": "vegetables", "icon": "cabbage", "tint": Color(0.5, 0.78, 0.35), "buy": 0, "sell": 12
	}
}

var coins: int = 0
var stacks: Array = []   # lista de {"id": String, "qty": int}

var _uid: String = ""
var _loaded: bool = false


func load_for(uid: String) -> void:
	var key: String = uid
	if key == "":
		key = "local"
	if _loaded and key == _uid:
		return
	_uid = key
	_loaded = true
	coins = 0
	stacks = []
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH % _uid) == OK:
		coins = maxi(0, int(cfg.get_value("wallet", "coins", 0)))
		var raw: Variant = cfg.get_value("backpack", "stacks", [])
		if raw is Array:
			for entry in raw:
				if entry is Dictionary:
					var id: String = str(entry.get("id", ""))
					var qty: int = clampi(int(entry.get("qty", 0)), 0, STACK_MAX)
					if ITEMS.has(id) and qty > 0 and stacks.size() < MAX_SLOTS:
						stacks.append({"id": id, "qty": qty})
	else:
		coins = START_COINS
		for start_id in START_ITEMS.keys():
			add_item(str(start_id), int(START_ITEMS[start_id]))
		save()
	changed.emit()


func save() -> void:
	if not _loaded:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("wallet", "coins", coins)
	cfg.set_value("backpack", "stacks", stacks)
	cfg.save(SAVE_PATH % _uid)


func _commit() -> void:
	save()
	changed.emit()


# ----------------------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------------------

func item_name(item_id: String) -> String:
	if ITEMS.has(item_id):
		return str(ITEMS[item_id]["name"])
	return item_id


## Categoria do item (usada pelas abas da loja). Sem categoria = "other".
func item_category(item_id: String) -> String:
	if ITEMS.has(item_id):
		return str(ITEMS[item_id].get("category", "other"))
	return "other"


## Quantos espaços da mochila estão ocupados.
func used_slots() -> int:
	return stacks.size()


func count(item_id: String) -> int:
	var total: int = 0
	for s in stacks:
		if str(s["id"]) == item_id:
			total += int(s["qty"])
	return total


## Quantidade de cada item, somando todas as pilhas: {id: qtd}
func totals() -> Dictionary:
	var out: Dictionary = {}
	for s in stacks:
		var id: String = str(s["id"])
		out[id] = int(out.get(id, 0)) + int(s["qty"])
	return out


func free_space_for(item_id: String) -> int:
	var room: int = (MAX_SLOTS - stacks.size()) * STACK_MAX
	for s in stacks:
		if str(s["id"]) == item_id:
			room += STACK_MAX - int(s["qty"])
	return room


func can_add(item_id: String, amount: int = 1) -> bool:
	return ITEMS.has(item_id) and amount > 0 and free_space_for(item_id) >= amount


# ----------------------------------------------------------------------------
# Mochila
# ----------------------------------------------------------------------------

func add_item(item_id: String, amount: int = 1) -> bool:
	if not can_add(item_id, amount):
		return false
	var left: int = amount
	for s in stacks:
		if left <= 0:
			break
		if str(s["id"]) == item_id:
			var room: int = STACK_MAX - int(s["qty"])
			var put: int = mini(room, left)
			s["qty"] = int(s["qty"]) + put
			left -= put
	while left > 0:
		var put_new: int = mini(STACK_MAX, left)
		stacks.append({"id": item_id, "qty": put_new})
		left -= put_new
	_commit()
	return true


func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or count(item_id) < amount:
		return false
	var left: int = amount
	var i: int = stacks.size() - 1
	while i >= 0 and left > 0:
		var s: Dictionary = stacks[i]
		if str(s["id"]) == item_id:
			var take: int = mini(int(s["qty"]), left)
			s["qty"] = int(s["qty"]) - take
			left -= take
			if int(s["qty"]) <= 0:
				stacks.remove_at(i)
		i -= 1
	_commit()
	return true


# ----------------------------------------------------------------------------
# Moeda / loja
# ----------------------------------------------------------------------------

func add_coins(amount: int) -> void:
	coins += amount
	_commit()


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	_commit()
	return true


## Compra na loja. Retorna "" se deu certo, ou o texto do erro.
func buy_item(item_id: String, amount: int = 1) -> String:
	if not ITEMS.has(item_id):
		return "Item inexistente."
	var each: int = int(ITEMS[item_id]["buy"])
	if each <= 0:
		return "Este item não está à venda."
	if coins < each * amount:
		return "%s insuficientes." % CURRENCY_NAME
	if not can_add(item_id, amount):
		return "Mochila cheia!"
	coins -= each * amount
	add_item(item_id, amount)
	return ""


## Venda para a loja. Retorna quantos Aurins foram ganhos (0 se não vendeu).
func sell_item(item_id: String, amount: int = 1) -> int:
	if not ITEMS.has(item_id):
		return 0
	var each: int = int(ITEMS[item_id]["sell"])
	if each <= 0 or amount <= 0:
		return 0
	if not remove_item(item_id, amount):
		return 0
	coins += each * amount
	_commit()
	return each * amount