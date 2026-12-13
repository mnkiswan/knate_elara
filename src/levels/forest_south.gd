extends Level
## The balcony is a walkable island above the hillside, behind the map boundary.
const TOP := Vector2(2620, 1270)


func _setup() -> void:
	_point(marker("ladder"), "Climb to Thorn's treehouse", _climb.bind(true), 178)
	_point(Vector2(2625, 1140), "Enter treehouse", func(): Game.goto_level("thorn_home", "start", 0.4), 125)
	_point(Vector2(2620, 1320), "Climb down", _climb.bind(false), 121)


func _start() -> void:
	# Check the restored position as well as the doorway spawn on Continue.
	_on_porch(player.position.y < 1400 and player.position.y > 1000 and player.position.x > 2220)
	await super._start()


func _point(at: Vector2, label: String, action: Callable, reach: float) -> void:
	var spot := Interactable.new()
	spot.prompt = label
	spot.radius = reach
	spot.prompt_height = 155
	spot.highlight = at == marker("ladder")
	spot.interacted.connect(func(_actor):
		if not Director.busy and not Game.transitioning:
			action.call())
	add_actor(spot, at)


func _on_porch(above: bool) -> void:
	player.z_index = 4 if above else 0
	if buddy:
		buddy.z_index = player.z_index
		buddy.fights = not above
		buddy.reset_trail()


func _climb(up: bool) -> void:
	await Director.begin(false)
	var base := marker("ladder")
	var first := base if up else TOP
	var last := TOP if up else base
	_on_porch(true)
	player.set_controls(false)
	var party: Array[Actor] = [player]
	if buddy:
		party.append(buddy)
	var motion := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in party.size():
		var actor := party[i]
		actor.set_physics_process(false)
		actor.velocity = Vector2.ZERO
		actor.face(first - actor.position)
		actor.play_anim("run")
		var track := actor.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		track.tween_property(actor, "position", first, 0.34 + i * 0.58)
		track.tween_callback(_face_ladder.bind(actor, up))
		for step in 13:
			var rung := first.lerp(last, (step + 1) / 13.0)
			rung.x += 5 if step % 2 == 0 else -5
			track.tween_property(actor, "position", rung, 0.155).set_trans(Tween.TRANS_SINE)
			if i == 0 and step % 2 == 0:
				track.tween_callback(Audio.sfx.bind("step", -8.0))
		var landing := last + Vector2((-78 if i else 78) if buddy else 0, -60 if up else 38)
		track.tween_callback(func():
			if actor.shadow: actor.shadow.show()
			actor.set_facing(landing - actor.position))
		track.tween_property(actor, "position", landing, 0.23)
		track.tween_callback(actor.face.bind(Vector2.UP if up else Vector2.DOWN))
		motion.tween_subtween(track)
	await motion.finished
	for actor in party:
		actor.set_physics_process(true)
	_on_porch(up)
	Game.next_spawn = "porch" if up else "ladder"
	player.set_controls(true)
	await Director.end()
	Game.save_game()


func _face_ladder(actor: Actor, up: bool) -> void:
	if actor.shadow: actor.shadow.hide()
	actor.set_facing(Vector2.UP if up else Vector2.DOWN)
	actor.play_anim("run", true, 0.72)
