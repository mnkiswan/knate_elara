extends "res://src/fx/arrival_rain.gd"
var knate: Actor
var elara: Actor
var original_zoom: float


func play(lvl: Level, elder: NPC) -> void:
	knate = lvl.player if lvl.player_character == "knate" else lvl.buddy
	elara = lvl.buddy if knate == lvl.player else lvl.player
	original_zoom = lvl.camera.zoom.x
	z_index = 500
	name = "CrossroadsFarewell"
	Audio.hold_thunder()
	await Director.begin()
	Game.set_objective(null)
	for actor in [knate, elara]:
		actor.scripted = true
		actor.velocity = Vector2.ZERO
	var hall := elder.global_position
	Director.pan(hall + Vector2(0, 110), 1.1, 1.36)
	await Director.walk_all([[knate, hall + Vector2(-82, 195)], [elara, hall + Vector2(150, 210)]], 245)
	knate.face(elder)
	elara.face(elder)
	elder.face(Vector2.DOWN)
	await Director.say([
		"elder: Knate. Come in under the branches. I’ve been listening for your steps.",
		"knate/worried: How do you know my name?",
		"elder: When the sky opened, I heard an old man calling it. Is that his book?",
		"knate/worried: My grandpa’s. He opened a passage with it. I need you to open it again.",
		"elder: Necronomicum Veridis. The Grimoire of the Dead.",
		"elder: These pages are blank. In time, fallen warriors may write their names here and answer your call.",
		"knate/worried: I only want one person to answer.",
	])
	await Director.pan(knate.global_position + Vector2(70, -115), 1.1, 1.48)
	# Willow’s secret: the statue turns toward the far shore when a living
	# keeper there answers the grimoire twice. Only then can the three
	# shrines hold the crossing open. The handrope story hints at that rule.
	await Director.say([
		"elder: The passage he made carried you here. It won’t carry you back.",
		"knate/shock: You looked at the book before you said that. There’s another way.",
		"elder: Yes. I know the road. In all my years, I’ve seen just one person come back by it.",
		"knate/worried: Then tell me where it starts.",
		"elder: When I was young, a flood took the footbridge here. My brother was on the far bank.",
		"elder: We still had the handrope. I grabbed it and stepped in. He shouted himself hoarse telling me to stop.",
		"elder: I thought he was afraid. Then I saw the post on his bank give way. He was tying his end to a tree.",
		"knate/worried: How long did you wait?",
		"elder: Until I felt him pull twice.",
	])
	await Director.wait(0.55)
	await Director.say([
		"elder: You’d set out tonight if I told you how. And tonight that road would take you where I couldn’t follow.",
		"elder: I’ll watch for the sign. When it comes, I’ll tell you everything I know.",
		"elara/thinking: Is that why you keep going back to the three goddesses?",
		"elder: Elara… let that story wait a little longer.",
		"knate/worried: So I take your word for it. You keep the details. I wait.",
		"elder: You’ve heard that before.",
	])
	knate.face(Vector2.DOWN)
	elara.face(knate)
	await Director.wait(0.55)
	await Director.say([
		"knate/worried: Every time he took something off my hands.",
		"knate/worried: He was family. Half the time I’d tell him what I was thinking before I told Grandpa.",
	])
	var answer := await Director.say([
		"elder: What did you give him?",
		["The treasury keys.", "Command of the guard."],
	])
	if answer == 0:
		await Director.say([
			"knate/worried: The treasury keys. He used to bring the accounts to breakfast. We’d go through them together.",
			"knate/worried: One morning he stopped bringing them. I was glad to have the time.",
		])
	else:
		await Director.say([
			"knate/worried: The guard. A captain came to me once. He’d been given two different orders.",
			"knate/worried: I told him, ‘If it comes from him, it comes from me.’",
		])
	await Director.say(["knate/worried: By the end he had the treasury, the army… even the other kingdoms heard his voice instead of mine."])
	await _palace_memory()
	await Director.walk(elara, knate.global_position + Vector2(126, 4), 120)
	elara.face(knate)
	await _hold_grimoire()
	await Director.say([
		"knate/worried: I told Grandpa those were our soldiers. I still thought they would listen to me.",
		"knate/worried: They were doing exactly what I’d told them to do. Obey him.",
	])
	await Director.wait(0.9)
	await Director.say([
		"knate/worried: Grandpa was bleeding through my fingers. He was still trying to get me out.",
		"knate/worried: I put those men in that room.",
	], true)
	var beside := Sprite2D.new()
	beside.texture = held_book.texture
	beside.region_enabled = true
	beside.region_rect = Rect2(641, 940, 301, 310)
	beside.flip_h = true
	beside.position = Vector2(9, -78)
	beside.scale = held_book.scale
	elara.add_child(beside)
	elara.sprite.hide()
	await Director.wait(1.25)
	await Director.say([
		"elara/worried: What would you tell your grandfather now?",
		"knate/worried: That I finally understood why he made me sit through every petition. Even the ones about a fence.",
		"knate/worried: If somebody needed to tell me something about the man I’d put in charge… who did they have to go through?",
		"elder: Him.",
	])
	await Director.wait(0.75)
	await Director.say([
		"elder: You owe your people an honest account. Start by keeping his choices separate from yours.",
		"elder: You gave him command. He gave the order. Leave either part out and you’ll learn the wrong lesson.",
	])
	beside.queue_free()
	elara.sprite.show()
	await Director.wait(0.32)
	held_book.queue_free()
	knate.sprite.show()
	knate.face(elder)
	await Director.say([
		"knate/determined: Then I want to see what you’re watching for. I won’t leave the whole thing to you.",
		"elder: Good. When I go to the shrines again, come with me. Bring the book.",
		"knate/worried: And if the sign never comes?",
		"elder: Then there’ll be two of us looking for another way.",
	])
	_sound(preload("res://assets/audio/sfx/knate_hungry.wav"), "SFX", -9)
	await Director.wait(1.15)
	knate.face(elara)
	await Director.say([
		"elara/default: Come home with me. I’ll cook. Nobody should have to carry all that on an empty stomach.",
		"knate/worried: Do you have ink? I want to write down the names of everyone who tried to warn me.",
		"elara/default: Ink, paper, and a table by the fire.",
		"knate/default: I’ll help with dinner first.",
	])
	await _first_rain(lvl)
	await Director.say([
		"elara/shock: West past the fountain, then north to the Eastern Road!",
		"knate/default: Let’s run.",
	])


func _palace_memory() -> void:
	# Match the handover in the prologue to its consequence in the hall.
	var layer := CanvasLayer.new()
	layer.layer = 65
	add_child(layer)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.pivot_offset = art.size * 0.5
	var keys := AtlasTexture.new()
	keys.atlas = preload("res://assets/ui/palace_betrayal.png")
	var step := keys.atlas.get_height() / 3.0
	keys.region = Rect2(3, roundi(step) + 4, keys.atlas.get_width() - 6, floorf(step) - 8)
	art.texture = keys
	art.modulate.a = 0
	art.create_tween().tween_property(art, "scale", Vector2.ONE * 1.08, 3.0)
	await art.create_tween().tween_property(art, "modulate:a", 1.0, 0.35).finished
	await Director.wait(1.2)
	var chase := AtlasTexture.new()
	chase.atlas = preload("res://assets/ui/palace_storyboard.png")
	var tile := chase.atlas.get_size() / Vector2(2, 3)
	chase.region = Rect2(4, tile.y * 2 + 5, tile.x - 8, tile.y - 10)
	art.texture = chase
	Audio.sfx("heartbeat", -10.0, 0.0, 0.85)
	await Director.wait(1.05)
	await art.create_tween().tween_property(art, "modulate:a", 0.0, 0.48).finished
	layer.queue_free()


func _cut(lvl: Level, at: Vector2, magnification: float) -> void:
	lvl.camera.global_position = at
	lvl.camera.zoom = Vector2.ONE * magnification
	lvl.camera.reset_physics_interpolation()
	lvl.camera.force_update_scroll()


func _first_rain(lvl: Level) -> void:
	_cut(lvl, fountain + Vector2(0, -48), 1.58)
	Director.pan(fountain, 3.3, 1.83)
	await Director.wait(0.55)
	var pauses := [0.81, 0.54, 0.31, 0.19]
	var hits := [Vector2(-174, 20), Vector2(138, -32), Vector2(-12, 83), Vector2(-130, -55)]
	for i in hits.size():
		var point: Vector2 = fountain + hits[i]
		var drop := Line2D.new()
		drop.width = 4.2
		drop.default_color = Color(0.83, 0.96, 1, 0.85)
		drop.points = PackedVector2Array([Vector2(-7, -26), Vector2.ZERO])
		drop.position = point - Vector2(84, 312)
		add_child(drop)
		await drop.create_tween().tween_property(drop, "position", point, 0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
		drop.queue_free()
		rings.append(Vector3(point.x, point.y, 0))
		var drip := _sound(preload("res://assets/audio/sfx/frog_plop.wav"), "Ambience", -14)
		drip.pitch_scale = 1.48 + 0.12 * (i % 3)
		await Director.wait(pauses[i])
	begin_rain(4.5)
	Audio.crossroads_thunder()
	await Director.wait(0.66)
	_cut(lvl, knate.global_position + Vector2(60, -105), 1.36)
	await Director.wait(0.64)
	Director.shake(0.2)
	await Director.pan(knate.global_position + Vector2(60, -85), 1.45, 1.17)


var held_book: Sprite2D


func _hold_grimoire() -> void:
	held_book = Sprite2D.new()
	held_book.texture = preload("res://assets/levels/clearing/return_items.png")
	held_book.region_enabled = true
	held_book.region_rect = Rect2(340, 940, 267, 310)
	held_book.centered = false
	held_book.scale = Vector2.ONE * 0.51
	held_book.position = Vector2(-66, -153)
	knate.add_child(held_book)
	knate.sprite.hide()
	await Director.wait(0.7)


func begin_rain(duration: float) -> void:
	Audio.play_ambience("arrival_gale", -7.0)
	var sound := Audio.start_downpour(-34.0 if duration > 0 else Audio.RAIN_DB)
	if duration <= 0:
		rain = 1.0
		return
	var swell := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	swell.tween_property(self, "rain", 1.0, duration)
	swell.tween_property(sound, "volume_db", Audio.RAIN_DB, duration)


func depart(lvl: Level) -> void:
	lvl.buddy.reset_trail()
	knate.scripted = false
	elara.scripted = false
	Director.zoom(original_zoom, 0.6)
	await Director.end()
	guide_run(lvl)


func guide_run(lvl: Level) -> void:
	Heartwood.guide(lvl)
	var turn := Vector2(5750, 1840)
	if lvl.player.global_position.x > 6020:
		Game.set_objective(turn, "Run west to the fountain")
		while is_inside_tree() and lvl.player.global_position.x > 6020:
			await get_tree().physics_frame
		if is_inside_tree():
			Heartwood.guide(lvl)


func _sound(stream: AudioStream, bus: String, gain: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_db = gain
	add_child(player)
	player.play()
	return player
