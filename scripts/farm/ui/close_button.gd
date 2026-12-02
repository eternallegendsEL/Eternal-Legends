extends Button

## Botão redondo de fechar (anel dourado + X), desenhado 100% por código.
## Uso: var b := CloseButton.new(); parent.add_child(b); b.pressed.connect(...)

const GOLD := Color(1.0, 0.8, 0.25)
const GOLD_DARK := Color(0.78, 0.48, 0.08)
const BROWN := Color(0.3, 0.15, 0.07)
const BROWN_EDGE := Color(0.46, 0.25, 0.09)


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	text = ""
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var mode: int = get_draw_mode()
	var down: bool = (mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED)
	if down:
		r *= 0.93
	# sombra
	draw_circle(c + Vector2(0.0, r * 0.07), r, Color(0.0, 0.0, 0.0, 0.35))
	# anel dourado
	draw_circle(c, r, GOLD_DARK)
	draw_circle(c, r * 0.95, GOLD)
	# miolo marrom
	draw_circle(c, r * 0.8, BROWN_EDGE)
	draw_circle(c, r * 0.74, BROWN)
	# X dourado com pontas arredondadas
	var a: float = r * 0.33
	var w: float = maxf(3.0, r * 0.2)
	var p1: Vector2 = c + Vector2(-a, -a)
	var p2: Vector2 = c + Vector2(a, a)
	var p3: Vector2 = c + Vector2(a, -a)
	var p4: Vector2 = c + Vector2(-a, a)
	draw_line(p1, p2, GOLD_DARK, w + 2.0)
	draw_line(p3, p4, GOLD_DARK, w + 2.0)
	draw_line(p1, p2, GOLD, w)
	draw_line(p3, p4, GOLD, w)
	for p in [p1, p2, p3, p4]:
		draw_circle(p, w * 0.5, GOLD)