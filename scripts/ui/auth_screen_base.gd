extends Control
## Base compartilhada das telas de Login e Cadastro.
##
## Fornece: cenário animado (fundo real + efeitos leves), painel com moldura dourada,
## rolagem + teclado virtual, aviso (toast), overlay de carregamento e transição de saída.
## NÃO contém lógica de autenticação: ela continua toda no AuthManager.

const UI := preload("res://scripts/ui/medieval_ui.gd")
const Glyph := preload("res://scripts/ui/icon_glyph.gd")
const SceneryFX := preload("res://scripts/ui/scenery_fx.gd")
const Avoider := preload("res://scripts/ui/keyboard_avoider.gd")

## Arte opcional com os personagens (PNG com fundo transparente). Se o arquivo não
## existir, a tela simplesmente não mostra os personagens.
const HERO_ART_PATH := "res://assets/ui/login_heroes.png"

var is_busy := false

var scene_layer: Control
var panel: Panel
var scroll: ScrollContainer
var form_root: VBoxContainer
var avoider: Node

var _toast: PanelContainer
var _toast_label: Label
var _toast_style: StyleBoxFlat
var _toast_tween: Tween

var _busy_overlay: ColorRect
var _busy_text: Label
var _busy_spinner: Control
var _spin_tween: Tween
var _watchdog: Timer

var _leaving := false

# Estado levado de uma tela para a outra na troca contínua (zoom do cenário).
static var _carry_scale := 1.04
static var _carry_active := false


# ------------------------------------------------------------------- cenário

func _setup_backdrop() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	scene_layer = get_node_or_null("SceneLayer") as Control
	if scene_layer == null:
		push_error("SceneLayer não encontrado na cena: confira login.tscn / register.tscn")
		return

	scene_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in scene_layer.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	var glow: Control = SceneryFX.new()
	glow.set("layer_kind", "glow")
	scene_layer.add_child(glow)

	var dragon: Control = SceneryFX.new()
	dragon.set("layer_kind", "dragon")
	scene_layer.add_child(dragon)

	# Respiração lenta da câmera (zoom suave). Na troca contínua continua de onde a
	# tela anterior parou, e os efeitos do cenário entram com fade para não "pular".
	scene_layer.resized.connect(func() -> void:
		scene_layer.pivot_offset = scene_layer.size * 0.5
	)
	var start: float = clampf(_carry_scale, 1.04, 1.075)
	scene_layer.scale = Vector2(start, start)
	if _carry_active:
		for fx in [glow, dragon]:
			fx.modulate.a = 0.0
			create_tween().tween_property(fx, "modulate:a", 1.0, 0.7)
	_carry_active = false

	var first := create_tween()
	first.tween_property(scene_layer, "scale", Vector2(1.075, 1.075), maxf(14.0 * (1.075 - start) / 0.035, 0.05)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	first.tween_callback(_start_breathe_loop)


func _start_breathe_loop() -> void:
	var loop := create_tween().set_loops()
	loop.tween_property(scene_layer, "scale", Vector2(1.04, 1.04), 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	loop.tween_property(scene_layer, "scale", Vector2(1.075, 1.075), 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _add_hero_art() -> void:
	if not ResourceLoader.exists(HERO_ART_PATH):
		return
	var tex := load(HERO_ART_PATH) as Texture2D
	if tex == null:
		return
	var art := TextureRect.new()
	art.name = "HeroArt"
	art.texture = tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.anchor_left = 0.0
	art.anchor_right = 0.55
	art.anchor_top = 0.18
	art.anchor_bottom = 1.0
	art.offset_left = 0.0
	art.offset_right = 0.0
	art.offset_top = 0.0
	art.offset_bottom = 0.0

	var float_tween := create_tween().set_loops()
	float_tween.tween_property(art, "offset_top", -8.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	float_tween.tween_property(art, "offset_top", 8.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _add_version_label() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var label := UI.make_label("v" + version, 22, Color(1, 1, 1, 0.5))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.anchor_left = 1.0
	label.anchor_right = 1.0
	label.anchor_top = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = -140.0
	label.offset_right = -20.0
	label.offset_top = -44.0
	label.offset_bottom = -10.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


# --------------------------------------------------------------- painel/form

## Cria o painel com moldura dourada, rolagem e proteção do teclado.
## Retorna o VBox onde os campos devem ser adicionados.
func _build_framed_form(a_left: float, a_top: float, a_right: float, a_bottom: float, separation: int) -> VBoxContainer:
	panel = UI.make_frame_panel()
	panel.name = "FramePanel"
	add_child(panel)
	panel.anchor_left = a_left
	panel.anchor_top = a_top
	panel.anchor_right = a_right
	panel.anchor_bottom = a_bottom
	panel.offset_left = 0.0
	panel.offset_top = 0.0
	panel.offset_right = 0.0
	panel.offset_bottom = 0.0

	var margin := MarginContainer.new()
	panel.add_child(margin)
	UI.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 24)

	scroll = ScrollContainer.new()
	margin.add_child(scroll)
	UI.style_scroll(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	var form := VBoxContainer.new()
	form.name = "Form"
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	form.add_theme_constant_override("separation", separation)
	body.add_child(form)
	form_root = form

	avoider = Avoider.new()
	add_child(avoider)
	avoider.call("setup", panel, scroll)
	return form


func _watch_fields(fields: Array) -> void:
	for f in fields:
		avoider.call("watch", f)


# ----------------------------------------------------------------- animações

func _slide_in(target: Control, dx: float, delay: float = 0.1) -> void:
	target.modulate.a = 0.0
	var left: float = target.offset_left
	var right: float = target.offset_right
	target.offset_left = left + dx
	target.offset_right = right + dx
	var tw := create_tween().set_parallel(true)
	tw.tween_property(target, "modulate:a", 1.0, 0.45).set_delay(delay)
	tw.tween_property(target, "offset_left", left, 0.55).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "offset_right", right, 0.55).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _stagger(container: Control, start_delay: float = 0.35) -> void:
	var i := 0
	for child in container.get_children():
		if child is Control:
			var c := child as Control
			c.modulate.a = 0.0
			var tw := create_tween()
			tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(start_delay + 0.05 * float(i))
			i += 1


## Painel (e logo) saem deslizando e escurecendo. Com seamless=true a próxima cena entra
## por cima sem apagar o fundo (login <-> cadastro); com false usa o fade normal do UIManager.
func transition_to(scene_path: String, seamless: bool = true) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 0.0, 0.22)
	tw.tween_property(panel, "offset_left", panel.offset_left - 70.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "offset_right", panel.offset_right - 70.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	for extra_name in ["LogoBox", "Tagline", "HeroArt"]:
		var extra := get_node_or_null(extra_name) as Control
		if extra != null:
			tw.tween_property(extra, "modulate:a", 0.0, 0.22)
	if seamless:
		_carry_scale = scene_layer.scale.x
		_carry_active = true
		tw.chain().tween_callback(UIManager.change_scene_seamless.bind(scene_path))
	else:
		tw.chain().tween_callback(UIManager.change_scene.bind(scene_path))


# ------------------------------------------------------------- carregamento

func _build_busy_overlay() -> void:
	_busy_overlay = ColorRect.new()
	_busy_overlay.color = Color(0.0, 0.0, 0.03, 0.68)
	_busy_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_busy_overlay.visible = false
	add_child(_busy_overlay)
	UI.full_rect(_busy_overlay)

	var card := UI.make_frame_panel()
	_busy_overlay.add_child(card)
	UI.place_center(card, 660.0, 300.0)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	UI.full_rect(box)

	_busy_spinner = UI.glyph(Glyph.Kind.SPINNER, UI.GOLD, 84.0)
	_busy_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_busy_spinner.pivot_offset = Vector2(42.0, 42.0)
	box.add_child(_busy_spinner)

	_busy_text = UI.make_label("", 32, UI.GOLD_LIGHT, true)
	_busy_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_busy_text)

	_watchdog = Timer.new()
	_watchdog.one_shot = true
	_watchdog.wait_time = 30.0
	_watchdog.timeout.connect(_on_watchdog_timeout)
	add_child(_watchdog)


func _set_busy(on: bool, message: String = "") -> void:
	is_busy = on
	if _busy_overlay == null:
		return

	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()

	if on:
		_busy_text.text = message
		_busy_overlay.visible = true
		_busy_overlay.modulate.a = 0.0
		create_tween().tween_property(_busy_overlay, "modulate:a", 1.0, 0.18)
		_busy_spinner.rotation = 0.0
		_spin_tween = create_tween().set_loops()
		_spin_tween.tween_property(_busy_spinner, "rotation", TAU, 0.9).from(0.0)
		_watchdog.start()
	else:
		_busy_overlay.visible = false
		_watchdog.stop()


func _on_watchdog_timeout() -> void:
	if is_busy:
		_set_busy(false)
		_show_error("O servidor demorou a responder. Tente novamente.")


# --------------------------------------------------------------------- avisos

func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast_style = UI.box(Color(0.04, 0.05, 0.09, 0.96), UI.GOLD, 3, 16, Color(0, 0, 0, 0.5), 10)
	_toast_style.content_margin_left = 28.0
	_toast_style.content_margin_right = 28.0
	_toast_style.content_margin_top = 16.0
	_toast_style.content_margin_bottom = 16.0
	_toast.add_theme_stylebox_override("panel", _toast_style)
	add_child(_toast)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 0.0
	_toast.anchor_bottom = 0.0
	_toast.offset_left = -600.0
	_toast.offset_right = 600.0
	_toast.offset_top = 24.0
	_toast.offset_bottom = 24.0

	_toast_label = UI.make_label("", 30, UI.TEXT)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(_toast_label)


func _show_error(message: String) -> void:
	_show_message(message, UI.ERROR)


func _show_success(message: String) -> void:
	_show_message(message, UI.OK)


func _show_message(message: String, color: Color) -> void:
	if _toast == null:
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", color)
	_toast_style.border_color = color
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.offset_top = 0.0
	_toast.offset_bottom = 0.0

	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_property(_toast, "offset_top", 24.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast, "offset_bottom", 24.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.chain().tween_interval(4.0)
	_toast_tween.chain().tween_property(_toast, "modulate:a", 0.0, 0.4)
	_toast_tween.chain().tween_callback(func() -> void:
		_toast.visible = false
	)


# ------------------------------------------------------------------ validação
# (mesmas regras do AuthManager, que mantém suas versões privadas)

func _validate_email(email: String) -> bool:
	var regex := RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null


func _validate_player_id(player_id: String) -> bool:
	if player_id.length() < 3 or player_id.length() > 20:
		return false
	var regex := RegEx.new()
	regex.compile(r"^[a-zA-Z0-9]+$")
	return regex.search(player_id) != null


func _validate_password(password: String) -> bool:
	if password.length() < 8:
		return false
	for pattern in ["[A-Z]", "[a-z]", "[0-9]", "[^A-Za-z0-9]"]:
		var regex := RegEx.new()
		regex.compile(pattern)
		if regex.search(password) == null:
			return false
	return true


func _auth_error_text(code: String, message: String) -> String:
	match code:
		"INVALID_EMAIL":
			return "E-mail inválido."
		"WEAK_PASSWORD":
			return "Senha fraca. Use 8 caracteres, maiúscula, minúscula, número e símbolo."
		"USER_NOT_FOUND":
			return "Conta não encontrada."
		"WRONG_PASSWORD":
			return "Senha incorreta."
		"EMAIL_ALREADY_EXISTS":
			return "Este e-mail já está cadastrado."
		"TOO_MANY_REQUESTS":
			return "Muitas tentativas. Tente novamente mais tarde."
		"GOOGLE_NOT_AVAILABLE":
			return "O acesso Google ainda não foi configurado no servidor."
	if message.contains("INVALID_LOGIN_CREDENTIALS"):
		return "Dados de acesso incorretos. Confira e tente novamente."
	return message