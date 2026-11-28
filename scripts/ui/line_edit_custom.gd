extends LineEdit

## LineEdit personalizado com estilo medieval/fantasia

@export var focus_border_color: Color = Color(1, 0.84, 0, 1)
@export var normal_border_color: Color = Color(0.4, 0.3, 0.2, 1)
@export var error_border_color: Color = Color(1, 0.3, 0.3, 1)
@export var animation_duration: float = 0.2

var _has_error: bool = false

func _ready() -> void:
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	text_changed.connect(_on_text_changed)

	_setup_theme()

func _setup_theme() -> void:
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.1, 0.08, 0.05, 0.9)
	style_box.border_color = normal_border_color
	style_box.border_width_bottom = 2
	style_box.border_width_top = 1
	style_box.border_width_left = 1
	style_box.border_width_right = 1
	style_box.corner_radius_top_left = 6
	style_box.corner_radius_top_right = 6
	style_box.corner_radius_bottom_left = 6
	style_box.corner_radius_bottom_right = 6

	add_theme_stylebox_override("normal", style_box.duplicate())

	var focus_style = style_box.duplicate()
	focus_style.border_color = focus_border_color
	focus_style.border_width_bottom = 3
	focus_style.border_width_top = 2
	focus_style.border_width_left = 2
	focus_style.border_width_right = 2
	add_theme_stylebox_override("focus", focus_style)

	var read_only_style = style_box.duplicate()
	read_only_style.bg_color = Color(0.15, 0.12, 0.08, 0.8)
	read_only_style.border_color = Color(0.3, 0.25, 0.2, 1)
	add_theme_stylebox_override("read_only", read_only_style)

	add_theme_font_override("font", load("res://assets/fonts/MedievalSharp-Regular.ttf"))
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", Color(1, 0.95, 0.85, 1))
	add_theme_color_override("placeholder_text_color", Color(0.5, 0.45, 0.4, 1))
	add_theme_color_override("selection_color", Color(1, 0.84, 0, 0.3))
	add_theme_color_override("cursor_color", Color(1, 0.84, 0, 1))

	# Configurar caret
	caret_blink = true
	caret_blink_speed = 0.8

func _on_focus_entered() -> void:
	if not _has_error:
		_animate_border(focus_border_color)

func _on_focus_exited() -> void:
	if not _has_error:
		_animate_border(normal_border_color)

func _on_text_changed(new_text: String) -> void:
	if _has_error and new_text != "":
		set_error(false)

func set_error(has_error: bool) -> void:
	_has_error = has_error
	var target_color = error_border_color if has_error else normal_border_color
	_animate_border(target_color)

func _animate_border(target_color: Color) -> void:
	var current_style = get_theme_stylebox("normal") or get_theme_stylebox("focus")
	var tween = create_tween()
	tween.tween_method(Callable(self, "_set_border_color").bind(current_style), current_style.border_color, target_color, animation_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_border_color(style_box: StyleBoxFlat, color: Color) -> void:
	style_box.border_color = color
	# Forçar atualização visual
	if has_focus():
		add_theme_stylebox_override("focus", style_box)
	else:
		add_theme_stylebox_override("normal", style_box)