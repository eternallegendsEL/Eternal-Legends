extends RefCounted
## Fábrica de componentes visuais (molduras douradas, campos, botões, caixas de seleção)
## compartilhada pelas telas de Login e Cadastro. Tudo é construído por código.
##
## Fonte: usa res://assets/fonts/MedievalSharp-Regular.ttf quando o arquivo é uma fonte
## válida; caso contrário usa uma fonte serifada do sistema (SystemFont).

const Glyph := preload("res://scripts/ui/icon_glyph.gd")
const Ripple := preload("res://scripts/ui/touch_ripple.gd")
const Frame := preload("res://scripts/ui/gold_frame.gd")

const FONT_PATH := "res://assets/fonts/MedievalSharp-Regular.ttf"

const GOLD := Color(0.96, 0.74, 0.28, 1.0)
const GOLD_LIGHT := Color(1.0, 0.91, 0.62, 1.0)
const GOLD_DARK := Color(0.42, 0.25, 0.06, 1.0)
const PANEL_BG := Color(0.035, 0.045, 0.085, 0.94)
const FIELD_BG := Color(0.02, 0.03, 0.06, 0.92)
const TEXT := Color(0.96, 0.94, 0.88, 1.0)
const TEXT_DIM := Color(0.66, 0.68, 0.76, 1.0)
const ERROR := Color(1.0, 0.42, 0.38, 1.0)
const OK := Color(0.55, 1.0, 0.72, 1.0)

enum BtnKind { PRIMARY, SECONDARY, ACCENT }

static var _font: Font
static var _font_tried := false
static var _check_on: ImageTexture
static var _check_off: ImageTexture


# ------------------------------------------------------------------ utilidades

static func get_font() -> Font:
	if _font != null:
		return _font
	if _font_tried:
		return null
	_font_tried = true

	# 1) MedievalSharp, mas só se a fonte realmente tiver glifos (o arquivo do
	#    projeto pode ser uma página HTML importada como fonte vazia).
	if ResourceLoader.exists(FONT_PATH):
		var loaded = load(FONT_PATH)
		if loaded is FontFile and _font_is_usable(loaded):
			_font = loaded
			return _font

	# 2) Fonte serifada do sistema, também validada.
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray([
		"Cinzel", "Trajan Pro", "Palatino Linotype", "Georgia",
		"Noto Serif", "Times New Roman", "serif"
	])
	system_font.font_weight = 700
	if _font_is_usable(system_font):
		_font = system_font
		return _font

	# 3) Sem fonte válida: retorna null e os componentes usam a fonte padrão do tema.
	return null


static func _font_is_usable(f: Font) -> bool:
	return f.has_char(65) and f.has_char(97) and f.has_char(0xE7) and f.has_char(0xE3)


## Cria um ícone vetorial (icon_glyph.gd) já configurado.
static func glyph(glyph_kind: int, glyph_color: Color = Color(0.95, 0.9, 0.78, 1.0), glyph_size: float = 44.0) -> Control:
	var g: Control = Glyph.new()
	g.set("kind", glyph_kind)
	g.set("color", glyph_color)
	g.custom_minimum_size = Vector2(glyph_size, glyph_size)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


static func full_rect(c: Control) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0


static func place_left_center(c: Control, x: float, w: float, h: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 0.0
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = x
	c.offset_right = x + w
	c.offset_top = -h * 0.5
	c.offset_bottom = h * 0.5


static func place_center(c: Control, w: float, h: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5
	c.offset_top = -h * 0.5
	c.offset_bottom = h * 0.5


static func box(bg: Color, border: Color, border_w: int, radius: int, shadow: Color = Color(0, 0, 0, 0), shadow_size: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = shadow
	sb.shadow_size = shadow_size
	sb.anti_aliasing = true
	return sb


# ---------------------------------------------------------------------- textos

static func make_label(text: String, font_size: int, color: Color = TEXT, medieval: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if medieval:
		var f := get_font()
		if f != null:
			label.add_theme_font_override("font", f)
	return label


static func style_title(label: Label, outline: int = 8) -> void:
	label.add_theme_color_override("font_outline_color", Color(0.20, 0.09, 0.02, 1.0))
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 5)


# ---------------------------------------------------------------------- moldura

static func make_frame_panel(show_gem: bool = true) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", box(PANEL_BG, GOLD, 4, 22, Color(0.95, 0.65, 0.2, 0.26), 22))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var fx: Control = Frame.new()
	fx.set("show_top_gem", show_gem)
	panel.add_child(fx)
	return panel


static func style_scroll(sc: ScrollContainer) -> void:
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	var bar := sc.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10, 0)
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for style_name in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(style_name, box(Color(GOLD.r, GOLD.g, GOLD.b, 0.5), Color(0, 0, 0, 0), 0, 5))


static func make_divider(text: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.add_child(_line())
	if text.is_empty():
		row.add_child(glyph(Glyph.Kind.DIAMOND, GOLD, 24.0))
	else:
		row.add_child(make_label(text, 28, GOLD_LIGHT, true))
	row.add_child(_line())
	return row


static func _line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


# ---------------------------------------------------------------------- campos

static func make_line_edit(placeholder: String, glyph_kind: int, height: float = 92.0) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0, height)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.add_theme_font_size_override("font_size", 32)
	le.add_theme_color_override("font_color", TEXT)
	le.add_theme_color_override("font_placeholder_color", TEXT_DIM)
	le.add_theme_color_override("font_uneditable_color", TEXT_DIM)
	le.add_theme_color_override("caret_color", GOLD)
	le.add_theme_color_override("selection_color", Color(GOLD.r, GOLD.g, GOLD.b, 0.35))
	le.caret_blink = true
	le.set_meta("has_error", false)
	le.set_meta("right_margin", 24.0)
	_apply_field_styles(le, false)

	var icon := glyph(glyph_kind, GOLD_LIGHT, 44.0)
	le.add_child(icon)
	place_left_center(icon, 26.0, 44.0, 44.0)

	le.text_changed.connect(func(_new_text: String) -> void:
		set_field_error(le, false)
	)
	return le


static func _apply_field_styles(le: LineEdit, error: bool) -> void:
	var right_margin: float = float(le.get_meta("right_margin", 24.0))
	var border: Color = ERROR if error else Color(GOLD.r, GOLD.g, GOLD.b, 0.55)
	var focus_border: Color = ERROR if error else GOLD_LIGHT

	var normal := box(FIELD_BG, border, 2, 16)
	var focus := box(Color(0.03, 0.045, 0.09, 0.97), focus_border, 3, 16, Color(GOLD.r, GOLD.g, GOLD.b, 0.32), 10)
	var read_only := box(Color(0.04, 0.045, 0.07, 0.6), Color(0.4, 0.4, 0.46, 0.4), 2, 16)

	for sb in [normal, focus, read_only]:
		sb.content_margin_left = 88.0
		sb.content_margin_right = right_margin
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 10.0

	le.add_theme_stylebox_override("normal", normal)
	le.add_theme_stylebox_override("focus", focus)
	le.add_theme_stylebox_override("read_only", read_only)


static func set_field_error(le: LineEdit, on: bool) -> void:
	if bool(le.get_meta("has_error", false)) == on:
		return
	le.set_meta("has_error", on)
	_apply_field_styles(le, on)


static func add_eye_toggle(le: LineEdit) -> Button:
	var eye := Button.new()
	eye.flat = true
	eye.focus_mode = Control.FOCUS_NONE
	eye.tooltip_text = "Mostrar/ocultar senha"
	le.add_child(eye)
	eye.anchor_left = 1.0
	eye.anchor_right = 1.0
	eye.anchor_top = 0.0
	eye.anchor_bottom = 1.0
	eye.offset_left = -92.0
	eye.offset_right = 0.0
	eye.offset_top = 0.0
	eye.offset_bottom = 0.0

	var eye_icon := glyph(Glyph.Kind.EYE_OFF, GOLD_LIGHT, 44.0)
	eye.add_child(eye_icon)
	place_center(eye_icon, 44.0, 44.0)
	eye.set_meta("glyph", eye_icon)

	le.set_meta("right_margin", 100.0)
	_apply_field_styles(le, bool(le.get_meta("has_error", false)))

	eye.button_down.connect(func() -> void:
		eye_icon.modulate = Color(1.4, 1.3, 1.0, 1.0)
	)
	eye.button_up.connect(func() -> void:
		eye_icon.modulate = Color(1, 1, 1, 1)
	)
	return eye


## texto visível -> ícone de olho aberto; oculto -> olho riscado.
static func set_eye_state(eye: Button, text_visible: bool) -> void:
	var icon = eye.get_meta("glyph", null)
	if icon != null:
		icon.kind = Glyph.Kind.EYE if text_visible else Glyph.Kind.EYE_OFF


# --------------------------------------------------------------------- botões

static func make_button(text: String, kind: int = BtnKind.SECONDARY, height: float = 100.0, font_size: int = 34) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	var f := get_font()
	if f != null:
		b.add_theme_font_override("font", f)

	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var text_color := GOLD_LIGHT

	if kind == BtnKind.PRIMARY:
		normal = box(Color(0.60, 0.06, 0.08, 1.0), GOLD, 4, 20, Color(0.95, 0.15, 0.10, 0.38), 14)
		hover = box(Color(0.74, 0.09, 0.10, 1.0), GOLD_LIGHT, 4, 20, Color(1.0, 0.25, 0.15, 0.50), 18)
		pressed = box(Color(0.40, 0.03, 0.05, 1.0), GOLD_LIGHT, 4, 20, Color(1.0, 0.2, 0.1, 0.25), 6)
		text_color = Color(1.0, 0.91, 0.62, 1.0)
		b.add_theme_color_override("font_outline_color", Color(0.25, 0.02, 0.02, 1.0))
		b.add_theme_constant_override("outline_size", 5)
	elif kind == BtnKind.ACCENT:
		normal = box(Color(0.05, 0.22, 0.48, 1.0), Color(0.5, 0.82, 1.0, 1.0), 3, 20, Color(0.2, 0.55, 1.0, 0.40), 12)
		hover = box(Color(0.08, 0.30, 0.62, 1.0), Color(0.75, 0.92, 1.0, 1.0), 3, 20, Color(0.3, 0.65, 1.0, 0.55), 16)
		pressed = box(Color(0.03, 0.14, 0.32, 1.0), Color(0.75, 0.92, 1.0, 1.0), 3, 20, Color(0.2, 0.55, 1.0, 0.25), 6)
		text_color = Color(0.93, 0.97, 1.0, 1.0)
	else:
		normal = box(Color(0.03, 0.05, 0.10, 0.96), Color(GOLD.r, GOLD.g, GOLD.b, 0.85), 3, 20, Color(0, 0, 0, 0.40), 8)
		hover = box(Color(0.06, 0.09, 0.17, 0.98), GOLD_LIGHT, 3, 20, Color(GOLD.r, GOLD.g, GOLD.b, 0.30), 12)
		pressed = box(Color(0.02, 0.03, 0.07, 1.0), GOLD_LIGHT, 3, 20, Color(GOLD.r, GOLD.g, GOLD.b, 0.20), 4)

	var disabled := box(Color(0.12, 0.12, 0.15, 0.9), Color(0.4, 0.4, 0.45, 0.6), 3, 20)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.95, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.8, 1.0))
	b.add_theme_color_override("font_focus_color", text_color)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.6, 1.0))

	attach_press_fx(b)
	return b


static func make_link_button(text: String, color: Color = GOLD, font_size: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_focus_color", color)
	b.add_theme_color_override("font_hover_color", GOLD_LIGHT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.55, 1.0))

	var normal := _underline_box(Color(color.r, color.g, color.b, 0.7))
	var hover := _underline_box(GOLD_LIGHT)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", _underline_box(Color(0.4, 0.4, 0.45, 0.4)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	attach_press_fx(b)
	return b


static func _underline_box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = c
	sb.border_width_bottom = 2
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 10.0
	return sb


## Efeito ao tocar: encolhe levemente, ilumina e solta uma onda dourada no ponto do toque.
static func attach_press_fx(b: BaseButton) -> void:
	var host := Control.new()
	host.name = "RippleHost"
	host.clip_contents = true
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(host)
	full_rect(host)

	b.resized.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
	)
	b.button_down.connect(func() -> void:
		_press_tween(b, 0.965, Color(1.15, 1.1, 1.0, 1.0))
	)
	b.button_up.connect(func() -> void:
		_press_tween(b, 1.0, Color(1.0, 1.0, 1.0, 1.0))
	)
	b.gui_input.connect(func(event: InputEvent) -> void:
		_spawn_ripple(b, event)
	)


static func _press_tween(b: Control, target_scale: float, tint: Color) -> void:
	if not is_instance_valid(b):
		return
	var old = b.get_meta("fx_tween", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "scale", Vector2(target_scale, target_scale), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "modulate", tint, 0.09)
	b.set_meta("fx_tween", tw)


static func _spawn_ripple(b: Control, event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var host := b.get_node_or_null("RippleHost") as Control
	if host == null:
		return
	var ripple: Control = Ripple.new()
	ripple.set("origin", mb.position)
	host.add_child(ripple)


# ------------------------------------------------------------- caixa de seleção

static func make_checkbox(text: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.custom_minimum_size = Vector2(0, 72)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.focus_mode = Control.FOCUS_ALL
	c.add_theme_font_size_override("font_size", 28)
	c.add_theme_constant_override("h_separation", 18)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(color_name, TEXT)
	c.add_theme_icon_override("checked", _check_texture(true))
	c.add_theme_icon_override("unchecked", _check_texture(false))
	for style_name in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		c.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	return c


static func _check_texture(checked: bool) -> ImageTexture:
	if checked and _check_on != null:
		return _check_on
	if not checked and _check_off != null:
		return _check_off

	var n := 52
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var half := Vector2(n, n) * 0.5
	var radius := 11.0
	var fill: Color = Color(0.12, 0.46, 0.95, 1.0) if checked else Color(0.02, 0.03, 0.07, 0.95)
	var a1 := Vector2(14.0, 27.0)
	var a2 := Vector2(22.0, 36.0)
	var a3 := Vector2(39.0, 15.0)

	for y in range(n):
		for x in range(n):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var q: Vector2 = (p - half).abs() - (half - Vector2(radius, radius))
			var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
			var coverage: float = clampf(0.5 - d, 0.0, 1.0)
			var col: Color = GOLD if d > -3.5 else fill
			if checked and d <= -3.5:
				var dist: float = minf(_seg_dist(p, a1, a2), _seg_dist(p, a2, a3))
				if dist <= 2.8:
					col = Color.WHITE
			col.a *= coverage
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	if checked:
		_check_on = tex
	else:
		_check_off = tex
	return tex


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)