extends RefCounted

## Estilo compartilhado dos painéis da fazenda (loja e mochila).
## Uso: const Kit = preload("res://scripts/farm/ui_kit.gd")

const FONT_PATH := "res://assets/fonts/MedievalSharp-Regular.ttf"
const GOLD := Color(0.85, 0.68, 0.25)
const GOLD_LIGHT := Color(1.0, 0.86, 0.35)
const PARCHMENT := Color(1.0, 0.93, 0.7)
const DARK := Color(0.1, 0.065, 0.04, 0.97)
const ERROR_COLOR := Color(1.0, 0.45, 0.4)


## Devolve a fonte medieval só se ela for REAL e tiver as letras (A, a, ç, ã).
## Se o arquivo estiver quebrado (ex.: página HTML salva como .ttf), devolve null
## e os textos usam a fonte padrão do Godot, que sempre aparece.
static func font() -> Font:
	if not ResourceLoader.exists(FONT_PATH):
		return null
	var loaded = load(FONT_PATH)
	if loaded is Font:
		var f: Font = loaded
		if f.has_char(65) and f.has_char(97) and f.has_char(0xE7) and f.has_char(0xE3):
			return f
	return null


static func box(bg: Color, border: Color, border_w: int, radius: int, margin: float = 14.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


static func style_label(lbl: Label, size: int, color: Color) -> void:
	var f: Font = font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("outline_size", 5)


static func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_label(l, size, color)
	return l


static func style_button(b: Button, font_size: int) -> void:
	var f: Font = font()
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", PARCHMENT)
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.42))
	b.add_theme_stylebox_override("normal", box(Color(0.16, 0.10, 0.06, 0.95), GOLD, 3, 14))
	b.add_theme_stylebox_override("hover", box(Color(0.24, 0.15, 0.08, 0.97), GOLD_LIGHT, 3, 14))
	b.add_theme_stylebox_override("pressed", box(Color(0.32, 0.2, 0.1, 1.0), Color(1.0, 0.9, 0.5), 4, 14))
	b.add_theme_stylebox_override("disabled", box(Color(0.1, 0.08, 0.07, 0.8), Color(0.35, 0.3, 0.2), 3, 14))


static func make_button(text: String, min_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, font_size)
	return b