class_name Critter
extends Node2D
## Heartwood wildlife. Movement, reactions and sounds drive the painted atlas.
const ATLAS := preload("res://assets/characters/wildlife/heartwood_animals.png")
const ROW := {"cow":0, "sheep":1, "chicken":2, "rabbit":4, "frog":5, "bird":6, "duck":8, "fish":9, "butterfly":10}
const SIZE := {"cow":168.0, "sheep":100.0, "chicken":56.0, "rabbit":58.0, "frog":44.0,
	"bird":46.0, "duck":55.0, "fish":46.0, "butterfly":34.0, "dragonfly":39.0, "firefly":15.0}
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
var _walking := false
var _variant := 0
var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 100.0
	_t = randf() * 10.0
	home = global_position
	goal = _pick_goal()
	_sound_t = randf_range(1.0, 8.0)
	_variant = randi_range(0, 3)
	if kind in FLYERS:
		z_index = 40
		_height = randf_range(30, 70)
	elif kind in ["fish"]:
		z_index = -50
	elif kind == "duck":
		z_index = -40
	add_to_group("critters")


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
	global_position = global_position.clamp(area.position, area.end)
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
	_walking = global_position.distance_to(goal) > 8.0 and (_rest <= 0.0 or scared)
	if _walking:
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


# Atlas rows 0–8 are aligned at the feet. Swimmers and insects use their centre.
func _draw() -> void:
	var row: int = ROW.get(kind, 11)
	var frame := 0
	var size: float = SIZE.get(kind, 28.0)
	var pos := Vector2(0, -_height)
	var shade := tint
	var angle := 0.0
	var mirror := facing
	if kind not in ["duck", "fish", "firefly"]:
		var radius := size * 0.38 * clampf(1.0 - _height / 400.0, 0.3, 1.0)
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.36))
		draw_circle(Vector2.ZERO, radius, Color(0,0,0,0.20), true, -1, true)
		draw_set_transform(Vector2.ZERO)
	match kind:
		"cow", "sheep", "chicken":
			if kind == "chicken" and _variant == 0:
				row = 3
			if _walking:
				frame = [1,0,2,0][int(_hop * 4.0 / PI) % 4]
				pos.y -= absf(sin(_hop)) * 2.0
			elif _peck > 0:
				frame = 3
			if kind == "cow" and _variant == 1:
				shade *= Color("e9b58b")
		"rabbit", "frog":
			if _hop > 0:
				frame = 1 if _hop > 0.8 else (2 if _hop > 0.22 else 3)
			if kind == "rabbit" and _variant == 1:
				shade *= Color("c7b3aa")
		"bird":
			row += _variant % 2
			if _airborne:
				frame = 2 + int(_t * 14.0) % 2
				if frame == 3:
					pos.y += 0.23 * size
			elif _peck > 0:
				frame = 1
		"duck":
			frame = [1,1,0,1,2,3,2,1][int(_t * 1.5) % 8]
			pos.y += 4.0 + sin(_t * 2.0 + _seed) * 1.5
			draw_set_transform(Vector2(0,4), 0, Vector2(1,0.3))
			draw_arc(Vector2.ZERO, 30.0 + fmod(_t * 10.0, 14.0), 0, TAU, 32, Color(1,1,1,0.3), 2.0)
		"fish":
			var pulse := fmod(_t * 0.48, 1.0)
			if pulse < 0.38:
				draw_set_transform(Vector2(-facing * 12, 0), 0, Vector2(1, 0.44))
				draw_arc(Vector2.ZERO, 6 + pulse * 42, 0, TAU, 28, Color(0.83, 1, 1, 0.38 - pulse), 1.7, true)
				draw_set_transform(Vector2.ZERO)
			frame = int(_t * 7.0) % 4
			shade *= Color(0.65,0.85,0.93,0.58)
		"butterfly", "bee", "dragonfly", "moth", "firefly":
			if kind in ["butterfly", "moth"]:
				# Wing extension projected from the overhead camera.
				mirror *= 0.35 + 0.65 * absf(cos(_t * 11.0 + _seed))
			frame = _variant if kind == "butterfly" else ["moth","bee","dragonfly","firefly"].find(kind)
			angle = vel.angle() + PI * 0.5 if vel.length() > 1.0 else facing * 1.1
			if kind == "firefly":
				var glow := 0.5 + 0.5 * sin(_t * 3.0 + _seed)
				draw_texture_rect(FX.soft_tex(),Rect2(pos - Vector2(23,23),Vector2(46,46)),false,Color(1,0.89,0.35,glow))
				shade.a *= 0.35 + glow * 0.65
		_:
			return
	draw_set_transform(pos, angle, Vector2(mirror,1))
	var offset := Vector2(-size * 0.5, -size if row < 9 else -size * 0.5)
	draw_texture_rect_region(ATLAS, Rect2(offset, Vector2.ONE * size), Rect2(frame*192,row*192,192,192),shade)
	draw_set_transform(Vector2.ZERO)
