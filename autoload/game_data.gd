extends Node

## Armazenamento de dados do jogo em tempo de execução
## Dados do jogador, inventário, progresso, configurações

signal data_changed(key: String, value: Variant)
signal player_data_loaded(player_data: Dictionary)
signal player_data_saved()

var _player_data: Dictionary = {}
var _game_settings: Dictionary = {}
var _is_dirty: bool = false

const SETTINGS_FILE = "user://game_settings.cfg"
const PLAYER_DATA_FILE = "user://player_data_%s.cfg"

func _ready() -> void:
	_load_settings()
	# Dados do jogador são carregados após autenticação

func _load_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_FILE)
	if err == OK:
		_game_settings = {
			"music_volume": config.get_value("audio", "music_volume", 0.7),
			"sfx_volume": config.get_value("audio", "sfx_volume", 1.0),
			"graphics_quality": config.get_value("graphics", "quality", "high"),
			"language": config.get_value("general", "language", "pt_BR"),
			"show_fps": config.get_value("debug", "show_fps", false),
			"auto_save": config.get_value("general", "auto_save", true),
			"vibration": config.get_value("controls", "vibration", true),
			"touch_sensitivity": config.get_value("controls", "touch_sensitivity", 1.0)
		}
	else:
		_reset_default_settings()

func _reset_default_settings() -> void:
	_game_settings = {
		"music_volume": 0.7,
		"sfx_volume": 1.0,
		"graphics_quality": "high",
		"language": "pt_BR",
		"show_fps": false,
		"auto_save": true,
		"vibration": true,
		"touch_sensitivity": 1.0
	}
	_save_settings()

func _save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "music_volume", _game_settings.music_volume)
	config.set_value("audio", "sfx_volume", _game_settings.sfx_volume)
	config.set_value("graphics", "quality", _game_settings.graphics_quality)
	config.set_value("general", "language", _game_settings.language)
	config.set_value("debug", "show_fps", _game_settings.show_fps)
	config.set_value("general", "auto_save", _game_settings.auto_save)
	config.set_value("controls", "vibration", _game_settings.vibration)
	config.set_value("controls", "touch_sensitivity", _game_settings.touch_sensitivity)

	config.save(SETTINGS_FILE)

func load_player_data(uid: String) -> void:
	"""Carrega dados do jogador do arquivo local (cache)"""
	var file_path = PLAYER_DATA_FILE % uid
	var config = ConfigFile.new()
	var err = config.load(file_path)

	if err == OK:
		_player_data = {
			"uid": config.get_value("player", "uid", uid),
			"email": config.get_value("player", "email", ""),
			"display_name": config.get_value("player", "display_name", ""),
			"player_id": config.get_value("player", "player_id", ""),
			"level": config.get_value("player", "level", 1),
			"experience": config.get_value("player", "experience", 0),
			"experience_max": config.get_value("player", "experience_max", 100),
			"currency_gold": config.get_value("player", "currency_gold", 0),
			"currency_gems": config.get_value("player", "currency_gems", 0),
			"current_hp": config.get_value("player", "current_hp", 100),
			"max_hp": config.get_value("player", "max_hp", 100),
			"current_mp": config.get_value("player", "current_mp", 50),
			"max_mp": config.get_value("player", "max_mp", 50),
			"attack": config.get_value("player", "attack", 10),
			"defense": config.get_value("player", "defense", 5),
			"speed": config.get_value("player", "speed", 10),
			"inventory": _parse_inventory(config.get_value("player", "inventory", "")),
			"equipment": _parse_equipment(config.get_value("player", "equipment", "")),
			"skills": _parse_skills(config.get_value("player", "skills", "")),
			"quests": _parse_quests(config.get_value("player", "quests", "")),
			"last_save": config.get_value("player", "last_save", 0)
		}
	else:
		_create_default_player_data(uid)

	player_data_loaded.emit(_player_data)

func _create_default_player_data(uid: String) -> void:
	_player_data = {
		"uid": uid,
		"email": "",
		"display_name": "Aventureiro",
		"player_id": "",
		"level": 1,
		"experience": 0,
		"experience_max": 100,
		"currency_gold": 100,
		"currency_gems": 0,
		"current_hp": 100,
		"max_hp": 100,
		"current_mp": 50,
		"max_mp": 50,
		"attack": 10,
		"defense": 5,
		"speed": 10,
		"inventory": [],
		"equipment": {
			"weapon": null,
			"armor": null,
			"helmet": null,
			"boots": null,
			"accessory1": null,
			"accessory2": null
		},
		"skills": [],
		"quests": [],
		"last_save": 0
	}
	_is_dirty = true

func save_player_data(uid: String) -> void:
	"""Salva dados do jogador localmente"""
	if not _is_dirty:
		return

	var file_path = PLAYER_DATA_FILE % uid
	var config = ConfigFile.new()

	config.set_value("player", "uid", _player_data.uid)
	config.set_value("player", "email", _player_data.email)
	config.set_value("player", "display_name", _player_data.display_name)
	config.set_value("player", "player_id", _player_data.player_id)
	config.set_value("player", "level", _player_data.level)
	config.set_value("player", "experience", _player_data.experience)
	config.set_value("player", "experience_max", _player_data.experience_max)
	config.set_value("player", "currency_gold", _player_data.currency_gold)
	config.set_value("player", "currency_gems", _player_data.currency_gems)
	config.set_value("player", "current_hp", _player_data.current_hp)
	config.set_value("player", "max_hp", _player_data.max_hp)
	config.set_value("player", "current_mp", _player_data.current_mp)
	config.set_value("player", "max_mp", _player_data.max_mp)
	config.set_value("player", "attack", _player_data.attack)
	config.set_value("player", "defense", _player_data.defense)
	config.set_value("player", "speed", _player_data.speed)
	config.set_value("player", "inventory", _serialize_inventory(_player_data.inventory))
	config.set_value("player", "equipment", _serialize_equipment(_player_data.equipment))
	config.set_value("player", "skills", _serialize_skills(_player_data.skills))
	config.set_value("player", "quests", _serialize_quests(_player_data.quests))
	config.set_value("player", "last_save", Time.get_unix_time_from_system())

	var err = config.save(file_path)
	if err == OK:
		_is_dirty = false
		player_data_saved.emit()
	else:
		push_error("Erro ao salvar dados do jogador: %s" % err)

func sync_with_server(uid: String, id_token: String) -> void:
	"""Sincroniza dados com Firestore"""
	# Implementar sincronização bidirecional com servidor
	pass

func get_player_data() -> Dictionary:
	return _player_data.duplicate(true)

func get_setting(key: String) -> Variant:
	return _game_settings.get(key, null)

func set_setting(key: String, value: Variant) -> void:
	if _game_settings.has(key) and _game_settings[key] != value:
		_game_settings[key] = value
		_save_settings()
		data_changed.emit("setting_" + key, value)

func set_player_data(key: String, value: Variant) -> void:
	if _player_data.has(key) and _player_data[key] != value:
		_player_data[key] = value
		_is_dirty = true
		data_changed.emit(key, value)

	# Auto-save se habilitado
	if _game_settings.auto_save:
		save_player_data(_player_data.uid)

func add_experience(amount: int) -> void:
	var new_exp = _player_data.experience + amount
	var leveled_up = false

	while new_exp >= _player_data.experience_max:
		new_exp -= _player_data.experience_max
		_player_data.level += 1
		_player_data.experience_max = int(_player_data.experience_max * 1.5)
		_player_data.max_hp += 10
		_player_data.max_mp += 5
		_player_data.attack += 2
		_player_data.defense += 1
		_player_data.speed += 1
		leveled_up = true

	_player_data.experience = new_exp
	_is_dirty = true

	if leveled_up:
		data_changed.emit("level_up", _player_data.level)
		get_node("/root/UIManager").show_notification.emit("Subiu para o nível %d!" % _player_data.level, "success")

func add_gold(amount: int) -> void:
	_player_data.currency_gold += amount
	_is_dirty = true
	data_changed.emit("currency_gold", _player_data.currency_gold)

func add_gems(amount: int) -> void:
	_player_data.currency_gems += amount
	_is_dirty = true
	data_changed.emit("currency_gems", _player_data.currency_gems)

func spend_gold(amount: int) -> bool:
	if _player_data.currency_gold >= amount:
		_player_data.currency_gold -= amount
		_is_dirty = true
		data_changed.emit("currency_gold", _player_data.currency_gold)
		return true
	return false

func spend_gems(amount: int) -> bool:
	if _player_data.currency_gems >= amount:
		_player_data.currency_gems -= amount
		_is_dirty = true
		data_changed.emit("currency_gems", _player_data.currency_gems)
		return true
	return false

func heal(amount: int) -> void:
	_player_data.current_hp = min(_player_data.current_hp + amount, _player_data.max_hp)
	_is_dirty = true
	data_changed.emit("current_hp", _player_data.current_hp)

func restore_mana(amount: int) -> void:
	_player_data.current_mp = min(_player_data.current_mp + amount, _player_data.max_mp)
	_is_dirty = true
	data_changed.emit("current_mp", _player_data.current_mp)

func take_damage(amount: int) -> void:
	_player_data.current_hp = max(_player_data.current_hp - amount, 0)
	_is_dirty = true
	data_changed.emit("current_hp", _player_data.current_hp)

	if _player_data.current_hp <= 0:
		_on_player_death()

func _on_player_death() -> void:
	# Lógica de morte do jogador
	get_node("/root/UIManager").show_notification.emit("Você foi derrotado!", "error")

# Serialização helpers

func _serialize_inventory(inventory: Array) -> String:
	var items = []
	for item in inventory:
		items.append("%s:%d:%d" % [item.item_id, item.quantity, item.slot])
	return ",".join(items)

func _parse_inventory(data: String) -> Array:
	var inventory = []
	if data == "":
		return inventory

	for item_str in data.split(","):
		var parts = item_str.split(":")
		if parts.size() >= 3:
			inventory.append({
				"item_id": parts[0],
				"quantity": int(parts[1]),
				"slot": int(parts[2])
			})
	return inventory

func _serialize_equipment(equipment: Dictionary) -> String:
	var parts = []
	for slot in ["weapon", "armor", "helmet", "boots", "accessory1", "accessory2"]:
		var item = equipment.get(slot)
		if item:
			parts.append("%s:%s" % [slot, item.item_id])
		else:
			parts.append("%s:" % slot)
	return ",".join(parts)

func _parse_equipment(data: String) -> Dictionary:
	var equipment = {
		"weapon": null, "armor": null, "helmet": null,
		"boots": null, "accessory1": null, "accessory2": null
	}
	if data == "":
		return equipment

	for part in data.split(","):
		var kv = part.split(":")
		if kv.size() == 2 and kv[1] != "":
			equipment[kv[0]] = {"item_id": kv[1]}
	return equipment

func _serialize_skills(skills: Array) -> String:
	return ",".join(skills)

func _parse_skills(data: String) -> Array:
	if data == "":
		return []
	return data.split(",")

func _serialize_quests(quests: Array) -> String:
	var qdata = []
	for quest in quests:
		qdata.append("%s:%d:%s" % [quest.quest_id, quest.progress, quest.state])
	return ",".join(qdata)

func _parse_quests(data: String) -> Array:
	var quests = []
	if data == "":
		return quests

	for qstr in data.split(","):
		var parts = qstr.split(":")
		if parts.size() >= 3:
			quests.append({
				"quest_id": parts[0],
				"progress": int(parts[1]),
				"state": parts[2]
			})
	return quests