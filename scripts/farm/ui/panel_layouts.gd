extends RefCounted

## MEDIDAS DAS ARTES (Mochila e Loja).
## Todos os números estão em "pixels da própria imagem PNG".
## O código escala tudo sozinho para caber na tela, então estes valores
## só mudam se você trocar a arte por outra com layout diferente.
##
## Uso: const Layouts = preload("res://scripts/farm/ui/panel_layouts.gd")
##      Layouts.BACKPACK / Layouts.SHOP

# ----------------------------------------------------------------------------
# MOCHILA  (assets/ui/mochila_painel.png)
# ----------------------------------------------------------------------------
const BACKPACK := {
	"art": "res://assets/ui/mochila_painel.png",
	"size": Vector2(1416.0, 858.0),
	# Grade de 5 colunas x 4 linhas = 20 espaços
	"cols": 5,
	"rows": 4,
	"grid_origin": Vector2(150.0, 190.0),
	"slot_size": Vector2(133.0, 128.0),
	"slot_pitch": Vector2(151.25, 144.5),
	# Painel de detalhes (lado direito)
	"detail": Rect2(919.0, 180.0, 353.0, 577.0),
	# Placa de couro do título (topo)
	"title": Rect2(471.0, 22.0, 480.0, 100.0),
	# Botão de fechar (círculo no canto superior direito)
	"close_center": Vector2(1271.0, 118.0),
	"close_radius": 62.0,
	# Tira de couro na parte de baixo (contador de espaços e moedas)
	"footer": Rect2(251.0, 782.0, 914.0, 40.0),
}

# ----------------------------------------------------------------------------
# LOJA  (assets/ui/loja_painel.png)
# ----------------------------------------------------------------------------
const SHOP := {
	"art": "res://assets/ui/loja_painel.png",
	"size": Vector2(1512.0, 987.0),
	# Grade de 5 colunas x 4 linhas = 20 produtos por página
	"cols": 5,
	"rows": 4,
	"grid_origin": Vector2(119.0, 312.0),
	"slot_size": Vector2(144.0, 121.0),
	"slot_pitch": Vector2(166.5, 138.33),
	# Painel direito: parte de cima (produto) e de baixo (compra)
	"detail_top": Rect2(971.0, 311.0, 424.0, 246.0),
	"detail_bottom": Rect2(963.0, 572.0, 440.0, 281.0),
	# Placa de madeira do título
	"title": Rect2(545.0, 24.0, 450.0, 78.0),
	# As 4 abas que existem na arte (posição X de cada uma)
	"tab_xs": [121.0, 368.0, 616.0, 861.0],
	"tab_y": 213.0,
	"tab_size": Vector2(237.0, 67.0),
	# Faixa de madeira à direita das abas (setas de página das categorias)
	"tab_pager": Rect2(1100.0, 214.0, 298.0, 64.0),
	# Barra de madeira de baixo (comprar/vender, mensagem e moedas)
	"bar": Rect2(125.0, 890.0, 1275.0, 66.0),
	# Botão de fechar (a arte da loja não tem um, então o código cria)
	"close_center": Vector2(1440.0, 258.0),
	"close_radius": 36.0,
}