extends Interactable

@export var soul: String
@export var spirit_scene: PackedScene
const COVER := preload("res://assets/props/grimoire_closed.png")
const VIOLET := Color("bf89ff")
var opening := 0.0:
	set(value):
		opening = value
		queue_redraw()
var book_pos := Vector2.ZERO

const RITES := {
	"dead_spearman": {
		"light": Color("62e3ff"),
		"opening": [
			"narrator: Three knocks come from beneath the southern threshold. Two quick. One slow.",
			"knate/thinking: Someone's down there.",
			"grimoire: The last watch. He still waits for the relief that never came.",
		],
		"vow": [
			"dead_spearman: How many made it through the gate?",
			"knate/worried: I don't know. How long have you been standing here?",
			"dead_spearman: The little ones went first. One of them left a red mitten. I kept it warm for her.",
			"narrator: Knate knocks twice on the stone. He waits a heartbeat, then knocks once more.",
			"knate/determined: I'm here to relieve you.",
			"dead_spearman: Then let me walk beside you. I've seen enough of this door.",
		],
	},
	"dead_swordsman": {
		"light": Color("ce96ff"),
		"opening": [
			"narrator: A laugh rattles through the hall. Halfway through, it breaks into a sob.",
			"knate/shock: I know that laugh.",
			"grimoire: The ink remembers every order he was given.",
		],
		"vow": [
			"swordsman: Heh. Go on, then. Who do you want me to hurt?",
			"knate/thinking: What happens if I close the book?",
			"swordsman: Nobody ever asked me that.",
			"narrator: Knate takes his hand off the page. For the first time, the Swordsman's hands are still.",
			"knate/determined: You can go. Or you can come with me.",
			"swordsman: Heh... Give me the page. I'll sign it myself.",
		],
	},
	"dead_archer": {
		"light": Color("ffcc84"),
		"opening": [
			"narrator: A whistle echoes from the arch. Three rising notes. The last hangs in the air.",
			"knate/thinking: That's a signal. Who's supposed to answer?",
			"grimoire: Once, a lantern would rise in every window below this tower.",
		],
		"vow": [
			"dead_archer: I sounded the warning until I lost my voice. Look down there. Still dark.",
			"knate/worried: Can you see this?",
			"narrator: Knate lifts the glowing book. A single point of gold shines in the Archer's eyes.",
			"dead_archer: One light. Someone heard me.",
			"knate/determined: Show me the way. We'll wake the others together.",
			"dead_archer: Keep that light where I can see it. I'll find you.",
		],
	},
}

@export var manifestation: Vector2
var radiance := 0.0:
	set(value):
		radiance = value
		queue_redraw()

func _ready() -> void:
	add_to_group("soul_shrines")
	prompt = "Open Grimoire"
	radius = 202
	prompt_height = 125
	enabled = not Game.flag("bound_" + soul)
	highlight = enabled
	super()
	interacted.connect(_bind_soul)

func _bind_soul(actor: Node) -> void:
	if actor != Game.player or Director.busy or Game.transitioning or not enabled:
		return
	var player := actor as Player
	if not player or player.character_id != "knate":
		UI.toast("Knate must open the Grimoire here.")
		return
	if player.global_position.distance_to(global_position) > radius:
		return
	set_enabled(false)
	var spear := soul == "dead_spearman"
	var rite: Dictionary = RITES[soul]
	var light: Color = rite.light
	var level := Game.level as Level
	var prior_tint := level.modulate_node.color
	var prior_zoom := level.camera.zoom.x
	var spot := to_global(manifestation)
	await Director.begin()
	UI.hud_visible(false)
	Audio.play_music("grimoire", 1.3, -9.0)
	var stance := global_position + (Vector2(-104,-110) if spear else Vector2(0,140))
	await Director.walk(player, stance, 360.0)
	player.set_facing(Vector2.DOWN if spear else Vector2.UP)
	player.play_anim("idle")
	z_index = 45
	book_pos = to_local(player.global_position) + (Vector2(-44,36) if spear else Vector2(0,-196))
	var focus := spot + Vector2(-44, -105) if spear else global_position + Vector2(0,-74)
	level.set_tint(prior_tint * Color(0.58,0.56,0.76), 1.25)
	Audio.sfx("heartbeat")
	await Director.pan(focus, 1.25, 1.38)
	Audio.sfx("book")
	await create_tween().tween_property(self, "opening", 1.0, 0.8).set_trans(Tween.TRANS_SINE).finished
	if spear:
		for beat in [0.23, 0.72, 0.4]:
			Audio.sfx("thud", -7.0, 0.02, 0.81)
			Director.shake(0.14)
			await Director.wait(beat)
	elif soul == "dead_swordsman":
		Audio.sfx("laugh", -9.0)
		await Director.wait(0.7)
	await Director.say(rite.opening)

	Audio.duck_music(-24.0, 0.45)
	Audio.sfx("heartbeat")
	create_tween().tween_property(self, "radiance", 1.0, 1.2)
	FX.soul(spot, light)
	await Director.pan(spot + Vector2(-52,-125) if spear else spot + Vector2(0,-65), 1.15, 1.68 if spear else 1.85)
	await Director.wait(0.35)
	Audio.unduck_music()
	Audio.sfx("summon")
	Director.shake(0.34)
	Director.flash(Color(light, 0.38), 0.5)
	FX.ring(spot, 176, light, 0.9)
	FX.smoke(spot, Color(light, 0.72), 30, 0.85)
	var spirit := spirit_scene.instantiate() as AnimatedSprite2D
	add_child(spirit)
	spirit.position = manifestation
	spirit.play("idle_up" if spear else "idle_down")
	spirit.position.y += 42
	spirit.modulate = Color(light, 0.0)
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	rise.tween_property(spirit, "position", manifestation, 0.72)
	rise.tween_property(spirit, "modulate", Color(1.45,1.45,1.45), 0.6)
	await rise.finished
	await Director.wait(0.85)
	await Director.pan(focus, 0.85, 1.52)
	await Director.say(rite.vow)

	# The spirit leaves the stone only after accepting the bond.
	Audio.sfx("book")
	FX.soul(spot, light)
	var bind := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bind.tween_property(spirit, "scale", Vector2.ONE * 0.04, 0.8)
	bind.tween_property(spirit, "position", book_pos, 0.8)
	bind.tween_property(spirit, "modulate", Color(light, 0), 0.8)
	bind.tween_property(self, "radiance", 0.0, 0.8)
	await bind.finished
	spirit.queue_free()
	FX.ring(to_global(book_pos), 120, light)
	Audio.sfx("pickup")
	if player.available_souls().size() == 2:
		await Director.say(["narrator: Three signatures burn through the parchment. Beneath them, in Knate's own hand, a fourth appears.",
			"grimoire: When one calls, all four will hear."])
	await create_tween().tween_property(self, "opening", 0.0, 0.48).finished
	level.set_tint(prior_tint, 0.9)
	Audio.play_music(level.music, 1.35)
	await Director.pan(player.global_position + Vector2(0,-70), 1.0, prior_zoom)
	await Director.camera_follow(0.1)
	Game.set_flag("grimoire_awakened")
	Game.set_flag("bound_" + soul)
	Game.set_flag("castle_summon", soul)
	player.can_summon = true
	Game.add_necro(50.0)
	UI.hud_visible(true)
	Game.save_game()
	await Director.end()
	UI.toast(soul.capitalize() + " unlocked!  " + ("Tap Summon" if UI.touch_mode() else UI.key_label("summon")) + " to summon.", ThemeBuilder.GOLD)

func _draw() -> void:
	if radiance > 0:
		var glow: Color = RITES[soul].light
		draw_texture_rect(FX.soft_tex(), Rect2(manifestation - Vector2(185,250), Vector2(370,340)), false, Color(glow, radiance * 0.8))
		draw_set_transform(manifestation, 0, Vector2(1,0.41))
		for r in [68,79]:
			draw_arc(Vector2.ZERO, r, -PI/2, TAU*radiance-PI/2, 80, Color(glow,radiance), 2.5, true)
		for i in 12:
			var ray := Vector2.RIGHT.rotated(i * TAU / 12)
			draw_line(ray*69,ray*78,Color(glow,radiance),3,true)
		draw_set_transform(Vector2.ZERO)
	if opening <= 0:
		return
	draw_set_transform(book_pos + Vector2.DOWN * (1.0 - opening) * 60, 0, Vector2.ONE * minf(1, opening * 4))
	var fold := clampf((opening - 0.35) / 0.65, 0, 1)
	draw_texture_rect(FX.soft_tex(), Rect2(-155,-110,310,220), false, Color(VIOLET, 0.7))
	# Two parchment leaves unfold from the spine.
	for side in [-1,1]:
		draw_set_transform(book_pos + Vector2.DOWN * (1.0 - opening) * 60, 0, Vector2(side * maxf(fold,0.001),1))
		var leaf := PackedVector2Array([Vector2(0,-36),Vector2(22,-44),Vector2(63,-40),Vector2(69,37),Vector2(24,35),Vector2(0,42)])
		draw_colored_polygon(leaf, Color("f3cb92"))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-36),Vector2(22,-44),Vector2(24,35),Vector2(0,42)]),Color("d6a66b"))
		draw_polyline(leaf, Color("24122e"), 8, true)
		draw_polyline(leaf, Color("753261"), 5, true)
		draw_line(Vector2(9,-27),Vector2(54,-30),Color("9f5941"),3,true)
		for row in 5:
			draw_line(Vector2(10,-19+row*10),Vector2([52,46,55,51,33][row],-23+row*10),Color("633740"),1.7,true)
		draw_line(Vector2(0,-36),Vector2(0,42),Color("743955"),2)
	draw_set_transform(book_pos + Vector2.DOWN * (1.0 - opening) * 60)
	if fold < 1:
		var width := 90 * (1.0 - fold)
		draw_texture_rect(COVER, Rect2(-width/2,-46,width,92),false,Color(1,1,1,minf(opening*5,1)))
