extends Node

signal scene_change_requested(scene_path: String)
signal show_loading(visible: bool, message: String)
signal show_notification(message: String, type: String)
signal show_confirmation(title: String, message: String, confirm_callback: Callable, cancel_callback: Callable)

var _current_scene: Node = null
var _loading_scene: PackedScene
var _notification_scene: PackedScene
var _confirmation_scene: PackedScene

func _ready() -> void:
	# A cena inicial (bootstrap) já foi carregada pela engine
	_current_scene = get_tree().current_scene
	_loading_scene = load("res://scenes/ui/loading.tscn")
	_notification_scene = load("res://scenes/ui/notification.tscn")
	_confirmation_scene = load("res://scenes/ui/confirmation.tscn")

	show_loading.connect(_on_show_loading)
	show_notification.connect(_on_show_notification)
	show_confirmation.connect(_on_show_confirmation)

func change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("Cena não encontrada: " + scene_path)
		return

	if _current_scene != null and is_instance_valid(_current_scene):
		var tween := create_tween()
		tween.tween_property(_current_scene, "modulate:a", 0.0, 0.2)
		tween.tween_callback(_do_change_scene.bind(scene_path))
	else:
		_do_change_scene(scene_path)

## Troca de cena sem fade da cena inteira: a nova cena entra por cima já opaca e a
## antiga é removida no mesmo quadro. Útil entre telas que compartilham o mesmo fundo
## (login <-> cadastro), evitando a "piscada". change_scene() continua igual.
func change_scene_seamless(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("Cena não encontrada: " + scene_path)
		return

	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Não foi possível carregar a cena: " + scene_path)
		return

	var new_scene := packed.instantiate()
	get_tree().root.add_child(new_scene)

	if _current_scene != null and is_instance_valid(_current_scene):
		_current_scene.queue_free()

	_current_scene = new_scene


func _do_change_scene(scene_path: String) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Não foi possível carregar a cena: " + scene_path)
		return

	var new_scene := packed.instantiate()
	get_tree().root.add_child(new_scene)

	if _current_scene != null and is_instance_valid(_current_scene):
		_current_scene.queue_free()

	_current_scene = new_scene
	_current_scene.modulate.a = 0.0

	var tween := create_tween()
	tween.tween_property(_current_scene, "modulate:a", 1.0, 0.25)

func _on_show_loading(visible: bool, message: String) -> void:
	if _loading_scene == null:
		return

	var existing := get_tree().root.find_child("LoadingOverlay", true, false)

	if visible:
		if existing == null:
			existing = _loading_scene.instantiate()
			existing.name = "LoadingOverlay"
			get_tree().root.add_child(existing)

		if existing.has_method("show_loading"):
			existing.show_loading(message)
	else:
		if existing != null and existing.has_method("hide_loading"):
			existing.hide_loading()

func _on_show_notification(message: String, type: String) -> void:
	if _notification_scene == null:
		print(message)
		return

	var toast := _notification_scene.instantiate()
	get_tree().root.add_child(toast)

	if toast.has_method("show_notification"):
		toast.show_notification(message, type)

func _on_show_confirmation(
	title: String,
	message: String,
	confirm_callback: Callable,
	cancel_callback: Callable
) -> void:
	if _confirmation_scene == null:
		return

	var confirmation := _confirmation_scene.instantiate()
	confirmation.name = "ConfirmationOverlay"
	get_tree().root.add_child(confirmation)

	if confirmation.has_method("show_confirmation"):
		confirmation.show_confirmation(
			title,
			message,
			confirm_callback,
			cancel_callback
		)

func get_current_scene() -> Node:
	return _current_scene

func show_error_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "error")

func show_success_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "success")

func show_info_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "info")