extends Node

signal auth_state_changed(user_data: Dictionary)
signal auth_error(error_code: String, error_message: String)
signal auth_success(user_data: Dictionary)
signal password_reset_sent(email: String)
signal password_reset_error(error_message: String)
signal player_id_created(player_id: String)
signal player_id_error(error_message: String)
signal player_id_login_success(user_data: Dictionary)
signal player_id_login_error(error_message: String)

enum AuthMethod { EMAIL, GOOGLE, PLAYER_ID }

var _current_user: Dictionary = {}
var _is_authenticated := false
var _remember_session := false
var _id_token := ""
var _refresh_token := ""
var _auth_method := AuthMethod.EMAIL

# Acesso por caminho evita erro de parse entre autoloads (import headless)
func _firebase() -> Node:
	return get_node("/root/FirebaseManager")

func _ready() -> void:
	_load_session()

func _load_session() -> void:
	var config := ConfigFile.new()
	if config.load("user://session.cfg") != OK:
		return

	_remember_session = config.get_value("session", "remember", false)
	if not _remember_session:
		return

	_id_token = config.get_value("session", "id_token", "")
	_refresh_token = config.get_value("session", "refresh_token", "")

	if _id_token.is_empty():
		return

	_current_user = {
		"uid": config.get_value("session", "uid", ""),
		"email": config.get_value("session", "email", ""),
		"player_id": config.get_value("session", "player_id", ""),
		"id_token": _id_token,
		"refresh_token": _refresh_token
	}
	_is_authenticated = true

func _save_session() -> void:
	if not _remember_session:
		return

	var config := ConfigFile.new()
	config.set_value("session", "remember", true)
	config.set_value("session", "id_token", _id_token)
	config.set_value("session", "refresh_token", _refresh_token)
	config.set_value("session", "uid", _current_user.get("uid", ""))
	config.set_value("session", "email", _current_user.get("email", ""))
	config.set_value("session", "player_id", _current_user.get("player_id", ""))
	config.save("user://session.cfg")

func _clear_session() -> void:
	var config := ConfigFile.new()
	config.set_value("session", "remember", false)
	config.set_value("session", "id_token", "")
	config.set_value("session", "refresh_token", "")
	config.set_value("session", "uid", "")
	config.set_value("session", "email", "")
	config.set_value("session", "player_id", "")
	config.save("user://session.cfg")

func _request_json(url: String, data: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 20.0

	var headers := PackedStringArray([
		"Content-Type: application/json"
	])

	var error := http.request(
		url,
		headers,
		HTTPClient.METHOD_POST,
		JSON.stringify(data)
	)

	if error != OK:
		http.queue_free()
		return {"ok": false, "message": "Não foi possível iniciar a conexão."}

	var response: Array = await http.request_completed
	http.queue_free()

	var result: int = response[0]
	var status: int = response[1]
	var body: PackedByteArray = response[3]
	var response_text := body.get_string_from_utf8()
	var parsed = JSON.parse_string(response_text)

	if result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "message": "Erro de conexão com o servidor."}

	if status < 200 or status >= 300:
		var message := "Erro no servidor."
		if parsed is Dictionary:
			var error_data: Dictionary = parsed.get("error", {})
			message = str(error_data.get("message", message))
		return {"ok": false, "message": message}

	if not parsed is Dictionary:
		return {"ok": false, "message": "Resposta inválida do servidor."}

	return {"ok": true, "data": parsed}

func _authenticate(endpoint: String, email: String, password: String) -> void:
	var url: String = _firebase().get_auth_url(endpoint)
	var result := await _request_json(url, {
		"email": email,
		"password": password,
		"returnSecureToken": true
	})

	if not result.get("ok", false):
		var message := str(result.get("message", "Erro de autenticação"))
		var code := "AUTH_ERROR"

		if message.contains("EMAIL_EXISTS"):
			code = "EMAIL_ALREADY_EXISTS"
		elif message.contains("EMAIL_NOT_FOUND"):
			code = "USER_NOT_FOUND"
		elif message.contains("INVALID_PASSWORD"):
			code = "WRONG_PASSWORD"
		elif message.contains("TOO_MANY_ATTEMPTS"):
			code = "TOO_MANY_REQUESTS"
		elif message.contains("WEAK_PASSWORD"):
			code = "WEAK_PASSWORD"

		auth_error.emit(code, message)
		return

	var data: Dictionary = result["data"]
	_set_authenticated_user(data)

	if endpoint == "signUp":
		auth_success.emit(_current_user)
	else:
		auth_success.emit(_current_user)

func _set_authenticated_user(data: Dictionary) -> void:
	_id_token = str(data.get("idToken", ""))
	_refresh_token = str(data.get("refreshToken", ""))

	_current_user = {
		"uid": str(data.get("localId", "")),
		"email": str(data.get("email", "")),
		"player_id": "",
		"id_token": _id_token,
		"refresh_token": _refresh_token
	}

	_is_authenticated = not _id_token.is_empty()
	_save_session()
	auth_state_changed.emit(_current_user)

func sign_up_email(
	email: String,
	password: String,
	confirm_password: String,
	accept_terms: bool,
	accept_privacy: bool
) -> void:
	email = email.strip_edges()

	if not _validate_email(email):
		auth_error.emit("INVALID_EMAIL", "E-mail inválido.")
		return

	if not _validate_password(password):
		auth_error.emit("WEAK_PASSWORD", "A senha precisa ter 8 caracteres, maiúscula, minúscula, número e símbolo.")
		return

	if password != confirm_password:
		auth_error.emit("PASSWORD_MISMATCH", "As senhas não coincidem.")
		return

	if not accept_terms:
		auth_error.emit("TERMS_NOT_ACCEPTED", "Aceite os Termos de Serviço.")
		return

	if not accept_privacy:
		auth_error.emit("PRIVACY_NOT_ACCEPTED", "Aceite a Política de Privacidade.")
		return

	_auth_method = AuthMethod.EMAIL
	await _authenticate("signUp", email, password)

func sign_in_email(email: String, password: String, remember: bool = false) -> void:
	email = email.strip_edges()

	if not _validate_email(email):
		auth_error.emit("INVALID_EMAIL", "E-mail inválido.")
		return

	if password.is_empty():
		auth_error.emit("EMPTY_PASSWORD", "Digite sua senha.")
		return

	_remember_session = remember
	_auth_method = AuthMethod.EMAIL
	await _authenticate("signInWithPassword", email, password)

func reset_password(email: String) -> void:
	email = email.strip_edges()

	if not _validate_email(email):
		password_reset_error.emit("E-mail inválido.")
		return

	var result := await _request_json(
		_firebase().get_auth_url("sendOobCode"),
		{
			"requestType": "PASSWORD_RESET",
			"email": email
		}
	)

	if result.get("ok", false):
		password_reset_sent.emit(email)
	else:
		password_reset_error.emit(str(result.get("message", "Falha ao enviar e-mail.")))

func sign_in_google() -> void:
	auth_error.emit(
		"GOOGLE_NOT_AVAILABLE",
		"Login Google ainda não está configurado no projeto."
	)

func exchange_google_token(_id_token_google: String) -> void:
	auth_error.emit("GOOGLE_NOT_AVAILABLE", "Login Google ainda não configurado.")

func create_player_id(player_id: String, password: String, confirm_password: String) -> void:
	player_id = player_id.strip_edges()

	if not _validate_player_id(player_id):
		player_id_error.emit("ID inválido. Use de 3 a 20 letras ou números.")
		return

	if not _validate_password(password):
		player_id_error.emit("A senha precisa ter 8 caracteres, maiúscula, minúscula, número e símbolo.")
		return

	if password != confirm_password:
		player_id_error.emit("As senhas não coincidem.")
		return

	_auth_method = AuthMethod.PLAYER_ID
	var email := player_id.to_lower() + "@playerid.eternallegends.local"
	await _authenticate("signUp", email, password)

	if _is_authenticated:
		_current_user["player_id"] = player_id
		_save_session()
		player_id_created.emit(player_id)

func sign_in_player_id(player_id: String, password: String, remember: bool = false) -> void:
	player_id = player_id.strip_edges()

	if not _validate_player_id(player_id):
		player_id_login_error.emit("ID de jogador inválido.")
		return

	_remember_session = remember
	_auth_method = AuthMethod.PLAYER_ID

	var email := player_id.to_lower() + "@playerid.eternallegends.local"
	await _authenticate("signInWithPassword", email, password)

	if _is_authenticated:
		_current_user["player_id"] = player_id
		_save_session()
		player_id_login_success.emit(_current_user)

func _validate_email(email: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$")
	return regex.search(email) != null

func _validate_password(password: String) -> bool:
	if password.length() < 8:
		return false

	var upper := RegEx.new()
	var lower := RegEx.new()
	var digit := RegEx.new()
	var symbol := RegEx.new()

	upper.compile("[A-Z]")
	lower.compile("[a-z]")
	digit.compile("[0-9]")
	symbol.compile("[^A-Za-z0-9]")

	return (
		upper.search(password) != null
		and lower.search(password) != null
		and digit.search(password) != null
		and symbol.search(password) != null
	)

func _validate_player_id(player_id: String) -> bool:
	if player_id.length() < 3 or player_id.length() > 20:
		return false

	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9]+$")
	return regex.search(player_id) != null

func is_authenticated() -> bool:
	return _is_authenticated

func get_current_user() -> Dictionary:
	return _current_user.duplicate(true)

func get_auth_method() -> AuthMethod:
	return _auth_method

func set_remember_session(remember: bool) -> void:
	_remember_session = remember
	if not remember:
		_clear_session()

func logout() -> void:
	_current_user.clear()
	_id_token = ""
	_refresh_token = ""
	_is_authenticated = false
	_remember_session = false
	_clear_session()
	auth_state_changed.emit({})

func sign_out() -> void:
	logout()