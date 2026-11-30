extends Node
## Evita que o teclado virtual do Android cubra os campos.
## Encolhe o painel para a área acima do teclado e rola até o campo focado.

const MARGIN := 12.0

var panel: Control
var scroll: ScrollContainer

var _rest_top := 0.0
var _rest_bottom := 0.0
var _last_kb := -1
var _tween: Tween


func setup(target_panel: Control, target_scroll: ScrollContainer) -> void:
	panel = target_panel
	scroll = target_scroll
	_rest_top = panel.offset_top
	_rest_bottom = panel.offset_bottom


func watch(field: Control) -> void:
	field.focus_entered.connect(_on_field_focused.bind(field))


func _process(_delta: float) -> void:
	if panel == null:
		return
	var kb: int = DisplayServer.virtual_keyboard_get_height()
	if kb == _last_kb:
		return
	_last_kb = kb
	_apply(kb)


func _apply(kb: int) -> void:
	var parent := panel.get_parent() as Control
	if parent == null:
		return

	var vp_h: float = parent.size.y
	var win_h: float = maxf(float(DisplayServer.window_get_size().y), 1.0)
	var kb_units: float = float(kb) * (get_viewport().get_visible_rect().size.y / win_h)

	var target_top: float = _rest_top
	var target_bottom: float = _rest_bottom
	if kb > 0:
		target_top = MARGIN - panel.anchor_top * vp_h
		target_bottom = (vp_h - kb_units - MARGIN) - panel.anchor_bottom * vp_h

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(panel, "offset_top", target_top, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(panel, "offset_bottom", target_bottom, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(_ensure_focus_visible)


func _on_field_focused(field: Control) -> void:
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_callback(_ensure_visible.bind(field))


func _ensure_focus_visible() -> void:
	var owner_ctrl := get_viewport().gui_get_focus_owner()
	if owner_ctrl != null:
		_ensure_visible(owner_ctrl)


func _ensure_visible(field: Control) -> void:
	if scroll == null or not is_instance_valid(field):
		return
	if scroll.is_ancestor_of(field):
		scroll.ensure_control_visible(field)