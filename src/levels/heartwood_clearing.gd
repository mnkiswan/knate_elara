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
	knate.interact.prompt = "Talk to him"
	knate.talk_prompt = "Talk to him"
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
	_stand_knate_alone()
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
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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
	var ft := create_tween()
	ft.tween_property(knate, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ft.finished
	Audio.sfx("thud")
	FX.dust(land, Color(0.6, 0.55, 0.45, 0.7), 18)
	Director.shake(0.4)
	for p in [sword, book]:
		var dest: Vector2 = p.global_position
		p.visible = true
		p.global_position = sphere.position
		var pt := create_tween()
		pt.tween_property(p, "global_position", dest, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await Director.wait(0.9)
	sphere.queue_free()
	await Director.wait(0.8)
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
	await Director.wait(0.8)
	await UI.fade_out(1.0)
	camera.set_bounds(bounds)
	await UI.chapter_card("Chapter I", "The Girl of the Vines", 2.2)
	camera.zoom = Vector2.ONE
	camera.global_position = marker("elara_meet")
	camera.reset_smoothing()
	Audio.play_music("forest", 2.0)
	await UI.fade_in(1.0)
	await Director.end()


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
		var t := s.create_tween()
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
		"elara/shock: Oh! There's someone in the clearing…",
		"elara/worried: A boy, all by himself. He doesn't look like any of the Tree-Folk.",
		"elara/thinking: He looks so lonely. And what are [i]those[/i] lying next to him…",
	])
	await Director.end()
	UI.hud_visible(true)
	Quests.start("stranger", "The Stranger", "Examine the sword, the book — and talk to the boy.", 3)


func _on_sword() -> void:
	looked["sword"] = true
	await Director.say([
		"narrator: A sword of dark steel. A tiny grinning skull is carved into its pommel, its eye-sockets glinting violet.",
		"elara/annoyed: Skulls. Lovely. Whoever forged this had a gloomy sense of humour.",
	])
	Quests.progress("stranger")


func _on_book() -> void:
	looked["book"] = true
	Audio.sfx("book")
	await Director.say([
		"narrator: A heavy purple tome, bound in something that is not quite leather. A skull stares from the cover.",
		"narrator: Elara opens it. Every page is empty… yet the paper feels warm, like it is breathing.",
		"elara/worried: Empty. But it hums. I don't like it… and I can't stop looking at it.",
	])
	Quests.progress("stranger")


func _on_wake(_by: Node) -> void:
	await Director.begin()
	player.face(knate)
	await Director.say([
		"elara/default: Are you okay?",
	])
	Audio.sfx("gasp")
	knate.mat.set_shader_parameter("tint", 0.0)
	knate.face(player)
	await Director.emote(knate, "!")
	await Director.say([
		"knate/shock: Who… who are you? Where am I?",
		"elara/happy: Easy! You're in the Heartwood. No soldiers here, just trees. Lots of trees.",
		"knate/worried: The Heartwood? I've never heard of it. I'm from Aldermere… the royal keep…",
		"elara/thinking: Aldermere? There's no such place in the Verdant Realm. Not that I've heard of.",
		"narrator: Knate sits in silence for a long moment, staring at the empty book in his hands.",
		"elara/worried: …Why are you so sad?",
		"knate/cry: I don't know if Grandpa is alive, or what happened to my kingdom. I don't even know how to get home.",
		"elara/default: Then let's start with something small. I'm Elara.",
		"knate/default: …Knate.",
		"elara/happy: Well, Knate-from-nowhere — nobody should be sad on an empty stomach. Come with me!",
		"narrator: She takes his hand and pulls him to his feet before he can argue.",
		"elara/excited: I'll cook you something wonderful. But first we need fish from the Whispering Falls.",
		"knate/annoyed: You're… very bossy for a stranger.",
		"elara/laugh: And you're very gloomy for a boy with such fancy hair. Grab your sword — the snakes here bite.",
	])
	# Knate gathers his things and joins
	for p in [sword, book]:
		var pt := create_tween()
		pt.tween_property(p, "global_position", knate.global_position + Vector2(0, -60), 0.35)
		pt.parallel().tween_property(p, "modulate:a", 0.0, 0.35)
		pt.tween_callback(p.queue_free)
	Audio.sfx("pickup")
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
