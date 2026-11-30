extends Control
## Partículas leves e pequenos fogos mágicos desenhados por código.

const COUNT := 76
const RAYS := 22
var particles: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var elapsed := 0.0
var next_burst := 2.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    randomize()
    var size := get_viewport_rect().size
    for i in range(COUNT):
        particles.append({
            "p": Vector2(randf_range(0.0, size.x), randf_range(0.0, size.y)),
            "v": Vector2(randf_range(-7.0, 7.0), randf_range(-25.0, -7.0)),
            "r": randf_range(1.0, 2.8),
            "phase": randf_range(0.0, TAU),
            "alpha": randf_range(0.22, 0.72)
        })

func _process(delta: float) -> void:
    elapsed += delta
    var size := get_viewport_rect().size
    for i in range(particles.size()):
        var p: Dictionary = particles[i]
        var pos: Vector2 = p.p
        pos += p.v * delta
        if pos.y < -8.0:
            pos.y = size.y + 8.0
            pos.x = randf_range(0.0, size.x)
        if pos.x < -8.0:
            pos.x = size.x + 8.0
        elif pos.x > size.x + 8.0:
            pos.x = -8.0
        p.p = pos
        p.phase = float(p.phase) + delta * 1.8
        particles[i] = p

    if elapsed >= next_burst:
        _spawn_burst(size)
        next_burst = elapsed + randf_range(3.0, 5.2)

    for i in range(bursts.size() - 1, -1, -1):
        var b: Dictionary = bursts[i]
        b.age = float(b.age) + delta
        bursts[i] = b
        if float(b.age) >= float(b.life):
            bursts.remove_at(i)
    queue_redraw()

func _spawn_burst(size: Vector2) -> void:
    var dirs: Array[Vector2] = []
    for i in range(RAYS):
        dirs.append(Vector2.RIGHT.rotated(TAU * float(i) / float(RAYS)))
    var palette := [Color(1.0, 0.76, 0.28), Color(0.35, 0.78, 1.0), Color(0.78, 0.62, 1.0)]
    bursts.append({
        "p": Vector2(randf_range(size.x * 0.08, size.x * 0.92), randf_range(size.y * 0.12, size.y * 0.48)),
        "dirs": dirs, "age": 0.0, "life": 1.25,
        "speed": randf_range(78.0, 132.0),
        "color": palette[randi_range(0, palette.size() - 1)]
    })

func _draw() -> void:
    for p in particles:
        var pulse := 0.55 + 0.45 * sin(float(p.phase))
        var radius := float(p.r)
        var alpha := float(p.alpha) * pulse
        draw_circle(p.p, radius * 2.8, Color(0.16, 0.48, 1.0, alpha * 0.10))
        draw_circle(p.p, radius * pulse, Color(0.68, 0.88, 1.0, alpha))
    for b in bursts:
        var progress := clampf(float(b.age) / float(b.life), 0.0, 1.0)
        var alpha := 1.0 - progress
        var distance := float(b.speed) * (0.12 + progress * 0.88)
        var base: Color = b.color
        var color := Color(base.r, base.g, base.b, alpha)
        for direction in b.dirs:
            var start: Vector2 = b.p + direction * distance * 0.28
            var finish: Vector2 = b.p + direction * distance
            draw_line(start, finish, color, 2.0, true)
            draw_circle(finish, 2.2 * alpha, color)
