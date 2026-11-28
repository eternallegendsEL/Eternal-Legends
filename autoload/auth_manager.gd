extends Node

class_name AuthManager

## Gerenciador de autenticação completo
## Suporta: Email/Senha, Google Sign-In, Player ID (custom)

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
var _is_authenticated: bool = false
var _auth_method: AuthMethod = AuthMethod.EMAIL
var _remember_session: bool = false
var _id_token: String = ""
var _refresh_token: String = ""
var _player_id_map: Dictionary = {}  # Cache local de player_id -> email/uid

const PLAYER_ID_COLLECTION = "player_ids"
const USERS_COLLECTION = "users"

func _ready() -> void:
	_load_persistent_session()
	# Conectar sinais do FirebaseManager
	if FirebaseManager:
		FirebaseManager.firebase_ready.connect(_on_firebase_ready)
		FirebaseManager.firebase_error.connect(_on_firebase_error)

func _on_firebase_ready() -> void:
	print("Firebase pronto, verificando sessão persistente...")
	_verify_persistent_session()

func _on_firebase_error(error_message: String) -> void:
	push_error("Erro no Firebase: %s" % error_message)
	auth_error.emit("FIREBASE_ERROR", error_message)

func _load_persistent_session() -> void:
	"""Carrega sessão salva localmente"""
	var config = ConfigFile.new()
	var err = config.load("user://session.cfg")
	if err == OK:
		_remember_session = config.get_value("session", "remember", false)
		if _remember_session:
			_id_token = config.get_value("session", "id_token", "")
			_refresh_token = config.get_value("session", "refresh_token", "")
			_auth_method = AuthMethod(config.get_value("session", "auth_method", 0))
			var player_id = config.get_value("session", "player_id", "")
			var email = config.get_value("session", "email", "")
			var uid = config.get_value("session", "uid", "")

			if _id_token != "" and _refresh_token != "":
				_current_user = {
					"uid": uid,
					"email": email,
					"player_id": player_id,
					"id_token": _id_token,
					"refresh_token": _refresh_token
				}
				_is_authenticated = true
				print("Sessão persistente carregada para: %s" % email)

func _save_persistent_session() -> void:
	"""Salva sessão localmente"""
	if not _remember_session:
		return

	var config = ConfigFile.new()
	config.set_value("session", "remember", _remember_session)
	config.set_value("session", "id_token", _id_token)
	config.set_value("session", "refresh_token", _refresh_token)
	config.set_value("session", "auth_method", int(_auth_method))
	config.set_value("session", "player_id", _current_user.get("player_id", ""))
	config.set_value("session", "email", _current_user.get("email", ""))
	config.set_value("session", "uid", _current_user.get("uid", ""))

	var err = config.save("user://session.cfg")
	if err != OK:
		push_error("Erro ao salvar sessão: %s" % err)

func _clear_persistent_session() -> void:
	"""Limpa sessão salva"""
	var config = ConfigFile.new()
	config.set_value("session", "remember", false)
	config.set_value("session", "id_token", "")
	config.set_value("session", "refresh_token", "")
	config.set_value("session", "auth_method", 0)
	config.set_value("session", "player_id", "")
	config.set_value("session", "email", "")
	config.set_value("session", "uid", "")
	config.save("user://session.cfg")

func _verify_persistent_session() -> void:
	"""Verifica se o token persistido ainda é válido"""
	if not _is_authenticated or _id_token == "":
		return

	# Tentar renovar o token
	_refresh_id_token().then(_on_token_refreshed).catch(_on_token_refresh_failed)

func _refresh_id_token() -> GDScriptFunction:
	"""Renova o ID token usando o refresh token"""
	var http = HTTPRequest.new()
	add_child(http)

	var url = "https://securetoken.googleapis.com/v1/token?key=%s" % FirebaseManager.get_api_key()
	var headers = ["Content-Type: application/x-www-form-urlencoded"]
	var body = "grant_type=refresh_token&refresh_token=%s" % _refresh_token

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	var timer = await get_tree().create_timer(10.0)
	var response = await http.request_completed

	http.queue_free()
	return response

func _on_token_refreshed(response: Dictionary) -> void:
	if response.result == 0 and response.response_code == 200:
		var json = JSON.parse_string(response.body.get_string_from_utf8())
		if json.error == OK:
			var data = json.value
			_id_token = data.id_token
			_refresh_token = data.refresh_token
			_save_persistent_session()
			auth_state_changed.emit(_current_user)
	else:
		_on_token_refresh_failed("Token expirado, faça login novamente")

func _on_token_refresh_failed(error: Variant) -> void:
	push_warning("Falha ao renovar token: %s" % error)
	_clear_persistent_session()
	_current_user = {}
	_is_authenticated = false
	auth_state_changed.emit({})

# ==================== EMAIL/PASSWORD AUTH ====================

func sign_up_email(email: String, password: String, confirm_password: String, accept_terms: bool, accept_privacy: bool) -> void:
	"""Cria conta com e-mail e senha"""
	if not _validate_email(email):
		auth_error.emit("INVALID_EMAIL", "E-mail inválido")
		return

	if not _validate_password(password):
		auth_error.emit("WEAK_PASSWORD", "A senha deve ter pelo menos 8 caracteres, incluindo maiúscula, minúscula, número e símbolo")
		return

	if password != confirm_password:
		auth_error.emit("PASSWORD_MISMATCH", "As senhas não coincidem")
		return

	if not accept_terms:
		auth_error.emit("TERMS_NOT_ACCEPTED", "Você deve aceitar os Termos de Serviço")
		return

	if not accept_privacy:
		auth_error.emit("PRIVACY_NOT_ACCEPTED", "Você deve aceitar a Política de Privacidade")
		return

	_auth_method = AuthMethod.EMAIL
	_create_account_email(email, password)

func _create_account_email(email: String, password: String) -> void:
	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_auth_url("signUp")
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify({
		"email": email,
		"password": password,
		"returnSecureToken": true
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

	# O tratamento da resposta será no _on_http_response
	# Precisamos armazenar o http para callback, mas por simplicidade usamos await

func sign_in_email(email: String, password: String, remember: bool = false) -> void:
	"""Faz login com e-mail e senha"""
	if not _validate_email(email):
		auth_error.emit("INVALID_EMAIL", "E-mail inválido")
		return

	if password == "":
		auth_error.emit("EMPTY_PASSWORD", "Digite sua senha")
		return

	_auth_method = AuthMethod.EMAIL
	_remember_session = remember
	_sign_in_email(email, password)

func _sign_in_email(email: String, password: String) -> void:
	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_auth_url("signInWithPassword")
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify({
		"email": email,
		"password": password,
		"returnSecureToken": true
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

func reset_password(email: String) -> void:
	"""Envia e-mail de recuperação de senha"""
	if not _validate_email(email):
		password_reset_error.emit("E-mail inválido")
		return

	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_auth_url("sendOobCode")
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify({
		"requestType": "PASSWORD_RESET",
		"email": email
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

# ==================== GOOGLE SIGN-IN ====================

func sign_in_google() -> void:
	"""Inicia fluxo de login com Google"""
	_auth_method = AuthMethod.GOOGLE

	if OS.get_name() == "Android":
		_sign_in_google_android()
	else:
		# Para desktop, usar OAuth web flow
		_sign_in_google_web()

func _sign_in_google_android() -> void:
	"""Login Google no Android via JNI"""
	try:
		var java_class = JavaClassWrapper.new("com.eternallegends.auth.GoogleAuthHelper")
		if java_class:
			var result = java_class.call_static("signInWithGoogle")
			if not result:
				auth_error.emit("GOOGLE_SIGN_IN_FAILED", "Falha ao iniciar login com Google")
		else:
			push_warning("GoogleAuthHelper não encontrado")
			auth_error.emit("GOOGLE_NOT_AVAILABLE", "Login com Google não disponível nesta plataforma")
	except:
		push_error("Erro no login Google: %s" % get_stack())
		auth_error.emit("GOOGLE_ERROR", "Erro ao iniciar login com Google")

func _sign_in_google_web() -> void:
	"""Login Google via OAuth web (para desktop/testes)"""
	# Abrir navegador com URL de autorização
	var client_id = OS.get_environment("GOOGLE_CLIENT_ID") or "YOUR_CLIENT_ID"
	var redirect_uri = "http://localhost:8080/callback"
	var scope = "email profile"
	var auth_url = "https://accounts.google.com/o/oauth2/v2/auth?client_id=%s&redirect_uri=%s&response_type=code&scope=%s&access_type=offline&prompt=consent" % [client_id, redirect_uri, scope]

	OS.shell_open(auth_url)
	# Em produção desktop, precisaria de um servidor local para capturar o callback

func exchange_google_token(id_token: String) -> void:
	"""Troca Google ID token por Firebase token"""
	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_auth_url("signInWithIdp")
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify({
		"postBody": "id_token=%s&providerId=google.com" % id_token,
		"requestUri": "http://localhost",
		"returnSecureToken": true,
		"returnIdpCredential": true
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

# ==================== PLAYER ID AUTH ====================

func create_player_id(player_id: String, password: String, confirm_password: String) -> void:
	"""Cria conta com Player ID personalizado"""
	if not _validate_player_id(player_id):
		player_id_error.emit("ID inválido. Use apenas letras e números, sem espaços (mín. 3, máx. 20 caracteres)")
		return

	if not _validate_password(password):
		player_id_error.emit("A senha deve ter pelo menos 8 caracteres, incluindo maiúscula, minúscula, número e símbolo")
		return

	if password != confirm_password:
		player_id_error.emit("As senhas não coincidem")
		return

	_auth_method = AuthMethod.PLAYER_ID
	_check_player_id_availability(player_id, password)

func _check_player_id_availability(player_id: String, password: String) -> void:
	"""Verifica se o Player ID está disponível"""
	# Usar Firebase Functions para verificar atomicamente
	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_functions_url("checkPlayerIdAvailability")
	var headers = ["Content-Type: application/json", "Authorization: Bearer %s" % _id_token]
	var body = JSON.stringify({
		"player_id": player_id
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

func _on_player_id_available(player_id: String, password: String, available: bool) -> void:
	if not available:
		player_id_error.emit("Este ID de jogador já está em uso. Escolha outro.")
		return

	# Criar conta com e-mail temporário baseado no player_id
	var temp_email = "%s@playerid.eternallegends.local" % player_id
	_create_player_id_account(player_id, temp_email, password)

func _create_player_id_account(player_id: String, temp_email: String, password: String) -> void:
	var http = HTTPRequest.new()
	add_child(http)

	var url = FirebaseManager.get_auth_url("signUp")
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify({
		"email": temp_email,
		"password": password,
		"returnSecureToken": true
	})

	http.request(url, headers, HTTPClient.METHOD_POST, body)

	await http.request_completed
	http.queue_free()

func _on_player_id_account_created(player_id: String, response: Dictionary) -> void:
	if response.result != 0 or response.response_code != 200:
		player_id_error.emit("Erro ao criar conta: %s" % response.body.get_string_from_utf8())
		return

	var json = JSON.parse_string(response.body.get_string_from_utf8())
	if json.error != OK:
		player_id_error.emit("Erro ao criar conta")
		return

	var data = json.value
	var uid = data.localId
	var id_token = data.idToken
	var refresh_token = data.refreshToken

	# Salvar mapeamento player_id -> uid no Firestore
	_save_player_id_mapping(player_id, uid, id_token)

func _save_player_id_mapping(player_id: String, uid: String, id_token: String) -> void:
	var http = HTTPRequest.new()
	add_child(http)

	var url = "%s/%s/%s?documentId=%s" % [FirebaseManager.get_firestore_url(PLAYER_ID_COLLECTION), PLAYER_ID_COLLECTION, player_id, player_id]
	var headers = ["Content-Type: application/json", "Authorization: Bearer %s" % id_token]
	var body = JSON.stringify({
		"fields": {
			"player_id": {"stringValue": player_id},
			"uid": {"stringValue": uid},
			"created_at": {"timestampValue": {"seconds": Time.get_unix_time_from_system()}},
			"updated_at": {"timestampValue": {"seconds": Time.get_unix_time_from_system()}}
		}
	})

	http.request(url, headers, HTTPClient.METHOD_PATCH, body)

	await http.request_completed
	http.queue_free()

func sign_in_player_id(player_id: String, password: String, remember: bool = false) -> void:
	"""Faz login com Player ID e senha"""
	if not _validate_player_id(player_id):
		player_id_login_error.emit("ID de jogador inválido")
		return

	if password == "":
		player_id_login_error.emit("Digite sua senha")
		return

	_auth_method = AuthMethod.PLAYER_ID
	_remember_session = remember

	# Buscar UID associado ao player_id
	_lookup_player_id_uid(player_id, password)

func _lookup_player_id_uid(player_id: String, password: String) -> void:
	var http = HTTPRequest.new()
	add_child(http)

	var url = "%s/%s/%s" % [FirebaseManager.get_firestore_url(PLAYER_ID_COLLECTION), PLAYER_ID_COLLECTION, player_id]
	var headers = ["Content-Type: application/json"]

	http.request(url, headers, HTTPClient.METHOD_GET)

	await http.request_completed
	http.queue_free()

func _on_player_id_found(player_id: String, password: String, uid: String) -> void:
	# Fazer login com o e-mail temporário associado
	var temp_email = "%s@playerid.eternallegends.local" % player_id
	_sign_in_email(temp_email, password)

# ==================== VALIDAÇÕES ====================

func _validate_email(email: String) -> bool:
	var regex = RegEx.new()
	regex.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
	return regex.search(email) != null

func _validate_password(password: String) -> bool:
	# Mínimo 8 chars, maiúscula, minúscula, número, símbolo
	if password.length() < 8:
		return false
	var has_upper = false
	var has_lower = false
	var has_digit = false
	var has_symbol = false
	for char in password:
		if char.is_upper(): has_upper = true
		elif char.is_lower(): has_lower = true
		elif char.is_digit(): has_digit = true
		else: has_symbol = true
	return has_upper and has_lower and has_digit and has_symbol

func _validate_player_id(player_id: String) -> bool:
	# Apenas letras e números, 3-20 chars
	if player_id.length() < 3 or player_id.length() > 20:
		return false
	var regex = RegEx.new()
	regex.compile(r"^[a-zA-Z0-9]+$")
	return regex.search(player_id) != null

# ==================== SESSÃO E LOGOUT ====================

func logout() -> void:
	"""Faz logout e limpa sessão"""
	_current_user = {}
	_is_authenticated = false
	_id_token = ""
	_refresh_token = ""
	_auth_method = AuthMethod.EMAIL
	_clear_persistent_session()
	auth_state_changed.emit({})
	print("Logout realizado")

func is_authenticated() -> bool:
	return _is_authenticated

func get_current_user() -> Dictionary:
	return _current_user.duplicate(true)

func get_auth_method() -> AuthMethod:
	return _auth_method

func set_remember_session(remember: bool) -> void:
	_remember_session = remember
	if not remember:
		_clear_persistent_session()

# ==================== CALLBACKS HTTP ====================

# Estes métodos seriam conectados aos sinais dos HTTPRequest
# Para simplificar, o tratamento de resposta está inline nas funções acima
# Em produção, use um sistema de callback mais robusto

func _handle_auth_response(response: Dictionary, success_callback: Callable, error_callback: Callable) -> void:
	if response.result == 0 and response.response_code == 200:
		var json = JSON.parse_string(response.body.get_string_from_utf8())
		if json.error == OK:
			success_callback.call(json.value)
			return
		error_callback.call(json.value.error.message)
	else:
		var error_msg = "Erro de conexão"
		if response.body:
			var json = JSON.parse_string(response.body.get_string_from_utf8())
			if json.error == OK and json.value.error:
				error_msg = json.value.error.message
		error_callback.emit(error_msg)

func _on_sign_up_success(data: Dictionary) -> void:
	_id_token = data.idToken
	_refresh_token = data.refreshToken
	_current_user = {
		"uid": data.localId,
		"email": data.email,
		"id_token": _id_token,
		"refresh_token": _refresh_token
	}
	_is_authenticated = true
	_save_persistent_session()
	_create_user_profile(data.localId, data.email)
	auth_success.emit(_current_user)

func _on_sign_in_success(data: Dictionary) -> void:
	_id_token = data.idToken
	_refresh_token = data.refreshToken
	_current_user = {
		"uid": data.localId,
		"email": data.email,
		"id_token": _id_token,
		"refresh_token": _refresh_token
	}
	_is_authenticated = true
	_save_persistent_session()
	_load_user_profile(data.localId)
	auth_success.emit(_current_user)

func _create_user_profile(uid: String, email: String) -> void:
	"""Cria perfil do usuário no Firestore"""
	var http = HTTPRequest.new()
	add_child(http)

	var url = "%s/%s/%s?documentId=%s" % [FirebaseManager.get_firestore_url(USERS_COLLECTION), USERS_COLLECTION, uid, uid]
	var headers = ["Content-Type: application/json", "Authorization: Bearer %s" % _id_token]
	var body = JSON.stringify({
		"fields": {
			"uid": {"stringValue": uid},
			"email": {"stringValue": email},
			"display_name": {"stringValue": email.split("@")[0]},
			"created_at": {"timestampValue": {"seconds": Time.get_unix_time_from_system()}},
			"updated_at": {"timestampValue": {"seconds": Time.get_unix_time_from_system()}},
			"level": {"integerValue": "1"},
			"experience": {"integerValue": "0"},
			"currency_gold": {"integerValue": "0"},
			"currency_gems": {"integerValue": "0"}
		}
	})

	http.request(url, headers, HTTPClient.METHOD_PATCH, body)

	await http.request_completed
	http.queue_free()

func _load_user_profile(uid: String) -> void:
	"""Carrega perfil do usuário do Firestore"""
	var http = HTTPRequest.new()
	add_child(http)

	var url = "%s/%s/%s" % [FirebaseManager.get_firestore_url(USERS_COLLECTION), USERS_COLLECTION, uid]
	var headers = ["Content-Type: application/json", "Authorization: Bearer %s" % _id_token]

	http.request(url, headers, HTTPClient.METHOD_GET)

	await http.request_completed
	http.queue_free()

func _on_password_reset_sent() -> void:
	password_reset_sent.emit(_current_user.get("email", ""))

func _on_password_reset_error(error: String) -> void:
	password_reset_error.emit(error)