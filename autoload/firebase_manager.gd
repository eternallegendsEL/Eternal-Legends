extends Node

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
	_app_id = OS.get_environment("FIREBASE_APP_ID")
	if _app_id.is_empty():
		_app_id = "YOUR_APP_ID"

	_api_key = OS.get_environment("FIREBASE_API_KEY")
	if _api_key.is_empty():
		_api_key = "YOUR_API_KEY"

	_project_id = OS.get_environment("FIREBASE_PROJECT_ID")
	if _project_id.is_empty():
		_project_id = "YOUR_PROJECT_ID"

	_database_url = "https://%s.firebaseio.com" % _project_id
	_storage_bucket = "%s.appspot.com" % _project_id

func _initialize_firebase() -> void:
	if OS.get_name() == "Android":
		_initialize_android_firebase()
	else:
		_initialize_rest_firebase()

func _initialize_android_firebase() -> void:
	if Engine.has_singleton("GodotFirebase"):
		var firebase_plugin = Engine.get_singleton("GodotFirebase")

		if firebase_plugin.has_method("initialize"):
			var result = firebase_plugin.call(
				"initialize",
				_app_id,
				_api_key,
				_project_id
			)

			if result:
				_is_initialized = true
				firebase_ready.emit()
				return

			firebase_error.emit("Falha ao inicializar Firebase no Android")
			return

	push_warning("Plugin Firebase nativo não encontrado. Usando API REST.")
	_initialize_rest_firebase()

func _initialize_rest_firebase() -> void:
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
	return "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [
		endpoint,
		_api_key
	]

func get_firestore_url(path: String = "") -> String:
	return "%s/v1/projects/%s/databases/(default)/documents/%s" % [
		"https://firestore.googleapis.com",
		_project_id,
		path
	]

func get_functions_url(function_name: String) -> String:
	return "https://%s.cloudfunctions.net/%s" % [
		_project_id,
		function_name
	]
