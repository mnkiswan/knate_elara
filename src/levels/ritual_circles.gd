extends Node2D
## Floor coordinates on the basement painting, clockwise from the barred gate.
const CENTERS := [Vector2(1810,1932), Vector2(2280,2377), Vector2(1810,2758), Vector2(1340,2377)]
const RADII := [Vector2(112,81), Vector2(111,99), Vector2(119,88), Vector2(111,99)]
const TRIANGLES := [
	[Vector2(-69,-55), Vector2(69,-55), Vector2(0,73)],
	[Vector2(26,-87), Vector2(60,73), Vector2(-99,9)],
	[Vector2(0,-78), Vector2(86,48), Vector2(-86,48)],
	[Vector2(-26,-87), Vector2(99,9), Vector2(-60,73)]
]
var _charge := 0.0
var _power := 0.0
var _age := 0.0
var _burst := -1
var _burst_start := 0.0


func _ready() -> void:
	hide()


func update_spell(progress: float, power: float, age: float) -> void:
	var next := progress * 4.0
	if int(next) > int(_charge) and next - _charge < 0.01:
		_burst = int(next) - 1
		_burst_start = age
	elif age < _age or next < _charge:
		_burst = -1
	_charge = next
	_power = power
	_age = age
	visible = power > 0.001 or _charge >= 1.0
	if not visible:
		return
	queue_redraw()


# Two streams diverge from the stone, then converge on the active carving.
func _channel(center: Vector2, radius: Vector2, energy: float) -> void:
	var origin := Vector2(1810, 2310)
	var axis := (center - origin).normalized()
	for side in [-1, 1]:
		var normal: Vector2 = axis.orthogonal() * side
		var start := origin + axis * 130.0 + normal * 58.0
		var end := center - axis * radius.y * 0.7 + normal * 36.0
		for j in 9:
			var t := fposmod(_age * 0.83 + j * 0.113, 1.0)
			var point := start.lerp(end, t) + normal * sin(t * PI) * 38.0
			var fade := sin(PI * t) * energy
			draw_texture_rect(FX.soft_tex(), Rect2(point - Vector2.ONE * 24, Vector2.ONE * 48), false, Color(0.68,0.29,1,fade * 0.58))
			draw_circle(point, 3.5, Color(0.81,0.96,1,fade * 1.65), true, -1, true)


func _draw() -> void:
	for i in 4:
		var fill := clampf(_charge - i, 0.0, 1.0)
		var lit := fill >= 1.0
		if not lit and (i > _charge or _power < 0.001):
			continue
		var pulse := 0.5 + 0.5 * sin(_age * 3.5)
		var energy := 0.38 + _power * 0.65 if lit else _power * (0.83 + 0.3 * pulse)
		var hue := Color("78eaff") if lit else Color("c281ff")
		var center: Vector2 = CENTERS[i]
		var radius: Vector2 = RADII[i]
		if not lit:
			_channel(center, radius, energy)
		var size := radius * 4.1
		draw_texture_rect(FX.soft_tex(), Rect2(center - size * 0.5, size), false, Color(hue, energy * 0.55))
		var tri := PackedVector2Array(TRIANGLES[i])
		draw_set_transform(center)
		draw_colored_polygon(tri, Color(hue, energy * (0.16 + 0.32 * fill)))
		tri.append(tri[0])
		draw_polyline(tri, Color(hue, energy * 0.45), 15.0, true)
		draw_polyline(tri, Color(0.92,0.92,1,energy), 5.0, true)
		draw_set_transform(center, 0, Vector2(1, radius.y / radius.x))
		draw_arc(Vector2.ZERO, radius.x, 0, TAU, 84, Color(hue, energy), 5, true)
		var tip := TAU * fill - PI / 2
		if fill > 0.0:
			draw_arc(Vector2.ZERO, radius.x + 9, -PI / 2, tip, 84, Color(0.7,0.94,1,energy * 1.65), 7, true)
		if not lit:
			draw_circle(Vector2.from_angle(tip) * (radius.x + 9), 10, Color(1,0.94,0.72,energy * 2))
		elif _burst == i and _age - _burst_start < 0.9:
			var t := (_age - _burst_start) / 0.9
			draw_arc(Vector2.ZERO, radius.x + 10 + 105*t, 0, TAU, 84, Color(hue,(1.0-t)*energy*Settings.flash_strength), 4,true)
		draw_set_transform(Vector2.ZERO)
