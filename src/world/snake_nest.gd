class_name SnakeNest
extends Node2D
## An optional snake fight in the Heartwood. A burrow with eggs sits off the
## path; nothing happens until the player chooses to "Disturb the nest".
## Then snakes pour out in waves (the kinds are set per map). Clear every
## wave to refill your flasks and shake loose some hearts. The nest rests
## until you leave the map; each time you come back and win again, every
## wave brings one more snake (up to two more).

signal cleared

const SCENES := {
	"basic": "snake_roamer",
	"ambush": "snake_ambush",
	"speed": "snake_speedy",
	"spitter": "snake_spitter",
	"tank": "snake_tank",
}
const MAX_EXTRA := 2

var nest_id := ""
var nest_name := "Snake Nest"
var waves: Array = []   ## e.g. [["basic", "basic"], ["basic", "speed"]]
var active := false
var wave := 0           ## 1-based while a fight is on
var spawning := false

var _it: Interactable
var _spawned: Array = []
var _wobble := 0.0


func _ready() -> void:
	z_index = -1
	_it = Interactable.new()
	_it.prompt = "Disturb the snake nest"
	_it.radius = 170.0
	_it.prompt_height = 110.0
	add_child(_it)
	_it.interacted.connect(func(_by: Node) -> void: _fight())


func _draw() -> void:
	var dirt := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		dirt.append(Vector2(cos(a) * 92.0, sin(a) * 34.0 - maxf(0.0, -sin(a)) * 16.0))
	draw_colored_polygon(dirt, Color(0.38, 0.27, 0.17))
	var hole := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		hole.append(Vector2(-8 + cos(a) * 38.0, -14 + sin(a) * 15.0))
	draw_colored_polygon(hole, Color(0.1, 0.06, 0.05))
	var shake := sin(_wobble * 30.0) * 2.0 if _wobble > 0.0 else 0.0
	for e in [Vector2(46, -10), Vector2(60, 2), Vector2(32, 6)]:
		var egg := PackedVector2Array()
		for i in 12:
			var a := TAU * i / 12.0
			egg.append(e + Vector2(shake, 0) + Vector2(cos(a) * 11.0, sin(a) * 14.0))
		draw_colored_polygon(egg, Color(0.93, 0.9, 0.78))
		draw_circle(e + Vector2(shake - 3, -4), 2.5, Color(0.55, 0.7, 0.4))
	for g in [Vector2(-86, -6), Vector2(-70, 14), Vector2(84, -14), Vector2(-40, 26), Vector2(18, 28)]:
		for k in 3:
			var tip: Vector2 = g + Vector2((k - 1) * 9.0 + sin(_wobble * 8.0 + k) * 3.0, -34.0 - k * 6.0)
			draw_line(g + Vector2((k - 1) * 5.0, 0), tip, Color(0.3, 0.55, 0.22), 4.0)


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta)
		queue_redraw()
	elif not active and _it.enabled and randf() < delta * 0.25:
		_wobble = 0.5   # the eggs twitch now and then: something lives here
		Audio.sfx_at("rustle", global_position, -14.0)


func wins() -> int:
	return int(Game.flag("nest_wins_" + nest_id, 0))


func _fight() -> void:
	if active or Director.busy:
		return
	active = true
	_it.set_enabled(false)
	var lvl: Level = Game.level
	if lvl and is_instance_valid(lvl.buddy) and not Game.flag("nest_warned"):
		Game.set_flag("nest_warned")
		await Director.begin()
		await Director.say([
			"elara/worried: Knate, that's a snake nest! If you poke it, they'll all come out.",
			"knate/thinking: …And if we win?",
			"elara/happy: Then the burrow's safe for a while, and I'll top up our flasks. Deal?",
		])
		await Director.end()
		if not is_inside_tree():
			return
	var extra := mini(wins(), MAX_EXTRA)
	UI.banner(nest_name, "Waves: %d" % waves.size())
	Audio.sfx_at("snake_hiss", global_position)
	for w in waves.size():
		wave = w + 1
		spawning = true
		_wobble = 0.8
		UI.toast("Wave %d of %d" % [w + 1, waves.size()])
		var kinds: Array = (waves[w] as Array).duplicate()
		for i in extra:
			kinds.append("basic")
		for i in kinds.size():
			_spawn(str(kinds[i]), i, kinds.size())
			await _wait(0.22)
			if not is_inside_tree():
				return
		spawning = false
		while _alive() > 0:
			await _wait(0.3)
			if not is_inside_tree():
				return
		await _wait(0.9)
		if not is_inside_tree():
			return
	_reward()


func _spawn(kind: String, i: int, n: int) -> void:
	var lvl: Level = Game.level
	if lvl == null:
		return
	var ang := TAU * (float(i) / maxf(1.0, n)) + randf_range(-0.3, 0.3)
	var pos := global_position + Vector2(cos(ang), sin(ang) * 0.7) * randf_range(170.0, 300.0)
	pos = Heartwood.snap(lvl, pos, 34.0)
	var e := lvl.spawn(SCENES.get(kind, "snake_roamer"), pos) as Enemy
	_spawned.append(e)
	FX.dust(pos, Color(0.42, 0.3, 0.18, 0.85), 12)
	if is_instance_valid(Game.player):
		e.target = Game.player
		e.home = global_position
		if not e is SnakeAmbush:
			e.state = Enemy.S.CHASE
			e._notice()
			e.set_facing(Game.player.global_position - pos)


func _alive() -> int:
	var c := 0
	for e in _spawned:
		if is_instance_valid(e) and not e.dead:
			c += 1
	return c


func _reward() -> void:
	active = false
	wave = 0
	_spawned.clear()
	Game.set_flag("nest_wins_" + nest_id, wins() + 1)
	var refilled := Game.refill_flasks()
	Game.add_necro(30.0)
	var heart: PackedScene = load("res://scenes/world/heart_pickup.tscn")
	for k in 2:
		Game.level.add_actor(heart.instantiate(), Heartwood.snap(Game.level, global_position + Vector2(-70 + 140 * k, 90), 20.0))
	# Loot for the market: scales always, a fang now and then.
	Game.add_item("snake_scale", 1 + waves.size() / 2)
	if randf() < 0.35:
		Game.add_item("snake_fang")
	Jobs.nest_cleared(nest_id)
	Audio.sfx("quest_done", -4.0)
	UI.banner("Nest cleared!", "Flasks refilled" if refilled > 0 else "The burrow falls quiet… for now")
	cleared.emit()


func _wait(t: float) -> void:
	# A child timer: if the map unloads mid-fight, the fight just stops.
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = t
	add_child(tm)
	tm.start()
	await tm.timeout
	tm.queue_free()
