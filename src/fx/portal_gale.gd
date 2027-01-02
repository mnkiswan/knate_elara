extends Node2D
## A spiral of leaves drawn toward the rift, then thrown out by the shock wave.
var age := 0.0
var burst := -1.0


func _physics_process(delta: float) -> void:
	age += delta
	if burst >= 0.0:
		burst += delta
		if burst > 1.55:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var strength := smoothstep(0.0, 0.55, age) * (1.0 - smoothstep(0.38, 1.55, burst))
	var expansion := maxf(burst, 0.0)
	for i in 132:
		var speed := 0.38 + (i % 7) * 0.061
		var phase := fposmod(i * 0.618 - (age - expansion) * speed, 1.0)
		var angle := i * 2.4 + age * (1.1 + speed) - expansion * 1.5
		var radius := 88.0 + phase * 1020.0 + expansion * (420 + i % 9 * 76)
		var radial := Vector2.from_angle(angle)
		var pos := radial * radius * Vector2(1.25, 0.78)
		var fade := strength * smoothstep(0.0, 0.16, phase) * (1.0 - smoothstep(0.77, 1.0, phase))
		var tangent := radial.orthogonal()
		var motion := (tangent * radius * 1.7 + radial * (870.0 if burst >= 0.0 else -590.0)).normalized()
		if i % 3 == 0:
			var last := pos
			for j in range(1, 7):
				var next := pos - motion * (j * 22.0) - radial * (j * j * 0.69)
				draw_line(last, next, Color(0.8, 1, 0.94, fade * (7-j) * 0.067), 2.6 - j * 0.34, true)
				last = next
		else:
			var leaf := Color("c4de65") if i % 2 else Color("66bb62")
			leaf.a = fade
			var tip := motion * (7 + i % 8)
			var side := motion.orthogonal() * (1.2 + 4.8 * absf(sin(age * 14.0 + i)))
			draw_colored_polygon(PackedVector2Array([pos-tip, pos+side, pos+tip, pos-side*0.65]), leaf)
