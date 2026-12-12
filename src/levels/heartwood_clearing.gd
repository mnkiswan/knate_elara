extends Level
## CHAPTER I — "The Girl of the Vines"
## Realm-fall cinematic → Elara discovers an unconscious boy, a skull-hilted
## sword and a purple book. Knate is alone; talk to him, and he joins you.

var knate: NPC
var sword: Node2D
var book: Node2D
var looked := {}


func _setup() -> void:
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


var _knate_lying := false


func _lay_knate_down() -> void:
	_knate_lying = true
	knate.play_anim("idle")
	knate.sprite.rotation = deg_to_rad(-88)
	knate.sprite.position = Vector2(40, -30)
	knate.sprite.pause()
	knate.mat.set_shader_parameter("tint_color", Color(0.75, 0.7, 0.9))
	knate.mat.set_shader_parameter("tint", 0.4)
	if knate.shadow:
		knate.shadow.scale.x *= 1.8


func _start() -> void:
	if Life.active():
		await Life.outing(self)
		return
	if Game.flag("knate_joined"):
		return
	_lay_knate_down()
	if not Game.flag("clearing_intro"):
		Game.set_flag("clearing_intro")
		await _realm_fall()
	await _elara_arrives()


## Part Five of the opening story: Knate is awake, alone, with his back to the path.
func _stand_knate_alone() -> void:
	if _knate_lying:
		_knate_lying = false
		knate.sprite.rotation = 0.0
		knate.sprite.position = Vector2.ZERO
		if knate.shadow:
			knate.shadow.scale.x /= 1.8
	knate.sprite.play()
	knate.mat.set_shader_parameter("tint", 0.12)
	knate.face(Vector2.UP)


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
	# Chaos in the dark
	await UI.narrate(["Knate fell from the sky."], 0.9)
	# High above the forest
	camera.follow = false
	camera.position_smoothing_enabled = false
	camera.limit_left = -10000
	camera.limit_top = -10000
	camera.limit_right = 10000
	camera.limit_bottom = 10000
	camera.zoom = Vector2(0.32, 0.32)
	camera.global_position = Vector2(2000, 2050)
	var mist := _mist_layer()
	await UI.fade_in(1.6)
	UI.letterbox(true)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(camera, "zoom", Vector2(0.95, 0.95), 5.0)
	t.tween_property(camera, "global_position", marker("knate_fall") + Vector2(0, -120), 5.0)
	t.tween_property(mist, "modulate:a", 0.0, 4.0)
	await t.finished
	mist.queue_free()
	# The sphere tears open
	var sphere := Sprite2D.new()
	sphere.texture = FX.soft_tex()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/portal.gdshader")
	sphere.material = mat
	sphere.position = marker("portal") + Vector2(0, -260)
	sphere.scale = Vector2(0.05, 0.05)
	sphere.z_index = 60
	fx_layer.add_child(sphere)
	Audio.sfx("portal")
	# A giant circle opens in the sky with storm winds.
	for i in 4:
		get_tree().create_timer(0.3 + i * 0.45, false).timeout.connect(func() -> void:
			Audio.sfx("whoosh", -6.0 - i * 1.5, 0.1, 0.55 + i * 0.05)
			Director.shake(0.18))
	var st := create_tween()
	st.tween_property(sphere, "scale", Vector2(3.2, 3.2), 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await st.finished
	Director.shake(0.5)
	await Director.wait(0.6)
	Director.flash(Color(0.9, 0.75, 1.0), 0.9)
	Audio.sfx("boom")
	Director.shake(0.9)
	FX.ring(sphere.position, 600.0, Color(0.8, 0.5, 1.0, 1.0), 0.8)
	create_tween().tween_property(sphere, "scale", Vector2(0.01, 0.01), 0.35).set_trans(Tween.TRANS_EXPO)
	# Knate falls, the sword and book after him
	knate.visible = true
	var land := knate.global_position
	knate.global_position = land + Vector2(0, -420)
	# He drifts down slowly, swaying, and only drops the last stretch.
	var ft := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ft.tween_property(knate, "global_position", land + Vector2(26, -90), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ft.parallel().tween_property(knate.sprite, "rotation", deg_to_rad(-60), 1.9).set_trans(Tween.TRANS_SINE)
	ft.tween_property(knate, "global_position", land, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ft.parallel().tween_property(knate.sprite, "rotation", deg_to_rad(-88), 0.28)
	await ft.finished
	Audio.sfx("thud")
	FX.dust(land, Color(0.6, 0.55, 0.45, 0.7), 18)
	Director.shake(0.4)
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
	await Director.wait(2.2)
	await Director.say([
		"narrator: Knate slowly opened his eyes. Trees. Flowers. Strange animals. A beautiful sky.",
		"narrator: He had never seen this place before.",
	])
	_stand_knate_alone()
	FX.dust(knate.global_position, Color(0.6, 0.55, 0.45, 0.5), 8)
	await Director.wait(0.5)
	await Director.say([
		"knate/worried: Grandpa?",
		"narrator: Nothing.",
		"knate/cry: Grandpa!",
		"narrator: Nothing. He waited. Still nothing.",
		"narrator: For the first time in his life, Knate was completely alone.",
		"narrator: He didn't know where he was. He didn't know if Grandpa was alive, or if he would ever go home.",
	])
	# Too much for one night: he sinks back down and passes out.
	_lay_knate_down()
	Audio.sfx("thud", -10.0)
	await Director.wait(0.8)
	await UI.fade_out(1.0)
	camera.set_bounds(bounds)
	await UI.chapter_card("Chapter I", "The Girl of the Vines", 2.2)
	camera.zoom = Vector2.ONE
	camera.global_position = marker("elara_meet")
	camera.reset_smoothing()
	Audio.play_music("heartwood", 2.0)
	await UI.fade_in(1.0)
	await Director.end()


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


func _mist_layer() -> Node2D:
	var root := Node2D.new()
	root.z_index = 80
	add_child(root)
	for i in 26:
		var s := Sprite2D.new()
		s.texture = FX.soft_tex()
		s.modulate = Color(0.85, 0.8, 0.95, randf_range(0.35, 0.6))
		s.scale = Vector2(randf_range(10, 22), randf_range(6, 11))
		s.position = Vector2(randf_range(-600, 4600), randf_range(-300, 4300))
		root.add_child(s)
		var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_property(s, "position:x", s.position.x + randf_range(300, 700), 6.0)
	return root


# ------------------------------------------------------------ meeting
func _elara_arrives() -> void:
	await Director.begin()
	player.visible = true
	player.global_position = marker("elara_enter")
	FX.dust(player.global_position, Color(0.4, 0.7, 0.3, 0.8), 16)
	Audio.sfx("rustle")
	await Director.walk(player, marker("elara_meet"), 260.0)
	player.face(knate)
	await Director.emote(player, "!")
	await Director.wait(0.5)
	await Director.say([
		"elara/shock: Oh! Someone's lying in the clearing…",
		"elara/worried: A boy, all by himself. He doesn't look like any of the Tree-Folk.",
		"elara/thinking: And what are [i]those[/i] lying next to him… a sword? And a book?",
	])
	await Director.end()
	UI.hud_visible(true)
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
	# She gathers anything still on the ground before waking him.
	for p in [sword, book]:
		_pick_up(p)
	await Director.say([
		"elara/default: Hey… are you okay?",
	])
	await _nightmare()
	Audio.sfx("gasp")
	knate.sprite.rotation = 0.0
	knate.sprite.position = Vector2.ZERO
	knate.mat.set_shader_parameter("tint", 0.0)
	if knate.shadow:
		knate.shadow.scale.x /= 1.8
	_knate_lying = false
	knate.sprite.play()
	knate.face(player)
	await Director.emote(knate, "!")
	await Director.say([
		"narrator: Knate woke up and saw a girl's cheerful face.",
		"elara/happy: There you are! You were shouting in your sleep.",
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
		"narrator: She took his hand and pulled him to his feet before he could argue.",
		"elara/excited: I'll cook you something wonderful. But first we need fish from the Whispering Falls.",
		"knate/annoyed: You're… very bossy for a stranger.",
		"elara/laugh: And you're very gloomy for a boy with such fancy hair. Keep that sword close. The snakes here bite.",
	])
	await Director.wait(0.5)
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
