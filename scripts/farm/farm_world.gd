extends Control

## Fazendinha 3D (entrada: botão JOGAR do menu principal).
## O mundo é montado por código a partir dos modelos em res://assets/farm/.
## Raiz é um Control (e não Node3D) porque o UIManager faz fade usando "modulate".

const MENU_SCENE := "res://scenes/main_menu.tscn"
const FONT_PATH := "res://assets/fonts/MedievalSharp-Regular.ttf"
const COZY := "res://assets/farm/cozy/"
# Imagens dos botões da barra de cima. Se o arquivo não existir, aparece o botão de texto normal.
const BTN_SHOP_IMG := "res://assets/ui/btn_loja.png"
const BTN_BAG_IMG := "res://assets/ui/btn_mochila.png"
const BTN_IMG_SIZE := Vector2(200.0, 150.0)
const FARMLITE := "res://assets/farm/farmlite/"
const TREES := "res://assets/farm/trees/"

# ----------------------------------------------------------------------------
# AJUSTES RÁPIDOS (se algo ficar torto, mexa só aqui)
# ----------------------------------------------------------------------------
const FACING_OFFSET := 0.0        # se o fazendeiro andar de costas, troque por 3.14159
const PLAYER_SPEED := 4.5
const FARMER_SCALE := 1.3
const ANIMAL_SCALE := 1.0
const BUILDING_SCALE := 0.45
const PROP_SCALE := 0.8
const TREE_SCALE := 0.7
const FENCE_SCALE := 0.8
const CAMERA_OFFSET := Vector3(0.0, 12.5, 10.5)
# Zoom: menor = mais perto. 1.0 = distância original. Pinça com 2 dedos (celular) ou roda do mouse (PC).
const ZOOM_MIN := 0.25
const ZOOM_MAX := 1.5

# Mundo (x, z)
const FENCE_MIN := Vector2(-16.0, -13.0)
const FENCE_MAX := Vector2(16.0, 15.0)
const WALK_MIN := Vector2(-14.5, -6.5)
const WALK_MAX := Vector2(14.5, 14.0)
const PASTURE_MIN := Vector2(8.5, 0.0)
const PASTURE_MAX := Vector2(14.5, 9.0)
const FARMER_START := Vector3(0.0, 0.0, 6.0)

# Canteiros
const PLOT_COLS := 4
const PLOT_ROWS := 3
const PLOT_SPACING := 2.6
const PLOT_ORIGIN := Vector3(0.0, 0.0, 1.0)

# Pacote "Farm Pack - Tomato" (Brady Games). Copie os arquivos para esta pasta (veja as instruções).
const TOMATO_DIR := "res://assets/farm/tomato/"
const TOMATO_TEX := TOMATO_DIR + "farm_tomato_pack.png"
# Largura (em metros) que o "bloco de terra" original do pacote teria. Define a escala da planta.
const TOMATO_BLOCK_WIDTH := 2.0
# Em que ponto do crescimento (0 a 1) cada fase aparece: semeado, fase 1, fase 2, fase 3 (madura).
const STAGE_AT := [0.0, 0.2, 0.5, 1.0]

const SHOP_POS := Vector3(7.2, 0.0, -2.6)
const SHOP_FRONT := Vector3(7.2, 0.0, -0.6)

# "seed"/"item" são ids do catálogo da mochila (autoload Inventory). "yield" = quantos itens rende a colheita.
# Sem "stages": usa o modelo único "model", que cresce de tamanho.
const CROP_ORDER := ["tomato", "cabbage"]
const CROPS = {
	"cabbage": {
		"name": "Repolho", "seed": "seed_cabbage", "item": "cabbage", "yield": 1,
		"grow": 20.0, "xp": 6,
		"model": "res://assets/farm/farmlite/Cabbage_01.fbx", "height": 0.55
	},
	"tomato": {
		"name": "Tomate", "seed": "seed_tomato", "item": "tomato", "yield": 3,
		"grow": 45.0, "xp": 14,
		"model": "res://assets/farm/farmlite/TomatoPlant_01.fbx", "height": 1.0,
		# Sem "tex": os modelos do pacote usam cores próprias (terra marrom, folha verde, tomate vermelho).
		# O arquivo farm_tomato_pack.png é só a imagem de capa do pacote, NÃO é textura.
		"stages": [
			TOMATO_DIR + "DirtBox_Sown.fbx",
			TOMATO_DIR + "DirtBox_Tomato_Phase_1.fbx",
			TOMATO_DIR + "DirtBox_Tomato_Phase_2.fbx",
			TOMATO_DIR + "DirtBox_Tomato_Phase_3.fbx"
		]
	}
}

# Animais do pasto: [arquivo, quantidade]
const ANIMALS := [["cow", 2], ["pig", 2], ["sheep", 2], ["hen", 3], ["duck", 2], ["horse", 1], ["sheepdog", 1]]


class Plot:
	var index: int = 0
	var pos: Vector3 = Vector3.ZERO
	var soil: MeshInstance3D
	var crop: String = ""
	var planted_at: float = 0.0
	var plant: Node3D = null
	var stage: int = -1
	var label: Label3D
	var marker: MeshInstance3D


class Wanderer:
	var node: Node3D
	var ap: AnimationPlayer
	var anim: String = ""
	var target: Vector3 = Vector3.ZERO
	var speed: float = 1.0
	var wait: float = 1.0
	var moving: bool = false


var _world: Node3D
var _camera: Camera3D
var _zoom: float = 1.0
var _zoom_cur: float = 1.0
var _touches: Dictionary = {}
var _pinch_dist: float = 0.0
var _pinched: bool = false
var _pressing: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _font: Font
var _rng := RandomNumberGenerator.new()

var _farmer: Node3D
var _farmer_ap: AnimationPlayer
var _farmer_anim: String = ""
var _farmer_moving: bool = false
var _target: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _pending: Plot = null
var _pending_shop: bool = false

var _plots: Array[Plot] = []
var _wanderers: Array[Wanderer] = []
var _selected_crop: String = "tomato"

var _scene_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _fence_step_cache: float = 0.0

var _fallback: Dictionary = {"level": 1, "xp": 0, "xp_max": 100}

const ShopUI = preload("res://scripts/farm/shop_ui.gd")
const BackpackUI = preload("res://scripts/farm/backpack_ui.gd")

var _shop_ui = null
var _backpack_ui = null
var _seed_label: Label
var _coin_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _seed_buttons: Dictionary = {}

var _time: float = 0.0
var _tick: float = 0.0


## Só usa a fonte medieval se for uma fonte de verdade (com A, a, ç, ã).
## Se o arquivo .ttf estiver quebrado, devolve null e vale a fonte padrão do Godot.
func _load_valid_font() -> Font:
	if not ResourceLoader.exists(FONT_PATH):
		return null
	var loaded = load(FONT_PATH)
	if loaded is Font:
		var f: Font = loaded
		if f.has_char(65) and f.has_char(97) and f.has_char(0xE7) and f.has_char(0xE3):
			return f
	return null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 20261201
	_font = _load_valid_font()

	Inventory.load_for(_current_uid())

	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)

	_build_environment()
	_build_ground()
	_build_fences()
	_build_scenery()
	_build_shop()
	_build_plots()
	_build_animals()
	_build_player()
	_build_camera()
	_build_hud()
	_load_farm()
	Inventory.changed.connect(_on_inventory_changed)
	_refresh_hud()
	_refresh_seed_buttons()


func _process(delta: float) -> void:
	_time += delta
	_update_player(delta)
	_update_wanderers(delta)
	_update_camera(delta)
	_bob_markers()
	_tick += delta
	if _tick >= 0.25:
		_tick = 0.0
		_update_plots()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_farm()


func _exit_tree() -> void:
	if Inventory.changed.is_connected(_on_inventory_changed):
		Inventory.changed.disconnect(_on_inventory_changed)
	_save_farm()


# ----------------------------------------------------------------------------
# MODELOS
# ----------------------------------------------------------------------------

func _load_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		push_warning("Modelo não encontrado: " + path)
		return null
	var ps := load(path) as PackedScene
	_scene_cache[path] = ps
	return ps


func _instance(path: String) -> Node3D:
	var ps := _load_scene(path)
	if ps == null:
		return null
	return ps.instantiate() as Node3D


func _collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


## Caixa do modelo no espaço do "stop_at" (pai), somando as transformações no caminho.
func _calc_aabb(model: Node3D, stop_at: Node) -> AABB:
	var result := AABB()
	var first := true
	for mi in _collect_meshes(model):
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != stop_at:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var box: AABB = t * mi.mesh.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result


## Põe o modelo dentro de um "holder": pé no chão (y=0), centralizado e com escala.
## Se target_h > 0, a escala é calculada para o modelo ter essa altura (em metros).
func _wrap(model: Node3D, scale_factor: float, target_h: float, center_xz: bool) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	var box := _calc_aabb(model, holder)
	var k := scale_factor
	if target_h > 0.0 and box.size.y > 0.0001:
		k = target_h / box.size.y
	var c := box.position + box.size * 0.5
	var off := Vector3(0.0, -box.position.y, 0.0)
	if center_xz:
		off.x = -c.x
		off.z = -c.z
	model.position += off
	holder.scale = Vector3.ONE * k
	return holder


func _get_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _get_tex_material(path: String) -> StandardMaterial3D:
	if _mat_cache.has(path):
		return _mat_cache[path] as StandardMaterial3D
	var tex := _get_texture(path)
	if tex == null:
		return null
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat_cache[path] = m
	return m


## Com tex_path: força a textura (FBX sem material). Sem tex_path: só deixa o pixel nítido (GLB).
func _style_model(model: Node3D, tex_path: String) -> void:
	var forced: StandardMaterial3D = null
	if tex_path != "":
		forced = _get_tex_material(tex_path)
	for mi in _collect_meshes(model):
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			if forced != null:
				mi.set_surface_override_material(s, forced)
			else:
				var m := mi.mesh.surface_get_material(s)
				if m is BaseMaterial3D:
					(m as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


func _first_player(model: Node) -> AnimationPlayer:
	var found: Array = model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return null
	return found[0] as AnimationPlayer


func _first_anim_name(ap: AnimationPlayer) -> String:
	for nm in ap.get_animation_list():
		var s := str(nm)
		if s != "RESET":
			return s
	return ""


func _play_loop(ap: AnimationPlayer) -> String:
	if ap == null:
		return ""
	var nm := _first_anim_name(ap)
	if nm == "":
		return ""
	var anim := ap.get_animation(nm)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	ap.play(nm)
	return nm


func _anim_toggle(ap: AnimationPlayer, anim: String, on: bool) -> void:
	if ap == null or anim == "":
		return
	if on:
		ap.play(anim)
	else:
		ap.pause()


func _spawn(path: String, pos: Vector3, rot_y: float, scale_factor: float,
		target_h: float = -1.0, tex_path: String = "", animate: bool = false) -> Node3D:
	var model := _instance(path)
	if model == null:
		return null
	_style_model(model, tex_path)
	var holder := _wrap(model, scale_factor, target_h, true)
	holder.position = pos
	holder.rotation.y = rot_y
	_world.add_child(holder)
	if animate:
		_play_loop(_first_player(model))
	return holder


# ----------------------------------------------------------------------------
# CENÁRIO
# ----------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.78, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.9, 0.97)
	env.ambient_light_energy = 0.35
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	_world.add_child(sun)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(140.0, 140.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.68, 0.32)
	mat.roughness = 1.0
	ground.material_override = mat
	_world.add_child(ground)

	# Caminho de terra da casa até os canteiros
	var path := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 0.03, 6.0)
	path.mesh = box
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.72, 0.58, 0.38)
	pmat.roughness = 1.0
	path.material_override = pmat
	path.position = Vector3(0.0, 0.015, -6.0)
	_world.add_child(path)


func _fence_step() -> float:
	if _fence_step_cache > 0.0:
		return _fence_step_cache
	var probe := _instance(COZY + "fence.glb")
	var step := 2.0
	if probe != null:
		var holder := Node3D.new()
		holder.add_child(probe)
		var natural := _calc_aabb(probe, holder).size.x
		holder.free()
		if natural > 0.01:
			step = natural * FENCE_SCALE
	_fence_step_cache = maxf(step, 0.5)
	return _fence_step_cache


func _fence_line(a: Vector3, b: Vector3, step: float) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var n := maxi(1, roundi(length / step))
	var dir := (b - a) / length
	var yaw := atan2(-dir.z, dir.x)
	for i in range(n):
		var center := a + dir * (length * (float(i) + 0.5) / float(n))
		_spawn(COZY + "fence.glb", center, yaw, FENCE_SCALE)


func _build_fence_rect(mn: Vector2, mx: Vector2) -> void:
	var step := _fence_step()
	var p1 := Vector3(mn.x, 0.0, mn.y)
	var p2 := Vector3(mx.x, 0.0, mn.y)
	var p3 := Vector3(mx.x, 0.0, mx.y)
	var p4 := Vector3(mn.x, 0.0, mx.y)
	_fence_line(p1, p2, step)
	_fence_line(p2, p3, step)
	_fence_line(p3, p4, step)
	_fence_line(p4, p1, step)


func _build_fences() -> void:
	_build_fence_rect(FENCE_MIN, FENCE_MAX)
	_build_fence_rect(PASTURE_MIN, PASTURE_MAX)


func _build_scenery() -> void:
	# Construções
	_spawn(COZY + "farmhouse.glb", Vector3(0.0, 0.0, -10.0), 0.0, BUILDING_SCALE)
	_spawn(COZY + "barn.glb", Vector3(-10.0, 0.0, -9.0), 0.0, BUILDING_SCALE)
	_spawn(COZY + "windmill.glb", Vector3(10.5, 0.0, -9.5), 0.0, BUILDING_SCALE, -1.0, "", true)
	# Objetos
	_spawn(COZY + "well.glb", Vector3(-5.5, 0.0, -4.5), 0.0, PROP_SCALE, -1.0, "", true)
	_spawn(COZY + "mailbox.glb", Vector3(3.5, 0.0, -5.5), 0.3, PROP_SCALE, -1.0, "", true)
	_spawn(COZY + "vegetable-bed.glb", Vector3(-9.0, 0.0, -2.0), 0.0, PROP_SCALE, -1.0, "", true)
	_spawn(COZY + "vegetable-bed.glb", Vector3(-9.0, 0.0, 0.2), 0.0, PROP_SCALE, -1.0, "", true)
	_spawn(COZY + "tractor.glb", Vector3(-11.0, 0.0, 5.0), 1.2, PROP_SCALE, -1.0, "", true)
	_spawn(COZY + "wheelbarrow.glb", Vector3(-7.5, 0.0, 5.5), 0.6, PROP_SCALE)
	_spawn(COZY + "hay-bale.glb", Vector3(-12.5, 0.0, 10.0), 0.2, PROP_SCALE)
	_spawn(COZY + "hay-bale.glb", Vector3(-10.5, 0.0, 10.6), -0.3, PROP_SCALE)
	_spawn(COZY + "water-trough.glb", Vector3(12.5, 0.0, 2.2), 0.0, PROP_SCALE)
	_spawn(COZY + "hay-bale.glb", Vector3(14.0, 0.0, 7.5), 0.5, PROP_SCALE)
	# Árvores dentro da fazenda
	_spawn(COZY + "apple-tree.glb", Vector3(-13.0, 0.0, -4.0), 0.0, TREE_SCALE, -1.0, "", true)
	_spawn(COZY + "apple-tree.glb", Vector3(7.0, 0.0, -5.0), 0.0, TREE_SCALE, -1.0, "", true)
	_spawn(COZY + "apple-tree.glb", Vector3(-13.0, 0.0, 13.0), 0.0, TREE_SCALE, -1.0, "", true)
	_spawn(FARMLITE + "Tree_04.fbx", Vector3(13.0, 0.0, 12.5), 0.0, 1.0, 3.2, FARMLITE + "Texture_01.png")
	_spawn(FARMLITE + "Tree_04.fbx", Vector3(5.5, 0.0, 12.5), 0.0, 1.0, 3.0, FARMLITE + "Texture_01.png")
	# Pedras
	_spawn(FARMLITE + "Rock_01.fbx", Vector3(-3.5, 0.0, 9.5), 0.0, 1.0, 0.8, FARMLITE + "Texture_01.png")
	_spawn(FARMLITE + "Rock_01.fbx", Vector3(6.0, 0.0, 9.0), 1.0, 1.0, 0.6, FARMLITE + "Texture_01.png")
	_spawn(FARMLITE + "Rock_01.fbx", Vector3(-13.5, 0.0, 1.5), 2.0, 1.0, 0.9, FARMLITE + "Texture_01.png")
	_build_border_trees()


## Floresta ao redor, fora da cerca.
func _build_border_trees() -> void:
	var kinds := ["tree01", "tree05", "tree10", "tree15", "tree22", "tree30", "bush01", "bush04"]
	for i in range(26):
		var kind: String = kinds[_rng.randi() % kinds.size()]
		var ang := _rng.randf() * TAU
		var dir := Vector2(cos(ang), sin(ang))
		var m := maxf(absf(dir.x), absf(dir.y))
		var dist := _rng.randf_range(20.5, 25.0)
		var p := Vector2(0.0, 1.0) + dir / m * dist
		var is_bush := kind.begins_with("bush")
		var h := _rng.randf_range(1.0, 1.5) if is_bush else _rng.randf_range(4.0, 6.5)
		_spawn(TREES + kind + ".fbx", Vector3(p.x, 0.0, p.y), _rng.randf() * TAU, 1.0, h, TREES + kind + ".png")


# ----------------------------------------------------------------------------
# LOJA (barraca)
# ----------------------------------------------------------------------------

func _shop_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _shop_label(parent: Node3D, text: String, pos: Vector3, font_size: int, color: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = font_size
	lbl.pixel_size = 0.006
	lbl.outline_size = 14
	lbl.modulate = color
	if _font != null:
		lbl.font = _font
	lbl.position = pos
	parent.add_child(lbl)


func _build_shop() -> void:
	var shop := Node3D.new()
	shop.name = "Shop"
	shop.position = SHOP_POS
	_world.add_child(shop)

	var wood := Color(0.55, 0.36, 0.18)
	var dark_wood := Color(0.38, 0.24, 0.12)
	# balcão e fundo
	_shop_box(shop, Vector3(2.8, 0.95, 0.9), Vector3(0.0, 0.475, 0.35), wood)
	_shop_box(shop, Vector3(2.8, 1.9, 0.12), Vector3(0.0, 0.95, -0.5), dark_wood)
	# postes
	for sx in [-1.35, 1.35]:
		_shop_box(shop, Vector3(0.14, 2.1, 0.14), Vector3(sx, 1.05, 0.75), dark_wood)
		_shop_box(shop, Vector3(0.14, 2.1, 0.14), Vector3(sx, 1.05, -0.5), dark_wood)
	# toldo listrado
	for i in range(8):
		var col := Color(0.82, 0.18, 0.16) if i % 2 == 0 else Color(0.96, 0.93, 0.85)
		_shop_box(shop, Vector3(0.36, 0.08, 1.7), Vector3(-1.26 + float(i) * 0.36, 2.15, 0.2), col)
	# mercadoria em cima do balcão
	for i in range(5):
		var tomato := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.14
		sph.height = 0.28
		tomato.mesh = sph
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Color(0.85, 0.15, 0.1)
		tomato.material_override = tm
		tomato.position = Vector3(-0.9 + float(i) * 0.3, 1.09, 0.45)
		shop.add_child(tomato)
	_shop_box(shop, Vector3(0.7, 0.18, 0.5), Vector3(0.95, 1.04, 0.4), Color(0.7, 0.55, 0.3))

	_shop_label(shop, "LOJA", Vector3(0.0, 3.0, 0.2), 80, Color(1.0, 0.86, 0.35))
	_shop_label(shop, "toque para abrir", Vector3(0.0, 2.55, 0.2), 40, Color(1.0, 1.0, 1.0))


func _shop_hit(p: Vector3) -> bool:
	return absf(p.x - SHOP_POS.x) <= 1.6 and absf(p.z - SHOP_POS.z) <= 1.1


func _go_shop() -> void:
	_pending = null
	_pending_shop = true
	_move_to(SHOP_FRONT)


func _open_shop() -> void:
	_has_target = false
	_shop_ui.open()


func _open_backpack() -> void:
	_backpack_ui.open()


# ----------------------------------------------------------------------------
# CANTEIROS / PLANTAS
# ----------------------------------------------------------------------------

func _build_plots() -> void:
	for r in range(PLOT_ROWS):
		for c in range(PLOT_COLS):
			var p := Plot.new()
			p.index = r * PLOT_COLS + c
			var ox := (float(c) - float(PLOT_COLS - 1) * 0.5) * PLOT_SPACING
			var oz := (float(r) - float(PLOT_ROWS - 1) * 0.5) * PLOT_SPACING
			p.pos = PLOT_ORIGIN + Vector3(ox, 0.0, oz)

			var soil := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(2.1, 0.16, 2.1)
			soil.mesh = box
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.45, 0.29, 0.16)
			sm.roughness = 1.0
			soil.material_override = sm
			soil.position = p.pos + Vector3(0.0, 0.08, 0.0)
			_world.add_child(soil)
			p.soil = soil

			var lbl := Label3D.new()
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.no_depth_test = true
			lbl.font_size = 56
			lbl.pixel_size = 0.006
			lbl.outline_size = 14
			if _font != null:
				lbl.font = _font
			lbl.position = p.pos + Vector3(0.0, 1.7, 0.0)
			lbl.visible = false
			_world.add_child(lbl)
			p.label = lbl

			var marker := MeshInstance3D.new()
			var mbox := BoxMesh.new()
			mbox.size = Vector3(0.26, 0.26, 0.26)
			marker.mesh = mbox
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(1.0, 0.85, 0.25)
			mm.emission_enabled = true
			mm.emission = Color(1.0, 0.75, 0.15)
			marker.material_override = mm
			marker.position = p.pos + Vector3(0.0, 1.25, 0.0)
			marker.visible = false
			_world.add_child(marker)
			p.marker = marker

			_plots.append(p)


func _tint(p: Plot) -> void:
	var m := p.soil.material_override as StandardMaterial3D
	if m == null:
		return
	if p.crop == "":
		m.albedo_color = Color(0.45, 0.29, 0.16)
	else:
		m.albedo_color = Color(0.30, 0.19, 0.10)


func _set_plant(p: Plot) -> void:
	if p.plant != null:
		p.plant.queue_free()
		p.plant = null
	p.stage = -1
	if p.crop == "":
		return
	var info: Dictionary = CROPS[p.crop]
	var holder := Node3D.new()
	holder.position = p.pos + Vector3(0.0, 0.16, 0.0)
	var built := false

	# Plantas com fases (pacote do tomate): troca de modelo conforme cresce.
	var stages: Array = info.get("stages", [])
	if not stages.is_empty():
		var idx := _stage_for(p)
		var staged := _instance(str(stages[idx]))
		if staged != null:
			_style_model(staged, str(info.get("tex", "")))
			_paint_tomato_pack(staged)
			holder.add_child(_wrap_staged(staged))
			p.stage = idx
			built = true

	# Plantas sem fases (ou se os modelos das fases não foram encontrados).
	if not built:
		var model := _instance(str(info["model"]))
		if model != null:
			_style_model(model, FARMLITE + "Texture_01.png")
			holder.add_child(_wrap(model, 1.0, float(info["height"]), true))
		else:
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.3
			sph.height = 0.6
			mi.mesh = sph
			mi.position.y = 0.3
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.3, 0.7, 0.25)
			mi.material_override = mm
			holder.add_child(mi)
	_world.add_child(holder)
	p.plant = holder


## Garante as cores do pacote do tomate (terra, folha, tomate), mesmo que o Godot
## não traga as cores do arquivo .fbx. Reconhece pelo nome do material.
func _paint_tomato_pack(model: Node3D) -> void:
	for mi in _collect_meshes(model):
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var src := mi.mesh.surface_get_material(s)
			if src == null:
				continue
			var nm := str(src.resource_name).to_lower()
			var col := Color(0.0, 0.0, 0.0, 0.0)
			if nm.begins_with("tomato"):
				col = Color(0.85, 0.12, 0.07)
			elif nm.begins_with("plant"):
				col = Color(0.25, 0.65, 0.12)
			elif nm.begins_with("dirt.001"):
				col = Color(0.235, 0.13, 0.062)
			elif nm.begins_with("dirt"):
				col = Color(0.328, 0.181, 0.087)
			if col.a <= 0.0:
				continue
			var key := "paint_" + str(col)
			var m: StandardMaterial3D
			if _mat_cache.has(key):
				m = _mat_cache[key] as StandardMaterial3D
			else:
				m = StandardMaterial3D.new()
				m.albedo_color = col
				m.roughness = 1.0
				_mat_cache[key] = m
			mi.set_surface_override_material(s, m)


## Qual fase do modelo usar agora (0 = semeado ... 3 = madura).
func _stage_for(p: Plot) -> int:
	var info: Dictionary = CROPS[p.crop]
	var stages: Array = info.get("stages", [])
	if stages.is_empty():
		return 0
	var prog := _plot_progress(p)
	var idx := 0
	for i in range(STAGE_AT.size()):
		if prog >= float(STAGE_AT[i]):
			idx = i
	return mini(idx, stages.size() - 1)


## Remove o cubo de terra gigante do pacote (deixa só montinho + planta) e devolve a largura dele.
func _strip_dirt_block(model: Node3D, holder: Node) -> float:
	var best: MeshInstance3D = null
	var best_w := 0.0
	for mi in _collect_meshes(model):
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != holder:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var sz: Vector3 = (t * mi.mesh.get_aabb()).size
		var m := maxf(sz.x, maxf(sz.y, sz.z))
		if m <= 0.0001:
			continue
		var cubic := absf(sz.x - sz.y) < m * 0.05 and absf(sz.x - sz.z) < m * 0.05 and absf(sz.y - sz.z) < m * 0.05
		if cubic and m > best_w:
			best_w = m
			best = mi
	if best != null:
		best.mesh = null
	return best_w


## Coloca o modelo de uma fase no canteiro: sem o cubo, com o pé no chão e na escala certa.
func _wrap_staged(model: Node3D) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	var block_w := _strip_dirt_block(model, holder)
	var box := _calc_aabb(model, holder)
	var k := 1.0
	if block_w > 0.0001:
		k = TOMATO_BLOCK_WIDTH / block_w
	elif box.size.y > 0.0001:
		k = 1.3 / box.size.y
	var c := box.position + box.size * 0.5
	model.position += Vector3(-c.x, -box.position.y, -c.z)
	holder.scale = Vector3.ONE * k
	return holder


func _plot_progress(p: Plot) -> float:
	if p.crop == "":
		return 0.0
	var info: Dictionary = CROPS[p.crop]
	var grow := float(info["grow"])
	var elapsed := Time.get_unix_time_from_system() - p.planted_at
	return clampf(elapsed / grow, 0.0, 1.0)


func _update_plots() -> void:
	var now := Time.get_unix_time_from_system()
	for p in _plots:
		if p.crop == "":
			p.label.visible = false
			p.marker.visible = false
			continue
		var info: Dictionary = CROPS[p.crop]
		var grow := float(info["grow"])
		var elapsed := now - p.planted_at
		var prog := clampf(elapsed / grow, 0.0, 1.0)
		if p.stage >= 0:
			if _stage_for(p) != p.stage:
				_set_plant(p)
		elif p.plant != null:
			p.plant.scale = Vector3.ONE * lerpf(0.25, 1.0, prog)
		var ready := prog >= 1.0
		p.label.visible = true
		if ready:
			p.label.text = "Pronto!"
		else:
			p.label.text = "%ds" % int(ceil(grow - elapsed))
		p.marker.visible = ready


func _bob_markers() -> void:
	for p in _plots:
		if p.marker.visible:
			p.marker.position.y = 1.25 + sin(_time * 3.0 + float(p.index)) * 0.12
			p.marker.rotation = Vector3(0.6, _time * 2.0, 0.6)


# ----------------------------------------------------------------------------
# ANIMAIS
# ----------------------------------------------------------------------------

func _random_pasture_point() -> Vector3:
	return Vector3(
		_rng.randf_range(PASTURE_MIN.x + 0.8, PASTURE_MAX.x - 0.8),
		0.0,
		_rng.randf_range(PASTURE_MIN.y + 0.8, PASTURE_MAX.y - 0.8)
	)


func _build_animals() -> void:
	for entry in ANIMALS:
		var kind := str(entry[0])
		var amount := int(entry[1])
		for i in range(amount):
			var start := _random_pasture_point()
			var node := _spawn(COZY + kind + ".glb", start, _rng.randf() * TAU, ANIMAL_SCALE)
			if node == null:
				continue
			var w := Wanderer.new()
			w.node = node
			w.ap = _first_player(node)
			w.anim = _play_loop(w.ap)
			w.speed = _rng.randf_range(0.7, 1.3)
			w.wait = _rng.randf_range(0.5, 4.0)
			w.moving = false
			_anim_toggle(w.ap, w.anim, false)
			_wanderers.append(w)


func _update_wanderers(delta: float) -> void:
	for w in _wanderers:
		if w.moving:
			var d := w.target - w.node.position
			d.y = 0.0
			var dist := d.length()
			if dist < 0.1:
				w.moving = false
				w.wait = _rng.randf_range(2.0, 6.0)
				_anim_toggle(w.ap, w.anim, false)
			else:
				var step := minf(w.speed * delta, dist)
				w.node.position += d / dist * step
				_turn(w.node, d, delta)
		else:
			w.wait -= delta
			if w.wait <= 0.0:
				w.target = _random_pasture_point()
				w.moving = true
				_anim_toggle(w.ap, w.anim, true)


func _turn(node: Node3D, dir: Vector3, delta: float) -> void:
	var want := atan2(dir.x, dir.z) + FACING_OFFSET
	node.rotation.y = lerp_angle(node.rotation.y, want, 1.0 - exp(-12.0 * delta))


# ----------------------------------------------------------------------------
# JOGADOR / CÂMERA / TOQUE
# ----------------------------------------------------------------------------

func _build_player() -> void:
	_farmer = _spawn(COZY + "farmer.glb", FARMER_START, 0.0, FARMER_SCALE)
	if _farmer == null:
		_farmer = Node3D.new()
		var mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.35
		cap.height = 1.6
		mi.mesh = cap
		mi.position.y = 0.8
		_farmer.add_child(mi)
		_farmer.position = FARMER_START
		_world.add_child(_farmer)
	else:
		_farmer_ap = _first_player(_farmer)
		_farmer_anim = _play_loop(_farmer_ap)
		_anim_toggle(_farmer_ap, _farmer_anim, false)
	_farmer_moving = false


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.near = 0.3
	_camera.far = 150.0
	_world.add_child(_camera)
	_camera.current = true
	var pos := FARMER_START + CAMERA_OFFSET
	_camera.position = pos
	_camera.look_at(FARMER_START + Vector3(0.0, 0.8, 0.0))


func _update_camera(delta: float) -> void:
	if _camera == null or _farmer == null:
		return
	_zoom_cur = lerpf(_zoom_cur, _zoom, 1.0 - exp(-10.0 * delta))
	var want := _farmer.position + CAMERA_OFFSET * _zoom_cur
	_camera.position = _camera.position.lerp(want, 1.0 - exp(-5.0 * delta))


func _zoom_by(factor: float) -> void:
	_zoom = clampf(_zoom * factor, ZOOM_MIN, ZOOM_MAX)


func _panel_open() -> bool:
	if _shop_ui != null and _shop_ui.visible:
		return true
	if _backpack_ui != null and _backpack_ui.visible:
		return true
	return false


## Acompanha os dedos na tela para o zoom de pinça (2 dedos).
func _input(event: InputEvent) -> void:
	if _panel_open():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() >= 2:
			_pinched = true
			var pts: Array = _touches.values()
			_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		else:
			_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _touches.has(sd.index):
			_touches[sd.index] = sd.position
		if _touches.size() == 2:
			var pts2: Array = _touches.values()
			var d: float = (pts2[0] as Vector2).distance_to(pts2[1] as Vector2)
			if _pinch_dist > 1.0 and d > 1.0:
				_zoom_by(_pinch_dist / d)
			_pinch_dist = d
			_pinched = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		if mg.factor > 0.01:
			_zoom_by(1.0 / mg.factor)
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_by(0.88)
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_by(1.0 / 0.88)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_pinched = _touches.size() >= 2
				_press_pos = mb.position
			else:
				# O toque só vale ao soltar o dedo (assim a pinça de 2 dedos não faz o fazendeiro andar).
				if _pressing and not _pinched and mb.position.distance_to(_press_pos) < 30.0:
					_handle_tap(mb.position)
				_pressing = false


func _handle_tap(screen: Vector2) -> void:
	if _camera == null:
		return
	var origin := _camera.project_ray_origin(screen)
	var dir := _camera.project_ray_normal(screen)

	# 0) Loja (plano na altura do balcão)
	var hit_shop: Variant = Plane(Vector3.UP, 1.0).intersects_ray(origin, dir)
	if hit_shop != null:
		var hs: Vector3 = hit_shop
		if _shop_hit(hs):
			_go_shop()
			return

	# 1) Canteiro (plano na altura das plantas)
	var hit_plot: Variant = Plane(Vector3.UP, 0.4).intersects_ray(origin, dir)
	if hit_plot != null:
		var hp: Vector3 = hit_plot
		var plot := _plot_at(hp)
		if plot != null:
			_pending = plot
			_pending_shop = false
			_move_to(plot.pos + Vector3(0.0, 0.0, 1.3))
			return

	# 2) Chão
	var hit_ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, dir)
	if hit_ground == null:
		return
	var hg: Vector3 = hit_ground
	_pending = null
	_pending_shop = false
	_move_to(_clamp_target(hg))


func _plot_at(p: Vector3) -> Plot:
	for pl in _plots:
		if absf(p.x - pl.pos.x) <= 1.1 and absf(p.z - pl.pos.z) <= 1.1:
			return pl
	return null


func _clamp_target(t: Vector3) -> Vector3:
	t.x = clampf(t.x, WALK_MIN.x, WALK_MAX.x)
	t.z = clampf(t.z, WALK_MIN.y, WALK_MAX.y)
	t.y = 0.0
	# Não deixa o fazendeiro entrar no pasto
	if t.x > PASTURE_MIN.x - 0.9 and t.x < PASTURE_MAX.x + 0.9 \
			and t.z > PASTURE_MIN.y - 0.9 and t.z < PASTURE_MAX.y + 0.9:
		t.x = PASTURE_MIN.x - 0.9
	return t


func _move_to(t: Vector3) -> void:
	_target = t
	_has_target = true


func _update_player(delta: float) -> void:
	if _farmer == null:
		return
	var moving := false
	if _has_target:
		var d := _target - _farmer.position
		d.y = 0.0
		var dist := d.length()
		if dist < 0.1:
			_has_target = false
			if _pending != null:
				var pl := _pending
				_pending = null
				_interact(pl)
			elif _pending_shop:
				_pending_shop = false
				_open_shop()
		else:
			moving = true
			var step := minf(PLAYER_SPEED * delta, dist)
			_farmer.position += d / dist * step
			_turn(_farmer, d, delta)
	if moving != _farmer_moving:
		_farmer_moving = moving
		_anim_toggle(_farmer_ap, _farmer_anim, moving)


# ----------------------------------------------------------------------------
# AÇÕES (plantar / colher)
# ----------------------------------------------------------------------------

func _interact(p: Plot) -> void:
	if p.crop == "":
		_plant_selected(p)
		return

	var info: Dictionary = CROPS[p.crop]
	var prog := _plot_progress(p)
	if prog < 1.0:
		var left := int(ceil(float(info["grow"]) * (1.0 - prog)))
		_notify("%s ainda crescendo: faltam %ds." % [str(info["name"]), left], "info")
		return

	# Colheita: vai para a mochila (a venda é feita na loja).
	var item_id := str(info["item"])
	var amount := int(info["yield"])
	if not Inventory.can_add(item_id, amount):
		_notify("Mochila cheia! Venda itens na loja para liberar espaço.", "error")
		return
	Inventory.add_item(item_id, amount)
	var xp := int(info["xp"])
	_add_xp(xp)
	var crop_name := str(info["name"])
	p.crop = ""
	p.planted_at = 0.0
	_set_plant(p)
	_tint(p)
	_update_plots()
	_save_farm()
	_save_player()
	_refresh_hud()
	_notify("Colheu %d x %s (guardado na mochila), +%d XP" % [amount, crop_name, xp], "success")


func _plant_selected(p: Plot) -> void:
	var seed_info: Dictionary = CROPS[_selected_crop]
	var seed_id := str(seed_info["seed"])
	if Inventory.count(seed_id) <= 0:
		_notify("Sem %s na mochila. Compre na loja!" % Inventory.item_name(seed_id), "error")
		return
	Inventory.remove_item(seed_id, 1)
	p.crop = _selected_crop
	p.planted_at = Time.get_unix_time_from_system()
	_set_plant(p)
	_tint(p)
	_update_plots()
	_save_farm()
	_refresh_hud()
	_notify("%s plantado!" % str(seed_info["name"]), "info")


func _notify(message: String, type: String) -> void:
	UIManager.show_notification.emit(message, type)


# ----------------------------------------------------------------------------
# XP (usa o GameData; se não houver dados do jogador, usa um valor local).
# O dinheiro da fazenda não é mais "ouro": é o Aurins, guardado no autoload Inventory.
# ----------------------------------------------------------------------------

func _gd_ok() -> bool:
	return not GameData.get_player_data().is_empty()


func _add_xp(amount: int) -> void:
	if _gd_ok():
		GameData.add_experience(amount)
		return
	_fallback["xp"] = int(_fallback["xp"]) + amount
	while int(_fallback["xp"]) >= int(_fallback["xp_max"]):
		_fallback["xp"] = int(_fallback["xp"]) - int(_fallback["xp_max"])
		_fallback["level"] = int(_fallback["level"]) + 1
		_fallback["xp_max"] = int(int(_fallback["xp_max"]) * 1.5)


func _current_uid() -> String:
	var uid := str(AuthManager.get_current_user().get("uid", ""))
	if uid.is_empty():
		uid = str(GameData.get_player_data().get("uid", ""))
	return uid


func _save_player() -> void:
	if not _gd_ok():
		return
	var uid := _current_uid()
	if uid != "":
		GameData.save_player_data(uid)


# ----------------------------------------------------------------------------
# SALVAR / CARREGAR FAZENDA
# ----------------------------------------------------------------------------

func _farm_path() -> String:
	var uid := _current_uid()
	if uid.is_empty():
		uid = "local"
	return "user://farm_%s.cfg" % uid


func _save_farm() -> void:
	if _plots.is_empty():
		return
	var cfg := ConfigFile.new()
	for p in _plots:
		cfg.set_value("plots", str(p.index), {"crop": p.crop, "planted_at": p.planted_at})
	cfg.set_value("farm", "selected", _selected_crop)
	cfg.save(_farm_path())
	Inventory.save()


func _load_farm() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_farm_path()) != OK:
		return
	for p in _plots:
		var d = cfg.get_value("plots", str(p.index), {})
		if d is Dictionary:
			var crop := str(d.get("crop", ""))
			if CROPS.has(crop):
				p.crop = crop
				p.planted_at = float(d.get("planted_at", 0.0))
				_set_plant(p)
				_tint(p)
	var sel := str(cfg.get_value("farm", "selected", "tomato"))
	if CROPS.has(sel):
		_selected_crop = sel
	_update_plots()


# ----------------------------------------------------------------------------
# HUD
# ----------------------------------------------------------------------------

func _box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(14.0)
	return sb


func _style_label(lbl: Label, size: int, color: Color) -> void:
	if _font != null:
		lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("outline_size", 6)


func _make_button(text: String, min_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	if _font != null:
		b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1.0, 0.93, 0.7))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	b.add_theme_stylebox_override("normal", _box(Color(0.16, 0.10, 0.06, 0.92), Color(0.85, 0.68, 0.25), 3, 14))
	b.add_theme_stylebox_override("hover", _box(Color(0.24, 0.15, 0.08, 0.95), Color(1.0, 0.85, 0.35), 3, 14))
	b.add_theme_stylebox_override("pressed", _box(Color(0.32, 0.2, 0.1, 1.0), Color(1.0, 0.9, 0.5), 4, 14))
	return b


## Botão com imagem (PNG). Se a imagem não existir, devolve o botão de texto de sempre.
func _make_image_button(img_path: String, fallback_text: String, fallback_size: Vector2, font_size: int) -> BaseButton:
	var tex: Texture2D = null
	if ResourceLoader.exists(img_path):
		tex = load(img_path) as Texture2D
	if tex == null:
		return _make_button(fallback_text, fallback_size, font_size)
	var tb := TextureButton.new()
	tb.texture_normal = tex
	tb.ignore_texture_size = true
	tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb.custom_minimum_size = BTN_IMG_SIZE
	tb.focus_mode = Control.FOCUS_NONE
	tb.button_down.connect(func() -> void: tb.modulate = Color(0.75, 0.75, 0.75, 1.0))
	tb.button_up.connect(func() -> void: tb.modulate = Color(1.0, 1.0, 1.0, 1.0))
	tb.mouse_exited.connect(func() -> void: tb.modulate = Color(1.0, 1.0, 1.0, 1.0))
	return tb


func _build_hud() -> void:
	# --- Barra de cima: painel do jogador + LOJA + MOCHILA + VOLTAR ---
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 16)
	add_child(top)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.05, 0.03, 0.8), Color(0.85, 0.68, 0.25), 3, 14))
	top.add_child(panel)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	_coin_label = Label.new()
	_style_label(_coin_label, 36, Color(1.0, 0.86, 0.35))
	vb.add_child(_coin_label)

	_level_label = Label.new()
	_style_label(_level_label, 28, Color(0.95, 0.92, 0.85))
	vb.add_child(_level_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(340.0, 22.0)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.add_theme_stylebox_override("background", _box(Color(0.1, 0.08, 0.06, 0.9), Color(0.4, 0.3, 0.15), 2, 8))
	_xp_bar.add_theme_stylebox_override("fill", _box(Color(0.9, 0.7, 0.2, 1.0), Color(0.9, 0.7, 0.2, 1.0), 0, 8))
	vb.add_child(_xp_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	var shop_btn: BaseButton = _make_image_button(BTN_SHOP_IMG, "LOJA", Vector2(220.0, 90.0), 34)
	shop_btn.pressed.connect(_go_shop)
	top.add_child(shop_btn)

	var bag_btn: BaseButton = _make_image_button(BTN_BAG_IMG, "MOCHILA", Vector2(260.0, 90.0), 34)
	bag_btn.pressed.connect(_open_backpack)
	top.add_child(bag_btn)

	var back := _make_button("VOLTAR", Vector2(240.0, 90.0), 34)
	back.pressed.connect(_on_back_pressed)
	top.add_child(back)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 24)

	# --- Barra de baixo: sementes da mochila + dica ---
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 16)
	add_child(bottom)

	_seed_label = Label.new()
	_seed_label.text = "Plantar:"
	_seed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seed_label.size_flags_vertical = Control.SIZE_SHRINK_END
	_seed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_seed_label, 30, Color(1.0, 0.93, 0.7))
	bottom.add_child(_seed_label)

	for id in CROP_ORDER:
		var btn := _make_button("", Vector2(330.0, 100.0), 30)
		btn.size_flags_vertical = Control.SIZE_SHRINK_END
		btn.pressed.connect(_select_crop.bind(str(id)))
		bottom.add_child(btn)
		_seed_buttons[str(id)] = btn

	var hint := Label.new()
	hint.text = "Toque no chão para andar. Toque num canteiro para plantar ou colher. Compre e venda na LOJA."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_END
	hint.custom_minimum_size = Vector2(700.0, 0.0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(hint, 26, Color(1.0, 1.0, 1.0))
	bottom.add_child(hint)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)

	# --- Painéis (ficam escondidos até abrir) ---
	_shop_ui = ShopUI.new()
	add_child(_shop_ui)
	_backpack_ui = BackpackUI.new()
	add_child(_backpack_ui)


func _select_crop(id: String) -> void:
	if not CROPS.has(id):
		return
	_selected_crop = id
	_refresh_seed_buttons()
	_save_farm()


func _refresh_seed_buttons() -> void:
	for id in _seed_buttons.keys():
		var btn := _seed_buttons[id] as Button
		var info: Dictionary = CROPS[id]
		var stock := Inventory.count(str(info["seed"]))
		btn.text = "%s  x%d" % [str(info["name"]), stock]
		if str(id) == _selected_crop:
			btn.add_theme_stylebox_override("normal", _box(Color(0.38, 0.24, 0.08, 0.97), Color(1.0, 0.88, 0.4), 6, 14))
			btn.add_theme_stylebox_override("hover", _box(Color(0.42, 0.27, 0.1, 1.0), Color(1.0, 0.92, 0.5), 6, 14))
		else:
			btn.add_theme_stylebox_override("normal", _box(Color(0.16, 0.10, 0.06, 0.92), Color(0.55, 0.43, 0.2), 3, 14))
			btn.add_theme_stylebox_override("hover", _box(Color(0.24, 0.15, 0.08, 0.95), Color(1.0, 0.85, 0.35), 3, 14))


func _on_inventory_changed() -> void:
	_refresh_hud()
	_refresh_seed_buttons()


func _refresh_hud() -> void:
	var level := int(_fallback["level"])
	var xp := float(_fallback["xp"])
	var xp_max := float(_fallback["xp_max"])
	if _gd_ok():
		var d: Dictionary = GameData.get_player_data()
		level = int(d.get("level", 1))
		xp = float(d.get("experience", 0))
		xp_max = float(d.get("experience_max", 100))
	_coin_label.text = "%s: %d" % [Inventory.CURRENCY_NAME, Inventory.coins]
	_level_label.text = "Nível %d   %d / %d XP" % [level, int(xp), int(xp_max)]
	_xp_bar.max_value = maxf(xp_max, 1.0)
	_xp_bar.value = xp


func _on_back_pressed() -> void:
	_save_farm()
	_save_player()
	UIManager.change_scene(MENU_SCENE)