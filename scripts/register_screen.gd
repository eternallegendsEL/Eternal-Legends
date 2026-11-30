extends Control

@onready var error_label: Label = %ErrorLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_spinner: ProgressBar = %LoadingSpinner
@onready var loading_text: Label = %LoadingText

var email_edit: LineEdit
var player_id_edit: LineEdit
var password_edit: LineEdit
var confirm_edit: LineEdit
var terms_check: CheckBox
var privacy_check: CheckBox

var register_email_btn: Button
var register_id_btn: Button
var google_btn: Button
var back_btn: Button
var show_password_btn: Button

var password_visible := false
var is_loading := false
var loading_tween: Tween
var message_tween: Tween


func _ready() -> void:
	_build_interface()
	_connect_signals()
	_connect_auth_signals()

	loading_overlay.visible = false
	error_label.visible = false

	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.35)


func _build_interface() -> void:
	var panel := PanelContainer.new()
	panel.name = "RegisterPanel"
	panel.anchor_left = 0.10
	panel.anchor_top = 0.035
	panel.anchor_right = 0.90
	panel.anchor_bottom = 0.89
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.035, 0.075, 0.96)
	panel_style.border_color = Color(0.95, 0.65, 0.18, 0.9)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	panel_style.shadow_color = Color(0, 0, 0, 0.5)
	panel_style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", panel_style)

	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.name = "RegisterScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var content := VBoxContainer.new()
	content.name = "RegisterContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	content.add_child(margin)

	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	margin.add_child(form)

	back_btn = _make_button("← VOLTAR AO LOGIN", 42)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(back_btn)

	var title := Label.new()
	title.text = "CRIAR CONTA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.35))
	form.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Comece sua jornada em Eternal Legends"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
	form.add_child(subtitle)

	_add_separator(form)

	_add_label(form, "E-mail")
	email_edit = _make_line_edit("seu@email.com")
	email_edit.keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	form.add_child(email_edit)

	_add_label(form, "ID do jogador")
	player_id_edit = _make_line_edit("Escolha seu ID (3 a 20 caracteres)")
	player_id_edit.max_length = 20
	form.add_child(player_id_edit)

	var id_info := Label.new()
	id_info.text = "Use apenas letras e números no ID."
	id_info.add_theme_font_size_override("font_size", 14)
	id_info.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	form.add_child(id_info)

	_add_label(form, "Senha")
	var password_row := HBoxContainer.new()
	password_row.add_theme_constant_override("separation", 6)
	form.add_child(password_row)

	password_edit = _make_line_edit("Mínimo de 8 caracteres")
	password_edit.secret = true
	password_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	password_row.add_child(password_edit)

	show_password_btn = _make_button("VER", 48)
	show_password_btn.custom_minimum_size.x = 66
	password_row.add_child(show_password_btn)

	_add_label(form, "Confirmar senha")
	confirm_edit = _make_line_edit("Digite novamente sua senha")
	confirm_edit.secret = true
	form.add_child(confirm_edit)

	_add_separator(form)

	terms_check = CheckBox.new()
	terms_check.text = "Aceito os Termos de Serviço"
	terms_check.add_theme_font_size_override("font_size", 16)
	terms_check.add_theme_color_override("font_color", Color.WHITE)
	form.add_child(terms_check)

	privacy_check = CheckBox.new()
	privacy_check.text = "Aceito a Política de Privacidade"
	privacy_check.add_theme_font_size_override("font_size", 16)
	privacy_check.add_theme_color_override("font_color", Color.WHITE)
	form.add_child(privacy_check)

	register_email_btn = _make_button("CRIAR CONTA COM E-MAIL", 52)
	form.add_child(register_email_btn)

	register_id_btn = _make_button("CRIAR CONTA COM ID DO JOGADOR", 52)
	form.add_child(register_id_btn)

	var google_separator := Label.new()
	google_separator.text = "OU"
	google_separator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	google_separator.add_theme_font_size_override("font_size", 15)
	google_separator.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	form.add_child(google_separator)

	google_btn = _make_button("CONTINUAR COM GOOGLE", 50)
	form.add_child(google_btn)


func _make_line_edit(placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.custom_minimum_size = Vector2(0, 47)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.placeholder_text = placeholder
	field.add_theme_font_size_override("font_size", 17)
	field.add_theme_color_override("font_color", Color.WHITE)
	field.add_theme_color_override(
		"font_placeholder_color",
		Color(0.65, 0.68, 0.76)
	)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.085, 0.15, 1)
	style.border_color = Color(0.3, 0.43, 0.62, 1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7

	field.add_theme_stylebox_override("normal", style)
	field.add_theme_stylebox_override("focus", style)

	return field


func _make_button(button_text: String, button_height: float) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(0, button_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_ALL

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.16, 0.27, 1)
	normal.border_color = Color(0.85, 0.58, 0.18, 1)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.25, 0.39, 1)
	hover.border_color = Color(1, 0.82, 0.35, 1)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.04, 0.09, 0.17, 1)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(1, 0.91, 0.68))
	button.add_theme_color_override("font_hover_color", Color.WHITE)

	return button


func _add_label(parent: VBoxContainer, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	parent.add_child(label)


func _add_separator(parent: VBoxContainer) -> void:
	var separator := HSeparator.new()
	separator.modulate = Color(1, 0.75, 0.25, 0.65)
	parent.add_child(separator)


func _connect_signals() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	show_password_btn.pressed.connect(_on_show_password_pressed)
	register_email_btn.pressed.connect(_on_register_email_pressed)
	register_id_btn.pressed.connect(_on_register_id_pressed)
	google_btn.pressed.connect(_on_google_pressed)


func _connect_auth_signals() -> void:
	if not AuthManager.auth_error.is_connected(_on_auth_error):
		AuthManager.auth_error.connect(_on_auth_error)

	if not AuthManager.auth_success.is_connected(_on_auth_success):
		AuthManager.auth_success.connect(_on_auth_success)

	if not AuthManager.player_id_created.is_connected(_on_player_id_created):
		AuthManager.player_id_created.connect(_on_player_id_created)

	if not AuthManager.player_id_error.is_connected(_on_player_id_error):
		AuthManager.player_id_error.connect(_on_player_id_error)


func _on_back_pressed() -> void:
	if is_loading:
		return

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(
		func() -> void:
			UIManager.change_scene("res://scenes/login.tscn")
	)


func _on_show_password_pressed() -> void:
	password_visible = not password_visible
	password_edit.secret = not password_visible
	confirm_edit.secret = not password_visible
	show_password_btn.text = "OCULTAR" if password_visible else "VER"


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


func _validate_common_fields() -> bool:
	var password := password_edit.text
	var confirmation := confirm_edit.text

	if password.is_empty() or confirmation.is_empty():
		_show_error("Preencha a senha e a confirmação.")
		return false

	if not _validate_password(password):
		_show_error("A senha precisa ter 8 caracteres, maiúscula, minúscula, número e símbolo.")
		return false

	if password != confirmation:
		_show_error("As senhas não coincidem.")
		return false

	if not terms_check.button_pressed or not privacy_check.button_pressed:
		_show_error("Aceite os Termos e a Política de Privacidade.")
		return false

	return true


func _on_register_email_pressed() -> void:
	var email := email_edit.text.strip_edges()

	if not _validate_common_fields():
		return

	if not _validate_email(email):
		_show_error("Digite um endereço de e-mail válido.")
		email_edit.grab_focus()
		return

	_set_loading(true, "Criando sua conta...")
	AuthManager.sign_up_email(
		email,
		password_edit.text,
		confirm_edit.text,
		terms_check.button_pressed,
		privacy_check.button_pressed
	)


func _on_register_id_pressed() -> void:
	var player_id := player_id_edit.text.strip_edges()

	if not _validate_common_fields():
		return

	if not _validate_player_id(player_id):
		_show_error("O ID deve ter de 3 a 20 caracteres, usando apenas letras e números.")
		player_id_edit.grab_focus()
		return

	_set_loading(true, "Verificando seu ID...")
	AuthManager.create_player_id(
		player_id,
		password_edit.text,
		confirm_edit.text
	)


func _on_google_pressed() -> void:
	if not terms_check.button_pressed or not privacy_check.button_pressed:
		_show_error("Aceite os Termos e a Política de Privacidade.")
		return

	_set_loading(true, "Conectando com Google...")
	AuthManager.sign_in_google()


func _set_loading(value: bool, message: String = "") -> void:
	is_loading = value
	loading_overlay.visible = value

	back_btn.disabled = value
	register_email_btn.disabled = value
	register_id_btn.disabled = value
	google_btn.disabled = value
	show_password_btn.disabled = value

	if loading_tween and loading_tween.is_running():
		loading_tween.kill()

	if value:
		loading_text.text = message
		loading_spinner.value = 0

		loading_tween = create_tween()
		loading_tween.tween_property(
			loading_spinner,
			"value",
			100.0,
			1.0
		)
		loading_tween.set_loops()
	else:
		loading_spinner.value = 0


func _show_error(message: String) -> void:
	_show_message(message, Color(1, 0.38, 0.35, 1))


func _show_success(message: String) -> void:
	_show_message(message, Color(0.45, 1, 0.55, 1))


func _show_message(message: String, color: Color) -> void:
	if message_tween and message_tween.is_running():
		message_tween.kill()

	error_label.text = message
	error_label.add_theme_color_override("font_color", color)
	error_label.visible = true
	error_label.modulate.a = 0.0

	message_tween = create_tween()
	message_tween.tween_property(error_label, "modulate:a", 1.0, 0.2)
	message_tween.tween_interval(4.0)
	message_tween.tween_property(error_label, "modulate:a", 0.0, 0.4)
	message_tween.tween_callback(
		func() -> void:
			error_label.visible = false
	)


func _on_auth_error(code: String, message: String) -> void:
	_set_loading(false)

	match code:
		"INVALID_EMAIL":
			_show_error("E-mail inválido.")
		"WEAK_PASSWORD":
			_show_error("A senha escolhida é muito fraca.")
		"EMAIL_ALREADY_EXISTS":
			_show_error("Este e-mail já está cadastrado.")
		"TOO_MANY_REQUESTS":
			_show_error("Muitas tentativas. Tente novamente mais tarde.")
		"GOOGLE_NOT_AVAILABLE":
			_show_error("O acesso pelo Google ainda não está disponível.")
		_:
			_show_error(message)


func _on_auth_success(_user_data: Dictionary) -> void:
	_set_loading(false)
	_show_success("Conta criada com sucesso!")

	await get_tree().create_timer(0.8).timeout
	_on_back_pressed()


func _on_player_id_created(player_id: String) -> void:
	_set_loading(false)
	_show_success("Conta criada! Seu ID é: " + player_id)

	await get_tree().create_timer(1.0).timeout
	_on_back_pressed()


func _on_player_id_error(error: String) -> void:
	_set_loading(false)
	_show_error(error)


func _exit_tree() -> void:
	if loading_tween and loading_tween.is_running():
		loading_tween.kill()

	if AuthManager.auth_error.is_connected(_on_auth_error):
		AuthManager.auth_error.disconnect(_on_auth_error)

	if AuthManager.auth_success.is_connected(_on_auth_success):
		AuthManager.auth_success.disconnect(_on_auth_success)

	if AuthManager.player_id_created.is_connected(_on_player_id_created):
		AuthManager.player_id_created.disconnect(_on_player_id_created)

	if AuthManager.player_id_error.is_connected(_on_player_id_error):
		AuthManager.player_id_error.disconnect(_on_player_id_error)