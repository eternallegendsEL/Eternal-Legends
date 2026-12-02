extends Control

## Tela Principal do Menu (pós-login)

@onready var background: TextureRect = %Background
@onready var player_name: Label = %PlayerName
@onready var player_level: Label = %PlayerLevel
@onready var player_exp_bar: ProgressBar = %PlayerExpBar
@onready var exp_text: Label = %ExpText
@onready var play_btn: Button = %PlayBtn
@onready var character_btn: Button = %CharacterBtn
@onready var inventory_btn: Button = %InventoryBtn
@onready var guild_btn: Button = %GuildBtn
@onready var friends_btn: Button = %FriendsBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var logout_btn: Button = %LogoutBtn
@onready var notification_badge: Label = %NotificationBadge
@onready var version_label: Label = %VersionLabel

var _current_user: Dictionary = {}
var _loading_farm := false

func _ready() -> void:
	_setup_ui()
	_connect_signals()
	_load_player_data()
	_entrance_animation()

func _setup_ui() -> void:
	var font_path := "res://assets/fonts/MedievalSharp-Regular.ttf"
	if ResourceLoader.exists(font_path):
		var font := load(font_path) as Font
		if font:
			add_theme_font_override("font", font)

	version_label.text = "v%s" % ProjectSettings.get_setting(
		"application/config/version",
		"0.1.0"
	)

func _connect_signals() -> void:
	play_btn.pressed.connect(_on_play_pressed)
	character_btn.pressed.connect(_on_character_pressed)
	inventory_btn.pressed.connect(_on_inventory_pressed)
	guild_btn.pressed.connect(_on_guild_pressed)
	friends_btn.pressed.connect(_on_friends_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	logout_btn.pressed.connect(_on_logout_pressed)

	if not GameData.data_changed.is_connected(_on_data_changed):
		GameData.data_changed.connect(_on_data_changed)

	if not AuthManager.auth_state_changed.is_connected(_on_auth_state_changed):
		AuthManager.auth_state_changed.connect(_on_auth_state_changed)

func _load_player_data() -> void:
	var user: Dictionary = AuthManager.get_current_user()

	if not user.is_empty():
		_current_user = user
		_update_ui(user)

	var data: Dictionary = GameData.get_player_data()
	if not data.is_empty():
		_update_stats(data)

func _update_ui(user: Dictionary) -> void:
	var display_name := str(
		user.get("displayName", user.get("player_id", "Aventureiro"))
	)

	player_name.text = display_name

	var player_id := str(user.get("player_id", ""))
	if not player_id.is_empty() and player_id != display_name:
		player_name.text += " (%s)" % player_id

func _update_stats(data: Dictionary) -> void:
	var level := int(data.get("level", 1))
	var exp := float(data.get("experience", 0))
	var exp_max := float(data.get("experience_max", 100))

	player_level.text = "Nível %d" % level
	player_exp_bar.max_value = maxf(exp_max, 1.0)
	player_exp_bar.value = exp
	exp_text.text = "%d / %d XP" % [int(exp), int(exp_max)]

func _on_data_changed(path: String, value: Variant) -> void:
	if path.begins_with("player_data."):
		var data: Dictionary = GameData.get_player_data()
		_update_stats(data)

func _on_auth_state_changed(user_data: Dictionary) -> void:
	if user_data.is_empty():
		UIManager.change_scene("res://scenes/login.tscn")
	else:
		_current_user = user_data
		_update_ui(user_data)

func _entrance_animation() -> void:
	modulate = Color(1, 1, 1, 0)

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.4)

	var buttons: Array[Button] = [
		play_btn,
		character_btn,
		inventory_btn,
		guild_btn,
		friends_btn,
		settings_btn,
		logout_btn
	]

	for i in range(buttons.size()):
		var btn: Button = buttons[i]
		btn.modulate = Color(1, 1, 1, 0)
		btn.scale = Vector2(0.8, 0.8)

		var btn_tween := create_tween()
		btn_tween.set_parallel(true)
		btn_tween.tween_property(
			btn,
			"modulate:a",
			1.0,
			0.3
		).set_delay(0.1 + float(i) * 0.05)

		btn_tween.tween_property(
			btn,
			"scale",
			Vector2.ONE,
			0.3
		).set_delay(0.1 + float(i) * 0.05).set_trans(
			Tween.TRANS_BACK
		).set_ease(Tween.EASE_OUT)

func _on_play_pressed() -> void:
	if _loading_farm:
		return
	_loading_farm = true
	play_btn.disabled = true
	UIManager.show_loading.emit(true, "Preparando os arquivos da fazenda...")
	var farm_ready: bool = await ContentManager.ensure_pack("farm")
	UIManager.show_loading.emit(false, "")
	_loading_farm = false
	play_btn.disabled = false
	if farm_ready:
		UIManager.change_scene("res://scenes/farm.tscn")
	else:
		UIManager.show_notification.emit(
			"Não foi possível baixar os arquivos da fazenda. Verifique sua conexão e tente novamente.",
			"error"
		)

func _on_character_pressed() -> void:
	UIManager.show_notification.emit(
		"Tela de personagem em desenvolvimento",
		"info"
	)

func _on_inventory_pressed() -> void:
	UIManager.show_notification.emit(
		"Inventário em desenvolvimento",
		"info"
	)

func _on_guild_pressed() -> void:
	UIManager.show_notification.emit(
		"Guildas em desenvolvimento",
		"info"
	)

func _on_friends_pressed() -> void:
	UIManager.show_notification.emit(
		"Lista de amigos em desenvolvimento",
		"info"
	)

func _on_settings_pressed() -> void:
	UIManager.show_notification.emit(
		"Configurações em desenvolvimento",
		"info"
	)

func _on_logout_pressed() -> void:
	UIManager.show_confirmation.emit(
		"Sair da Conta",
		"Tem certeza que deseja sair?",
		Callable(self, "_confirm_logout"),
		Callable(self, "_cancel_logout")
	)

func _confirm_logout() -> void:
	AuthManager.sign_out()

func _cancel_logout() -> void:
	pass

func _exit_tree() -> void:
	if GameData.data_changed.is_connected(_on_data_changed):
		GameData.data_changed.disconnect(_on_data_changed)

	if AuthManager.auth_state_changed.is_connected(_on_auth_state_changed):
		AuthManager.auth_state_changed.disconnect(_on_auth_state_changed)