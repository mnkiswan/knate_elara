extends Sprite2D
## The regular knight sprite remains the attack clock. Anchors are the soles,
## then the hip and finally the shield's contact with the floor.
const SHEET := preload("res://assets/characters/knight/ritual_guard.png")
const ANCHORS := [Vector2(199,374),Vector2(624,375),Vector2(1037,374),
	Vector2(176,782),Vector2(599,782),Vector2(1020,782),
	Vector2(199,1176),Vector2(626,1169),Vector2(1051,1153)]
var unit: Enemy
var base_shadow: Vector2
var fall := 0.0
var launch_y := 0.0
var previous := -1


func _ready() -> void:
	unit = get_parent()
	texture = SHEET
	region_enabled = true
	region_filter_clip_enabled = true
	centered = false
	material = unit.mat
	modulate = unit.sprite.modulate
	base_shadow = unit.shadow.scale
	hide()


func _frame(id: int, mirror: bool) -> void:
	var left := [0, 426, 838][id % 3] as int
	var right := [426, 838, 1254][id % 3] as int
	var top := [0, 427, 850][id / 3] as int
	var bottom := [427, 850, 1254][id / 3] as int
	region_rect = Rect2(left, top, right-left, bottom-top)
	offset = Vector2(left, top) - ANCHORS[id]
	var size := 0.81 * unit.sprite.scale.y
	scale = Vector2(-size if mirror else size, size)
	show()
	unit.sprite.self_modulate.a = 0
	previous = id


func _process(delta: float) -> void:
	if unit.dead:
		if fall == 0.0:
			launch_y = position.y
		fall += delta
		var id := 6 if fall < 0.14 else (7 if fall < 0.32 else 8)
		if previous != id:
			_frame(id, not unit._guard_fall_right)
		var settle := smoothstep(0.12, 0.35, fall)
		position.y = launch_y * (1.0 - smoothstep(0.0, 0.32, fall))
		position.y -= sin(PI * minf(1, fall/0.32)) * 21.0
		position.y -= 5.0 * sin(PI * clampf((fall-0.32)/0.12, 0, 1))
		unit.shadow.scale = base_shadow * Vector2(1 + settle * 1.5, 1 + settle * 0.65)
		return
	var attack := unit.state == Enemy.S.ATTACK
	if unit.aiming_high() and (attack or unit.state == Enemy.S.WINDUP):
		var side := absf(unit.facing.x) > 0.45 or unit.facing.y > 0
		var phase := 0
		var leap := 0.0
		if attack:
			var clock := unit.sprite
			var count := clock.sprite_frames.get_frame_count(clock.animation)
			var impact := clampi(int(count * 0.45), 1, count-1)
			var t := clock.frame + clock.frame_progress
			phase = 2 if t >= impact and t < impact + 1.35 else 1
			leap = smoothstep(0, impact, t) * (1.0 - smoothstep(impact + 0.5, count, t))
		_frame((3 if side else 0) + phase, side and unit.facing.x < 0)
		position.y = -leap * clampf(unit.guard_lift() + unit.facing.y * 105.0, 15, 162)
		unit.shadow.scale = base_shadow * (1.0 - 0.28 * leap)
	elif visible:
		hide()
		unit.sprite.self_modulate.a = 1
		unit.shadow.scale = base_shadow
		position = Vector2.ZERO
