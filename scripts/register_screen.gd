extends Control

## Tela de Registro
## Três abas: E-mail, Player ID, Google

@onready var background: TextureRect = %Background
@onready var close_btn: TextureButton = %CloseBtn
@onready var tab_container: TabContainer = %TabContainer
@onready var reg_email_edit: LineEdit = %RegEmailEdit
@onready var reg_password_edit: LineEdit = %RegPasswordEdit
@onready var reg_confirm_edit: LineEdit = %RegConfirmPasswordEdit
@onready var reg_show_pass1: TextureButton = %RegShowPassword1
@onready var reg_show_pass2: TextureButton = %RegShowPassword2
@onready var terms_check: CheckBox = %TermsCheck
@onready var privacy_check: CheckBox = %PrivacyCheck
@onready var register_email_btn: Button = %RegisterEmailBtn
@onready var player_id_edit: LineEdit = %PlayerIdEdit
@onready var player_id_pass_edit: LineEdit = %PlayerIdPasswordEdit
@onready var player_id_confirm_edit: LineEdit = %PlayerIdConfirmEdit
@onready var player_id_show_pass1: TextureButton = %PlayerIdShowPassword1
@onready var player_id_show_pass2: TextureButton = %PlayerIdShowPassword2
@onready var register_player_id_btn: Button = %RegisterPlayerIdBtn
@onready var google_btn: Button = %GoogleBtn
@onready var error_label: Label = %ErrorLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_spinner: ProgressBar = %LoadingSpinner
@onready var loading_text: Label = %LoadingText

var _email_pass_visible: bool = false
var _player_id_pass_visible: bool = false
var _is_loading: bool = false

func _ready() -> void:
	_setup_ui()
	_connect_signals()
	_main_entrance_animation()

func _setup_ui() -> void:
	if ResourceLoader.exists("res://assets/fonts/MedievalSharp-Regular.ttf"):
		var font = load("res://assets/fonts/MedievalSharp-Regular.ttf")
		add_theme_font_override("font", font)

	reg_email_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	reg_password_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	reg_confirm_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	player_id_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	player_id_pass_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	player_id_confirm_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))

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

	AuthManager.auth_error.connect(_on_auth_error)
	AuthManager.auth_success.connect(_on_auth_success)
	AuthManager.player_id_created.connect(_on_player_id_created)
	AuthManager.player_id_error.connect(_on_player_id_error)

func _main_entrance_animation() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)

func _on_close_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): UIManager.change_scene("res://scenes/login.tscn"))

func _toggle_email_password_1() -> void:
	_email_pass_visible = not _email_pass_visible
	reg_password_edit.secret = not _email_pass_visible

func _toggle_email_password_2() -> void:
	# Para confirmar senha, sincronizar com a primeira
	reg_confirm_edit.secret = reg_password_edit.secret

func _toggle_player_id_password_1() -> void:
	_player_id_pass_visible = not _player_id_pass_visible
	player_id_pass_edit.secret = not _player_id_pass_visible

func _toggle_player_id_password_2() -> void:
	player_id_confirm_edit.secret = player_id_pass_edit.secret

func _on_terms_toggled(pressed: bool) -> void:
	# Habilitar botão apenas se ambos marcados
	register_email_btn.disabled = not (terms_check.button_pressed and privacy_check.button_pressed)

func _on_privacy_toggled(pressed: bool) -> void:
	register_email_btn.disabled = not (terms_check.button_pressed and privacy_check.button_pressed)

func _validate_email(email: String) -> bool:
	var regex = RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null

func _validate_password(password: String) -> bool:
	if password.length() < 8:
		return false
	var has_upper = false
	var has_lower = false
	var has_digit = false
	var has_symbol = false
	for char in password:
		if char.is_upper(): has_upper = true
		elif char.is_lower(): has_lower = true
		elif char.is_digit(): has_digit = true
		else: has_symbol = true
	return has_upper and has_lower and has_digit and has_symbol

func _validate_player_id(player_id: String) -> bool:
	if player_id.length() < 3 or player_id.length() > 20:
		return false
	var regex = RegEx.new()
	regex.compile(r"^[a-zA-Z0-9]+$")
	return regex.search(player_id) != null

func _on_register_email() -> void:
	var email = reg_email_edit.text.strip()
	var password = reg_password_edit.text
	var confirm = reg_confirm_edit.text
	var accept_terms = terms_check.button_pressed
	var accept_privacy = privacy_check.button_pressed

	if email == "" or password == "" or confirm == "":
		_show_error("Preencha todos os campos")
		return

	if not _validate_email(email):
		_show_error("E-mail inválido")
		return

	if not _validate_password(password):
		_show_error("Senha fraca: mín. 8 chars, maiúscula, minúscula, número, símbolo")
		return

	if password != confirm:
		_show_error("As senhas não coincidem")
		return

	if not accept_terms or not accept_privacy:
		_show_error("Você deve aceitar os Termos e a Política de Privacidade")
		return

	_set_loading(true, "Criando conta...")
	AuthManager.sign_up_email(email, password, confirm, accept_terms, accept_privacy)

func _on_register_player_id() -> void:
	var player_id = player_id_edit.text.strip()
	var password = player_id_pass_edit.text
	var confirm = player_id_confirm_edit.text

	if player_id == "" or password == "" or confirm == "":
		_show_error("Preencha todos os campos")
		return

	if not _validate_player_id(player_id):
		_show_error("ID inválido: apenas letras e números, 3-20 caracteres")
		return

	if not _validate_password(password):
		_show_error("Senha fraca: mín. 8 chars, maiúscula, minúscula, número, símbolo")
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
	register_email_btn.disabled = show
	register_player_id_btn.disabled = show
	google_btn.disabled = show
	tab_container.set_tab_disabled(0, show)
	tab_container.set_tab_disabled(1, show)
	tab_container.set_tab_disabled(2, show)

	if show:
		loading_text.text = message
		loading_spinner.value = (loading_spinner.value + 10) % 100
		var tween = create_tween()
		tween.tween_property(loading_spinner, "value", 100, 1.0).set_loops()
	else:
		loading_spinner.value = 0

func _show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true
	error_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))

	var tween = create_tween()
	tween.tween_property(error_label, "modulate:a", 1.0, 0.2)
	tween.tween_callback(_hide_error_delayed).set_delay(4.0)

func _hide_error_delayed() -> void:
	var tween = create_tween()
	tween.tween_property(error_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): error_label.visible = false)

func _show_success(message: String) -> void:
	error_label.text = message
	error_label.add_theme_color_override("font_color", Color(0.4, 1, 0.4, 1))
	error_label.visible = true

	var tween = create_tween()
	tween.tween_property(error_label, "modulate:a", 1.0, 0.2)
	tween.tween_callback(func(): error_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4, 1))).set_delay(3.0)
	tween.tween_property(error_label, "modulate:a", 0.0, 0.5).set_delay(3.0)
	tween.tween_callback(func(): error_label.visible = false).set_delay(3.5)

func _on_auth_error(error_code: String, error_message: String) -> void:
	_set_loading(false)
	var friendly = _get_friendly_error(error_code, error_message)
	_show_error(friendly)

func _get_friendly_error(code: String, original: String) -> String:
	match code:
		"INVALID_EMAIL": return "E-mail inválido"
		"WEAK_PASSWORD": return "Senha muito fraca (mín. 8 chars, maiúscula, minúscula, número, símbolo)"
		"PASSWORD_MISMATCH": return "As senhas não coincidem"
		"TERMS_NOT_ACCEPTED": return "Você deve aceitar os Termos de Serviço"
		"PRIVACY_NOT_ACCEPTED": return "Você deve aceitar a Política de Privacidade"
		"EMAIL_ALREADY_EXISTS": return "Este e-mail já está cadastrado"
		"TOO_MANY_REQUESTS": return "Muitas tentativas. Tente novamente mais tarde"
		"NETWORK_ERROR": return "Erro de conexão. Verifique sua internet"
		"FIREBASE_ERROR": return "Erro no servidor. Tente novamente"
		"GOOGLE_SIGN_IN_FAILED": return "Falha no login com Google"
		"GOOGLE_NOT_AVAILABLE": return "Login com Google não disponível"
		_: return original

func _on_auth_success(user_data: Dictionary) -> void:
	_set_loading(false)
	_show_success("Conta criada com sucesso!")
	await get_tree().create_timer(0.5)
	_on_close_pressed()

func _on_player_id_created(player_id: String) -> void:
	_set_loading(false)
	_show_success("Conta criada com ID: %s" % player_id)
	await get_tree().create_timer(1.0)
	_on_close_pressed()

func _on_player_id_error(error: String) -> void:
	_set_loading(false)
	_show_error(error)

func _exit_tree() -> void:
	AuthManager.auth_error.disconnect(_on_auth_error)
	AuthManager.auth_success.disconnect(_on_auth_success)
	AuthManager.player_id_created.disconnect(_on_player_id_created)
	AuthManager.player_id_error.disconnect(_on_player_id_error)