extends "res://scripts/ui/auth_screen_base.gd"
## Tela de Login — Eternal Legends.
##
## Toda a autenticação continua no AuthManager (autoload). Esta tela apenas chama:
##   sign_in_email / sign_in_player_id / sign_in_google / reset_password
## e escuta os sinais já existentes: auth_success, auth_error, auth_state_changed,
## password_reset_sent, password_reset_error e player_id_login_error.

var logo_box: VBoxContainer
var identifier_edit: LineEdit
var password_edit: LineEdit
var show_password_btn: Button
var remember_check: CheckBox
var forgot_btn: Button
var login_btn: Button
var google_btn: Button
var register_btn: Button
var terms_btn: Button
var privacy_btn: Button

var password_visible := false
var _login_handled := false


func _ready() -> void:
	_setup_backdrop()
	_add_hero_art()
	_build_logo()
	_build_form()
	_build_debug_button()
	_build_busy_overlay()
	_build_toast()
	_add_version_label()
	_connect_auth()
	_play_entrance()
	_check_auto_login()


# ----------------------------------------------------------------------- UI

func _build_logo() -> void:
	logo_box = VBoxContainer.new()
	logo_box.name = "LogoBox"
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_box.add_theme_constant_override("separation", 0)
	add_child(logo_box)
	logo_box.anchor_left = 0.03
	logo_box.anchor_top = 0.04
	logo_box.anchor_right = 0.52
	logo_box.anchor_bottom = 0.40
	logo_box.offset_left = 0.0
	logo_box.offset_top = 0.0
	logo_box.offset_right = 0.0
	logo_box.offset_bottom = 0.0

	var gem := UI.glyph(Glyph.Kind.DIAMOND, Color(0.35, 0.72, 1.0), 44.0)
	gem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_box.add_child(gem)

	var line1 := UI.make_label("ETERNAL", 124, UI.GOLD_LIGHT, true)
	line1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(line1, 12)
	logo_box.add_child(line1)

	var line2 := UI.make_label("LEGENDS", 148, UI.GOLD, true)
	line2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(line2, 14)
	logo_box.add_child(line2)

	var subtitle := UI.make_label("MMORPG de Fantasia Medieval", 32, Color(0.95, 0.92, 0.85, 0.9), true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	subtitle.add_theme_constant_override("shadow_offset_y", 3)
	logo_box.add_child(subtitle)

	# Brilho dourado discreto pulsando no logo.
	for label in [line1, line2]:
		var glow := create_tween().set_loops()
		glow.tween_property(label, "self_modulate", Color(1.15, 1.08, 0.9, 1.0), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		glow.tween_property(label, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var tagline := UI.make_label("Sua jornada começa aqui!", 52, UI.GOLD_LIGHT, true)
	UI.style_title(tagline, 8)
	tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tagline)
	tagline.name = "Tagline"
	tagline.anchor_left = 0.03
	tagline.anchor_right = 0.50
	tagline.anchor_top = 1.0
	tagline.anchor_bottom = 1.0
	tagline.offset_left = 0.0
	tagline.offset_right = 0.0
	tagline.offset_top = -120.0
	tagline.offset_bottom = -50.0


func _build_form() -> void:
	var form := _build_framed_form(0.55, 0.06, 0.97, 0.94, 18)

	identifier_edit = UI.make_line_edit("ID do jogador", Glyph.Kind.USER)
	identifier_edit.name = "IdentifierEdit"
	identifier_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	form.add_child(identifier_edit)

	password_edit = UI.make_line_edit("Senha", Glyph.Kind.LOCK)
	password_edit.name = "PasswordEdit"
	password_edit.secret = true
	form.add_child(password_edit)
	show_password_btn = UI.add_eye_toggle(password_edit)

	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 12)
	form.add_child(options)

	remember_check = UI.make_checkbox("Lembrar-me")
	remember_check.button_pressed = true
	options.add_child(remember_check)

	forgot_btn = UI.make_link_button("Recuperar senha?", UI.GOLD, 28)
	forgot_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	options.add_child(forgot_btn)

	login_btn = UI.make_button("ENTRAR NO REINO", UI.BtnKind.PRIMARY, 108, 42)
	login_btn.name = "LoginBtn"
	form.add_child(login_btn)

	form.add_child(UI.make_divider("OU"))

	google_btn = UI.make_button("Entrar com Google", UI.BtnKind.SECONDARY, 96, 34)
	google_btn.name = "GoogleBtn"
	var g := UI.glyph(Glyph.Kind.GOOGLE, Color.WHITE, 48.0)
	google_btn.add_child(g)
	UI.place_left_center(g, 40.0, 48.0, 48.0)
	form.add_child(google_btn)

	register_btn = UI.make_button("CRIAR CONTA", UI.BtnKind.ACCENT, 88, 34)
	register_btn.name = "RegisterBtn"
	var plus := UI.glyph(Glyph.Kind.USER_PLUS, Color.WHITE, 48.0)
	register_btn.add_child(plus)
	UI.place_left_center(plus, 40.0, 48.0, 48.0)
	form.add_child(register_btn)

	var legal := HBoxContainer.new()
	legal.alignment = BoxContainer.ALIGNMENT_CENTER
	legal.add_theme_constant_override("separation", 18)
	form.add_child(legal)

	terms_btn = UI.make_link_button("Termos de Serviço", UI.TEXT_DIM, 26)
	legal.add_child(terms_btn)
	var bar := UI.make_label("|", 28, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.6))
	legal.add_child(bar)
	privacy_btn = UI.make_link_button("Política de Privacidade", UI.TEXT_DIM, 26)
	legal.add_child(privacy_btn)

	# Ligações dos botões e campos.
	show_password_btn.pressed.connect(_toggle_password_visibility)
	forgot_btn.pressed.connect(_on_forgot_pressed)
	login_btn.pressed.connect(_on_login_pressed)
	google_btn.pressed.connect(_on_google_pressed)
	register_btn.pressed.connect(_on_register_pressed)
	terms_btn.pressed.connect(_on_terms_pressed)
	privacy_btn.pressed.connect(_on_privacy_pressed)
	identifier_edit.text_submitted.connect(func(_t: String) -> void:
		password_edit.grab_focus()
	)
	password_edit.text_submitted.connect(func(_t: String) -> void:
		_on_login_pressed()
	)

	_watch_fields([identifier_edit, password_edit])


# ---------------------------------------------------------------- DEBUG LOGIN

func _build_debug_button() -> void:
	# O botão aparece somente em versões de desenvolvimento.
	if not OS.is_debug_build():
		return

	var debug_button := UI.make_button(
		"DEBUG • PULAR LOGIN",
		UI.BtnKind.SECONDARY,
		28,
		48
	)

	debug_button.name = "DebugSkipLoginBtn"
	debug_button.custom_minimum_size = Vector2(300, 58)
	debug_button.z_index = 50

	# Posicionamento no canto inferior esquerdo.
	debug_button.anchor_left = 0.02
	debug_button.anchor_right = 0.02
	debug_button.anchor_top = 1.0
	debug_button.anchor_bottom = 1.0

	debug_button.offset_left = 20.0
	debug_button.offset_right = 320.0
	debug_button.offset_top = -88.0
	debug_button.offset_bottom = -30.0

	add_child(debug_button)

	debug_button.pressed.connect(_on_debug_skip_login_pressed)


func _on_debug_skip_login_pressed() -> void:
	if is_busy:
		return

	# Cria e utiliza um perfil local separado das contas reais.
	const DEBUG_UID := "debug_local"

	GameData.load_player_data(DEBUG_UID)

	GameData.set_player_data(
		"display_name",
		"Aventureiro de Teste"
	)

	GameData.set_player_data(
		"player_id",
		"DEBUG001"
	)

	GameData.save_player_data(DEBUG_UID)

	# Debug vai direto para a fazenda.
	_go_to_farm()


func _play_entrance() -> void:
	_slide_in(panel, 90.0, 0.15)
	_slide_in(logo_box, -70.0, 0.05)
	_stagger(form_root, 0.4)


# ------------------------------------------------------------------- sinais

func _connect_auth() -> void:
	AuthManager.auth_state_changed.connect(_on_auth_state_changed)
	AuthManager.auth_error.connect(_on_auth_error)
	AuthManager.auth_success.connect(_on_auth_success)
	AuthManager.password_reset_sent.connect(_on_password_reset_sent)
	AuthManager.password_reset_error.connect(_on_password_reset_error)
	AuthManager.player_id_login_error.connect(_on_player_id_login_error)


func _exit_tree() -> void:
	var pairs := [
		[AuthManager.auth_state_changed, _on_auth_state_changed],
		[AuthManager.auth_error, _on_auth_error],
		[AuthManager.auth_success, _on_auth_success],
		[AuthManager.password_reset_sent, _on_password_reset_sent],
		[AuthManager.password_reset_error, _on_password_reset_error],
		[AuthManager.player_id_login_error, _on_player_id_login_error]
	]
	for pair in pairs:
		var sig: Signal = pair[0]
		var cb: Callable = pair[1]
		if sig.is_connected(cb):
			sig.disconnect(cb)


func _check_auto_login() -> void:
	if not AuthManager.is_authenticated():
		return
	var data: Dictionary = AuthManager.get_current_user()
	if str(data.get("uid", "")).is_empty():
		return
	_set_busy(true, "Restaurando sua jornada...")
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(_on_login_success.bind(data))


# ------------------------------------------------------------------- ações

func _toggle_password_visibility() -> void:
	password_visible = not password_visible
	password_edit.secret = not password_visible
	UI.set_eye_state(show_password_btn, password_visible)


func _on_forgot_pressed() -> void:
	if is_busy:
		return
	var email := identifier_edit.text.strip_edges()
	if email.is_empty() or not ("@" in email):
		UI.set_field_error(identifier_edit, true)
		identifier_edit.grab_focus()
		if email.is_empty():
			_show_error("Recuperar senha: digite o e-mail da conta no primeiro campo.")
		else:
			_show_error("Contas por ID ainda não têm recuperação de senha por e-mail.")
		return
	if not _validate_email(email):
		UI.set_field_error(identifier_edit, true)
		_show_error("Confira o formato do seu e-mail.")
		return

	_set_busy(true, "Enviando recuperação...")
	AuthManager.reset_password(email)


func _on_login_pressed() -> void:
	if is_busy:
		return
	var identifier := identifier_edit.text.strip_edges()
	var password := password_edit.text

	if identifier.is_empty() or password.is_empty():
		UI.set_field_error(identifier_edit, identifier.is_empty())
		UI.set_field_error(password_edit, password.is_empty())
		_show_error("Preencha seu ID do jogador e sua senha.")
		return

	_login_handled = false

	# Contém "@" -> e-mail; caso contrário -> ID do jogador.
	if "@" in identifier:
		if not _validate_email(identifier):
			UI.set_field_error(identifier_edit, true)
			identifier_edit.grab_focus()
			_show_error("Confira o formato do seu e-mail.")
			return
		_set_busy(true, "Conectando ao reino...")
		AuthManager.sign_in_email(identifier, password, remember_check.button_pressed)
	else:
		if not _validate_player_id(identifier):
			UI.set_field_error(identifier_edit, true)
			identifier_edit.grab_focus()
			_show_error("O ID do jogador tem de 3 a 20 letras ou números.")
			return
		_set_busy(true, "Conectando ao reino...")
		AuthManager.sign_in_player_id(identifier, password, remember_check.button_pressed)


func _on_google_pressed() -> void:
	if is_busy:
		return
	_login_handled = false
	_set_busy(true, "Verificando acesso Google...")
	AuthManager.sign_in_google()


func _on_register_pressed() -> void:
	if is_busy:
		return
	transition_to("res://scenes/register.tscn")


func _on_terms_pressed() -> void:
	if is_busy:
		return
	transition_to("res://scenes/terms.tscn", false)


func _on_privacy_pressed() -> void:
	if is_busy:
		return
	transition_to("res://scenes/privacy.tscn", false)


# ----------------------------------------------------------- respostas Auth

func _on_auth_state_changed(user_data: Dictionary) -> void:
	if user_data.is_empty():
		_set_busy(false)


func _on_auth_error(code: String, message: String) -> void:
	_set_busy(false)
	_show_error(_auth_error_text(code, message))


func _on_player_id_login_error(message: String) -> void:
	_set_busy(false)
	_show_error(message)


func _on_auth_success(data: Dictionary) -> void:
	# Evita trocar de cena duas vezes.
	if _login_handled:
		return
	_login_handled = true
	_set_busy(false)
	_show_success("Acesso confirmado. Bem-vindo ao reino!")
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(_on_login_success.bind(data))


func _on_login_success(data: Dictionary) -> void:
	var uid := str(data.get("uid", ""))
	if uid.is_empty():
		_set_busy(false)
		_show_error("O servidor não retornou o identificador da conta.")
		return

	GameData.load_player_data(uid)
	if not pending_contact_email.is_empty():
		GameData.set_player_data("email", pending_contact_email)
		pending_contact_email = ""
	var login_id := str(data.get("player_id", ""))
	if not login_id.is_empty():
		GameData.set_player_data("player_id", login_id)
	_go_to_farm()


## Depois do login (ou cadastro) o jogador cai direto na fazenda.
## Os pacotes já foram baixados na tela de carregamento; aqui só garantimos que estão montados.
func _go_to_farm() -> void:
	var farm_ready: bool = await ContentManager.ensure_pack("farm")
	if not farm_ready:
		_login_handled = false
		_set_busy(false)
		_show_error("Não foi possível abrir a fazenda. Verifique sua conexão e tente novamente.")
		return
	UIManager.change_scene("res://scenes/farm.tscn")


func _on_password_reset_sent(email: String) -> void:
	_set_busy(false)
	_show_success("Recuperação enviada para " + email)


func _on_password_reset_error(error: String) -> void:
	_set_busy(false)
	_show_error("Não foi possível recuperar a senha: " + error)