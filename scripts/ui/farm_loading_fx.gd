extends Control
## Efeitos leves desenhados por código sobre a arte da fazendinha.
##   layer_kind = "glow"   -> brilho do sol, raios de luz e pólen dourado (aditivo)
##   layer_kind = "leaves" -> folhinhas levadas pelo vento
## Defina layer_kind ANTES de adicionar o nó na cena.
## As posições acompanham a imagem de fundo (modo "cover"), em qualquer proporção de tela.

@export var layer_kind: String = "glow"
@export var bg_size: Vector2 = Vector2(1672.0, 941.0)

const SUN_UV := Vector2(0.359, 0.395)
const MOTE_COUNT := 36
const LEAF_COUNT := 7
const RAY_COUNT := 6

var _t := 0.0
var _glow: GradientTexture2D
var _motes: Array[Dictionary] = []
var _leaves: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()

	if layer_kind == "glow":
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		_build_glow_texture()
		for i in MOTE_COUNT:
			_motes.append(_new_mote(true))
	else:
		for i in LEAF_COUNT:
			_leaves.append(_new_leaf(true))


func _build_glow_texture() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.94, 0.62, 0.95),
		Color(1.0, 0.80, 0.36, 0.28),
		Color(1.0, 0.70, 0.20, 0.0)
	])
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 256
	_glow.height = 256


func _new_mote(random_y: bool) -> Dictionary:
	return {
		"x": _rng.randf(),
		"y": _rng.randf() if random_y else 1.05,
		"speed": _rng.randf_range(0.012, 0.04),
		"sway": _rng.randf_range(0.01, 0.035),
		"phase": _rng.randf_range(0.0, TAU),
		"size": _rng.randf_range(3.0, 7.0),
		"tw": _rng.randf_range(1.0, 2.6)
	}


func _new_leaf(random_pos: bool) -> Dictionary:
	return {
		"x": _rng.randf_range(0.0, 0.35),
		"y": _rng.randf_range(-0.05, 0.7) if random_pos else -0.06,
		"vx": _rng.randf_range(0.02, 0.045),
		"vy": _rng.randf_range(0.035, 0.07),
		"rot": _rng.randf_range(0.0, TAU),
		"rs": _rng.randf_range(-1.2, 1.2),
		"phase": _rng.randf_range(0.0, TAU),
		"size": _rng.randf_range(9.0, 15.0),
		"col": _rng.randi_range(0, 2)
	}


func _process(delta: float) -> void:
	_t += delta

	if layer_kind == "glow":
		for m in _motes:
			m["y"] = float(m["y"]) - float(m["speed"]) * delta
			if float(m["y"]) < -0.05:
				m["x"] = _rng.randf()
				m["y"] = 1.05
	else:
		for l in _leaves:
			l["x"] = float(l["x"]) + float(l["vx"]) * delta
			l["y"] = float(l["y"]) + float(l["vy"]) * delta
			l["rot"] = float(l["rot"]) + float(l["rs"]) * delta
			if float(l["y"]) > 1.06 or float(l["x"]) > 1.06:
				var fresh := _new_leaf(false)
				for k in fresh.keys():
					l[k] = fresh[k]

	queue_redraw()


func _cover_rect() -> Rect2:
	var s := maxf(size.x / bg_size.x, size.y / bg_size.y)
	var d := bg_size * s
	return Rect2((size - d) * 0.5, d)


func _map(uv: Vector2) -> Vector2:
	var r := _cover_rect()
	return r.position + uv * r.size


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	if layer_kind == "glow":
		_draw_glow_layer()
	else:
		_draw_leaves_layer()


func _draw_glow_layer() -> void:
	if _glow == null:
		return

	var sun := _map(SUN_UV)
	var pulse := 0.88 + 0.12 * sin(_t * 0.9)
	var d := minf(size.x, size.y) * 1.15 * pulse
	draw_texture_rect(
		_glow,
		Rect2(sun - Vector2(d, d) * 0.5, Vector2(d, d)),
		false,
		Color(1.0, 1.0, 1.0, 0.45)
	)

	# Raios de luz girando bem devagar.
	var ray_len := maxf(size.x, size.y) * 1.1
	for i in RAY_COUNT:
		var ang := float(i) * TAU / float(RAY_COUNT) + _t * 0.03 + 0.4
		var a1 := Vector2.RIGHT.rotated(ang - 0.045) * ray_len
		var a2 := Vector2.RIGHT.rotated(ang + 0.045) * ray_len
		var strength := 0.10 + 0.04 * sin(_t * 0.7 + float(i))
		draw_polygon(
			PackedVector2Array([sun, sun + a1, sun + a2]),
			PackedColorArray([
				Color(1.0, 0.92, 0.6, strength),
				Color(1.0, 0.92, 0.6, 0.0),
				Color(1.0, 0.92, 0.6, 0.0)
			])
		)

	# Pólen dourado subindo.
	var unit := size.y / 1080.0
	for m in _motes:
		var px := (float(m["x"]) + sin(_t * 0.6 + float(m["phase"])) * float(m["sway"])) * size.x
		var py := float(m["y"]) * size.y
		var tw := 0.5 + 0.5 * sin(_t * float(m["tw"]) + float(m["phase"]))
		var r := float(m["size"]) * 5.0 * unit
		draw_texture_rect(
			_glow,
			Rect2(Vector2(px, py) - Vector2(r, r) * 0.5, Vector2(r, r)),
			false,
			Color(1.0, 0.93, 0.62, 0.22 + 0.5 * tw)
		)


func _draw_leaves_layer() -> void:
	var palette := [
		Color(0.42, 0.72, 0.20, 0.95),
		Color(0.62, 0.80, 0.25, 0.95),
		Color(0.86, 0.62, 0.18, 0.95)
	]
	var unit := size.y / 1080.0

	for l in _leaves:
		var px := (float(l["x"]) + sin(_t * 1.3 + float(l["phase"])) * 0.012) * size.x
		var py := float(l["y"]) * size.y
		var s := float(l["size"]) * unit * 1.6
		var flip := 0.35 + 0.65 * absf(cos(_t * 1.6 + float(l["phase"])))

		draw_set_transform(Vector2(px, py), float(l["rot"]), Vector2(flip, 1.0))
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(0.0, -s), Vector2(s * 0.55, 0.0), Vector2(0.0, s), Vector2(-s * 0.55, 0.0)
			]),
			palette[int(l["col"])]
		)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)