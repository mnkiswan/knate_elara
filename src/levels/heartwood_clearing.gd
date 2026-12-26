extends Level
## CHAPTER I — "The Girl of the Vines"
## Realm-fall cinematic → Elara discovers an unconscious boy, a skull-hilted
## sword and a purple book. Knate is alone; talk to him, and he joins you.

var knate: NPC
var sword: Node2D
var book: Node2D
var looked := {}
var _arrival := -1.0

const REVEAL := preload("res://src/ui/heartwood_reveal.gd")
const DESCENT_SECONDS := 6.2


func _setup() -> void:
	if not Game.flag("clearing_intro") and not Game.flag("knate_joined") and not Life.active():
		show_banner = false
		Game.set_flag("seen_clearing")
	get_viewport().size_changed.connect(_frame_clearing)
	_frame_clearing()
	knate = spawn("knate_npc", marker("knate_fall")) as NPC
	knate.custom_talk = true
	knate.interact.prompt = "Wake him"
	knate.talk_prompt = "Wake him"
	knate.interact.interacted.connect(_on_wake)
	sword = _prop("res://assets/props/skull_sword.png", marker("sword"), 0.42, -1.25, "Examine the sword", _on_sword)
	book = _prop("res://assets/props/grimoire_closed.png", marker("book"), 0.3, 0.2, "Examine the book", _on_book)
	if Game.flag("knate_joined"):
		knate.queue_free()
		sword.queue_free()
		book.queue_free()
		set_exit("East", true)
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
	it.prompt = prompt
	it.prompt_height = 80.0
	it.radius = 140.0
	it.one_shot = true
	root.add_child(it)
	it.interacted.connect(func(_b: Node) -> void: cb.call())
	world.add_child(root)
	return root


enum Pose { TUCK, REACH, TUMBLE, BRACE, IMPACT, SLUMP, OUT, BLINK, LIFT, SIT, SHOCK, KNEEL }
var _pose: Sprite2D
var _breathing: Tween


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
	_pose.offset = Vector2(0, -110 if frame < Pose.LIFT else -139)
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
	Audio.sfx("gasp")
	_show_pose(Pose.SHOCK)
	Director.emote(knate, "!")
	await Director.wait(0.75)


func _fall_from_portal(origin: Vector2) -> void:
	knate.show()
	var from := origin - knate.global_position
	var elapsed := 0.0
	while elapsed < 1.08:
		var u := elapsed / 1.08
		var frame := Pose.TUCK if u < 0.19 else (Pose.REACH if u < 0.48 else (Pose.TUMBLE if u < 0.78 else Pose.BRACE))
		_show_pose(frame)
		_pose.offset = Vector2.ZERO
		_pose.position = from.lerp(Vector2(0, -66), u * u) + Vector2(46, -54) * sin(PI * u)
		_pose.scale *= lerpf(0.55, 1.0, smoothstep(0.0, 0.72, u))
		knate.shadow.modulate.a = lerpf(0.06, 0.54, u * u)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		elapsed += get_physics_process_delta_time()
	_show_pose(Pose.IMPACT)
	Audio.sfx("thud")
	FX.dust(knate.global_position, Color(0.6, 0.55, 0.45, 0.7), 24)
	Director.shake(0.42)
	await Director.wait(0.12)
	_show_pose(Pose.SLUMP)
	await Director.wait(0.19)
	_lay_knate_down()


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
	await _elara_arrives()


# ------------------------------------------------------------ realm fall
func _realm_fall() -> void:
	await Director.begin(false)
	player.visible = false
	player.global_position = marker("elara_enter") + Vector2(-260, 0)
	knate.visible = false
	sword.visible = false
	book.visible = false
	Audio.play_music("grimoire", 0.5)
	UI.hud_visible(false)
	await _introduce_heartwood()
	if not is_inside_tree():
		return
	# The sphere tears open
	var sphere := Sprite2D.new()
	sphere.texture = FX.soft_tex()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/portal.gdshader")
	sphere.material = mat
	sphere.position = marker("portal") + Vector2(0, -170)
	sphere.scale = Vector2(0.05, 0.05)
	sphere.z_index = 60
	fx_layer.add_child(sphere)
	var light := Sprite2D.new()
	light.texture = FX.soft_tex()
	light.scale = Vector2.ONE * 2.8
	light.modulate = Color(0.42, 0.7, 1.0, 0.45)
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = glow
	light.show_behind_parent = true
	sphere.add_child(light)
	var gale := preload("res://src/fx/portal_gale.gd").new()
	gale.position = sphere.position
	gale.z_index = 59
	fx_layer.add_child(gale)
	Audio.duck_music(-13.0, 0.32)
	Audio.sfx("realm_gale", -1.0, 0.0)
	Audio.sfx("portal", -6.0)
	# A giant circle opens in the sky with storm winds.
	for i in 4:
		get_tree().create_timer(0.3 + i * 0.45, false).timeout.connect(func() -> void:
			Audio.sfx("whoosh", -8.0 - i * 1.5, 0.1, 0.55 + i * 0.05)
			Director.shake(0.18))
	var st := create_tween()
	st.tween_property(sphere, "scale", Vector2(4.8, 4.8), 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await st.finished
	Director.shake(0.5)
	await Director.wait(0.6)
	Director.flash(Color(0.9, 0.75, 1.0), 0.9)
	gale.burst = 0.0
	Audio.sfx("boom", -6.0, 0.0)
	Director.shake(0.9)
	FX.ring(sphere.position, 600.0, Color(0.8, 0.5, 1.0, 1.0), 0.8)
	create_tween().tween_property(sphere, "scale", Vector2(0.01, 0.01), 0.35).set_trans(Tween.TRANS_EXPO)
	await _fall_from_portal(sphere.position)
	if not is_inside_tree():
		return
	for p in [sword, book]:
		var dest: Vector2 = p.global_position
		p.visible = true
		p.global_position = sphere.position
		var pt := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		pt.tween_property(p, "global_position", dest, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await Director.wait(0.9)
	sphere.queue_free()
	# Calm after the storm: no music, just birds and insects.
	Audio.stop_music(0.8)
	Audio.play_ambience("forest_amb", 0.0)
	for i in 3:
		get_tree().create_timer(0.4 + i * 0.7, false).timeout.connect(func() -> void: Audio.sfx("wing_flap", -14.0, 0.2, 1.3))
	await Director.pan(knate.global_position + Vector2(0, -55), 1.15, camera.zoom.x * 1.42)
	await _rouse(false)
	await Director.say([
		"knate/shock: Where... where did the stairs go?",
		"knate/worried: Grandpa?",
	])
	_show_pose(Pose.SIT)
	await Director.wait(0.6)
	await Director.say(["knate/cry: Grandpa!"])
	_show_pose(Pose.LIFT)
	await Director.wait(0.28)
	_show_pose(Pose.SLUMP)
	Audio.sfx("thud", -10.0)
	await Director.wait(0.2)
	_lay_knate_down()
	await Director.wait(0.65)


## A flash of the night before: the soldiers, the glowing stone, Grandpa's promise.
func _nightmare() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0.12, 0.03, 0.12, 0.0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 70
	layer.add_child(dark)
	add_child(layer)
	Audio.sfx("heartbeat", -8.0, 0.0, 0.85)
	await create_tween().tween_property(dark, "color:a", 0.82, 0.35).finished
	Audio.sfx("slam", -8.0, 0.0, 0.8)
	Director.shake(0.25)
	await Director.say([
		"soldier: Find them! Don't let them escape!",
		"king: Keep running, Prince!",
		"king: I'll come back for you. I promise.",
		"knate/cry: Grandpa!",
	])
	Director.flash(Color(1, 1, 1), 0.5)
	await create_tween().tween_property(dark, "color:a", 0.0, 0.3).finished
	layer.queue_free()


# Keep the painted clearing full bleed, including during a window resize.
# The portal impact can offset the camera by 46 screen pixels.
func _frame_clearing() -> void:
	var screen := get_viewport_rect().size
	var safe := bounds.grow(-4.0)
	var minimum := maxf(screen.x / safe.size.x, screen.y / safe.size.y) * 1.08
	if _arrival < 0.0:
		camera.zoom = Vector2.ONE * maxf(camera_zoom, minimum)
		return
	var progress := smoothstep(0.0, 1.0, _arrival)
	var wide := maxf(0.56, minimum)
	var close := maxf(1.04, minimum * 1.20)
	var zoom := lerpf(wide, close, progress)
	var half := screen / (2.0 * zoom)
	var start := bounds.get_center() + Vector2(-120, -70)
	var finish := marker("knate_fall") + Vector2(0, -120)
	var point := start.lerp(finish, progress)
	camera.zoom = Vector2.ONE * zoom
	camera.global_position = point.clamp(safe.position + half, safe.end - half)


func _introduce_heartwood() -> void:
	camera.follow = false
	camera.position_smoothing_enabled = false
	_arrival = 0.0
	_frame_clearing()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	var reveal := REVEAL.new()
	add_child(reveal)
	Audio.play_ambience("forest_amb", 0.0)
	Audio.sfx("wing_flap", -18.0, 0.1, 0.85)
	var elapsed := 0.0
	while elapsed < DESCENT_SECONDS:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if Input.is_action_just_pressed("skip"):
			break
		elapsed += get_physics_process_delta_time()
		_arrival = minf(elapsed / DESCENT_SECONDS, 1.0)
		_frame_clearing()
		reveal.advance(_arrival)
	_arrival = 1.0
	_frame_clearing()
	reveal.queue_free()
	UI.letterbox(true)


# ------------------------------------------------------------ meeting
func _elara_arrives() -> void:
	_arrival = -1.0
	var meet := marker("elara_meet")
	player.global_position = marker("elara_enter") + Vector2(-100, 0)
	player.show()
	player.face(knate)
	Audio.sfx("rustle")
	var screen := get_viewport_rect().size
	var wide := maxf(camera_zoom, maxf(screen.x / bounds.size.x, screen.y / bounds.size.y) * 1.08)
	await Director.pan(player.global_position + Vector2(90, -110), 0.78, wide)
	Director.emote(player, "!")
	await Director.say(["elara/shock: What was that? The whole forest shook!"])
	Audio.play_music("heartwood", 1.8)
	Director.pan(meet + Vector2(85, -155), 1.65, wide * 1.16)
	await Director.walk(player, meet, 410.0)
	player.face(knate)
	await Director.wait(0.35)
	await Director.say([
		"elara/worried: Oh! A boy... Was that you calling out?",
		"elara/thinking: His cloak is still warm. And that book... it's humming.",
		"elara/worried: He's breathing. I'd better get those things out of the way.",
	])
	await camera.zoom_to(wide, 0.45)
	await Director.end()
	UI.hud_visible(true)
	UI.banner("The Girl of the Vines", "Chapter I")
	Quests.start("stranger", "The Stranger", "Pick up the sword and the book, then wake the boy.", 3)


func _on_sword() -> void:
	looked["sword"] = true
	await Director.say([
		"narrator: A sword of dark steel. A tiny grinning skull was carved into its pommel, its eye-sockets glinting violet.",
		"elara/annoyed: Skulls. Lovely. Whoever forged this had a gloomy sense of humour. I'll hold on to it for him.",
	])
	_pick_up(sword)
	Quests.progress("stranger")


func _on_book() -> void:
	looked["book"] = true
	Audio.sfx("book")
	await Director.say([
		"narrator: A heavy purple tome, bound in something that was not quite leather. A skull stared from the cover.",
		"narrator: Elara opened it. Every page was empty… yet the paper felt warm, like it was breathing.",
		"elara/worried: Empty. But it hums. I don't like it… and I can't stop looking at it.",
	])
	_pick_up(book)
	Quests.progress("stranger")


## Elara carries the item until she hands it to Knate.
func _pick_up(prop: Node2D) -> void:
	if not is_instance_valid(prop) or not prop.visible:
		return
	Audio.sfx("pickup")
	var pt := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	pt.tween_property(prop, "global_position", player.global_position + Vector2(0, -60), 0.3)
	pt.parallel().tween_property(prop, "modulate:a", 0.0, 0.3)
	pt.tween_callback(prop.hide)


func _on_wake(_by: Node) -> void:
	await Director.begin()
	player.face(knate)
	# Keep Knate between the dialogue portraits, even when approached from behind.
	var normal_zoom := camera.zoom.x
	var focus := knate.global_position.lerp(player.global_position, 0.28) + Vector2(0, -40)
	await Director.pan(focus, 0.58, normal_zoom * 1.45)
	# She gathers anything still on the ground before waking him.
	for p in [sword, book]:
		_pick_up(p)
	await Director.say([
		"elara/default: Hey… are you okay?",
	])
	await _nightmare()
	await _rouse(true)
	await Director.say([
		"knate/shock: Grandpa! ...Who are you?",
		"elara/happy: Easy! You were shouting in your sleep. I heard you all the way down the path.",
		"elara/thinking: Who are you? Where did you come from? Did you really fall out of the sky?",
		"knate/worried: I… I don't…",
		"elara/thinking: Is that your sword? Why is your book empty? Who's Grandpa?",
		"narrator: Knate opened his mouth, but no answer came.",
		"elara/default: That's okay. You don't have to answer. These are yours, I think.",
	])
	# Elara hands back the sword and the book.
	for p in [sword, book]:
		if is_instance_valid(p):
			p.global_position = player.global_position + Vector2(0, -60)
			var pt := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			pt.tween_property(p, "modulate:a", 1.0, 0.15)
			pt.tween_property(p, "global_position", knate.global_position + Vector2(0, -60), 0.35)
			pt.tween_property(p, "modulate:a", 0.0, 0.25)
			pt.tween_callback(p.queue_free)
			p.show()
	Audio.sfx("pickup")
	await Director.wait(0.6)
	await Director.say([
		"elara/default: I'm Elara.",
		"knate/default: …Knate.",
		"elara/happy: Well, Knate-from-the-sky, nobody should be sad on an empty stomach. Come with me!",
	])
	_show_pose(Pose.KNEEL)
	await Director.wait(0.44)
	_pose.queue_free()
	knate.shadow.scale = knate.shadow_size / 64.0 * 1.25
	knate.shadow.modulate.a = 0.42
	knate.sprite.show()
	knate.face(player)
	await Director.say([
		"elara/excited: I'll cook you something wonderful. But first we need fish from the Whispering Falls.",
		"knate/annoyed: You're… very bossy for a stranger.",
		"elara/laugh: And you're very gloomy for a boy with such fancy hair. Keep that sword close. The snakes here bite.",
	])
	await camera.zoom_to(normal_zoom, 0.5)
	var pos := knate.global_position
	knate.queue_free()
	buddy = load("res://scenes/actors/knate_follower.tscn").instantiate()
	add_actor(buddy, pos)
	buddy.leader = player
	Game.set_flag("knate_joined")
	Game.set_flag("has_sword")
	Quests.complete("stranger")
	await Director.end()
	set_exit("East", true)
	Quests.start("fish", "Dinner, Part One", "Catch fish at the Whispering Falls (east).", 3)
	UI.toast("Knate joined you! He'll fight by your side.", ThemeBuilder.LEAF)
	Game.save_game()
