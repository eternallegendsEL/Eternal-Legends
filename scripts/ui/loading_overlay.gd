extends CanvasLayer

@onready var _label: Label = $Panel/Label

func show_loading(message: String = "Carregando...") -> void:
	_label.text = message
	visible = true

func hide_loading() -> void:
	queue_free()