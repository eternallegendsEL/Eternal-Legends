extends RefCounted

## CATÁLOGO DA LOJA: categorias (abas) e lista de produtos de cada uma.
## Os produtos vêm do catálogo do jogo (Inventory.ITEMS em autoload/inventory.gd).
##
## COMO ADICIONAR UMA CATEGORIA NOVA:
##   1) Acrescente uma linha em CATEGORIES abaixo (id sem acento, e o nome na aba).
##   2) Nos itens de Inventory.ITEMS, use esse id em "category".
##
## COMO ADICIONAR UM PRODUTO NOVO:
##   Crie o item em Inventory.ITEMS com "category" e "buy" maior que 0.
##   Ele aparece sozinho na aba certa (e na venda, se "sell" for maior que 0).

const CATEGORIES := [
	{"id": "seeds", "name": "Sementes"},
	{"id": "fruits", "name": "Frutas"},
	{"id": "vegetables", "name": "Vegetais"},
	{"id": "tools", "name": "Ferramentas"},
	{"id": "materials", "name": "Materiais"},
	{"id": "other", "name": "Outros itens"},
]

const DEFAULT_CATEGORY := "other"


static func categories() -> Array:
	return CATEGORIES


static func category_ids() -> Array[String]:
	var out: Array[String] = []
	for c in CATEGORIES:
		out.append(str(c["id"]))
	return out


static func category_name(cat_id: String) -> String:
	for c in CATEGORIES:
		if str(c["id"]) == cat_id:
			return str(c["name"])
	return "Outros itens"


## Categoria de um item (se o item tiver uma categoria que não existe na lista, vira "other").
static func category_of(item_id: String) -> String:
	var cat: String = Inventory.item_category(item_id)
	if category_ids().has(cat):
		return cat
	return DEFAULT_CATEGORY


## Produtos que a loja VENDE nesta categoria (itens com preço de compra maior que 0).
static func buy_list(cat_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in Inventory.ITEMS.keys():
		var item_id: String = str(id)
		if int(Inventory.ITEMS[item_id].get("buy", 0)) <= 0:
			continue
		if category_of(item_id) == cat_id:
			out.append(item_id)
	return out


## Itens da mochila que a loja COMPRA nesta categoria (itens com preço de venda maior que 0).
static func sell_list(cat_id: String) -> Array[String]:
	var out: Array[String] = []
	var totals: Dictionary = Inventory.totals()
	for id in Inventory.ITEMS.keys():
		var item_id: String = str(id)
		if not totals.has(item_id):
			continue
		if int(Inventory.ITEMS[item_id].get("sell", 0)) <= 0:
			continue
		if category_of(item_id) == cat_id:
			out.append(item_id)
	return out