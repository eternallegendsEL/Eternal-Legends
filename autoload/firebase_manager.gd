extends Node

class_name FirebaseManager

## Gerenciador de conexão com Firebase
## Responsável por inicializar e manter a conexão com os serviços do Firebase

signal firebase_ready()
signal firebase_error(error_message: String)

var _is_initialized: bool = false
var _app_id: String = ""
var _api_key: String = ""
var _project_id: String = ""
var _database_url: String = ""
var _storage_bucket: String = ""

func _ready() -> void:
	_load_config()
	_initialize_firebase()

func _load_config() -> void:
	"""Carrega configurações do Firebase do arquivo de configuração"""
	# As configurações reais devem ser definidas no android/build/gradle/godot-lib/src/main/res/values/strings.xml
	# ou via variáveis de ambiente / arquivo de configuração não versionado
	_app_id = OS.get_environment("FIREBASE_APP_ID") or "YOUR_APP_ID"
	_api_key = OS.get_environment("FIREBASE_API_KEY") or "YOUR_API_KEY"
	_project_id = OS.get_environment("FIREBASE_PROJECT_ID") or "YOUR_PROJECT_ID"
	_database_url = "https://%s.firebaseio.com" % _project_id
	_storage_bucket = "%s.appspot.com" % _project_id

func _initialize_firebase() -> void:
	"""Inicializa o Firebase"""
	# No Godot 4, usamos HTTPRequest para chamadas REST ao Firebase
	# Para autenticação nativa Android, precisamos do plugin GodotFirebase ou chamadas JNI

	# Verificar se estamos no Android
	if OS.get_name() == "Android":
		_initialize_android_firebase()
	else:
		# Para desktop/testes, usar REST API
		_initialize_rest_firebase()

func _initialize_android_firebase() -> void:
	"""Inicializa Firebase no Android via JNI"""
	try:
		var java_class = JavaClassWrapper.new("com.godotfirebase.FirebaseManager")
		if java_class:
			var result = java_class.call_static("initialize", _app_id, _api_key, _project_id)
			if result:
				_is_initialized = true
				firebase_ready.emit()
			else:
				firebase_error.emit("Falha ao inicializar Firebase no Android")
		else:
			push_warning("GodotFirebase plugin não encontrado, usando REST API")
			_initialize_rest_firebase()
	except:
		push_error("Erro ao inicializar Firebase Android: %s" % get_stack())
		_initialize_rest_firebase()

func _initialize_rest_firebase() -> void:
	"""Inicializa Firebase via REST API (fallback para desktop/testes)"""
	_is_initialized = true
	firebase_ready.emit()

func is_ready() -> bool:
	return _is_initialized

func get_api_key() -> String:
	return _api_key

func get_project_id() -> String:
	return _project_id

func get_database_url() -> String:
	return _database_url

func get_auth_url(endpoint: String) -> String:
	return "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [endpoint, _api_key]

func get_firestore_url(path: String = "") -> String:
	return "%s/v1/projects/%s/databases/(default)/documents/%s" % [_database_url, _project_id, path]

func get_functions_url(function_name: String) -> String:
	return "https://%s.cloudfunctions.net/%s" % [_project_id, function_name]