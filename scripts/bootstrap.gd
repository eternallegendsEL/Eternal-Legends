extends Control
## Tela de carregamento (fazendinha).
## Baixa e valida os pacotes do jogo (client e farm) e depois abre o login.
## Usa só recursos que já vêm dentro do APK (imagem em res://assets/boot/ e fonte padrão da engine).

const BG_PATH := "res://assets/boot/farm_loading.png"
const BG_SIZE := Vector2(1672.0, 941.0)
const NEXT_SCENE := "res://scenes/login.tscn"

const FxScript := preload("res://scripts/ui/farm_loading_fx.gd")
const BarScript := preload("res://scripts/ui/wood_progress_bar.gd")

# Peso de cada pacote na barra (o pacote da fazenda é o maior).
const CLIENT_WEIGHT := 0.2
# Tempo mínimo de tela, para a arte aparecer mesmo quando tudo já está salvo no aparelho.
const MIN_SHOW_SECONDS := 2.4
const TIP_INTERVAL := 4.5

const TIPS := [
	"Toque no chão para andar pela fazenda.",
	"Toque num canteiro para plantar ou colher.",
	"Compre sementes e venda sua colheita na LOJA.",
	"A MOCHILA guarda suas sementes e colheitas.",
	"Os arquivos são baixados só uma vez e ficam salvos no aparelho."
]

const COL_GOLD := Color(1.0, 0.84, 0.32)
const COL_CREAM := Color(1.0, 0.96, 0.84)
const COL_SOFT := Color(0.96, 0.90, 0.74)
const COL_ERROR := Color(1.0, 0.78, 0.62)
const COL_OUTLINE := Color(0.22, 0.10, 0.03)

var _stage: Control
var _bar
var _percent: Label
var _status: Label
var _details: Label
var _tip: Label
var _cancel_button: Button
var _retry_button: Button

var _busy := false
var _cancelled := false
var _last_error := ""
var _current_pack := ""
var _step := 1
var _pack_base := 0.0
var _pack_weight := CLIENT_WEIGHT

var _target := 0.0
var _shown := 0.0
var _elapsed := 0.0
var _tip_index := 0


func _ready() -> void:
	_build_screen()

	if not ContentManager.download_progress.is_connected(_on_download_progress):
		ContentManager.download_progress.connect(_on_download_progress)

	if not ContentManager.download_finished.is_connected(_on_download_finished):
		ContentManager.download_finished.connect(_on_download_finished)

	_play_entrance()
	_start_initial_download()


func _exit_tree() -> void:
	if ContentManager.download_progress.is_connected(_on_download_progress):
		ContentManager.download_progress.disconnect(_on_download_progress)

	if ContentManager.download_finished.is_connected(_on_download_finished):
		ContentManager.download_finished.disconnect(_on_download_finished)


func _process(delta: float) -> void:
	_elapsed += delta

	# O progresso mostrado anda suave e nunca ultrapassa o tempo mínimo de tela.
	var goal := minf(_target, clampf(_elapsed / MIN_SHOW_SECONDS, 0.0, 1.0))
	var diff := goal - _shown
	if diff > 0.0:
		var step := maxf(diff * (1.0 - exp(-delta * 5.0)), minf(diff, delta * 0.35))
		_shown = minf(_shown + step, goal)

	if _bar != null:
		_bar.value = _shown
	if _percent != null:
		var pct := 100 if _shown >= 0.999 else int(_shown * 100.0)
		_percent.text = "%d%%" % pct


# ------------------------------------------------------------------ visual

func _build_screen() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	# Cor de segurança caso a imagem não carregue.
	var fallback := ColorRect.new()
	fallback.color = Color(0.36, 0.55, 0.22, 1.0)
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fallback)
	fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Palco: fundo + efeitos. Faz um zoom bem lento para dar vida à cena.
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.resized.connect(_update_stage_pivot)

	var bg := TextureRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(BG_PATH):
		bg.texture = load(BG_PATH) as Texture2D
	_stage.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var glow_fx = FxScript.new()
	glow_fx.set("layer_kind", "glow")
	glow_fx.set("bg_size", BG_SIZE)
	_stage.add_child(glow_fx)

	var leaves_fx = FxScript.new()
	leaves_fx.set("layer_kind", "leaves")
	leaves_fx.set("bg_size", BG_SIZE)
	_stage.add_child(leaves_fx)

	call_deferred("_update_stage_pivot")
	_start_slow_zoom()

	# Escurecido suave no topo e no rodapé para os textos ficarem legíveis.
	var shade_gradient := Gradient.new()
	shade_gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.55, 1.0])
	shade_gradient.colors = PackedColorArray([
		Color(0.05, 0.03, 0.0, 0.30),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.06, 0.03, 0.01, 0.86)
	])
	var shade_tex := GradientTexture2D.new()
	shade_tex.gradient = shade_gradient
	shade_tex.fill_from = Vector2(0.0, 0.0)
	shade_tex.fill_to = Vector2(0.0, 1.0)
	shade_tex.width = 8
	shade_tex.height = 256

	var shade := TextureRect.new()
	shade.texture = shade_tex
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_title()
	_build_bottom()


func _build_title() -> void:
	var box := VBoxContainer.new()
	box.name = "TitleBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	box.anchor_left = 0.1
	box.anchor_right = 0.9
	box.anchor_top = 0.0
	box.anchor_bottom = 0.0
	box.offset_left = 0.0
	box.offset_right = 0.0
	box.offset_top = 44.0
	box.offset_bottom = 270.0
	add_child(box)

	var title := Label.new()
	title.text = "ETERNAL LEGENDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(title, 112, COL_GOLD, 18, 0.6)
	box.add_child(title)

	var ribbon := PanelContainer.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ribbon_box := StyleBoxFlat.new()
	ribbon_box.bg_color = Color(0.70, 0.15, 0.10, 0.96)
	ribbon_box.border_color = Color(0.98, 0.80, 0.34)
	ribbon_box.set_border_width_all(4)
	ribbon_box.set_corner_radius_all(14)
	ribbon_box.content_margin_left = 44.0
	ribbon_box.content_margin_right = 44.0
	ribbon_box.content_margin_top = 4.0
	ribbon_box.content_margin_bottom = 6.0
	ribbon_box.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	ribbon_box.shadow_size = 6
	ribbon_box.shadow_offset = Vector2(0.0, 3.0)
	ribbon_box.anti_aliasing = true
	ribbon.add_theme_stylebox_override("panel", ribbon_box)
	box.add_child(ribbon)

	var ribbon_label := Label.new()
	ribbon_label.text = "FAZENDINHA"
	ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(ribbon_label, 40, COL_CREAM, 6, 0.0)
	ribbon.add_child(ribbon_label)


func _build_bottom() -> void:
	var box := VBoxContainer.new()
	box.name = "BottomBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 10)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -600.0
	box.offset_right = 600.0
	box.offset_top = -380.0
	box.offset_bottom = -40.0
	add_child(box)

	_status = Label.new()
	_status.text = "Preparando sua fazenda..."
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_status, 40, COL_CREAM, 8, 0.55)
	box.add_child(_status)

	_bar = BarScript.new()
	box.add_child(_bar)

	_percent = Label.new()
	_percent.text = "0%"
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_percent, 30, Color.WHITE, 7, 0.0)
	_bar.add_child(_percent)
	_percent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_percent.offset_top = 36.0

	_details = Label.new()
	_details.text = "Etapa 1 de 2"
	_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_details, 26, COL_SOFT, 5, 0.5)
	box.add_child(_details)

	_tip = Label.new()
	_tip.text = "Dica: " + str(TIPS[0])
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_tip, 28, COL_GOLD, 6, 0.5)
	box.add_child(_tip)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.custom_minimum_size = Vector2(0.0, 72.0)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)

	_cancel_button = _make_wood_button("Cancelar", Vector2(200.0, 64.0))
	_cancel_button.pressed.connect(_on_cancel_pressed)
	buttons.add_child(_cancel_button)

	_retry_button = _make_wood_button("Tentar novamente", Vector2(300.0, 64.0))
	_retry_button.visible = false
	_retry_button.pressed.connect(_start_initial_download)
	buttons.add_child(_retry_button)

	var tip_timer := Timer.new()
	tip_timer.wait_time = TIP_INTERVAL
	tip_timer.autostart = true
	tip_timer.timeout.connect(_rotate_tip)
	add_child(tip_timer)


func _style_label(label: Label, font_size: int, color: Color, outline: int, shadow: float) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", COL_OUTLINE)
	label.add_theme_constant_override("outline_size", outline)
	if shadow > 0.0:
		label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, shadow))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 4)


func _wood_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.anti_aliasing = true
	return sb


func _make_wood_button(caption: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", COL_CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.75, 0.68, 0.55, 0.6))
	b.add_theme_color_override("font_outline_color", COL_OUTLINE)
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_stylebox_override("normal", _wood_box(Color(0.42, 0.24, 0.09), Color(0.95, 0.76, 0.28)))
	b.add_theme_stylebox_override("hover", _wood_box(Color(0.52, 0.30, 0.11), Color(1.0, 0.86, 0.40)))
	b.add_theme_stylebox_override("pressed", _wood_box(Color(0.30, 0.17, 0.06), Color(1.0, 0.86, 0.40)))
	b.add_theme_stylebox_override("disabled", _wood_box(Color(0.25, 0.16, 0.08, 0.7), Color(0.5, 0.4, 0.2, 0.7)))
	return b


func _update_stage_pivot() -> void:
	if _stage != null:
		_stage.pivot_offset = _stage.size * 0.5


func _start_slow_zoom() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_stage, "scale", Vector2(1.07, 1.07), 16.0).from(Vector2.ONE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_stage, "scale", Vector2.ONE, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_entrance() -> void:
	modulate = Color(1, 1, 1, 0)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)

	var title_box := get_node_or_null("TitleBox") as Control
	if title_box != null:
		title_box.modulate = Color(1, 1, 1, 0)
		var t1 := create_tween()
		t1.tween_interval(0.25)
		t1.tween_property(title_box, "modulate:a", 1.0, 0.8)

	var bottom_box := get_node_or_null("BottomBox") as Control
	if bottom_box != null:
		bottom_box.modulate = Color(1, 1, 1, 0)
		var t2 := create_tween()
		t2.tween_interval(0.5)
		t2.tween_property(bottom_box, "modulate:a", 1.0, 0.8)


func _rotate_tip() -> void:
	if _tip == null:
		return
	_tip_index = (_tip_index + 1) % TIPS.size()
	var tw := create_tween()
	tw.tween_property(_tip, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _tip.text = "Dica: " + str(TIPS[_tip_index]))
	tw.tween_property(_tip, "modulate:a", 1.0, 0.3)


# ---------------------------------------------------------------- download

func _start_initial_download() -> void:
	if _busy:
		return

	_busy = true
	_cancelled = false
	_last_error = ""

	_cancel_button.visible = true
	_cancel_button.disabled = false
	_retry_button.visible = false
	_status.add_theme_color_override("font_color", COL_CREAM)
	_target = maxf(_target, 0.02)

	# PRIMEIRO: arquivos principais do jogo.
	_current_pack = "client"
	_step = 1
	_pack_base = 0.0
	_pack_weight = CLIENT_WEIGHT
	_status.text = "Preparando sua fazenda..."
	_details.text = "Etapa 1 de 2 • Verificando os arquivos"

	var client_ready: bool = await ContentManager.ensure_pack("client")

	if not client_ready:
		_finish_with_error()
		return

	if _cancelled:
		_finish_with_error("Download cancelado.")
		return

	_target = maxf(_target, CLIENT_WEIGHT)

	# SEGUNDO: personagem, casas, árvores, objetos e texturas da fazenda.
	_current_pack = "farm"
	_step = 2
	_pack_base = CLIENT_WEIGHT
	_pack_weight = 1.0 - CLIENT_WEIGHT
	_status.text = "Plantando o mundo da fazenda..."
	_details.text = "Etapa 2 de 2 • Verificando os arquivos"

	var farm_ready: bool = await ContentManager.ensure_pack("farm")

	if not farm_ready:
		_finish_with_error()
		return

	if _cancelled:
		_finish_with_error("Download cancelado.")
		return

	# Só libera o jogo depois que os dois pacotes estiverem prontos.
	_busy = false
	_current_pack = ""
	_target = 1.0

	_cancel_button.visible = false
	_retry_button.visible = false

	# Espera a barra encher até o fim.
	while is_inside_tree() and _shown < 0.999:
		await get_tree().process_frame

	if not is_inside_tree():
		return

	_status.text = "Tudo pronto! Bem-vindo à fazenda"
	_details.text = ""

	await get_tree().create_timer(0.7).timeout

	if is_inside_tree():
		UIManager.change_scene(NEXT_SCENE)


func _finish_with_error(custom_message: String = "") -> void:
	_busy = false
	_current_pack = ""

	_cancel_button.visible = false
	_retry_button.visible = true

	_status.text = "Não foi possível preparar o jogo"
	_status.add_theme_color_override("font_color", COL_ERROR)

	if not custom_message.is_empty():
		_details.text = custom_message
	elif not _last_error.is_empty():
		_details.text = _last_error
	else:
		_details.text = "Verifique sua internet e tente novamente."


func _on_download_progress(pack_id: String, downloaded: int, total: int) -> void:
	if pack_id != _current_pack:
		return

	var pack_name := "arquivos principais" if pack_id == "client" else "mundo da fazenda"
	var done_mb := float(downloaded) / 1048576.0

	if total > 0:
		var total_mb := float(total) / 1048576.0
		var fraction := clampf(float(downloaded) / float(total), 0.0, 1.0)
		_target = maxf(_target, _pack_base + _pack_weight * fraction)
		_details.text = "Etapa %d de 2 • Baixando %s: %.1f de %.1f MB" % [_step, pack_name, done_mb, total_mb]
	else:
		_details.text = "Etapa %d de 2 • Baixando %s: %.1f MB" % [_step, pack_name, done_mb]


func _on_download_finished(_pack_id: String, success: bool, message: String) -> void:
	if not success:
		_last_error = message


func _on_cancel_pressed() -> void:
	if not _busy:
		return

	_cancelled = true
	_cancel_button.disabled = true
	_status.text = "Cancelando download..."
	ContentManager.cancel_current_download()