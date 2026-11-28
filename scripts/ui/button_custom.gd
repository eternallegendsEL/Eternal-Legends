extends Button

## Botão personalizado com estilo medieval/fantasia

@export var hover_scale: float = 1.05
@export var press_scale: float = 0.98
@export var animation_duration: float = 0.1

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)

	# Aplicar tema personalizado
	_setup_theme()

func _setup_theme() -> void:
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.4, 0.2, 0.05, 0.9)
	style_box.border_color = Color(1, 0.84, 0, 1)
	style_box.border_width_bottom = 3
	style_box.border_width_top = 1
	style_box.border_width_left = 1
	style_box.border_width_right = 1
	style_box.corner_radius_top_left = 8
	style_box.corner_radius_top_right = 8
	style_box.corner_radius_bottom_left = 8
	style_box.corner_radius_bottom_right = 8
	style_box.shadow_color = Color(0, 0, 0, 0.5)
	style_box.shadow_offset = Vector2(0, 3)
	style_box.shadow_size = 4

	add_theme_stylebox_override("normal", style_box.duplicate())

	var hover_style = style_box.duplicate()
	hover_style.bg_color = Color(0.5, 0.25, 0.05, 0.95)
	hover_style.border_color = Color(1, 0.9, 0.2, 1)
	hover_style.shadow_offset = Vector2(0, 5)
	hover_style.shadow_size = 6
	add_theme_stylebox_override("hover", hover_style)

	var pressed_style = style_box.duplicate()
	pressed_style.bg_color = Color(0.3, 0.15, 0.03, 1)
	pressed_style.border_color = Color(0.8, 0.6, 0, 1)
	pressed_style.shadow_offset = Vector2(0, 1)
	pressed_style.shadow_size = 2
	add_theme_stylebox_override("pressed", pressed_style)

	var disabled_style = style_box.duplicate()
	disabled_style.bg_color = Color(0.2, 0.2, 0.2, 0.7)
	disabled_style.border_color = Color(0.4, 0.4, 0.4, 1)
	disabled_style.shadow_size = 0
	add_theme_stylebox_override("disabled", disabled_style)

	add_theme_font_override("font", load("res://assets/fonts/MedievalSharp-Regular.ttf"))
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", Color(1, 0.95, 0.8, 1))
	add_theme_color_override("font_hover_color", Color(1, 1, 0.9, 1))
	add_theme_color_override("font_pressed_color", Color(0.9, 0.8, 0.6, 1))
	add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5, 1))

func _on_mouse_entered() -> void:
	if not disabled:
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(hover_scale, hover_scale), animation_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_mouse_exited() -> void:
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1, 1), animation_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var tween = create_tween()
			tween.tween_property(self, "scale", Vector2(press_scale, press_scale), animation_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			var tween = create_tween()
			tween.tween_property(self, "scale", Vector2(hover_scale, hover_scale), animation_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)