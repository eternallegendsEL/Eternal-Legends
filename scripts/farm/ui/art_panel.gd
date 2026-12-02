extends Control

## BASE dos painéis que usam uma arte PNG como moldura (Mochila e Loja).
## Faz o trabalho comum: fundo escuro, encaixar a arte na tela, botão de
## fechar, atualizar quando o inventário muda e criar textos/botões.
##
## Telas filhas (mochila / loja) preenchem estas funções:
##   _layout()         -> devolve as medidas da arte (panel_layouts.gd)
##   _build_content()  -> cria espaços, textos e botões em cima da arte
##   _refresh()        -> atualiza tudo com os dados atuais do jogo
##   _on_open()        -> zera seleção etc. quando o painel abre
##
## Toda medida é escrita em "unidades da arte" e convertida por _place()/_fs().

const Kit = preload("res://scripts/farm/ui_kit.gd")
const CloseButton = preload("res://scripts/farm/ui/close_button.gd")

signal closed

const DIM_COLOR := Color(0.0, 0.0, 0.0, 0.62)
const FILL_W := 0.97
const FILL_H := 0.95

const COL_GOLD := Color(1.0, 0.86, 0.35)
const COL_TEXT := Color(0.97, 0.93, 0.82)
const COL_ERR := Color(1.0, 0.5, 0.42)

# Cores dos botões de madeira ("tom" = wood, green ou gold).
const TONES := {
	"wood": {
		"bg": Color(0.34, 0.16, 0.06),
		"hover": Color(0.44, 0.22, 0.08),
		"press": Color(0.54, 0.29, 0.1),
		"border": Color(0.88, 0.58, 0.15),
	},
	"green": {
		"bg": Color(0.27, 0.5, 0.14),
		"hover": Color(0.33, 0.6, 0.17),
		"press": Color(0.4, 0.7, 0.2),
		"border": Color(0.96, 0.86, 0.42),
	},
	"gold": {
		"bg": Color(0.78, 0.5, 0.08),
		"hover": Color(0.86, 0.57, 0.1),
		"press": Color(0.94, 0.65, 0.14),
		"border": Color(1.0, 0.9, 0.5),
	},
}

var _stage: Control = null
var _scale: float = 1.0
var _built_scale: float = -1.0
var _has_art: bool = false


# ----------------------------------------------------------------------------
# A PREENCHER NAS TELAS FILHAS
# ----------------------------------------------------------------------------

func _layout() -> Dictionary:
	return {}


func _build_content() -> void:
	pass


func _refresh() -> void:
	pass


func _on_open() -> void:
	pass


# ----------------------------------------------------------------------------
# Ciclo de vida
# ----------------------------------------------------------------------------

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)

	Inventory.changed.connect(_on_inventory_changed)


func open() -> void:
	_on_open()
	_ensure_built()
	visible = true
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close()


func _on_inventory_changed() -> void:
	if visible and _stage != null:
		_refresh()


# ----------------------------------------------------------------------------
# Montagem (só refaz se o tamanho da tela mudou)
# ----------------------------------------------------------------------------

func _ensure_built() -> void:
	var lay: Dictionary = _layout()
	var art_size: Vector2 = lay["size"]
	var vp: Vector2 = get_viewport_rect().size
	var s: float = minf(vp.x * FILL_W / art_size.x, vp.y * FILL_H / art_size.y)
	if _stage != null and absf(s - _built_scale) < 0.005:
		return
	_built_scale = s
	_scale = s

	if _stage != null:
		remove_child(_stage)
		_stage.queue_free()
		_stage = null

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_stage)
	_stage.size = art_size * s
	_stage.position = ((vp - _stage.size) * 0.5).round()

	var tex: Texture2D = null
	var art_path: String = str(lay.get("art", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		tex = load(art_path) as Texture2D
	_has_art = tex != null

	if _has_art:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(tr)
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		# Sem a imagem, usa um painel simples para o jogo continuar funcionando.
		var fallback := PanelContainer.new()
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fallback.add_theme_stylebox_override("panel", Kit.box(Kit.DARK, Kit.GOLD, 4, 18, 0.0))
		_stage.add_child(fallback)
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_content()
	_add_close_button()


func _add_close_button() -> void:
	var lay: Dictionary = _layout()
	if not lay.has("close_center"):
		return
	var c: Vector2 = lay["close_center"]
	var r: float = float(lay.get("close_radius", 50.0))
	var b := CloseButton.new()
	_stage.add_child(b)
	_place(b, Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0)))
	b.pressed.connect(close)


# ----------------------------------------------------------------------------
# Ajudantes de posição e criação de elementos
# ----------------------------------------------------------------------------

## Converte um tamanho de fonte em unidades da arte para pixels da tela.
func _fs(art_units: float) -> int:
	return maxi(8, int(round(art_units * _scale)))


## Posiciona um controle usando um retângulo em unidades da arte.
func _place(c: Control, r: Rect2) -> void:
	c.position = (r.position * _scale).round()
	c.size = (r.size * _scale).round()


func _make_label(parent: Control, text: String, font_art: float, color: Color, r: Rect2, h_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.style_label(l, _fs(font_art), color)
	l.add_theme_constant_override("outline_size", maxi(2, int(round(4.0 * _scale))))
	l.horizontal_alignment = h_align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	parent.add_child(l)
	_place(l, r)
	return l


func _box(bg: Color, border: Color, border_art: float, radius_art: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(maxi(1, int(round(border_art * _scale))))
	sb.set_corner_radius_all(int(round(radius_art * _scale)))
	sb.set_content_margin_all(2.0 * _scale)
	return sb


func _make_button(parent: Control, text: String, r: Rect2, font_art: float, tone: String = "wood") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	parent.add_child(b)
	_style_button(b, font_art, tone)
	_place(b, r)
	return b


func _style_button(b: Button, font_art: float, tone: String) -> void:
	var t: Dictionary = TONES.get(tone, TONES["wood"])
	var f: Font = Kit.font()
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", _fs(font_art))
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.55, 0.45))
	b.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	b.add_theme_constant_override("outline_size", maxi(2, int(round(3.0 * _scale))))
	b.add_theme_stylebox_override("normal", _box(t["bg"], t["border"], 3.0, 14.0))
	b.add_theme_stylebox_override("hover", _box(t["hover"], t["border"], 3.0, 14.0))
	b.add_theme_stylebox_override("pressed", _box(t["press"], t["border"], 4.0, 14.0))
	b.add_theme_stylebox_override("disabled", _box(Color(0.16, 0.11, 0.08, 0.9), Color(0.4, 0.32, 0.2), 3.0, 14.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())