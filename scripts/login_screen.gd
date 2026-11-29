extends Control

## Tela de Login Principal
## Gerencia: login email, Google, player ID, registro, recuperação de senha

@onready var background: TextureRect = %Background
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

var _password_visible: bool = false
var _is_loading: bool = false

func _ready() -> void:
	_setup_ui()
	_connect_signals()
	_check_auto_login()

func _setup_ui() -> void:
	# Configurar fonte medieval se disponível
	if ResourceLoader.exists("res://assets/fonts/MedievalSharp-Regular.ttf"):
		var font = load("res://assets/fonts/MedievalSharp-Regular.ttf")
		add_theme_font_override("font", font)

	# Configurar placeholder colors
	email_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))
	password_edit.add_theme_color_override("placeholder_text_color", Color(0.6, 0.6, 0.6, 1))

	# Animação de entrada
	_main_entrance_animation()

func _connect_signals() -> void:
	show_password_btn.pressed.connect(_toggle_password_visibility)
	forgot_password_btn.pressed.connect(_show_forgot_password)
	login_btn.pressed.connect(_on_login_pressed)
	google_btn.pressed.connect(_on_google_login)
	register_btn.pressed.connect(_on_register_pressed)
	terms_btn.pressed.connect(_on_terms_pressed)
	privacy_btn.pressed.connect(_on_privacy_pressed)

	# Sinais do AuthManager
	AuthManager.auth_state_changed.connect(_on_auth_state_changed)
	AuthManager.auth_error.connect(_on_auth_error)
	AuthManager.auth_success.connect(_on_auth_success)
	AuthManager.password_reset_sent.connect(_on_password_reset_sent)
	AuthManager.password_reset_error.connect(_on_password_reset_error)
	AuthManager.player_id_created.connect(_on_player_id_created)
	AuthManager.player_id_error.connect(_on_player_id_error)
	AuthManager.player_id_login_success.connect(_on_player_id_login_success)
	AuthManager.player_id_login_error.connect(_on_player_id_login_error)

func _main_entrance_animation() -> void:
	# Animar entrada dos elementos
	main_container.modulate = Color(1, 1, 1, 0)
	main_container.position = Vector2(0, 50)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(main_container, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(main_container, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _check_auto_login() -> void:
	if AuthManager.is_authenticated():
		_show_loading("Verificando sessão...", true)
		# AuthManager já verifica token persistente no _ready

func _toggle_password_visibility() -> void:
	_password_visible = not _password_visible
	password_edit.secret = not _password_visible
	# Atualizar ícone do botão (usar textura diferente se tiver)

func _show_forgot_password() -> void:
	UIManager.show_confirmation.emit(
		"Recuperar Senha",
		"Digite seu e-mail para receber instruções de recuperação:",
		Callable(self, "_on_forgot_password_confirm"),
		Callable(self, "_on_forgot_password_cancel")
	)

func _on_forgot_password_confirm(email: String) -> void:
	if email != "" and _validate_email(email):
		_show_loading("Enviando e-mail de recuperação...", true)
		AuthManager.reset_password(email)
	else:
		_show_error("E-mail inválido")

func _on_forgot_password_cancel() -> void:
	pass

func _on_login_pressed() -> void:
	var email = email_edit.text.strip_edges()
	var password = password_edit.text
	var remember = remember_check.button_pressed

	if email == "" or password == "":
		_show_error("Preencha todos os campos")
		return

	if not _validate_email(email):
		_show_error("E-mail inválido")
		return

	_set_loading(true, "Entrando...")
	AuthManager.sign_in_email(email, password, remember)

func _on_google_login() -> void:
	_set_loading(true, "Conectando com Google...")
	AuthManager.sign_in_google()

func _on_register_pressed() -> void:
	UIManager.change_scene("res://scenes/register.tscn")

func _on_terms_pressed() -> void:
	UIManager.change_scene("res://scenes/terms.tscn")

func _on_privacy_pressed() -> void:
	UIManager.change_scene("res://scenes/privacy.tscn")

func _validate_email(email: String) -> bool:
	var regex = RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null

func _set_loading(show: bool, message: String = "") -> void:
	_is_loading = show
	loading_overlay.visible = show
	login_btn.disabled = show
	google_btn.disabled = show
	register_btn.disabled = show

	if show:
		loading_text.text = message
		loading_spinner.value = (loading_spinner.value + 10) % 100
		# Animar spinner
		var tween = create_tween()
		tween.tween_property(loading_spinner, "value", 100, 1.0).set_loops()
	else:
		loading_spinner.value = 0

func _show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true

	# Animar erro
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

# ==================== CALLBACKS AUTH ====================

func _on_auth_state_changed(user_data: Dictionary) -> void:
	if user_data and user_data.has("uid"):
		_set_loading(false)
		_on_login_success(user_data)
	else:
		_set_loading(false)

func _on_auth_error(error_code: String, error_message: String) -> void:
	_set_loading(false)
	var friendly_message = _get_friendly_error_message(error_code, error_message)
	_show_error(friendly_message)

func _get_friendly_error_message(code: String, original: String) -> String:
	match code:
		"INVALID_EMAIL": return "E-mail inválido"
		"WEAK_PASSWORD": return "Senha muito fraca (mín. 8 chars, maiúscula, minúscula, número, símbolo)"
		"PASSWORD_MISMATCH": return "As senhas não coincidem"
		"TERMS_NOT_ACCEPTED": return "Você deve aceitar os Termos de Serviço"
		"PRIVACY_NOT_ACCEPTED": return "Você deve aceitar a Política de Privacidade"
		"EMPTY_PASSWORD": return "Digite sua senha"
		"USER_NOT_FOUND": return "Conta não encontrada"
		"WRONG_PASSWORD": return "Senha incorreta"
		"EMAIL_ALREADY_EXISTS": return "Este e-mail já está cadastrado"
		"TOO_MANY_REQUESTS": return "Muitas tentativas. Tente novamente mais tarde"
		"NETWORK_ERROR": return "Erro de conexão. Verifique sua internet"
		"FIREBASE_ERROR": return "Erro no servidor. Tente novamente"
		"GOOGLE_SIGN_IN_FAILED": return "Falha no login com Google"
		"GOOGLE_NOT_AVAILABLE": return "Login com Google não disponível"
		"GOOGLE_ERROR": return "Erro no login com Google"
		_: return original

func _on_auth_success(user_data: Dictionary) -> void:
	_set_loading(false)
	_show_success("Login realizado com sucesso!")
	await get_tree().create_timer(0.5).timeout
	_on_login_success(user_data)

func _on_login_success(user_data: Dictionary) -> void:
	# Carregar dados do jogador
	GameData.load_player_data(user_data.uid)

	# Mudar para tela principal do jogo
	UIManager.change_scene("res://scenes/main_menu.tscn")

func _on_password_reset_sent(email: String) -> void:
	_set_loading(false)
	_show_success("E-mail de recuperação enviado para %s" % email)

func _on_password_reset_error(error: String) -> void:
	_set_loading(false)
	_show_error("Erro ao enviar recuperação: %s" % error)

func _on_player_id_created(player_id: String) -> void:
	_set_loading(false)
	_show_success("Conta criada com ID: %s" % player_id)

func _on_player_id_error(error: String) -> void:
	_set_loading(false)
	_show_error(error)

func _on_player_id_login_success(user_data: Dictionary) -> void:
	_on_auth_success(user_data)

func _on_player_id_login_error(error: String) -> void:
	_set_loading(false)
	_show_error(error)

func _on_register_screen_closed() -> void:
	# Callback quando tela de registro fecha
	email_edit.grab_focus()

func _exit_tree() -> void:
	# Desconectar sinais
	AuthManager.auth_state_changed.disconnect(_on_auth_state_changed)
	AuthManager.auth_error.disconnect(_on_auth_error)
	AuthManager.auth_success.disconnect(_on_auth_success)
	AuthManager.password_reset_sent.disconnect(_on_password_reset_sent)
	AuthManager.password_reset_error.disconnect(_on_password_reset_error)
	AuthManager.player_id_created.disconnect(_on_player_id_created)
	AuthManager.player_id_error.disconnect(_on_player_id_error)
	AuthManager.player_id_login_success.disconnect(_on_player_id_login_success)
	AuthManager.player_id_login_error.disconnect(_on_player_id_login_error)