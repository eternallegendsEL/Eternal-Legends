extends CanvasLayer

@onready var _title: Label = $Dim/Panel/VBox/Title
@onready var _message: Label = $Dim/Panel/VBox/Message
@onready var _confirm: Button = $Dim/Panel/VBox/Buttons/Confirm
@onready var _cancel: Button = $Dim/Panel/VBox/Buttons/Cancel

var _confirm_cb: Callable
var _cancel_cb: Callable

func _ready() -> void:
	_confirm.pressed.connect(_on_confirm)
	_cancel.pressed.connect(_on_cancel)

func show_confirmation(title: String, message: String, confirm_callback: Callable, cancel_callback: Callable) -> void:
	_title.text = title
	_message.text = message
	_confirm_cb = confirm_callback
	_cancel_cb = cancel_callback

func _on_confirm() -> void:
	if _confirm_cb.is_valid():
		_confirm_cb.call()
	queue_free()

func _on_cancel() -> void:
	if _cancel_cb.is_valid():
		_cancel_cb.call()
	queue_free()