extends Control
## Ambientação leve do cenário medieval, desenhada por código sobre o fundo real
## (login_background.png). Duas camadas:
##   "glow"   -> brilho do sol, cristal do castelo, tochas, nuvens e partículas (aditivo)
##   "dragon" -> silhueta de um dragão que cruza o céu de tempos em tempos
## Posições são mapeadas sobre a imagem (modo "cover"), então acompanham qualquer proporção de tela.

@export var layer_kind: String = "glow"
@export var bg_size: Vector2 = Vector2(1672.0, 941.0)

const MOTE_COUNT := 34
const EMBERS_PER_TORCH := 8
const CLOUD_COUNT := 5

# Posições (0..1) na imagem do fundo.
const SUN_UV := Vector2(0.383, 0.474)
const CRYSTAL_UV := Vector2(0.687, 0.28)
const TORCH_UVS := [Vector2(0.0996, 0.665), Vector2(0.910, 0.684)]

var _t := 0.0
var _accum := 0.0
var _glow: GradientTexture2D

var _motes: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []

var _dragon_active := false
var _dragon_x := 0.0
var _dragon_y := 0.0
var _dragon_phase := 0.0
var _dragon_next := 5.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	randomize()

	if layer_kind == "glow":
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = additive
		_glow = _make_glow_texture()
		_init_particles()


func _make_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.32),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _init_particles() -> void:
	for i in range(MOTE_COUNT):
		_motes.append({
			"x": randf(),
			"y": randf(),
			"vy": randf_range(0.012, 0.035),
			"r": randf_range(1.4, 3.2),
			"phase": randf() * TAU,
			"a": randf_range(0.35, 0.8)
		})
	for ti in range(TORCH_UVS.size()):
		for i in range(EMBERS_PER_TORCH):
			_embers.append({
				"torch": ti,
				"age": randf() * 2.0,
				"life": randf_range(1.2, 2.3),
				"dx": randf_range(-10.0, 10.0),
				"sway": randf_range(6.0, 16.0),
				"phase": randf() * TAU
			})
	for i in range(CLOUD_COUNT):
		_clouds.append({
			"x": randf_range(-0.2, 1.2),
			"y": randf_range(0.06, 0.36),
			"w": randf_range(0.26, 0.46),
			"speed": randf_range(0.004, 0.010),
			"a": randf_range(0.05, 0.10)
		})


func _bg_point(uv: Vector2) -> Vector2:
	var s: float = maxf(size.x / bg_size.x, size.y / bg_size.y)
	var shown: Vector2 = bg_size * s
	var off: Vector2 = (size - shown) * 0.5
	return off + uv * shown


func _process(delta: float) -> void:
	if not is_visible_in_tree() or size.x < 10.0:
		return
	_t += delta

	if layer_kind == "dragon":
		_update_dragon(delta)
	else:
		_update_particles(delta)

	_accum += delta
	if _accum >= 0.033:
		_accum = 0.0
		queue_redraw()


func _update_particles(delta: float) -> void:
	for m in _motes:
		m["y"] = float(m["y"]) - float(m["vy"]) * delta
		m["phase"] = float(m["phase"]) + delta * 1.6
		if float(m["y"]) < -0.03:
			m["y"] = 1.03
			m["x"] = randf()

	for e in _embers:
		e["age"] = float(e["age"]) + delta
		if float(e["age"]) >= float(e["life"]):
			e["age"] = 0.0
			e["life"] = randf_range(1.2, 2.3)
			e["dx"] = randf_range(-10.0, 10.0)

	for c in _clouds:
		c["x"] = float(c["x"]) + float(c["speed"]) * delta
		if float(c["x"]) > 1.0 + float(c["w"]):
			c["x"] = -float(c["w"])


func _update_dragon(delta: float) -> void:
	var ps: float = size.y / 1080.0
	if not _dragon_active:
		_dragon_next -= delta
		if _dragon_next <= 0.0:
			_dragon_active = true
			_dragon_x = size.x + 160.0 * ps
			_dragon_y = size.y * randf_range(0.10, 0.26)
			_dragon_phase = 0.0
		return

	_dragon_x -= 62.0 * ps * delta
	_dragon_phase += delta * 5.6
	if _dragon_x < -220.0 * ps:
		_dragon_active = false
		_dragon_next = randf_range(22.0, 38.0)


func _draw() -> void:
	if size.x < 10.0:
		return
	if layer_kind == "dragon":
		if _dragon_active:
			_draw_dragon()
	else:
		_draw_glows()


# ------------------------------------------------------------------ brilhos

func _blob(center: Vector2, radius: float, col: Color) -> void:
	draw_texture_rect(_glow, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


func _draw_glows() -> void:
	var ps: float = size.y / 1080.0

	_blob(_bg_point(SUN_UV), 430.0 * ps, Color(1.0, 0.72, 0.32, 0.10 + 0.04 * sin(_t * 0.6)))
	_blob(_bg_point(CRYSTAL_UV), 270.0 * ps, Color(0.4, 0.72, 1.0, 0.07 + 0.05 * sin(_t * 0.9 + 1.0)))

	for c in _clouds:
		var w: float = float(c["w"]) * size.x
		var h: float = w * 0.26
		var center := Vector2(float(c["x"]) * size.x, float(c["y"]) * size.y)
		draw_texture_rect(_glow, Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color(1.0, 0.86, 0.74, float(c["a"])))

	for ti in range(TORCH_UVS.size()):
		var flame: float = 0.78 + 0.22 * sin(_t * 9.0 + float(ti) * 2.0) * sin(_t * 5.3 + float(ti))
		var tp: Vector2 = _bg_point(TORCH_UVS[ti])
		_blob(tp, 120.0 * ps * flame, Color(1.0, 0.55, 0.15, 0.38 * flame))
		_blob(tp, 46.0 * ps, Color(1.0, 0.85, 0.5, 0.35 * flame))

	for e in _embers:
		var k: float = clampf(float(e["age"]) / float(e["life"]), 0.0, 1.0)
		var base: Vector2 = _bg_point(TORCH_UVS[int(e["torch"])])
		var pos: Vector2 = base + Vector2(
			float(e["dx"]) * ps + sin(float(e["phase"]) + _t * 2.0) * float(e["sway"]) * ps * k,
			-k * 110.0 * ps
		)
		draw_circle(pos, 2.4 * ps * (1.0 - k * 0.6), Color(1.0, 0.65, 0.22, 0.85 * (1.0 - k)))

	for m in _motes:
		var pulse: float = 0.55 + 0.45 * sin(float(m["phase"]))
		var pos2 := Vector2(
			(float(m["x"]) + sin(float(m["phase"]) * 0.7) * 0.004) * size.x,
			float(m["y"]) * size.y
		)
		var r: float = float(m["r"]) * ps
		draw_circle(pos2, r * 2.6, Color(1.0, 0.82, 0.4, float(m["a"]) * pulse * 0.12))
		draw_circle(pos2, r * pulse, Color(1.0, 0.9, 0.6, float(m["a"]) * pulse))


# ------------------------------------------------------------------- dragão

func _draw_dragon() -> void:
	var ps: float = size.y / 1080.0
	var k: float = 64.0 * ps
	var col := Color(0.10, 0.06, 0.12, 0.72)
	var base := Vector2(_dragon_x, _dragon_y + sin(_t * 0.9) * 10.0 * ps)
	var lift: float = 0.15 + 0.85 * (0.5 + 0.5 * sin(_dragon_phase))

	# Corpo: segmentos de espessura decrescente (cabeça à esquerda, rumo do voo).
	var spine := PackedVector2Array([
		Vector2(-1.1, -0.05), Vector2(-0.6, -0.10), Vector2(0.0, 0.0),
		Vector2(0.7, 0.08), Vector2(1.4, 0.22), Vector2(2.0, 0.10)
	])
	var widths := PackedFloat32Array([0.10, 0.20, 0.26, 0.20, 0.12, 0.04])
	for i in range(spine.size() - 1):
		draw_line(base + spine[i] * k, base + spine[i + 1] * k, col, maxf(widths[i] * k, 1.5), true)

	# Cabeça.
	_tri(base + Vector2(-1.10, -0.12) * k, base + Vector2(-1.50, -0.02) * k, base + Vector2(-1.10, 0.08) * k, col)

	# Duas asas (a de trás menor), com batida suave.
	for wing in range(2):
		var s: float = 1.0 if wing == 0 else 0.7
		var root: Vector2 = base + Vector2(0.10 + float(wing) * 0.15, -0.05) * k
		var elbow: Vector2 = root + Vector2(0.50, -0.50 * lift - 0.10) * k * s
		var tip: Vector2 = root + Vector2(1.25, -1.30 * lift + 0.25) * k * s
		var trail: Vector2 = root + Vector2(1.00, 0.12 - 0.20 * lift) * k * s
		draw_line(root, elbow, col, 0.10 * k, true)
		draw_line(elbow, tip, col, 0.07 * k, true)
		_tri(root, elbow, tip, col)
		_tri(root, tip, trail, col)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())