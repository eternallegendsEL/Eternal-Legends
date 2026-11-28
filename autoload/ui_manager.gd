extends Node

class_name UIManager

## Gerenciador de UI global
## Controla transições, popups, loading, notificações

signal scene_change_requested(scene_path: String)
signal show_loading(show: bool, message: String = "")
signal show_notification(message: String, type: String = "info", duration: float = 3.0)
signal show_confirmation(title: String, message: String, confirm_callback: Callable, cancel_callback: Callable = null)

var _current_scene: Node = null
var _loading_scene: PackedScene = null
var _notification_scene: PackedScene = null
var _confirmation_scene: PackedScene = null

func _ready() -> void:
	# Carregar cenas de UI comuns
	_loading_scene = preload("res://scenes/ui/loading.tscn")
	_notification_scene = preload("res://scenes/ui/notification.tscn")
	_confirmation_scene = preload("res://scenes/ui/confirmation.tscn")

	# Conectar sinais
	show_loading.connect(_on_show_loading)
	show_notification.connect(_on_show_notification)
	show_confirmation.connect(_on_show_confirmation)

func change_scene(scene_path: String) -> void:
	"""Muda de cena com transição suave"""
	if _current_scene and _current_scene.is_inside_tree():
		var tween = create_tween()
		tween.tween_property(_current_scene, "modulate:a", 0.0, 0.3)
		tween.tween_callback(_do_change_scene.bind(scene_path))
	else:
		_do_change_scene(scene_path)

func _do_change_scene(scene_path: String) -> void:
	var new_scene = load(scene_path).instantiate()
	get_tree().root.add_child(new_scene)

	if _current_scene and _current_scene.is_inside_tree():
		_current_scene.queue_free()

	_current_scene = new_scene

	var tween = create_tween()
	tween.tween_property(_current_scene, "modulate:a", 1.0, 0.3)

func _on_show_loading(show: bool, message: String) -> void:
	if show:
		var loading = _loading_scene.instantiate()
		loading.name = "LoadingOverlay"
		get_tree().root.add_child(loading)
		loading.show_loading(message)
	else:
		var existing = get_tree().root.find_child("LoadingOverlay", true, false)
		if existing:
			existing.hide_loading()

func _on_show_notification(message: String, type: String, duration: float) -> void:
	var notification = _notification_scene.instantiate()
	notification.name = "Notification_%d" % Time.get_ticks_msec()
	get_tree().root.add_child(notification)
	notification.show_notification(message, type, duration)

func _on_show_confirmation(title: String, message: String, confirm_callback: Callable, cancel_callback: Callable) -> void:
	var confirmation = _confirmation_scene.instantiate()
	confirmation.name = "ConfirmationOverlay"
	get_tree().root.add_child(confirmation)
	confirmation.show_confirmation(title, message, confirm_callback, cancel_callback)

func get_current_scene() -> Node:
	return _current_scene

func show_error_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "error", 5.0)

func show_success_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "success", 3.0)

func show_info_dialog(title: String, message: String) -> void:
	show_notification.emit(message, "info", 4.0)