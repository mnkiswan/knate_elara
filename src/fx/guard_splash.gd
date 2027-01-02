extends Node2D
## Short, directional ink splashes with a downward arc and a fading floor mark.
var elapsed := 0.0
var drops: Array[Vector2] = []
var height := 0.0

func burst(origin: Vector2, direction: Vector2, hard: bool, h: float) -> void:
	global_position = origin
	z_index = 15
	height = h
	for i in (15 if hard else 9):
		var spread := randf_range(-1.15, 1.15)
		var speed := randf_range(150, 510 if hard else 340)
		drops.append(direction.rotated(spread) * speed + Vector2.UP * randf_range(45, 240))

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.88:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	for i in drops.size():
		var v := drops[i]
		var ground_t := (sqrt(v.y*v.y + 3800*height) - v.y) / 1900
		var t := minf(elapsed, ground_t)
		var p := v * t + Vector2.DOWN * (950*t*t - height)
		var ink := Color("a92339") if i%3 else Color("67152c")
		ink.a = 1.0 - smoothstep(0.39, 0.88, elapsed)
		var radius := 2.2 + (i%4)*0.85
		if elapsed < ground_t:
			draw_line(p, p - (v + Vector2.DOWN*1900*t)*0.042, ink, radius*1.55, true)
			draw_circle(p, radius, ink)
		else:
			draw_line(p - Vector2(radius,0), p + Vector2(radius,0), ink, radius*0.88, true)
