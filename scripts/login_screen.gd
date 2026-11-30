extends Control

@onready var main_container: VBoxContainer = %MainContainer
@onready var email_edit: LineEdit = %EmailEdit
@onready var password_edit: LineEdit = %PasswordEdit
@onready var show_password_btn: Button = %ShowPasswordBtn
@onready var remember_check: CheckBox = %RememberCheck
@onready var forgot_password_btn: Button = %ForgotPasswordBtn
@onready var login_btn: Button = %LoginBtn
@onready var google_btn: Button = %GoogleBtn
@onready var register_btn: Button = %RegisterBtn
@onready var terms_btn: Button = %TermsBtn
@onready var privacy_btn: Button = %PrivacyBtn
@onready var error_label: Label = %ErrorLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_spinner: ProgressBar = %LoadingSpinner
@onready var loading_text: Label = %LoadingText
@onready var logo: Label = %Logo

var password_visible := false
var loading_tween: Tween
var message_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_visual_layers()
	_adjust_login_layout()
	_style_buttons()
	_connect_ui()
	_connect_auth()
	_animate_entrance()
	_check_auto_login()


func _build_visual_layers() -> void:
	var bg := get_node_or_null("Background") as Control
	var overlay := get_node_or_null("Overlay") as Control

	if bg:
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if overlay:
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := Panel.new()
	panel.name = "LoginGlassPanel"

	panel.anchor_left = 0.16
	panel.anchor_right = 0.84
	panel.anchor_top = 0.075
	panel.anchor_bottom = 0.925

	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.015, 0.028, 0.075, 0.88)
	glass.border_color = Color(0.24, 0.62, 0.92, 0.78)
	glass.set_border_width_all(1)
	glass.set_corner_radius_all(20)
	glass.shadow_color = Color(0.02, 0.35, 0.95, 0.32)
	glass.shadow_size = 12

	panel.add_theme_stylebox_override("panel", glass)

	add_child(panel)
	move_child(panel, 2)

	var fx := Control.new()
	fx.name = "LoginFX"
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.set_script(load("res://scripts/ui/login_fx.gd"))
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(fx)
	move_child(fx, 3)

	main_container.mouse_filter = Control.MOUSE_FILTER_PASS
	error_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	logo.text = "ETERNAL LEGENDS"
	logo.add_theme_font_size_override("font_size", 43)
	logo.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.34, 1.0)
	)

	login_btn.text = "ENTRAR NO REINO"
	google_btn.text = "ENTRAR COM GOOGLE"
	show_password_btn.text = "VER"


func _adjust_login_layout() -> void:
	# Painel central mais compacto.
	main_container.anchor_left = 0.19
	main_container.anchor_right = 0.81
	main_container.anchor_top = 0.075
	main_container.anchor_bottom = 0.925

	main_container.offset_left = 8
	main_container.offset_right = -8
	main_container.offset_top = 4
	main_container.offset_bottom = -4

	main_container.add_theme_constant_override("separation", 9)

	# Campos de entrada.
	email_edit.custom_minimum_size = Vector2(0, 46)
	password_edit.custom_minimum_size = Vector2(0, 46)

	email_edit.add_theme_font_size_override("font_size", 18)
	password_edit.add_theme_font_size_override("font_size", 18)

	# Botão de mostrar senha.
	show_password_btn.custom_minimum_size = Vector2(65, 46)
	show_password_btn.add_theme_font_size_override("font_size", 15)

	# Textos e opções.
	remember_check.add_theme_font_size_override("font_size", 17)
	forgot_password_btn.add_theme_font_size_override("font_size", 16)

	register_btn.add_theme_font_size_override("font_size", 17)
	terms_btn.add_theme_font_size_override("font_size", 15)
	privacy_btn.add_theme_font_size_override("font_size", 15)

	# Botões principais.
	login_btn.custom_minimum_size = Vector2(0, 49)
	google_btn.custom_minimum_size = Vector2(0, 47)

	login_btn.add_theme_font_size_override("font_size", 19)
	google_btn.add_theme_font_size_override("font_size", 18)

	# Legendas.
	var subtitle := main_container.get_node_or_null("Subtitle")
	if subtitle is Label:
		subtitle.add_theme_font_size_override("font_size", 17)

	var version := main_container.get_node_or_null("VersionLabel")
	if version is Label:
		version.add_theme_font_size_override("font_size", 14)

	var email_label := main_container.get_node_or_null("LoginForm/EmailLabel")
	if email_label is Label:
		email_label.add_theme_font_size_override("font_size", 18)

	var password_label := main_container.get_node_or_null("LoginForm/PasswordLabel")
	if password_label is Label:
		password_label.add_theme_font_size_override("font_size", 18)

	var register_label := main_container.get_node_or_null("RegisterContainer/RegisterLabel")
	if register_label is Label:
		register_label.add_theme_font_size_override("font_size", 16)

	error_label.add_theme_font_size_override("font_size", 17)


func _style_buttons() -> void:
	for button in [
		show_password_btn,
		forgot_password_btn,
		login_btn,
		google_btn,
		register_btn,
		terms_btn,
		privacy_btn
	]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.focus_mode = Control.FOCUS_ALL

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.075, 0.15, 0.96)
	normal.border_color = Color(0.18, 0.62, 0.95, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.shadow_color = Color(0.0, 0.35, 0.95, 0.3)
	normal.shadow_size = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.055, 0.14, 0.25, 0.98)
	hover.border_color = Color(0.55, 0.86, 1.0, 1.0)
	hover.shadow_size = 12

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.02, 0.045, 0.10, 1.0)
	pressed.border_color = Color(1.0, 0.78, 0.25, 1.0)
	pressed.shadow_size = 4

	for button in [login_btn, google_btn]:
		button.add_theme_stylebox_override("normal", normal.duplicate())
		button.add_theme_stylebox_override("hover", hover.duplicate())
		button.add_theme_stylebox_override("pressed", pressed.duplicate())

		button.add_theme_color_override(
			"font_color",
			Color(1.0, 0.91, 0.66, 1.0)
		)

		button.add_theme_color_override(
			"font_hover_color",
			Color(1.0, 1.0, 0.92, 1.0)
		)


func _connect_ui() -> void:
	_connect_button(show_password_btn, _toggle_password_visibility)
	_connect_button(forgot_password_btn, _show_forgot_password)
	_connect_button(login_btn, _on_login_pressed)
	_connect_button(google_btn, _on_google_login)
	_connect_button(register_btn, _on_register_pressed)
	_connect_button(terms_btn, _on_terms_pressed)
	_connect_button(privacy_btn, _on_privacy_pressed)


func _connect_button(button: Button, callback: Callable) -> void:
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


func _connect_auth() -> void:
	if not AuthManager.auth_state_changed.is_connected(_on_auth_state_changed):
		AuthManager.auth_state_changed.connect(_on_auth_state_changed)

	if not AuthManager.auth_error.is_connected(_on_auth_error):
		AuthManager.auth_error.connect(_on_auth_error)

	if not AuthManager.auth_success.is_connected(_on_auth_success):
		AuthManager.auth_success.connect(_on_auth_success)

	if not AuthManager.password_reset_sent.is_connected(_on_password_reset_sent):
		AuthManager.password_reset_sent.connect(_on_password_reset_sent)

	if not AuthManager.password_reset_error.is_connected(_on_password_reset_error):
		AuthManager.password_reset_error.connect(_on_password_reset_error)


func _animate_entrance() -> void:
	main_container.modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(main_container, "modulate:a", 1.0, 0.55)
	tween.tween_property(
		main_container,
		"position:y",
		main_container.position.y - 12.0,
		0.55
	)

	var glow := create_tween()
	glow.set_loops()
	glow.tween_property(
		logo,
		"modulate",
		Color(1.0, 0.9, 0.62, 1.0),
		1.4
	)
	glow.tween_property(
		logo,
		"modulate",
		Color(1.0, 1.0, 0.88, 1.0),
		1.4
	)


func _check_auto_login() -> void:
	if AuthManager.is_authenticated():
		_set_loading(true, "Restaurando sua jornada...")

		var data := AuthManager.get_current_user()

		if not str(data.get("uid", "")).is_empty():
			await get_tree().create_timer(0.25).timeout
			_on_login_success(data)
		else:
			_set_loading(false)


func _toggle_password_visibility() -> void:
	password_visible = not password_visible
	password_edit.secret = not password_visible
	show_password_btn.text = "OCULTAR" if password_visible else "VER"


func _show_forgot_password() -> void:
	var email := email_edit.text.strip_edges()

	if not _validate_email(email):
		_show_error("Digite seu e-mail no campo acima para recuperar a senha.")
		email_edit.grab_focus()
		return

	_set_loading(true, "Enviando recuperação...")
	AuthManager.reset_password(email)


func _on_login_pressed() -> void:
	var email := email_edit.text.strip_edges()
	var password := password_edit.text

	if email.is_empty() or password.is_empty():
		_show_error("Preencha seu e-mail e sua senha.")
		return

	if not _validate_email(email):
		_show_error("Confira o formato do seu e-mail.")
		email_edit.grab_focus()
		return

	_set_loading(true, "Conectando ao reino...")
	AuthManager.sign_in_email(
		email,
		password,
		remember_check.button_pressed
	)


func _on_google_login() -> void:
	_set_loading(true, "Verificando acesso Google...")
	AuthManager.sign_in_google()


func _on_register_pressed() -> void:
	_set_loading(false)
	UIManager.change_scene("res://scenes/register.tscn")


func _on_terms_pressed() -> void:
	UIManager.change_scene("res://scenes/terms.tscn")


func _on_privacy_pressed() -> void:
	UIManager.change_scene("res://scenes/privacy.tscn")


func _validate_email(email: String) -> bool:
	var regex := RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null


func _set_loading(show: bool, message: String = "") -> void:
	loading_overlay.visible = show

	login_btn.disabled = show
	google_btn.disabled = show
	register_btn.disabled = show
	forgot_password_btn.disabled = show
	show_password_btn.disabled = show

	if loading_tween and loading_tween.is_running():
		loading_tween.kill()

	if show:
		loading_text.text = message
		loading_spinner.value = 5.0

		loading_tween = create_tween()
		loading_tween.tween_property(
			loading_spinner,
			"value",
			100.0,
			1.0
		)
		loading_tween.set_loops()
	else:
		loading_spinner.value = 0.0


func _show_error(message: String) -> void:
	_show_message(message, Color(1.0, 0.42, 0.38, 1.0))


func _show_success(message: String) -> void:
	_show_message(message, Color(0.55, 1.0, 0.72, 1.0))


func _show_message(message: String, color: Color) -> void:
	if message_tween and message_tween.is_running():
		message_tween.kill()

	error_label.text = message
	error_label.add_theme_color_override("font_color", color)
	error_label.visible = true
	error_label.modulate.a = 0.0

	message_tween = create_tween()
	message_tween.tween_property(error_label, "modulate:a", 1.0, 0.18)
	message_tween.tween_interval(4.0)
	message_tween.tween_property(error_label, "modulate:a", 0.0, 0.45)
	message_tween.tween_callback(
		func() -> void:
			error_label.visible = false
	)


func _on_auth_state_changed(user_data: Dictionary) -> void:
	if user_data.is_empty():
		_set_loading(false)


func _on_auth_error(code: String, message: String) -> void:
	_set_loading(false)

	match code:
		"INVALID_EMAIL":
			_show_error("E-mail inválido.")
		"WEAK_PASSWORD":
			_show_error("Senha fraca. Use 8 caracteres, maiúscula, minúscula, número e símbolo.")
		"USER_NOT_FOUND":
			_show_error("Conta não encontrada.")
		"WRONG_PASSWORD":
			_show_error("Senha incorreta.")
		"EMAIL_ALREADY_EXISTS":
			_show_error("Este e-mail já está cadastrado.")
		"TOO_MANY_REQUESTS":
			_show_error("Muitas tentativas. Tente novamente mais tarde.")
		"GOOGLE_NOT_AVAILABLE":
			_show_error("O acesso Google ainda não foi configurado no servidor.")
		_:
			_show_error(message)


func _on_auth_success(data: Dictionary) -> void:
	_set_loading(false)
	_show_success("Acesso confirmado. Bem-vindo ao reino!")

	await get_tree().create_timer(0.35).timeout
	_on_login_success(data)


func _on_login_success(data: Dictionary) -> void:
	var uid := str(data.get("uid", ""))

	if uid.is_empty():
		_show_error("O servidor não retornou o identificador da conta.")
		return

	GameData.load_player_data(uid)
	UIManager.change_scene("res://scenes/main_menu.tscn")


func _on_password_reset_sent(email: String) -> void:
	_set_loading(false)
	_show_success("Recuperação enviada para " + email)


func _on_password_reset_error(error: String) -> void:
	_set_loading(false)
	_show_error("Não foi possível recuperar a senha: " + error)


func _exit_tree() -> void:
	if loading_tween and loading_tween.is_running():
		loading_tween.kill()

	if message_tween and message_tween.is_running():
		message_tween.kill()

	var pairs := [
		[AuthManager.auth_state_changed, _on_auth_state_changed],
		[AuthManager.auth_error, _on_auth_error],
		[AuthManager.auth_success, _on_auth_success],
		[AuthManager.password_reset_sent, _on_password_reset_sent],
		[AuthManager.password_reset_error, _on_password_reset_error]
	]

	for pair in pairs:
		var signal_ref: Signal = pair[0]
		var callback: Callable = pair[1]

		if signal_ref.is_connected(callback):
			signal_ref.disconnect(callback)