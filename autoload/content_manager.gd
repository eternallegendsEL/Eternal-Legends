extends Node
## Baixa, valida e monta pacotes PCK hospedados em GitHub Releases.
## Os pacotes ficam em user://content e continuam disponíveis offline.

signal download_progress(pack_id: String, downloaded: int, total: int)
signal download_finished(pack_id: String, success: bool, message: String)

const MANIFEST_URL := "https://github.com/eternallegendsEL/Eternal-Legends/releases/download/game-content/manifest.json"
const CONTENT_DIR := "user://content"

var _manifest: Dictionary = {}
var _mounted: Dictionary = {}
var _active_request: HTTPRequest
var _request_done := false
var _request_result := HTTPRequest.RESULT_SUCCESS
var _request_code := 0
var _request_body := PackedByteArray()
var _cancel_requested := false
var _active_pack := ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CONTENT_DIR))


func ensure_pack(pack_id: String) -> bool:
	if bool(_mounted.get(pack_id, false)):
		return true

	var manifest_ready: bool = await _load_manifest()
	if not manifest_ready:
		download_finished.emit(pack_id, false, "Não foi possível obter a lista de arquivos. Verifique sua conexão.")
		return false

	var packs: Dictionary = _manifest.get("packs", {})
	var info: Dictionary = packs.get(pack_id, {})
	if info.is_empty():
		download_finished.emit(pack_id, false, "Pacote não encontrado: " + pack_id)
		return false

	var local_path := "%s/%s.pck" % [CONTENT_DIR, pack_id]
	var expected_hash := str(info.get("sha256", "")).to_lower()

	if FileAccess.file_exists(local_path):
		if expected_hash.is_empty() or FileAccess.get_sha256(local_path).to_lower() == expected_hash:
			return _mount_pack(pack_id, local_path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(local_path))

	var url := str(info.get("url", ""))
	if url.is_empty():
		download_finished.emit(pack_id, false, "Endereço do pacote não informado.")
		return false

	return await _download_pack(pack_id, url, local_path, expected_hash)


func _load_manifest() -> bool:
	if not _manifest.is_empty():
		return true

	var request := HTTPRequest.new()
	request.timeout = 35.0
	add_child(request)
	var request_data: Array = await _perform_request(request, MANIFEST_URL)
	request.queue_free()

	if int(request_data[0]) == HTTPRequest.RESULT_SUCCESS and int(request_data[1]) == 200:
		var manifest_body: PackedByteArray = request_data[2]
		var parsed = JSON.parse_string(manifest_body.get_string_from_utf8())
		if parsed is Dictionary:
			_manifest = parsed
			var file := FileAccess.open(CONTENT_DIR + "/manifest.json", FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(_manifest))
				file.close()
			return true

	# Sem internet, usa o manifesto salvo na última inicialização.
	var cached := CONTENT_DIR + "/manifest.json"
	if FileAccess.file_exists(cached):
		var file := FileAccess.open(cached, FileAccess.READ)
		if file != null:
			var parsed_cache = JSON.parse_string(file.get_as_text())
			file.close()
			if parsed_cache is Dictionary:
				_manifest = parsed_cache
				return true
	return false


func _download_pack(pack_id: String, url: String, local_path: String, expected_hash: String) -> bool:
	_active_pack = pack_id
	_cancel_requested = false
	var request := HTTPRequest.new()
	request.timeout = 180.0
	request.download_file = ProjectSettings.globalize_path(local_path)
	add_child(request)

	var request_data: Array = await _perform_request(request, url, true)
	request.queue_free()
	_active_request = null

	if _cancel_requested:
		_remove_partial(local_path)
		download_finished.emit(pack_id, false, "Download cancelado.")
		_cancel_requested = false
		return false

	if int(request_data[0]) != HTTPRequest.RESULT_SUCCESS or int(request_data[1]) != 200:
		_remove_partial(local_path)
		download_finished.emit(pack_id, false, "Falha ao baixar o pacote (HTTP %s)." % str(request_data[1]))
		return false

	if not FileAccess.file_exists(local_path):
		download_finished.emit(pack_id, false, "O arquivo baixado não foi encontrado.")
		return false

	if not expected_hash.is_empty():
		var actual_hash := FileAccess.get_sha256(local_path).to_lower()
		if actual_hash != expected_hash:
			_remove_partial(local_path)
			download_finished.emit(pack_id, false, "A verificação de integridade falhou. Tente novamente.")
			return false

	var mounted := _mount_pack(pack_id, local_path)
	download_finished.emit(pack_id, mounted, "Pacote pronto." if mounted else "Não foi possível abrir o pacote.")
	_active_pack = ""
	return mounted


func _perform_request(request: HTTPRequest, url: String, report_progress: bool = false) -> Array:
	_request_done = false
	_request_result = HTTPRequest.RESULT_SUCCESS
	_request_code = 0
	_request_body = PackedByteArray()
	_active_request = request
	request.request_completed.connect(_on_request_completed, CONNECT_ONE_SHOT)

	var err := request.request(url)
	if err != OK:
		_request_done = true
		_request_result = HTTPRequest.RESULT_CANT_CONNECT

	while not _request_done:
		if report_progress:
			download_progress.emit(
				_active_pack,
				request.get_downloaded_bytes(),
				request.get_body_size()
			)
		await get_tree().create_timer(0.15).timeout

	return [_request_result, _request_code, _request_body]


func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray
) -> void:
	_request_result = result
	_request_code = response_code
	_request_body = body
	_request_done = true


func _mount_pack(pack_id: String, local_path: String) -> bool:
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(local_path), true):
		push_error("Falha ao montar pacote PCK: " + local_path)
		return false
	_mounted[pack_id] = true
	return true


func cancel_current_download() -> void:
	if _active_request != null and is_instance_valid(_active_request):
		_cancel_requested = true
		_active_request.cancel_request()


func _remove_partial(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute)
