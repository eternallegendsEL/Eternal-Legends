extends CanvasLayer

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = $Panel/Label

const COLORS := {
	"success": Color(0.15, 0.5, 0.2, 0.95),
	"error": Color(0.6, 0.15, 0.15, 0.95),
	"info": Color(0.2, 0.3, 0.5, 0.95),
	"warning": Color(0.6, 0.45, 0.1, 0.95),
}

func show_notification(message: String, type: String = "info") -> void:
	_label.text = message
	var style := StyleBoxFlat.new()
	style.bg_color = COLORS.get(type, COLORS["info"])
	style.set_corner_radius_all(16)
	style.set_content_margin_all(24)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.2)
	tween.tween_interval(3.0)
	tween.tween_property(_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)