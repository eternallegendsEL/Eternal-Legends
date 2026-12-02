
extends Control

var _title: Label
var _status: Label
var _details: Label
var _progress: ProgressBar
var _cancel_button: Button
var _retry_button: Button

var _busy := false
var _cancelled := false
var _last_error := ""
var _current_pack := ""


func _ready() -> void:
	_build_screen()

	if not ContentManager.download_progress.is_connected(_on_download_progress):
		ContentManager.download_progress.connect(_on_download_progress)

	if not ContentManager.download_finished.is_connected(_on_download_finished):
		ContentManager.download_finished.connect(_on_download_finished)

	_start_initial_download()


func _build_screen() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color(0.035, 0.045, 0.075, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 430)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.065, 0.105, 0.98)
	style.border_color = Color(0.88, 0.65, 0.24, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(42)

	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	panel.add_child(column)

	_title = Label.new()
	_title.text = "Preparando sua fazenda"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 42)
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	column.add_child(_title)

	_status = Label.new()
	_status.text = "Verificando os arquivos..."
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 25)
	_status.add_theme_color_override("font_color", Color(0.93, 0.93, 0.96))
	column.add_child(_status)

	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(0, 34)
	_progress.min_value = 0
	_progress.max_value = 100
	_progress.value = 0
	column.add_child(_progress)

	_details = Label.new()
	_details.text = "Os arquivos serão salvos no aparelho."
	_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_theme_font_size_override("font_size", 18)
	_details.add_theme_color_override("font_color", Color(0.68, 0.72, 0.82))
	column.add_child(_details)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	column.add_child(buttons)

	_cancel_button = Button.new()
	_cancel_button.text = "Cancelar"
	_cancel_button.custom_minimum_size = Vector2(190, 58)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	buttons.add_child(_cancel_button)

	_retry_button = Button.new()
	_retry_button.text = "Tentar novamente"
	_retry_button.custom_minimum_size = Vector2(240, 58)
	_retry_button.visible = false
	_retry_button.pressed.connect(_start_initial_download)
	buttons.add_child(_retry_button)


func _start_initial_download() -> void:
	if _busy:
		return

	_busy = true
	_cancelled = false
	_last_error = ""

	_cancel_button.visible = true
	_cancel_button.disabled = false
	_retry_button.visible = false

	_progress.value = 0

	# PRIMEIRO: arquivos principais do jogo.
	_current_pack = "client"
	_status.text = "Baixando os arquivos principais..."
	_details.text = "Etapa 1 de 2"

	var client_ready: bool = await ContentManager.ensure_pack("client")

	if not client_ready:
		_finish_with_error()
		return

	if _cancelled:
		_finish_with_error("Download cancelado.")
		return

	# SEGUNDO: personagem, casas, árvores, objetos e texturas da fazenda.
	_current_pack = "farm"
	_progress.value = 0
	_status.text = "Baixando o mundo da fazenda..."
	_details.text = "Etapa 2 de 2"

	var farm_ready: bool = await ContentManager.ensure_pack("farm")

	if not farm_ready:
		_finish_with_error()
		return

	if _cancelled:
		_finish_with_error("Download cancelado.")
		return

	# Só libera o jogo depois que os dois pacotes estiverem prontos.
	_busy = false
	_current_pack = ""

	_cancel_button.visible = false
	_retry_button.visible = false

	_title.text = "Tudo pronto!"
	_status.text = "Todos os arquivos foram preparados."
	_details.text = "Abrindo o jogo..."
	_progress.value = 100

	await get_tree().create_timer(0.8).timeout

	if is_inside_tree():
		UIManager.change_scene("res://scenes/login.tscn")


func _finish_with_error(custom_message: String = "") -> void:
	_busy = false
	_current_pack = ""

	_cancel_button.visible = false
	_retry_button.visible = true

	_title.text = "Não foi possível preparar o jogo"

	if not custom_message.is_empty():
		_status.text = custom_message
	elif not _last_error.is_empty():
		_status.text = _last_error
	else:
		_status.text = "Verifique sua internet e tente novamente."

	_details.text = "Os pacotes já baixados e validados serão reutilizados."
	

func _on_download_progress(
	pack_id: String,
	downloaded: int,
	total: int
) -> void:
	if pack_id != _current_pack:
		return

	var pack_name := "arquivos principais" if pack_id == "client" else "mundo da fazenda"

	if total > 0:
		_progress.value = float(downloaded) * 100.0 / float(total)

		_details.text = "%s: %s MB de %s MB" % [
			pack_name,
			str(snappedf(float(downloaded) / 1048576.0, 0.01)),
			str(snappedf(float(total) / 1048576.0, 0.01))
		]
	else:
		_details.text = "Baixando %s: %s MB" % [
			pack_name,
			str(snappedf(float(downloaded) / 1048576.0, 0.01))
		]


func _on_download_finished(
	pack_id: String,
	success: bool,
	message: String
) -> void:
	if not success:
		_last_error = message
		_status.text = message


func _on_cancel_pressed() -> void:
	if not _busy:
		return

	_cancelled = true
	_cancel_button.disabled = true
	_status.text = "Cancelando download..."
	ContentManager.cancel_current_download()