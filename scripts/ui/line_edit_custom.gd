extends LineEdit

## LineEdit personalizado com estilo medieval/fantasia

@export var focus_border_color: Color = Color(1, 0.84, 0, 1)
@export var normal_border_color: Color = Color(0.4, 0.3, 0.2, 1)
@export var error_border_color: Color = Color(1, 0.3, 0.3, 1)
@export var animation_duration: float = 0.2

var _has_error: bool = false
var _border_tween: Tween

func _ready() -> void:
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	text_changed.connect(_on_text_changed)
	_setup_theme()

func _setup_theme() -> void:
	var style_box := StyleBoxFlat.new()
	style_box.bg_color = Color(0.1, 0.08, 0.05, 0.9)
	style_box.border_color = normal_border_color
	style_box.border_width_bottom = 2
	style_box.border_width_top = 1
	style_box.border_width_left = 1
	style_box.border_width_right = 1
	style_box.set_corner_radius_all(6)

	add_theme_stylebox_override("normal", style_box.duplicate())
	add_theme_stylebox_override("focus", style_box.duplicate())
	add_theme_stylebox_override("read_only", style_box.duplicate())

	var focus_style := style_box.duplicate() as StyleBoxFlat
	focus_style.border_color = focus_border_color
	focus_style.set_border_width_all(2)
	focus_style.border_width_bottom = 3
	add_theme_stylebox_override("focus", focus_style)

	var read_only_style := style_box.duplicate() as StyleBoxFlat
	read_only_style.bg_color = Color(0.15, 0.12, 0.08, 0.8)
	read_only_style.border_color = Color(0.3, 0.25, 0.2, 1)
	add_theme_stylebox_override("read_only", read_only_style)

	var font_path := "res://assets/fonts/MedievalSharp-Regular.ttf"
	if ResourceLoader.exists(font_path):
		var font := load(font_path) as Font
		if font:
			add_theme_font_override("font", font)

	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", Color(1, 0.95, 0.85, 1))
	add_theme_color_override("placeholder_text_color", Color(0.5, 0.45, 0.4, 1))
	add_theme_color_override("selection_color", Color(1, 0.84, 0, 0.3))
	add_theme_color_override("caret_color", Color(1, 0.84, 0, 1))

	caret_blink = true
	caret_blink_interval = 0.8

func _on_focus_entered() -> void:
	if not _has_error:
		_animate_border(focus_border_color)

func _on_focus_exited() -> void:
	if not _has_error:
		_animate_border(normal_border_color)

func _on_text_changed(new_text: String) -> void:
	if _has_error and not new_text.is_empty():
		set_error(false)

func set_error(has_error: bool) -> void:
	_has_error = has_error
	var target_color := error_border_color if has_error else normal_border_color
	_animate_border(target_color)

func _animate_border(target_color: Color) -> void:
	if _border_tween and _border_tween.is_running():
		_border_tween.kill()

	var style_box := get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	_border_tween = create_tween()
	_border_tween.tween_method(
		func(color: Color) -> void:
			style_box.border_color = color
			add_theme_stylebox_override("normal", style_box)
			add_theme_stylebox_override("focus", style_box),
		style_box.border_color,
		target_color,
		animation_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _exit_tree() -> void:
	if _border_tween and _border_tween.is_running():
		_border_tween.kill()