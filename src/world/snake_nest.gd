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
	_it.prompt = "Challenge the nest again" if wins() else "Disturb the snake nest"
	_it.radius = 170.0
	_it.prompt_height = 110.0
	add_child(_it)
	_it.interacted.connect(func(_by: Node) -> void: _fight())


func _draw() -> void:
	var shake := sin(_wobble * 30.0) * 2.0 if _wobble > 0.0 else 0.0
	draw_texture_rect(preload("res://assets/props/burrow.png"), Rect2(-96,-80,192,114), false)
	if wins() and not active:
		draw_line(Vector2(40,-12),Vector2(51,0),Color("a3f298"),6,true)
		draw_line(Vector2(51,0),Vector2(79,-31),Color("a3f298"),6,true)
		return
	draw_texture_rect(preload("res://assets/props/eggs.png"), Rect2(22 + shake,-28,58,44), false)


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta)
		queue_redraw()
	elif not active and not wins() and _it.enabled and randf() < delta * 0.25:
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
			"elara/happy: Our neighbours can use the path again. They’ve been pooling coins for whoever clears it.",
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
	queue_redraw()
	UI.banner("Nest cleared!", "%d/%d areas safe • %s" % [Heartwood.safe_count(), Heartwood.area_count(), "Flasks refilled" if refilled else "The path is clear"])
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
