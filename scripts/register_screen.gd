extends "res://scripts/ui/auth_screen_base.gd"
## Tela de Cadastro — Eternal Legends (tela única, sem abas nem etapas).
##
## Regra da conta (usa só métodos existentes do AuthManager):
##   - e-mail preenchido  -> AuthManager.sign_up_email(...)
##   - ID do jogador      -> AuthManager.create_player_id(...)
## Preencha apenas um dos dois. Sinais usados: auth_success, auth_error,
## player_id_created e player_id_error.

var email_edit: LineEdit
var player_id_edit: LineEdit
var password_edit: LineEdit
var confirm_edit: LineEdit
var terms_check: CheckBox
var privacy_check: CheckBox
var register_btn: Button
var google_btn: Button
var back_btn: Button

var password_visible := false
var _eye_buttons: Array[Button] = []
var _creating_with_id := false
var _done := false


func _ready() -> void:
	_setup_backdrop()
	_build_form()
	_build_busy_overlay()
	_build_toast()
	_add_version_label()
	_connect_auth()
	_play_entrance()


# ----------------------------------------------------------------------- UI

func _build_form() -> void:
	# Mesma geometria do painel de login (0.55 .. 0.97 de largura).
	var form := _build_framed_form(0.55, 0.06, 0.97, 0.94, 12)

	var title := UI.make_label("CRIAR CONTA", 56, UI.GOLD_LIGHT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 8)
	form.add_child(title)

	email_edit = UI.make_line_edit("E-mail", Glyph.Kind.MAIL, 80.0)
	email_edit.name = "EmailEdit"
	email_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	form.add_child(email_edit)

	player_id_edit = UI.make_line_edit("ou ID do jogador", Glyph.Kind.USER, 80.0)
	player_id_edit.name = "PlayerIdEdit"
	player_id_edit.max_length = 20
	form.add_child(player_id_edit)

	password_edit = UI.make_line_edit("Senha", Glyph.Kind.LOCK, 80.0)
	password_edit.name = "PasswordEdit"
	password_edit.secret = true
	_eye_buttons.append(UI.add_eye_toggle(password_edit))
	form.add_child(password_edit)

	confirm_edit = UI.make_line_edit("Confirmar senha", Glyph.Kind.LOCK, 80.0)
	confirm_edit.name = "ConfirmEdit"
	confirm_edit.secret = true
	_eye_buttons.append(UI.add_eye_toggle(confirm_edit))
	form.add_child(confirm_edit)

	var hint := UI.make_label(
		"Preencha só e-mail OU ID (com ID não há recuperação por e-mail). Senha: 8+ caracteres com maiúscula, minúscula, número e símbolo.",
		22, UI.TEXT_DIM
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(hint)

	terms_check = UI.make_checkbox("Aceito os Termos de Serviço")
	terms_check.custom_minimum_size = Vector2(0, 60)
	form.add_child(terms_check)
	privacy_check = UI.make_checkbox("Aceito a Política de Privacidade")
	privacy_check.custom_minimum_size = Vector2(0, 60)
	form.add_child(privacy_check)

	register_btn = UI.make_button("CRIAR CONTA", UI.BtnKind.PRIMARY, 96, 40)
	register_btn.name = "RegisterBtn"
	form.add_child(register_btn)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	form.add_child(bottom)

	google_btn = UI.make_button("Google", UI.BtnKind.SECONDARY, 80, 30)
	google_btn.name = "GoogleBtn"
	var g := UI.glyph(Glyph.Kind.GOOGLE, Color.WHITE, 44.0)
	google_btn.add_child(g)
	UI.place_left_center(g, 28.0, 44.0, 44.0)
	bottom.add_child(google_btn)

	back_btn = UI.make_button("VOLTAR AO LOGIN", UI.BtnKind.ACCENT, 80, 26)
	back_btn.name = "BackBtn"
	var arrow := UI.glyph(Glyph.Kind.ARROW_LEFT, Color.WHITE, 40.0)
	back_btn.add_child(arrow)
	UI.place_left_center(arrow, 20.0, 40.0, 40.0)
	bottom.add_child(back_btn)

	# Ligações.
	for eye in _eye_buttons:
		eye.pressed.connect(_toggle_password_visibility)
	register_btn.pressed.connect(_on_register_pressed)
	google_btn.pressed.connect(_on_google_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	email_edit.text_submitted.connect(func(_t: String) -> void:
		password_edit.grab_focus()
	)
	player_id_edit.text_submitted.connect(func(_t: String) -> void:
		password_edit.grab_focus()
	)
	password_edit.text_submitted.connect(func(_t: String) -> void:
		confirm_edit.grab_focus()
	)
	confirm_edit.text_submitted.connect(func(_t: String) -> void:
		_on_register_pressed()
	)

	_watch_fields([email_edit, player_id_edit, password_edit, confirm_edit])


func _play_entrance() -> void:
	_slide_in(panel, 90.0, 0.1)
	_stagger(form_root, 0.3)


# ------------------------------------------------------------------- sinais

func _connect_auth() -> void:
	AuthManager.auth_error.connect(_on_auth_error)
	AuthManager.auth_success.connect(_on_auth_success)
	AuthManager.player_id_created.connect(_on_player_id_created)
	AuthManager.player_id_error.connect(_on_player_id_error)


func _exit_tree() -> void:
	var pairs := [
		[AuthManager.auth_error, _on_auth_error],
		[AuthManager.auth_success, _on_auth_success],
		[AuthManager.player_id_created, _on_player_id_created],
		[AuthManager.player_id_error, _on_player_id_error]
	]
	for pair in pairs:
		var sig: Signal = pair[0]
		var cb: Callable = pair[1]
		if sig.is_connected(cb):
			sig.disconnect(cb)


# Botão "voltar" do Android.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_pressed()


# ------------------------------------------------------------------- ações

func _on_back_pressed() -> void:
	if is_busy:
		return
	transition_to("res://scenes/login.tscn")


func _toggle_password_visibility() -> void:
	password_visible = not password_visible
	password_edit.secret = not password_visible
	confirm_edit.secret = not password_visible
	for eye in _eye_buttons:
		UI.set_eye_state(eye, password_visible)


func _clear_errors() -> void:
	for field in [email_edit, player_id_edit, password_edit, confirm_edit]:
		UI.set_field_error(field, false)


func _fail(message: String, fields: Array, focus: Control = null) -> void:
	for field in fields:
		UI.set_field_error(field, true)
	if focus != null:
		focus.grab_focus()
	_show_error(message)


func _on_register_pressed() -> void:
	if is_busy:
		return

	var email := email_edit.text.strip_edges()
	var player_id := player_id_edit.text.strip_edges()
	var password := password_edit.text
	var confirmation := confirm_edit.text
	_clear_errors()

	if email.is_empty() and player_id.is_empty():
		_fail("Informe um e-mail ou escolha um ID de jogador.", [email_edit, player_id_edit], email_edit)
		return

	if not email.is_empty() and not player_id.is_empty():
		_fail("Use apenas um: e-mail OU ID do jogador. Apague um dos campos.", [email_edit, player_id_edit])
		return

	if not email.is_empty() and not _validate_email(email):
		_fail("Digite um endereço de e-mail válido.", [email_edit], email_edit)
		return

	if email.is_empty() and not _validate_player_id(player_id):
		_fail("O ID deve ter de 3 a 20 caracteres, usando apenas letras e números.", [player_id_edit], player_id_edit)
		return

	if password.is_empty() or confirmation.is_empty():
		_fail("Preencha a senha e a confirmação.", [password_edit, confirm_edit], password_edit)
		return

	if not _validate_password(password):
		_fail("A senha precisa ter 8 caracteres, maiúscula, minúscula, número e símbolo.", [password_edit], password_edit)
		return

	if password != confirmation:
		_fail("As senhas não coincidem.", [confirm_edit], confirm_edit)
		return

	if not terms_check.button_pressed:
		_show_error("Aceite os Termos de Serviço para continuar.")
		return

	if not privacy_check.button_pressed:
		_show_error("Aceite a Política de Privacidade para continuar.")
		return

	_done = false
	if not email.is_empty():
		_creating_with_id = false
		_set_busy(true, "Criando sua conta...")
		AuthManager.sign_up_email(
			email,
			password,
			confirmation,
			terms_check.button_pressed,
			privacy_check.button_pressed
		)
	else:
		_creating_with_id = true
		_set_busy(true, "Verificando seu ID...")
		AuthManager.create_player_id(player_id, password, confirmation)


func _on_google_pressed() -> void:
	if is_busy:
		return
	if not terms_check.button_pressed or not privacy_check.button_pressed:
		_show_error("Aceite os Termos e a Política de Privacidade.")
		return
	_creating_with_id = false
	_set_busy(true, "Conectando com Google...")
	AuthManager.sign_in_google()


# ----------------------------------------------------------- respostas Auth

func _on_auth_error(code: String, message: String) -> void:
	_set_busy(false)
	if _creating_with_id and code == "EMAIL_ALREADY_EXISTS":
		UI.set_field_error(player_id_edit, true)
		_show_error("Este ID de jogador já está em uso. Escolha outro.")
		return
	_show_error(_auth_error_text(code, message))


func _on_auth_success(_user_data: Dictionary) -> void:
	# No cadastro por ID, quem conclui é player_id_created (traz o ID).
	if _creating_with_id:
		return
	_finish("Conta criada com sucesso!")


func _on_player_id_created(player_id: String) -> void:
	_finish("Conta criada! Seu ID é: " + player_id)


func _on_player_id_error(message: String) -> void:
	_set_busy(false)
	_show_error(message)


# Mantém o fluxo original: após criar a conta volta ao login (que entra no reino
# automaticamente, pois o AuthManager já está autenticado).
func _finish(message: String) -> void:
	if _done:
		return
	_done = true
	_set_busy(false)
	_show_success(message)
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void:
		transition_to("res://scenes/login.tscn")
	)