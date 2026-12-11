class_name Critter
extends Node2D
## Small living things drawn in code so every map can be populated without
## extra art: butterflies, bees, dragonflies, birds, frogs, fish, ducks,
## rabbits, chickens, sheep and cattle. Each one wanders inside `area`
## (world-space Rect2) and reacts to the player: birds take off, rabbits and
## chickens scatter, frogs hop into the water.
##
## Painted replacements can be dropped in later by giving a kind a texture;
## until then the shapes use the same dark ink outline as the painted maps.

const INK := Color(0.16, 0.09, 0.13)
const FLYERS := ["butterfly", "bee", "dragonfly", "firefly", "moth"]
const SOUNDS := {
	"bee": ["bee_buzz", 7.0, -20.0],
	"bird": ["bird_chirp", 6.0, -14.0],
	"frog": ["frog_croak", 9.0, -12.0],
	"duck": ["duck_quack", 11.0, -14.0],
	"chicken": ["chicken_cluck", 7.0, -14.0],
	"sheep": ["sheep_baa", 13.0, -12.0],
	"cow": ["cow_moo", 15.0, -10.0],
}

@export var kind := "butterfly"
@export var area := Rect2(0, 0, 400, 400)
@export var tint := Color.WHITE

var home := Vector2.ZERO
var vel := Vector2.ZERO
var goal := Vector2.ZERO
var facing := 1.0
var _t := 0.0
var _rest := 0.0
var _hop := 0.0
var _flee := 0.0
var _sound_t := 0.0
var _height := 0.0       ## flight height above the ground shadow
var _airborne := false   ## birds after being startled
var _peck := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 100.0
	_t = randf() * 10.0
	home = global_position
	goal = _pick_goal()
	_sound_t = randf_range(1.0, 8.0)
	if tint == Color.WHITE:
		tint = _default_tint()
	if kind in FLYERS:
		z_index = 40
		_height = randf_range(30, 70)
	elif kind in ["fish"]:
		z_index = -50
	elif kind == "duck":
		z_index = -40
	add_to_group("critters")


func _default_tint() -> Color:
	match kind:
		"butterfly":
			return [Color("f2a541"), Color("7fc6f0"), Color("f5d7ef"), Color("f7f2a0"), Color("c793f2"), Color("ff8f6b")].pick_random()
		"moth":
			return Color("e9dcc0")
		"dragonfly":
			return [Color("3fd0c9"), Color("6fa6ff"), Color("9ae66e")].pick_random()
		"bird":
			return [Color("8a5a3c"), Color("d25b46"), Color("5a7fb8"), Color("c9a14a")].pick_random()
		"chicken":
			return [Color("fbf6ea"), Color("d9915a"), Color("fbf6ea")].pick_random()
		"cow":
			return [Color("fbf4ea"), Color("b9764a"), Color("6b4632")].pick_random()
		"rabbit":
			return [Color("c79b72"), Color("eee6dc"), Color("9c8a7c")].pick_random()
		"frog":
			return [Color("6fc04a"), Color("8acb3e"), Color("4fa66a")].pick_random()
		"fish":
			return Color(0.05, 0.12, 0.2, 0.42)
	return Color.WHITE


func _pick_goal() -> Vector2:
	var r := area if area.size != Vector2.ZERO else Rect2(home - Vector2(200, 200), Vector2(400, 400))
	return Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))


func _player_near(dist: float) -> bool:
	var p := Game.player as Node2D
	return p != null and is_instance_valid(p) and p.global_position.distance_to(global_position) < dist


func _process(delta: float) -> void:
	_t += delta
	match kind:
		"butterfly", "moth":
			_flutter(delta, 70.0, 2.0)
		"bee":
			_flutter(delta, 110.0, 6.0)
		"firefly":
			_flutter(delta, 30.0, 1.0)
		"dragonfly":
			_dart(delta)
		"bird":
			_bird(delta)
		"frog", "rabbit":
			_hopper(delta)
		"fish", "duck":
			_swim(delta)
		"chicken":
			_walker(delta, 70.0, 260.0)
		"sheep":
			_walker(delta, 40.0, 200.0)
		"cow":
			_walker(delta, 28.0, 0.0)
	_maybe_sound(delta)
	queue_redraw()


# ------------------------------------------------------------- behaviours
func _flutter(delta: float, speed: float, wobble: float) -> void:
	if global_position.distance_to(goal) < 30.0 or randf() < delta * 0.15:
		goal = _pick_goal()
	var dir := (goal - global_position).normalized()
	dir = dir.rotated(sin(_t * wobble + _seed) * 1.1)
	vel = vel.lerp(dir * speed, delta * 2.5)
	global_position += vel * delta
	_height = 45.0 + sin(_t * 1.7 + _seed) * 18.0
	if absf(vel.x) > 4.0:
		facing = signf(vel.x)


func _dart(delta: float) -> void:
	_rest -= delta
	if _rest <= 0.0:
		_rest = randf_range(0.5, 1.6)
		goal = _pick_goal()
	global_position = global_position.lerp(goal, delta * 3.0)
	_height = 40.0 + sin(_t * 9.0) * 3.0
	if absf(goal.x - global_position.x) > 4.0:
		facing = signf(goal.x - global_position.x)


func _bird(delta: float) -> void:
	if _airborne:
		global_position += vel * delta
		_height = minf(_height + delta * 220.0, 420.0)
		modulate.a = maxf(0.0, modulate.a - delta * 0.5)
		if modulate.a <= 0.0:
			# Lands somewhere else in its area a little later.
			_airborne = false
			global_position = _pick_goal()
			_height = 0.0
			_rest = randf_range(3.0, 8.0)
			visible = false
		return
	if not visible:
		_rest -= delta
		if _rest <= 0.0 and not _player_near(400.0):
			visible = true
			var t := create_tween()
			t.tween_property(self, "modulate:a", 1.0, 0.6)
		return
	if _player_near(190.0):
		_airborne = true
		vel = (global_position - (Game.player as Node2D).global_position).normalized().rotated(randf_range(-0.6, 0.6)) * 380.0
		vel.y -= 120.0
		facing = signf(vel.x) if vel.x != 0.0 else 1.0
		Audio.sfx_at("bird_flutter", global_position, -8.0)
		return
	_peck = maxf(0.0, _peck - delta)
	_rest -= delta
	if _rest <= 0.0:
		if randf() < 0.5:
			_peck = 0.35
			_rest = randf_range(0.4, 1.4)
		else:
			goal = global_position + Vector2(randf_range(-60, 60), randf_range(-30, 30))
			if not area.has_point(goal):
				goal = _pick_goal()
			_hop = 1.0
			_rest = randf_range(0.8, 2.0)
	if _hop > 0.0:
		_hop = maxf(0.0, _hop - delta * 4.0)
		global_position = global_position.move_toward(goal, 160.0 * delta)
		if absf(goal.x - global_position.x) > 2.0:
			facing = signf(goal.x - global_position.x)
	_height = sin(_hop * PI) * 10.0


func _hopper(delta: float) -> void:
	var scared := _player_near(220.0 if kind == "rabbit" else 150.0)
	_rest -= delta
	if _hop > 0.0:
		_hop = maxf(0.0, _hop - delta * (3.2 if kind == "frog" else 4.5))
		global_position = global_position.move_toward(goal, (260.0 if scared or _flee > 0.0 else 140.0) * delta)
		_height = sin(_hop * PI) * (26.0 if kind == "frog" else 18.0)
		return
	_height = 0.0
	_flee = maxf(0.0, _flee - delta)
	if scared and _rest > 0.15:
		_rest = 0.0
		_flee = 1.2
	if _rest <= 0.0:
		var away := Vector2.ZERO
		if scared:
			away = (global_position - (Game.player as Node2D).global_position).normalized() * 120.0
		goal = global_position + (away if away != Vector2.ZERO else Vector2(randf_range(-90, 90), randf_range(-50, 50)))
		goal = goal.clamp(area.position, area.end)
		if absf(goal.x - global_position.x) > 2.0:
			facing = signf(goal.x - global_position.x)
		_hop = 1.0
		_rest = randf_range(0.2, 0.5) if (scared or _flee > 0.0) else randf_range(1.2, 4.0)
		if kind == "frog" and scared:
			Audio.sfx_at("frog_plop", global_position, -14.0)


func _swim(delta: float) -> void:
	if global_position.distance_to(goal) < 20.0 or randf() < delta * 0.1:
		goal = _pick_goal()
	var spd := 46.0 if kind == "fish" else 34.0
	if kind == "fish" and _player_near(160.0):
		spd = 160.0
	var dir := (goal - global_position).normalized()
	vel = vel.lerp(dir * spd, delta * 1.5)
	global_position += vel * delta
	if absf(vel.x) > 3.0:
		facing = signf(vel.x)


func _walker(delta: float, speed: float, flee_dist: float) -> void:
	var scared := flee_dist > 0.0 and _player_near(flee_dist)
	_rest -= delta
	_peck = maxf(0.0, _peck - delta)
	if scared:
		var away := (global_position - (Game.player as Node2D).global_position).normalized()
		goal = (global_position + away * 140.0).clamp(area.position, area.end)
		_rest = 0.6
	if global_position.distance_to(goal) > 8.0 and (_rest <= 0.0 or scared):
		var spd := speed * (3.2 if scared else 1.0)
		global_position = global_position.move_toward(goal, spd * delta)
		if absf(goal.x - global_position.x) > 2.0:
			facing = signf(goal.x - global_position.x)
		_hop += delta * (14.0 if scared else 8.0)
	elif _rest <= 0.0:
		if randf() < 0.55:
			_peck = 0.9 if kind == "chicken" else 2.4
			_rest = randf_range(1.0, 3.5)
		else:
			goal = _pick_goal()
			_rest = 0.0


func _maybe_sound(delta: float) -> void:
	if not SOUNDS.has(kind) or not visible:
		return
	_sound_t -= delta
	if _sound_t > 0.0:
		return
	var s: Array = SOUNDS[kind]
	_sound_t = randf_range(s[1] * 0.6, s[1] * 1.6)
	if _player_near(900.0):
		Audio.sfx_at(s[0], global_position, s[2])


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	match kind:
		"butterfly", "moth":
			_draw_shadow(Vector2(0, 0), 10.0, 0.16)
			_draw_butterfly()
		"bee":
			_draw_shadow(Vector2(0, 0), 6.0, 0.14)
			_draw_bee()
		"firefly":
			var g := 0.5 + 0.5 * sin(_t * 3.0 + _seed)
			draw_circle(Vector2(0, -_height), 9.0, Color(0.85, 1.0, 0.45, 0.18 * g))
			draw_circle(Vector2(0, -_height), 3.5, Color(0.95, 1.0, 0.6, 0.9 * g))
		"dragonfly":
			_draw_shadow(Vector2(0, 0), 10.0, 0.14)
			_draw_dragonfly()
		"bird":
			_draw_shadow(Vector2(0, 0), 13.0 * maxf(0.3, 1.0 - _height / 400.0), 0.22)
			_draw_bird()
		"frog":
			_draw_shadow(Vector2(0, 2), 18.0, 0.25)
			_draw_frog()
		"rabbit":
			_draw_shadow(Vector2(0, 2), 22.0, 0.25)
			_draw_rabbit()
		"fish":
			_draw_fish()
		"duck":
			_draw_duck()
		"chicken":
			_draw_shadow(Vector2(0, 2), 24.0, 0.25)
			_draw_chicken()
		"sheep":
			_draw_shadow(Vector2(0, 4), 50.0, 0.25)
			_draw_sheep()
		"cow":
			_draw_shadow(Vector2(0, 6), 78.0, 0.25)
			_draw_cow()


func _draw_shadow(at: Vector2, r: float, a: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, a))
	draw_set_transform(Vector2.ZERO)


func _ellipse(c: Vector2, r: Vector2, col: Color, outline := true, rot := 0.0) -> void:
	draw_set_transform(c, rot, Vector2(1.0, r.y / r.x))
	if outline:
		draw_circle(Vector2.ZERO, r.x + 2.6 * (r.x / maxf(r.y, 0.1) if r.y < r.x else 1.0), INK)
	draw_circle(Vector2.ZERO, r.x, col)
	draw_set_transform(Vector2.ZERO)


func _blob(c: Vector2, r: Vector2, col: Color, rot := 0.0) -> void:
	## Ellipse with a uniform ink outline (drawn as an outset polygon).
	var pts := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var p := Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot)
		pts.append(c + p)
		outer.append(c + p + p.normalized() * 2.5)
	draw_colored_polygon(outer, INK)
	draw_colored_polygon(pts, col)


func _draw_butterfly() -> void:
	var y := -_height
	var flap := absf(sin(_t * (14.0 if kind == "butterfly" else 18.0) + _seed))
	var w := 0.25 + 0.75 * flap
	var c := tint
	for s in [-1.0, 1.0]:
		_blob(Vector2(s * 7.0 * w, y - 4), Vector2(7.5 * w + 0.6, 7.0), c)
		_blob(Vector2(s * 5.5 * w, y + 4), Vector2(5.5 * w + 0.6, 4.6), c.darkened(0.15))
		draw_circle(Vector2(s * 8.0 * w, y - 5), 1.6 * w, Color(1, 1, 1, 0.7))
	draw_line(Vector2(0, y - 7), Vector2(0, y + 7), INK, 2.6)


func _draw_bee() -> void:
	var y := -_height
	var flap := absf(sin(_t * 40.0))
	_blob(Vector2(-3, y - 5), Vector2(3.6, 2.4 + flap * 1.4), Color(1, 1, 1, 0.75), -0.5)
	_blob(Vector2(3, y - 5), Vector2(3.6, 2.4 + flap * 1.4), Color(1, 1, 1, 0.75), 0.5)
	_blob(Vector2(0, y), Vector2(6.0, 4.3), Color("f7c531"))
	draw_line(Vector2(-1.5, y - 4), Vector2(-1.5, y + 4), INK, 1.8)
	draw_line(Vector2(2.2, y - 4), Vector2(2.2, y + 4), INK, 1.8)


func _draw_dragonfly() -> void:
	var y := -_height
	var flap := absf(sin(_t * 32.0))
	var wing := Color(0.85, 0.95, 1.0, 0.55)
	for s in [-1.0, 1.0]:
		_blob(Vector2(-2, y - 3 * s), Vector2(11, 2.4 + flap), wing, s * 0.25)
		_blob(Vector2(4, y - 3 * s), Vector2(10, 2.2 + flap), wing, -s * 0.25)
	draw_line(Vector2(-14 * facing, y), Vector2(10 * facing, y), INK, 4.5)
	draw_line(Vector2(-13 * facing, y), Vector2(9 * facing, y), tint, 2.5)
	draw_circle(Vector2(11 * facing, y), 3.4, INK)
	draw_circle(Vector2(11 * facing, y), 2.2, tint.lightened(0.3))


func _draw_bird() -> void:
	var y := -_height - 10.0
	var f := facing
	if _airborne:
		var flap := sin(_t * 22.0)
		_blob(Vector2(0, y), Vector2(9, 6), tint)
		draw_line(Vector2(-2, y), Vector2(-16, y - 10 * flap), INK, 4.0)
		draw_line(Vector2(2, y), Vector2(16, y - 10 * flap), INK, 4.0)
		draw_line(Vector2(-2, y), Vector2(-15, y - 10 * flap), tint.darkened(0.2), 2.0)
		draw_line(Vector2(2, y), Vector2(15, y - 10 * flap), tint.darkened(0.2), 2.0)
		return
	var peck := sin(clampf(_peck / 0.35, 0.0, 1.0) * PI) * 6.0
	draw_line(Vector2(-3 * f, y + 7), Vector2(-3 * f, y + 11), INK, 2.0)
	draw_line(Vector2(2 * f, y + 7), Vector2(2 * f, y + 11), INK, 2.0)
	var tail := PackedVector2Array([Vector2(-8 * f, y - 1), Vector2(-17 * f, y - 6), Vector2(-15 * f, y + 3)])
	draw_colored_polygon(tail, tint.darkened(0.3))
	_blob(Vector2(0, y), Vector2(10, 7.5), tint)
	_blob(Vector2(2 * f, y + 2), Vector2(5, 3.5), tint.lightened(0.35))
	var head := Vector2(8 * f, y - 6 + peck)
	_blob(head, Vector2(5.5, 5.2), tint)
	draw_colored_polygon(PackedVector2Array([head + Vector2(4 * f, -1), head + Vector2(10 * f, 1), head + Vector2(4 * f, 2.5)]), Color("f0a830"))
	draw_circle(head + Vector2(1.6 * f, -1.2), 1.4, INK)


func _draw_frog() -> void:
	var y := -_height
	var c := tint
	var puff := 0.0
	if _hop <= 0.0:
		puff = maxf(0.0, sin(_t * 2.2 + _seed)) * 3.0
	_blob(Vector2(-9, y - 3), Vector2(6, 4), c.darkened(0.15))
	_blob(Vector2(9, y - 3), Vector2(6, 4), c.darkened(0.15))
	_blob(Vector2(0, y - 9), Vector2(13, 10), c)
	_blob(Vector2(0, y - 5), Vector2(6 + puff, 3 + puff * 0.7), Color("f3eec0"))
	for s in [-1.0, 1.0]:
		_blob(Vector2(s * 6.5, y - 18), Vector2(4.4, 4.4), c)
		draw_circle(Vector2(s * 6.5, y - 18.5), 2.6, Color.WHITE)
		draw_circle(Vector2(s * 6.5, y - 18.5), 1.4, INK)


func _draw_rabbit() -> void:
	var y := -_height
	var f := facing
	_blob(Vector2(-4 * f, y - 12), Vector2(14, 11), tint)
	_blob(Vector2(-16 * f, y - 14), Vector2(4.5, 4.5), Color("f7f3ee"))
	var head := Vector2(8 * f, y - 20)
	_blob(head + Vector2(-2 * f, -14), Vector2(3.4, 10), tint, -0.2 * f)
	_blob(head + Vector2(3 * f, -15), Vector2(3.4, 10), tint, 0.15 * f)
	_blob(head, Vector2(8.5, 7.5), tint)
	draw_circle(head + Vector2(3.5 * f, -1.5), 1.8, INK)
	draw_circle(head + Vector2(8 * f, 1.5), 1.4, Color("e98a9a"))


func _draw_fish() -> void:
	var f := facing
	var wig := sin(_t * 8.0 + _seed) * 4.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 16.0, tint)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([Vector2(-13 * f, 0), Vector2(-26 * f, -7 + wig), Vector2(-26 * f, 7 + wig)]), tint)


func _draw_duck() -> void:
	var f := facing
	var bob := sin(_t * 2.0 + _seed) * 1.5
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, 30.0 + fmod(_t * 10.0, 14.0), 0, TAU, 24, Color(1, 1, 1, 0.25), 2.0)
	draw_set_transform(Vector2.ZERO)
	_blob(Vector2(0, -6 + bob), Vector2(19, 10), Color("f6f0df"))
	_blob(Vector2(-12 * f, -10 + bob), Vector2(6, 5), Color("f6f0df"))
	var head := Vector2(11 * f, -22 + bob)
	_blob(head, Vector2(8, 7.5), Color("3f8f5c"))
	draw_colored_polygon(PackedVector2Array([head + Vector2(6 * f, -1), head + Vector2(15 * f, 1), head + Vector2(6 * f, 4)]), Color("f3a23b"))
	draw_circle(head + Vector2(2.5 * f, -2), 1.6, INK)


func _draw_chicken() -> void:
	var f := facing
	var step := sin(_hop) * 3.0
	var peck := sin(clampf(_peck, 0.0, 0.9) / 0.9 * PI * 2.0) * 7.0 if _peck > 0.0 else 0.0
	draw_line(Vector2(-4, -8), Vector2(-4 - step, 0), Color("e3a23a"), 3.0)
	draw_line(Vector2(5, -8), Vector2(5 + step, 0), Color("e3a23a"), 3.0)
	_blob(Vector2(-12 * f, -26), Vector2(8, 9), tint.darkened(0.08), 0.5 * f)
	_blob(Vector2(0, -20), Vector2(17, 13), tint)
	_blob(Vector2(-2 * f, -20), Vector2(9, 6), tint.darkened(0.12))
	var head := Vector2(12 * f, -36 + peck)
	_blob(head, Vector2(8, 8), tint)
	_blob(head + Vector2(0, -8), Vector2(4.5, 4), Color("e24b3b"))
	_blob(head + Vector2(5 * f, 6), Vector2(2.6, 3.4), Color("e24b3b"))
	draw_colored_polygon(PackedVector2Array([head + Vector2(6 * f, -2), head + Vector2(13 * f, 0), head + Vector2(6 * f, 2.5)]), Color("f0a830"))
	draw_circle(head + Vector2(2.5 * f, -2), 1.6, INK)


func _draw_sheep() -> void:
	var f := facing
	var step := sin(_hop) * 3.0
	for x in [-20.0, -9.0, 10.0, 21.0]:
		draw_line(Vector2(x, -12), Vector2(x + (step if x < 0.0 else -step), 0), INK, 5.0)
	var wool := Color("f4efe4")
	for p in [Vector2(-22, -32), Vector2(-8, -38), Vector2(8, -38), Vector2(22, -32), Vector2(-14, -24), Vector2(14, -24), Vector2(0, -28)]:
		_blob(p, Vector2(15, 13), wool)
	var graze := 10.0 if _peck > 0.0 else 0.0
	var head := Vector2(32 * f, -36 + graze)
	_blob(head + Vector2(-6 * f, -6), Vector2(7, 4), Color("3a2e2e"), 0.4 * f)
	_blob(head, Vector2(10, 12), Color("3a2e2e"))
	draw_circle(head + Vector2(4 * f, -3), 1.8, Color.WHITE)


func _draw_cow() -> void:
	var f := facing
	var step := sin(_hop) * 4.0
	var base := tint
	var patch := Color("3c2a24") if base.get_luminance() > 0.7 else Color("f7efe2")
	for x in [-46.0, -32.0, 30.0, 44.0]:
		draw_line(Vector2(x, -26), Vector2(x + (step if x < 0.0 else -step), 0), INK, 9.0)
		draw_line(Vector2(x, -26), Vector2(x + (step if x < 0.0 else -step), -3), base.darkened(0.1), 5.5)
	var tail := sin(_t * 2.0 + _seed) * 6.0
	draw_line(Vector2(-58 * f, -58), Vector2(-64 * f + tail, -28), INK, 3.5)
	_blob(Vector2(0, -52), Vector2(60, 30), base)
	_blob(Vector2(-20 * f, -58), Vector2(14, 10), patch, 0.3)
	_blob(Vector2(16 * f, -46), Vector2(11, 8), patch, -0.2)
	_blob(Vector2(-2 * f, -30), Vector2(11, 6), Color("f2a7b4"))
	var graze := 24.0 if _peck > 0.0 else 0.0
	var head := Vector2(64 * f, -66 + graze)
	_blob(head + Vector2(-8 * f, -16), Vector2(8, 4), base, 0.5 * f)
	_blob(head + Vector2(-2 * f, -22), Vector2(3, 6), Color("efe3c4"))
	_blob(head, Vector2(17, 20), base)
	_blob(head + Vector2(2 * f, 12), Vector2(13, 9), Color("f2b7bf"))
	draw_circle(head + Vector2(-2 * f, 12), 1.8, INK)
	draw_circle(head + Vector2(6 * f, 12), 1.8, INK)
	draw_circle(head + Vector2(4 * f, -4), 2.6, INK)
	if _peck > 0.0 and sin(_t * 6.0) > 0.0:
		draw_line(head + Vector2(10 * f, 20), head + Vector2(14 * f, 28), Color("6aa84f"), 3.0)
