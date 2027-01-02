extends Level
## CHAPTER I — "The Girl of the Vines"
## Realm-fall cinematic → Elara discovers an unconscious boy, a skull-hilted
## sword and a purple book. Knate is alone; talk to him, and he joins you.

var knate: NPC
var sword: Node2D
var book: Node2D
var looked := {}
var _arrival := false
var _skip_arrival := false
const SCORE := preload("res://src/fx/heartwood_score.gd")
var _score: SCORE

const REVEAL := preload("res://src/ui/heartwood_reveal.gd")
const SKY := preload("res://src/fx/skyfall.gd")


func _say(lines: Array) -> void:
	await Director.say(lines)


func _enter_tree() -> void:
	# F6 has no New Game initialization. Keep preview saves off the main slot.
	if OS.has_feature("editor") and Game.current_level_id.is_empty():
		Game.room_preview = true
		Game.current_level_id = level_id
		Game.set_flag("linear_forest")
		Game.set_flag("prologue_done")
		Game.set_flag("prologue_intro")


func _setup() -> void:
	if not Game.flag("clearing_intro") and not Game.flag("knate_joined") and not Life.active():
		_score = SCORE.new()
		add_child(_score)
		Audio.arrival_score = _score
		show_banner = false
		Game.set_flag("seen_clearing")
	get_viewport().size_changed.connect(_frame_clearing)
	_frame_clearing()
	if not Game.flag("knate_joined") and not Life.active():
		player.shadow.position.y = -13.0
	knate = spawn("knate_npc", marker("knate_fall")) as NPC
	knate.custom_talk = true
	knate.interact.set_enabled(false)
	for snake: Snake in [$World/Snake0, $World/Snake1]:
		if arrival_wind():
			snake.max_hp = 2
			snake.hp = 2
			snake.combo_chance = 0.0
			snake.windup_time = 0.68
			snake.move_speed = 178.0
			snake.set_facing(Vector2.LEFT)
		Heartwood.wild_snake(snake, level_id, str(snake.name))
		if arrival_wind() and not Game.flag("knate_joined"):
			snake.process_mode = Node.PROCESS_MODE_DISABLED
	knate.interact.prompt = "Wake him"
	knate.talk_prompt = "Wake him"
	knate.interact.interacted.connect(_on_wake)
	sword = _prop("res://assets/props/skull_sword.png", marker("sword"), 0.42, -1.25, "Pick up the sword", _on_sword)
	book = _prop("res://assets/props/grimoire_closed.png", marker("book"), 0.3, 0.2, "Pick up the book", _on_book)
	if Game.flag("knate_joined"):
		knate.queue_free()
		sword.queue_free()
		book.queue_free()
		set_exit("East", true)
		if arrival_wind():
			Game.set_objective($Exits/East.position, "Follow the path to Whispering Falls")
		if buddy == null and not Game.flag("abducted"):
			buddy = load("res://scenes/actors/knate_follower.tscn").instantiate()
			add_actor(buddy, player.global_position + Vector2(-90, 20))
			buddy.leader = player


func _prop(tex: String, pos: Vector2, s: float, rot: float, prompt: String, cb: Callable) -> Node2D:
	var root := Node2D.new()
	root.position = pos
	var spr := Sprite2D.new()
	spr.texture = load(tex)
	spr.scale = Vector2(s, s)
	spr.rotation = rot
	spr.position = Vector2(0, -20)
	root.add_child(spr)
	var glow := Sprite2D.new()
	glow.texture = FX.soft_tex()
	glow.modulate = Color(0.7, 0.45, 1.0, 0.35)
	glow.scale = Vector2(2.2, 1.0)
	glow.show_behind_parent = true
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	root.add_child(glow)
	var it := Interactable.new()
	it.name = "Interactable"
	it.prompt = prompt
	it.prompt_height = 80.0
	it.radius = 140.0
	it.one_shot = true
	it.set_enabled(false)
	root.add_child(it)
	it.interacted.connect(func(_b: Node) -> void: cb.call())
	world.add_child(root)
	return root


enum Pose { TUCK, REACH, TUMBLE, BRACE, IMPACT, SLUMP, OUT, BLINK, LIFT, SIT, SHOCK, KNEEL }
var _pose: Sprite2D
var _breathing: Tween
const SKY_RESCUE := preload("res://assets/levels/clearing/elara_rescue.png")
var _rescue: Sprite2D
# The paired poses share a contact point at Knate’s boots, measured per cell.
const RESCUE_FOOT := [Vector2(688,320), Vector2(692,320), Vector2(687,320),
		Vector2(692,320), Vector2(698,330), Vector2(692,330)]
const KNEEL_AT := Vector2(-166, 1)
const CONTACT_Y := [326, 316, 311, 311, 293, 282, 290, 290, 314, 320, 326, 321]


func _show_pose(frame: Pose) -> void:
	if not _pose:
		_pose = Sprite2D.new()
		_pose.texture = preload("res://assets/characters/knate/realm_fall.png")
		_pose.hframes = 4
		_pose.vframes = 3
		knate.add_child(_pose)
		knate.sprite.hide()
	if _breathing:
		_breathing.kill()
		_breathing = null
	_pose.frame = frame
	_pose.scale = Vector2.ONE * 0.63
	_pose.position = Vector2.ZERO
	# Align the painted ground contact across rows of the sheet.
	_pose.offset = Vector2(0, 181 - CONTACT_Y[frame])
	knate.shadow.scale = Vector2(3.5, 0.82) if frame < Pose.SIT else Vector2(2.3, 0.65)


func _lay_knate_down() -> void:
	_show_pose(Pose.OUT)
	_breathing = _pose.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_breathing.tween_property(_pose, "scale:y", 0.65, 1.1)
	_breathing.tween_property(_pose, "scale:y", 0.63, 1.35)


func _rouse(startled: bool) -> void:
	_show_pose(Pose.BLINK)
	await Director.wait(0.19 if startled else 0.48)
	_show_pose(Pose.LIFT)
	await Director.wait(0.15 if startled else 0.44)
	_show_pose(Pose.SIT)
	await Director.wait(0.13 if startled else 0.35)
	Audio.sfx("heartbeat", -9.0)
	_show_pose(Pose.SHOCK)
	Director.emote(knate, "!")
	await Director.wait(0.75)


func _fall_from_portal(origin: Vector2) -> void:
	knate.show()
	var from := origin - knate.global_position
	var framing := camera.global_position
	var rescue := knate.global_position.lerp(marker("elara_enter"), 0.41) + Vector2.UP * 90
	knate.z_index = 115
	var elapsed := 0.0
	while elapsed < 1.26:
		var u := elapsed / 1.26
		camera.global_position = framing.lerp(rescue, smoothstep(0.12, 1.0, u))
		_show_pose(Pose.BRACE)
		_pose.offset = Vector2.ZERO
		_pose.position = from.lerp(Vector2(0, -82), u * (0.6 + 0.4 * u)) + Vector2(70, -25) * sin(PI * u)
		_pose.scale *= lerpf(0.86, 1.0, smoothstep(0.0, 0.72, u))
		knate.shadow.modulate.a = lerpf(0.06, 0.54, u * u)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		elapsed += get_physics_process_delta_time()
	camera.global_position = rescue
	knate.z_index = 0
	_show_pose(Pose.IMPACT)
	FX.ring(knate.global_position, 235, Color(0.94, 0.85, 0.57, 0.55), 0.52)
	Audio.sfx("thud")
	FX.dust(knate.global_position, Color(0.6, 0.55, 0.45, 0.7), 24)
	Director.shake(0.42)
	await Director.wait(0.12)
	_show_pose(Pose.SLUMP)
	await Director.wait(0.19)
	_lay_knate_down()


func _scatter(prop: Node2D, origin: Vector2, duration: float, spin: float) -> void:
	var landing := prop.global_position
	prop.z_index = 112
	prop.show()
	var flight := prop.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	flight.tween_method(func(u: float):
		prop.global_position = origin.lerp(landing, u) - Vector2(0, 580 * u * (1.0 - u))
		prop.rotation = spin * TAU * (u - 1.0)
		prop.scale = Vector2.ONE * lerpf(0.25, 1.0, smoothstep(0.0, 0.60, u))
	, 0.0, 1.0, duration)
	await flight.finished
	prop.z_index = 0
	Audio.sfx("rustle" if prop == sword else "book", -13.0)
	FX.dust(landing, Color(0.75, 0.77, 0.46, 0.6), 7)
	var bounce := prop.create_tween().set_trans(Tween.TRANS_QUAD)
	bounce.set_ease(Tween.EASE_OUT).tween_property(prop, "position:y", landing.y - 14, 0.09)
	bounce.set_ease(Tween.EASE_IN).tween_property(prop, "position:y", landing.y, 0.13)


func _start() -> void:
	if Life.active():
		await Life.outing(self)
		return
	if Game.flag("knate_joined"):
		return
	if not Game.flag("clearing_intro"):
		Game.set_flag("clearing_intro")
		await _realm_fall()
		if not is_inside_tree():
			return
	else:
		_lay_knate_down()
		await Director.begin()
		await _rush_to_knate()
	await _check_on_knate()


# ------------------------------------------------------------ realm fall
func _realm_fall() -> void:
	await Director.begin(false)
	player.visible = false
	player.global_position = marker("elara_enter") + Vector2(-260, 0)
	knate.visible = false
	sword.visible = false
	book.visible = false
	UI.hud_visible(false)
	await _introduce_heartwood()
	if not is_inside_tree():
		return
	var origin := marker("portal") + Vector2(0, -340)
	_scatter(sword, origin, 1.28, 1.0)
	_scatter(book, origin, 1.48, -1.0)
	await _fall_from_portal(origin)
	if not is_inside_tree():
		return
	await _rush_to_knate()
	if not _skip_arrival:
		await _kneel_beside_knate()
		await _in_the_grass()
	else:
		await Director.pan(knate.global_position + Vector2(-70, -64), 0.74, _wide_zoom() * 1.24)
	if _rescue:
		await _wake_beside_elara()
	else:
		await _rouse(false)
	await _say([
		"knate/shock: The stairs… Where am I?",
		"knate/worried: Grandpa?",
	])
	_show_pose(Pose.SIT)
	await Director.wait(0.6)
	await _say(["knate/cry: Grandpa!"])
	_show_pose(Pose.LIFT)
	await Director.wait(0.28)
	_show_pose(Pose.SLUMP)
	Audio.sfx("thud", -10.0)
	await Director.wait(0.2)
	_lay_knate_down()
	await Director.wait(0.35)


# Keep the distant wind audible beneath the first breath.
func _in_the_grass() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var mat := ColorRect.new()
	mat.color = Color("080e1c")
	mat.modulate.a = 0.0
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(mat)
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var face := Sprite2D.new()
	face.texture = preload("res://assets/characters/knate/forest_waking.png")
	face.vframes = 2
	mat.add_child(face)
	_score.waking()
	_score.weather_live = true
	var t := 0.0
	while t < 5.4:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if Input.is_action_just_pressed("skip"):
			await mat.create_tween().tween_property(mat, "modulate:a", 0.0, 0.18).finished
			break
		var before := t
		t += get_physics_process_delta_time()
		# Reframe behind the illustration so his first blink matches the reveal.
		if before < 3.4 and t >= 3.4:
			Director.pan(knate.global_position + Vector2(-70, -64), 1.75, _wide_zoom() * 1.35)
		if before < 2.54 and t >= 2.54:
			Audio.sfx("heartbeat", -10.0, 0.0, 0.84)
		face.frame = 1 if (t >= 2.65 and t < 3.18) or t >= 3.38 else 0
		var view := get_viewport_rect().size
		var zoom := smoothstep(0.0, 5.4, t)
		face.scale = Vector2.ONE * maxf(view.x / face.texture.get_width(), view.y * 1.64 / face.texture.get_height()) * (1.01 + 0.055 * zoom)
		face.position = view * Vector2(0.5 + 0.06 * zoom, 0.5)
		mat.modulate.a = smoothstep(0.0, 0.62, t) * (1.0 - smoothstep(4.54, 5.4, t))
	layer.queue_free()
	Audio.play_ambience("arrival_gale", -2.0)


# Recall the same stairs and basement the player just escaped.
func _nightmare() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 65
	add_child(layer)
	var atlas := preload("res://assets/ui/palace_storyboard.png")
	var tile := atlas.get_size() / Vector2(2, 3)
	for index in [4, 5]:
		var frame := AtlasTexture.new()
		frame.atlas = atlas
		frame.region = Rect2(Vector2(index % 2, 2) * tile + Vector2(4, 5), tile - Vector2(8, 10))
		var memory := TextureRect.new()
		memory.texture = frame
		memory.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		memory.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		memory.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(memory)
		memory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		memory.pivot_offset = memory.size * 0.5
		memory.modulate = Color(0.86, 0.76, 0.95, 0.0)
		Audio.sfx("heartbeat", -9.0, 0.0, 0.85)
		memory.create_tween().tween_property(memory, "scale", Vector2.ONE * 1.09, 5.0).set_trans(Tween.TRANS_SINE)
		await memory.create_tween().tween_property(memory, "modulate:a", 1.0, 0.35).finished
		if index == 4:
			Audio.sfx("slam", -12.0, 0.0, 0.8)
			await _say(["soldier: Find them! Don't let them escape!", "king: Keep running, Prince!"])
		else:
			await _say(["king: I'll come back for you. I promise."])
	Director.flash(Color(0.95, 0.86, 1), 0.36)
	layer.queue_free()


# Keep the painted clearing full bleed, including during a window resize.
# The portal impact can offset the camera by 46 screen pixels.
func _frame_clearing() -> void:
	var screen := get_viewport_rect().size
	var safe := bounds.grow(-4.0)
	var minimum := maxf(screen.x / safe.size.x, screen.y / safe.size.y) * 1.08
	if not _arrival:
		camera.zoom = Vector2.ONE * maxf(camera_zoom, minimum)
		return
	var zoom := maxf(1.04, minimum * 1.20)
	var half := screen / (2.0 * zoom)
	var point := marker("knate_fall") + Vector2(0, -120)
	camera.zoom = Vector2.ONE * zoom
	camera.global_position = point.clamp(safe.position + half, safe.end - half)


func _introduce_heartwood() -> void:
	camera.follow = false
	camera.position_smoothing_enabled = false
	_arrival = true
	_frame_clearing()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	var shot := SKY.new()
	add_child(shot)
	var reveal := REVEAL.new()
	add_child(reveal)
	var elapsed := -SKY.MORNING.LENGTH
	var witnessed := false
	while elapsed < SKY.END + SKY.HOLD:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if Input.is_action_just_pressed("skip"):
			_skip_arrival = true
			break
		elapsed += get_physics_process_delta_time()
		if not witnessed and elapsed >= SKY.BURST + SKY.HOLD + 2.25:
			witnessed = true
			# Establish the looping ground wind under the sky shot, before impact.
			Audio.play_ambience("arrival_gale", -4.0)
			# The cutaway covers part of the fall. Knate must be closer on return.
			await _witness_fall(shot.morning)
			elapsed += 0.97
			if not is_inside_tree() or _skip_arrival:
				break
		_score.advance(elapsed)
		shot.advance(elapsed)
		$ArrivalWind.strength = smoothstep(4.7, 9.6 + SKY.HOLD, elapsed)
		reveal.advance(clampf((elapsed - 1.35) / 6.0, 0.0, 1.0))
	$ArrivalWind.strength = 1.0
	if _skip_arrival:
		shot.birds.stop()
		_score.release()
		_score = null
		Audio.arrival_score = null
		Audio.play_ambience("arrival_gale", -2.0)
	reveal.queue_free()
	UI.letterbox(true)
	if is_instance_valid(shot.morning):
		shot.morning.queue_free()
	shot.frame.hide()
	shot.create_tween().tween_property(shot.veil, "color:a", 0.0, 0.28).finished.connect(shot.queue_free)


# ------------------------------------------------------------ meeting
func _witness_fall(morning: SKY.MORNING) -> void:
	# Cut on Knate reaching out, then return to his continuing descent.
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var view := TextureRect.new()
	view.texture = preload("res://assets/levels/clearing/elara_skywatch.png")
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.pivot_offset = view.size * Vector2(0.42, 0.48)
	Audio.sfx("heartbeat", -6.0, 0.0, 1.12)
	var elapsed := 0.0
	while elapsed < 3.16:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if Input.is_action_just_pressed("skip"):
			_skip_arrival = true
			break
		elapsed += get_physics_process_delta_time()
		if elapsed >= 1.46:
			layer.hide()
			if morning.basket_time < 0.9 and elapsed >= 2.36:
				morning._sound(preload("res://assets/audio/sfx/thud.wav"), -13)
				morning.rustle_basket()
			morning.basket_time = elapsed - 1.46
			morning.queue_redraw()
		view.scale = Vector2.ONE * (1.0 + 0.095 * smoothstep(0, 1.46, elapsed))
	morning.basket_time = -1.0
	morning.queue_redraw()
	layer.queue_free()


func _wide_zoom() -> float:
	var screen := get_viewport_rect().size
	return maxf(camera_zoom, maxf(screen.x / bounds.size.x, screen.y / bounds.size.y) * 1.08)


func _rush_to_knate() -> void:
	_arrival = false
	UI.hud_visible(false)
	var start := marker("elara_enter") + Vector2(-100, 0)
	var stop := knate.global_position + KNEEL_AT
	player.global_position = start
	player.reset_physics_interpolation()
	player.face(knate)
	player.show()
	if _score:
		player.modulate.a = 0.0
		player.create_tween().tween_property(player, "modulate:a", 1.0, 0.13)
	# Continue the landing shot. Only reframe when resuming without the fall.
	camera.follow = false
	camera.position_smoothing_enabled = false
	if not _score:
		camera.zoom = Vector2.ONE * _wide_zoom() * 1.18
		camera.global_position = start + Vector2(180, -104)
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	Audio.sfx("meadow_brush", -14.0)
	var stride := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in 8:
		stride.tween_callback(Audio.sfx.bind("step_grass_%d" % (i % 2), -10.0, 0.1))
		stride.tween_interval(0.18)
	Director.pan(knate.global_position + Vector2(-115, 10), 1.65, _wide_zoom() * 1.14)
	await Director.walk(player, marker("elara_meet"), 570.0)
	await Director.walk(player, stop, 365.0)
	stride.kill()
	FX.dust(player.global_position, Color(0.52, 0.67, 0.32, 0.6), 6)
	player.face(knate)
	await Director.wait(0.25)


func _rescue_frame(index: int) -> void:
	var origin := Vector2(768 * (index % 2), [0, 340, 674][index >> 1])
	var height := [340, 334, 350][index >> 1] as int
	_rescue.region_rect = Rect2(origin, Vector2(768, height))
	_rescue.position = Vector2(92, 0) - RESCUE_FOOT[index] * _rescue.scale


func _kneel_beside_knate() -> void:
	_show_pose(Pose.OUT)
	_pose.hide()
	player.sprite.hide()
	_rescue = Sprite2D.new()
	_rescue.name = "Rescue"
	_rescue.texture = SKY_RESCUE
	_rescue.centered = false
	_rescue.region_enabled = true
	_rescue.region_filter_clip_enabled = true
	_rescue.scale = Vector2.ONE * 0.56
	knate.add_child(_rescue)
	Director.pan(knate.global_position + Vector2(-70, -72), 2.35, _wide_zoom() * 1.52)
	_rescue_frame(0)
	Audio.sfx("meadow_brush", -17.0)
	await Director.wait(0.22)
	_rescue_frame(1)
	await Director.wait(0.44)
	_rescue_frame(2)
	await Director.wait(0.72)
	_rescue_frame(3)
	Audio.sfx("heartbeat", -14.0, 0.0, 0.86)
	await Director.wait(0.85)
	_rescue_frame(2)
	await Director.wait(0.42)


func _wake_beside_elara() -> void:
	_rescue_frame(4)
	await Director.wait(0.52)
	_rescue_frame(5)
	await Director.wait(0.85)
	# Keep Elara on her knees while Knate sits up independently.
	_rescue.region_rect.size.x = 328
	_pose.show()
	_show_pose(Pose.SIT)
	await Director.wait(0.46)
	_show_pose(Pose.SHOCK)
	Audio.sfx("heartbeat", -10.0)
	await Director.wait(0.45)


func _stand_from_rescue() -> void:
	_rescue_frame(0)
	_rescue.region_rect.size.x = 332
	await Director.wait(0.23)
	_rescue.queue_free()
	_rescue = null
	player.sprite.show()
	player.face(knate)


func _check_on_knate() -> void:
	if not Audio.nature_only and not _score:
		Audio.play_music("heartwood", 1.8, -6.0)
	await _say([
		"elara/worried: Hey… stay with me. Can you hear me?",
		"elara/worried: I’m right here. You’re not alone.",
		"elara/thinking: He’s breathing. How did he survive that fall?",
		"elara/worried: That blade’s too close. And… is that book humming?",
	])
	if _rescue:
		await _stand_from_rescue()
	if _score:
		_score.release()
		_score = null
		Audio.arrival_score = null
	# Pull back and return to Elara on the same physics frames.
	camera.zoom_to(_wide_zoom(), 1.05)
	await Director.camera_follow(1.05)
	await Director.end()
	UI.hud_visible(true)
	Quests.start("stranger", "The Stranger", "Gather his things.", 3, false)
	for key in ["book", "sword"]:
		var prop := book if key == "book" else sword
		if Game.flag("clearing_" + key):
			looked[key] = true
			prop.hide()
		else:
			prop.get_node("Interactable").set_enabled(true)
	_update_search()


func _update_search() -> void:
	Quests.set_progress("stranger", looked.size())
	if looked.size() == 2:
		Game.set_objective(knate.global_position, "Wake the boy")
	elif looked.has("book"):
		Game.set_objective(sword.global_position, "Pick up the sword")
	else:
		Game.set_objective(book.global_position, "Pick up the book")
	if looked.size() == 2:
		knate.interact.set_enabled(true)
		Quests.set_text("stranger", "Wake the boy in the clearing.")
	elif looked.has("book"):
		Quests.set_text("stranger", "Retrieve the skull-hilted sword.")
	elif looked.has("sword"):
		Quests.set_text("stranger", "Examine the humming book.")
	else:
		Quests.set_text("stranger", "Collect the sword and book before waking him.")


func _on_sword() -> void:
	await _inspect(sword, "sword")


func _on_book() -> void:
	await _inspect(book, "book")


func _inspect(prop: Node2D, key: String) -> void:
	UI.hud_visible(false)
	await Director.begin()
	var normal := camera.zoom.x
	var outward := -1 if prop == book else 1
	player.face(Vector2(outward, 0))
	var art := prop.get_child(0) as Sprite2D
	var original := art.texture
	prop.z_index = 5
	var point := player.global_position + Vector2(148 * outward, -55)
	var lift := prop.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	lift.tween_property(prop, "global_position", point, 0.5)
	lift.tween_property(art, "rotation", 0.0 if prop == book else -0.48, 0.5)
	await Director.pan(player.global_position.lerp(point, 0.5) + Vector2(0, -34), 0.55, normal * 1.28)
	if prop == book:
		Audio.sfx("book", -4.0)
		art.texture = preload("res://assets/props/grimoire_open.png")
		art.scale = Vector2.ONE * 0.53
		FX.ring(point + art.position, 120, Color(0.84, 0.6, 1.0, 0.7), 0.7)
		await _say(["elara/thinking: The pages are warm…", "elara/worried: A sun, a moon… no words. Why is it humming?"])
		art.texture = original
		art.scale = Vector2.ONE * 0.3
	else:
		Audio.sfx("meadow_brush", -14.0)
		await _say(["elara/annoyed: A little grinning skull. Lovely.", "elara/thinking: Its eyes glow the same violet as the book."])
	looked[key] = true
	Game.set_flag("clearing_" + key)
	_pick_up(prop)
	await camera.zoom_to(normal, 0.38)
	_update_search()
	await Director.end()
	UI.hud_visible(true)


## Elara carries the item until she hands it to Knate.
func _pick_up(prop: Node2D) -> void:
	if not is_instance_valid(prop) or not prop.visible:
		return
	Audio.sfx("pickup")
	var pt := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	pt.tween_property(prop, "global_position", player.global_position + Vector2(0, -60), 0.3)
	pt.parallel().tween_property(prop, "modulate:a", 0.0, 0.3)
	pt.tween_callback(prop.hide)


const RETURN_ITEMS := preload("res://assets/levels/clearing/return_items.png")
const RETURN_CONTACT := preload("res://assets/levels/clearing/return_contact.png")


# Both actors and the object share a drawing, so fingers overlap the grip correctly.
func _exchange_pose(sheet: Texture2D, cell: int, seconds: float) -> void:
	var row := cell >> 1
	var top: int = [0, 317, 635, 940][row]
	var bottom: int = [317, 635, 940, 1254][row]
	var ground: int = [300, 613, 927, 1241][row]
	_rescue.texture = sheet
	_rescue.region_rect = Rect2(627 * (cell % 2), top, 627, bottom - top)
	_rescue.position = Vector2(-455, top - ground) * _rescue.scale
	await Director.wait(seconds)


func _return_belongings() -> void:
	for prop in [sword, book]:
		if is_instance_valid(prop):
			prop.queue_free()
	_pose.hide()
	Director.pan(knate.global_position + Vector2(-78, -77), 1.65, _wide_zoom() * 1.67)
	await _exchange_pose(RETURN_CONTACT, 0, 0.26)
	await _exchange_pose(RETURN_ITEMS, 0, 0.43)
	await _exchange_pose(RETURN_ITEMS, 1, 0.23)
	await _exchange_pose(RETURN_ITEMS, 2, 0.34)
	await _exchange_pose(RETURN_CONTACT, 1, 0.18)
	await _exchange_pose(RETURN_ITEMS, 3, 0.58)
	await _exchange_pose(RETURN_CONTACT, 2, 0.34)

	# Leave the sword at his knees until he has tucked away the grimoire.
	var blade := Sprite2D.new()
	blade.texture = preload("res://assets/props/skull_sword.png")
	blade.rotation = -PI / 2
	blade.scale = Vector2.ONE * 0.28
	blade.position = Vector2(-9, 1)
	knate.add_child(blade)
	await _exchange_pose(RETURN_CONTACT, 3, 0.29)
	await _exchange_pose(RETURN_ITEMS, 4, 0.60)
	await _exchange_pose(RETURN_ITEMS, 5, 0.25)
	await _exchange_pose(RETURN_CONTACT, 4, 0.34)
	await _exchange_pose(RETURN_CONTACT, 5, 0.23)
	await _exchange_pose(RETURN_ITEMS, 6, 0.35)
	await _exchange_pose(RETURN_CONTACT, 6, 0.46)
	await _exchange_pose(RETURN_ITEMS, 7, 0.72)
	await _say(["knate/worried: His book…"])
	await _exchange_pose(RETURN_CONTACT, 6, 0.24)
	await _exchange_pose(RETURN_CONTACT, 7, 0.54)
	blade.queue_free()
	await _exchange_pose(RETURN_CONTACT, 2, 0.22)
	await _exchange_pose(RETURN_ITEMS, 3, 0.38)
	_pose.show()
	_rescue.texture = SKY_RESCUE
	await _stand_from_rescue()
	await Director.pan(knate.global_position + Vector2(-70, -72), 0.65, _wide_zoom() * 1.28)


func _on_wake(_by: Node) -> void:
	if looked.size() != 2 or Director.busy:
		return
	knate.interact.set_enabled(false)
	UI.hud_visible(false)
	await Director.begin()
	var normal_zoom := camera.zoom.x
	# His head rests on the left. Walk around his feet rather than flipping him.
	var spot := knate.global_position + KNEEL_AT
	var focus := knate.global_position + Vector2(-70, -72)
	Director.pan(focus, 0.68, normal_zoom * 1.28)
	if player.global_position.x > spot.x + 42.0:
		var clear_y := knate.global_position.y + (95.0 if player.global_position.y >= knate.global_position.y else -145.0)
		await Director.walk(player, Vector2(player.global_position.x, clear_y), 290.0)
		await Director.walk(player, Vector2(spot.x, clear_y), 290.0)
	await Director.walk(player, spot, 290.0)
	player.face(knate)
	await Director.wait(0.25)
	await _kneel_beside_knate()
	await _say(["elara/worried: Hey… you’re safe. Can you open your eyes?"])
	await _nightmare()
	_pose.flip_h = true
	await _wake_beside_elara()
	await _say(["knate/shock: Grandpa!", "elara/worried: Easy. You were calling for him in your sleep."])
	_show_pose(Pose.SIT)
	await _say(["knate/worried: Did anyone else come through?", "elara/worried: Just you. I saw you fall through that light. I ran as fast as I could."])
	await Director.wait(0.55)
	await _say(["elara/default: I found these beside you."])
	await _return_belongings()
	await _say([
		"elara/default: I’m Elara. What’s your name?",
		"knate/default: …Knate.",
		"elara/happy: Knate… I know someone who might know how you got here.",
	])
	_show_pose(Pose.KNEEL)
	await Director.wait(0.44)
	_pose.queue_free()
	knate.shadow.position.y = -10.0
	knate.shadow.scale = knate.shadow_size / 64.0 * 1.25
	knate.shadow.modulate.a = 0.42
	knate.sprite.show()
	knate.face(player)
	await _say([
		"elara/default: Elder Willowbark lives at the Forest Crossroads. He can read the markings on that book.",
		"knate/worried: Do you think he could help me find my grandfather?",
		"elara/default: Let’s ask him together. Stay close.",
	])
	player.face(Vector2.RIGHT)
	knate.face(Vector2.RIGHT)
	var first := $World/Snake0 as Snake
	var second := $World/Snake1 as Snake
	await Director.pan(first.position.lerp(second.position, 0.35) + Vector2.UP * 42, 1.05, normal_zoom * 1.16)
	for snake in [first, second]:
		snake.process_mode = Node.PROCESS_MODE_INHERIT
		snake.rustle_cover()
		await Director.wait(0.42)
	await Director.wait(0.35)
	await _say([
		"elara/worried: Hear that rustle? There are vipers under those bushes.",
		"knate/worried: You sound like you know them.",
		"elara/happy: I shoo thicket vipers off my steps every morning. Walk softly and they’ll let us pass.",
		"elara/default: If you want to clear the path, dodge the bite, then strike. I’ll help. The falls are east of here.",
	])
	var pos := knate.global_position
	knate.queue_free()
	buddy = load("res://scenes/actors/knate_follower.tscn").instantiate()
	add_actor(buddy, pos)
	buddy.leader = player
	Game.set_flag("knate_joined")
	Game.set_flag("has_sword")
	Quests.progress("stranger")
	camera.zoom_to(normal_zoom, 0.55)
	await Director.end()
	UI.hud_visible(true)
	set_exit("East", true)
	Game.set_objective($Exits/East.position, "Follow the path to Whispering Falls")
	UI.toast("Knate joined you! He'll fight by your side.", ThemeBuilder.LEAF)
	Game.save_game()
