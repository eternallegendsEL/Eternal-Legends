extends Control

## Tela de Registro
## Três abas: E-mail, Player ID, Google

@onready var background: TextureRect = %Background
@onready var close_btn: Button = %CloseBtn
@onready var tab_container: TabContainer = %TabContainer
@onready var reg_email_edit: LineEdit = %RegEmailEdit
@onready var reg_password_edit: LineEdit = %RegPasswordEdit
@onready var reg_confirm_edit: LineEdit = %RegConfirmPasswordEdit
@onready var reg_show_pass1: Button = %RegShowPassword1
@onready var reg_show_pass2: Button = %RegShowPassword2
@onready var terms_check: CheckBox = %TermsCheck
@onready var privacy_check: CheckBox = %PrivacyCheck
@onready var register_email_btn: Button = %RegisterEmailBtn
@onready var player_id_edit: LineEdit = %PlayerIdEdit
@onready var player_id_pass_edit: LineEdit = %PlayerIdPasswordEdit
@onready var player_id_confirm_edit: LineEdit = %PlayerIdConfirmEdit
@onready var player_id_show_pass1: Button = %PlayerIdShowPassword1
@onready var player_id_show_pass2: Button = %PlayerIdShowPassword2
@onready var register_player_id_btn: Button = %RegisterPlayerIdBtn
@onready var google_btn: Button = %GoogleBtn
@onready var error_label: Label = %ErrorLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_spinner: ProgressBar = %LoadingSpinner
@onready var loading_text: Label = %LoadingText

var _email_pass_visible: bool = false
var _player_id_pass_visible: bool = false
var _is_loading: bool = false
var _loading_tween: Tween

func _ready() -> void:
	_setup_ui()
	_connect_signals()
	_main_entrance_animation()

func _setup_ui() -> void:
	var font_path := "res://assets/fonts/MedievalSharp-Regular.ttf"
	if ResourceLoader.exists(font_path):
		var font := load(font_path) as Font
		if font:
			add_theme_font_override("font", font)

	for field in [
		reg_email_edit,
		reg_password_edit,
		reg_confirm_edit,
		player_id_edit,
		player_id_pass_edit,
		player_id_confirm_edit
	]:
		field.add_theme_color_override(
			"placeholder_text_color",
			Color(0.6, 0.6, 0.6, 1)
		)

	loading_overlay.visible = false
	error_label.visible = false
	register_email_btn.disabled = true

func _connect_signals() -> void:
	close_btn.pressed.connect(_on_close_pressed)
	reg_show_pass1.pressed.connect(_toggle_email_password_1)
	reg_show_pass2.pressed.connect(_toggle_email_password_2)
	terms_check.toggled.connect(_on_terms_toggled)
	privacy_check.toggled.connect(_on_privacy_toggled)
	register_email_btn.pressed.connect(_on_register_email)
	player_id_show_pass1.pressed.connect(_toggle_player_id_password_1)
	player_id_show_pass2.pressed.connect(_toggle_player_id_password_2)
	register_player_id_btn.pressed.connect(_on_register_player_id)
	google_btn.pressed.connect(_on_google_register)

	if not AuthManager.auth_error.is_connected(_on_auth_error):
		AuthManager.auth_error.connect(_on_auth_error)
	if not AuthManager.auth_success.is_connected(_on_auth_success):
		AuthManager.auth_success.connect(_on_auth_success)
	if not AuthManager.player_id_created.is_connected(_on_player_id_created):
		AuthManager.player_id_created.connect(_on_player_id_created)
	if not AuthManager.player_id_error.is_connected(_on_player_id_error):
		AuthManager.player_id_error.connect(_on_player_id_error)

func _main_entrance_animation() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)

func _on_close_pressed() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(
		func() -> void:
			UIManager.change_scene("res://scenes/login.tscn")
	)

func _toggle_email_password_1() -> void:
	_email_pass_visible = not _email_pass_visible
	reg_password_edit.secret = not _email_pass_visible
	reg_show_pass1.text = "OCULTAR" if _email_pass_visible else "MOSTRAR"

func _toggle_email_password_2() -> void:
	reg_confirm_edit.secret = reg_password_edit.secret

func _toggle_player_id_password_1() -> void:
	_player_id_pass_visible = not _player_id_pass_visible
	player_id_pass_edit.secret = not _player_id_pass_visible
	player_id_show_pass1.text = "OCULTAR" if _player_id_pass_visible else "MOSTRAR"

func _toggle_player_id_password_2() -> void:
	player_id_confirm_edit.secret = player_id_pass_edit.secret

func _on_terms_toggled(_pressed: bool) -> void:
	_update_email_register_button()

func _on_privacy_toggled(_pressed: bool) -> void:
	_update_email_register_button()

func _update_email_register_button() -> void:
	register_email_btn.disabled = not (
		terms_check.button_pressed
		and privacy_check.button_pressed
	) or _is_loading

func _validate_email(email: String) -> bool:
	var regex := RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null

func _validate_password(password: String) -> bool:
	if password.length() < 8:
		return false

	var upper := RegEx.new()
	var lower := RegEx.new()
	var digit := RegEx.new()
	var symbol := RegEx.new()

	upper.compile("[A-Z]")
	lower.compile("[a-z]")
	digit.compile("[0-9]")
	symbol.compile("[^A-Za-z0-9]")

	return (
		upper.search(password) != null
		and lower.search(password) != null
		and digit.search(password) != null
		and symbol.search(password) != null
	)

func _validate_player_id(player_id: String) -> bool:
	if player_id.length() < 3 or player_id.length() > 20:
		return false

	var regex := RegEx.new()
	regex.compile(r"^[a-zA-Z0-9]+$")
	return regex.search(player_id) != null

func _on_register_email() -> void:
	var email := reg_email_edit.text.strip_edges()
	var password := reg_password_edit.text
	var confirm := reg_confirm_edit.text
	var accept_terms := terms_check.button_pressed
	var accept_privacy := privacy_check.button_pressed

	if email.is_empty() or password.is_empty() or confirm.is_empty():
		_show_error("Preencha todos os campos")
		return

	if not _validate_email(email):
		_show_error("E-mail inválido")
		return

	if not _validate_password(password):
		_show_error("Senha fraca: mín. 8 caracteres, maiúscula, minúscula, número e símbolo")
		return

	if password != confirm:
		_show_error("As senhas não coincidem")
		return

	if not accept_terms or not accept_privacy:
		_show_error("Você deve aceitar os Termos e a Política de Privacidade")
		return

	_set_loading(true, "Criando conta...")
	AuthManager.sign_up_email(
		email,
		password,
		confirm,
		accept_terms,
		accept_privacy
	)

func _on_register_player_id() -> void:
	var player_id := player_id_edit.text.strip_edges()
	var password := player_id_pass_edit.text
	var confirm := player_id_confirm_edit.text

	if player_id.is_empty() or password.is_empty() or confirm.is_empty():
		_show_error("Preencha todos os campos")
		return

	if not _validate_player_id(player_id):
		_show_error("ID inválido: apenas letras e números, 3-20 caracteres")
		return

	if not _validate_password(password):
		_show_error("Senha fraca: mín. 8 caracteres, maiúscula, minúscula, número e símbolo")
		return

	if password != confirm:
		_show_error("As senhas não coincidem")
		return

	_set_loading(true, "Verificando ID...")
	AuthManager.create_player_id(player_id, password, confirm)

func _on_google_register() -> void:
	_set_loading(true, "Conectando com Google...")
	AuthManager.sign_in_google()

func _set_loading(show: bool, message: String = "") -> void:
	_is_loading = show
	loading_overlay.visible = show
	register_player_id_btn.disabled = show
	google_btn.disabled = show

	_update_email_register_button()

	for i in range(tab_container.get_tab_count()):
		tab_container.set_tab_disabled(i, show)

	if _loading_tween and _loading_tween.is_running():
		_loading_tween.kill()

	if show:
		loading_text.text = message
		loading_spinner.value = fposmod(
			loading_spinner.value + 10.0,
			100.0
		)

		_loading_tween = create_tween()
		_loading_tween.tween_property(
			loading_spinner,
			"value",
			100.0,
			1.0
		)
		_loading_tween.set_loops()
	else:
		loading_spinner.value = 0.0

func _show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true
	error_label.modulate.a = 0.0
	error_label.add_theme_color_override(
		"font_color",
		Color(1, 0.4, 0.4, 1)
	)

	var tween := create_tween()
	tween.tween_property(error_label, "modulate:a", 1.0, 0.2)
	tween.tween_interval(4.0)
	tween.tween_property(error_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: error_label.visible = false)

func _show_success(message: String) -> void:
	error_label.text = message
	error_label.visible = true
	error_label.modulate.a = 0.0
	error_label.add_theme_color_override(
		"font_color",
		Color(0.4, 1, 0.4, 1)
	)

	var tween := create_tween()
	tween.tween_property(error_label, "modulate:a", 1.0, 0.2)
	tween.tween_interval(3.0)
	tween.tween_property(error_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: error_label.visible = false)

func _on_auth_error(error_code: String, error_message: String) -> void:
	_set_loading(false)
	_show_error(_get_friendly_error(error_code, error_message))

func _get_friendly_error(code: String, original: String) -> String:
	match code:
		"INVALID_EMAIL":
			return "E-mail inválido"
		"WEAK_PASSWORD":
			return "Senha muito fraca (mín. 8 caracteres, maiúscula, minúscula, número e símbolo)"
		"PASSWORD_MISMATCH":
			return "As senhas não coincidem"
		"TERMS_NOT_ACCEPTED":
			return "Você deve aceitar os Termos de Serviço"
		"PRIVACY_NOT_ACCEPTED":
			return "Você deve aceitar a Política de Privacidade"
		"EMAIL_ALREADY_EXISTS":
			return "Este e-mail já está cadastrado"
		"TOO_MANY_REQUESTS":
			return "Muitas tentativas. Tente novamente mais tarde"
		"NETWORK_ERROR":
			return "Erro de conexão. Verifique sua internet"
		"FIREBASE_ERROR":
			return "Erro no servidor. Tente novamente"
		"GOOGLE_SIGN_IN_FAILED":
			return "Falha no login com Google"
		"GOOGLE_NOT_AVAILABLE":
			return "Login com Google não disponível"
		_:
			return original

func _on_auth_success(_user_data: Dictionary) -> void:
	_set_loading(false)
	_show_success("Conta criada com sucesso!")
	await get_tree().create_timer(0.5).timeout
	_on_close_pressed()

func _on_player_id_created(player_id: String) -> void:
	_set_loading(false)
	_show_success("Conta criada com ID: %s" % player_id)
	await get_tree().create_timer(1.0).timeout
	_on_close_pressed()

func _on_player_id_error(error: String) -> void:
	_set_loading(false)
	_show_error(error)

func _exit_tree() -> void:
	if _loading_tween and _loading_tween.is_running():
		_loading_tween.kill()

	if AuthManager.auth_error.is_connected(_on_auth_error):
		AuthManager.auth_error.disconnect(_on_auth_error)
	if AuthManager.auth_success.is_connected(_on_auth_success):
		AuthManager.auth_success.disconnect(_on_auth_success)
	if AuthManager.player_id_created.is_connected(_on_player_id_created):
		AuthManager.player_id_created.disconnect(_on_player_id_created)
	if AuthManager.player_id_error.is_connected(_on_player_id_error):
		AuthManager.player_id_error.disconnect(_on_player_id_error)