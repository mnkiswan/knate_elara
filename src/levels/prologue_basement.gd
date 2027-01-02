extends Level
## PROLOGUE â€” "The Fall of the Crown"
## Knate's family has betrayed the crown. He fights through the palace basement
## and holds the line while his grandfather opens a portal to another world.

signal storyboard_finished

const FLIGHT := preload("res://scenes/levels/basement_flight.tscn")
var _flight: Node2D
var _skip_flight := false
var _opening_ranks: Array[Vector2] = []

## The storybook told before play: [illustration frame, caption]. Text follows
## the owner's opening story (Parts One to Three). Frames are the six panels of
## palace_storyboard.png: 0 tree, 1 market, 2 keys, 3 night alarm, 4 hall chase, 5 stairs.
const STORY_PAGES := [
	[0, "Once upon a time, a young prince named Knate had everything a prince could want."],
	[0, "Knate would trade the throne for a swim, a ripe mango and a view of the sunset from the tallest tree."],
	[0, "\u201cKnate, what will you do when you become king?\u201d He would smile. \u201cI don't know.\u201d And then he would run away."],
	[1, "In the market he carried baskets for strangers and helped children back to their feet. Everyone was his equal."],
	[1, "But Knate had one big weakness. He trusted people too easily."],
	[2, "Someone in his own family was watching. At first, he simply offered to help. \u201cI'll take care of the treasury.\u201d \u201cOkay.\u201d"],
	[2, "\u201cI'll take care of the soldiers.\u201d \u201cOkay.\u201d \u201cI'll speak with the other kingdoms.\u201d \u201cOkay.\u201d Knate trusted him, because he was family."],
	[2, "Slowly, the soldiers, the advisors and the nobles all began to listen to him. And Knate didn't notice. Until one night\u2026"],
	[3, "BOOM! The doors exploded open. \u201cPrince! Get up! We have to go. Now!\u201d Knate had never seen his grandfather so frightened."],
	[4, "They ran through the palace, down the stairs, through the halls. Then Knate heard soldiers. His own soldiers."],
	[5, "Deep beneath the palace lay the basement. The soldiers were right behind them."],
]

## Distant fighting in the palace above: louder in the night pages, fading as
## Knate and Grandpa go deeper into the basement. -60 dB means silent.
var _siege_db := -60.0
var _siege_t := 0.0
var _outside := AudioStreamPlayer.new()
const GARDEN_SOUND := preload("res://assets/audio/sfx/palace_garden.ogg")
const MARKET_SOUND := preload("res://assets/audio/sfx/palace_market.ogg")
const VAULT_SOUND := preload("res://assets/audio/sfx/palace_vault.ogg")
var _story_bed: AudioStreamPlayer
var _bed_fade: Tween
const SIEGE_SOUNDS := ["boom", "slam"]

# Keep saved page numbers and music cues independent of the illustration source.
const GARDEN := preload("res://assets/ui/palace_garden.png")
const BETRAYAL := preload("res://assets/ui/palace_betrayal.png")
const STORY_INSERTS := {1:[GARDEN,0], 2:[GARDEN,1], 4:[GARDEN,2],
	5:[BETRAYAL,0], 6:[BETRAYAL,1], 7:[BETRAYAL,2]}
var _story_art: TextureRect
var _story_previous: TextureRect
var _story_stage: Control
var _story_heading: Label
var _story_atlas: Texture2D
var _story_caption: Label
var _story_count: Label
var _story_back: Button
var _story_next: Button
var _story_skip: Button
var _story_skipped := false
var _story_dissolve: Tween
var _story_page := 0
var _story_active := false

const CIRCLE_TIME := 20.0
const CHARGE_TIME := CIRCLE_TIME * 4.0

var king: NPC
var _palace_backdrop: CanvasLayer
var charge := 0.0
var _charging := false
var _interrupted := false
const BREAK_HITS := 3
const RECOVERY_TIME := 4.0
var _hits := 0
var _hit_reset := 0.0
var _recover_t := 0.0
const DEFENSE_BAR := preload("res://src/ui/defense_bar.gd")
var _defense_bar: DEFENSE_BAR
const OPENING_GUARDS := 6
const STAIR_LANES := ["spawn_l", "spawn_s", "spawn_r"]
var _spawn_t := 0.0
var _warning_t := 0.0
var _ward: Node2D
var _strength_left := 1
var _finishing := false
var _leaving := false
var _skip_time := 0.0
var _skip_finger := -1
var _skip_hint: Label
@onready var _stone_x: float = $World/RitualPedestal.position.x
var _last_push := false
var _dust_timer := 0.0
var _wave := 0
var _orders_heard := {}
var _order_delay := 0.0
var _order_label: Label
var _last_pct := -1
var _boot_timer := 0.0
var _king_danger_hold := 0.0
var _king_camera_weight := 0.0
const GATE := preload("res://src/fx/heartwood_gate.gd")
const READER := preload("res://src/levels/ritual_reader.gd")
const SEAL := preload("res://src/levels/ritual_light.gd")
var _reader: READER
var _seal: SEAL
func _enter_tree() -> void:
	# F6 bypasses New Game. Initialize before Level registers its checkpoint.
	if OS.has_feature("editor") and Game.current_level_id.is_empty():
		Game.room_preview = true
		Game.current_level_id = level_id
		Game.standalone_prologue = true
		Game.prologue_continues = true
		Game.set_flag("linear_forest")



func _setup() -> void:
	# Do not reveal the basement, or its location banner, during the palace story.
	show_banner = false
	_setup_palace_backdrop()
	_outside.stream = preload("res://assets/audio/sfx/palace_battle.ogg")
	(_outside.stream as AudioStreamOggVorbis).loop = true
	_outside.bus = "Ambience"
	add_child(_outside)
	_spawn_king()
	player.global_position = marker("defend")
	player.face(Vector2.DOWN)
	# Grimoire resting on the central pedestal
	var book := Sprite2D.new()
	book.texture = load("res://assets/props/grimoire_closed.png")
	book.scale = Vector2(0.32, 0.32)
	book.position = marker("circle") + Vector2(0, -40)
	book.name = "Grimoire"
	book.z_index = 2
	world.add_child(book)
	book.hide()
	_seal = SEAL.new()
	_seal.position = marker("circle") + Vector2(0, -46)
	add_child(_seal)
	_seal.bind_room($Ground/RitualGlowA, $World, $Ground/Bg0_0_1, marker("start"))


func _read_book() -> void:
	if is_instance_valid(_reader):
		return
	king.show()
	king.sprite.self_modulate.a = 0.0
	king.shadow.modulate.a = 0.78
	_reader = READER.new()
	_reader.shadow = king.shadow
	king.sprite.add_child(_reader)
	_seal.age = 0.0


func _ritual(power: float) -> void:
	_seal.power = power
	modulate_node.color = tint.lerp(Color(0.98,0.92,1.0), power * 0.7)


func _spawn_king() -> void:
	king = spawn("king_npc", marker("king")) as NPC
	king.custom_talk = true
	king.interact.set_enabled(false)
	king.face(Vector2.DOWN)


var _resume := {}


func record_journey(pos: Dictionary) -> void:
	pos.phase = "defense" if _charging else "story"
	pos.king_x = king.global_position.x
	pos.king_y = king.global_position.y
	pos.king_hp = king.hp
	pos.charge = charge
	pos.wave = _wave
	pos.ritual_hits = _hits
	pos.hit_reset = _hit_reset
	pos.recovery = _recover_t
	pos.spawn_timer = _spawn_t
	pos.king_iframes = king.iframes
	pos.knate_iframes = player.iframes
	pos.last_push = _last_push
	pos.opening_ranks = []
	for mark in _opening_ranks:
		pos.opening_ranks.append([mark.x,mark.y])
	pos.hearts = []
	for pickup in world.get_children():
		if pickup is Pickup and not pickup._taken and pickup.item == "heart":
			pos.hearts.append([pickup.position.x,pickup.position.y])
	pos.attackers = []
	for guard in get_tree().get_nodes_in_group("enemies"):
		if guard is Enemy and not guard.dead:
			pos.attackers.append(guard.guard_snapshot())


func restore_journey(pos: Dictionary) -> void:
	if pos.get("phase", "") in ["defense", "duel", "chase"]:
		_resume = pos


func _start() -> void:
	Game.flags.erase("basement_training")
	Game.flags.erase("tutorial_retry")
	# Old saves may still have objectives from the retired training sequence.
	for id in ["first_duel", "basement_escape"]:
		Quests.quests.erase(id)
		Quests.order.erase(id)
	player.set_controls(false)
	UI.hud_visible(false)
	if _resume.is_empty() and not Game.flag("prologue_intro"):
		await Director.begin(false)
		await _palace_story()
		if not _story_skipped:
			await _play_flight()
		_siege_db = -60.0
		await Director.end()
	else:
		_palace_backdrop.queue_free()
		_place_defenders()
	Game.set_flag("prologue_intro")
	UI.hud_visible(true)
	player.set_controls(true)
	_begin_defense()
	if _resume.get("phase") == "defense":
		charge = clampf(float(_resume.charge), 0.0, 1.0)
		_seal.progress = charge
		_defense_bar.progress = charge
		_wave = int(_resume.wave)
		_spawn_t = float(_resume.get("spawn_timer", 0))
		_last_push = bool(_resume.get("last_push",false))
		for point in _resume.get("opening_ranks",[]):
			_opening_ranks.append(Vector2(point[0],point[1]))
		for point in _resume.get("hearts",[]):
			add_actor(preload("res://scenes/world/heart_pickup.tscn").instantiate(),Vector2(point[0],point[1]))
		king.iframes = float(_resume.get("king_iframes",0))
		player.iframes = float(_resume.get("knate_iframes",0))
		for data in _resume.get("attackers", []):
			var intercept := bool(data.intercept)
			var guard := spawn("knight" if intercept else "squire", Vector2(data.x, data.y)) as Enemy
			_configure_guard(guard, intercept, 0)
			guard.restore_guard(data)
		_hits = int(_resume.get("ritual_hits", 0))
		_hit_reset = float(_resume.get("hit_reset", 0.0))
		var recovery := float(_resume.get("recovery", 0.0))
		if recovery > 0:
			_interrupt_ritual(recovery)
			_ritual(0.0)
	_resume = {}
	Game.save_game()


func _place_defenders() -> void:
	if _resume.get("phase") != "defense":
		player.global_position = marker("defend")
		player.face(Vector2.DOWN)
	king.global_position = marker("king") + Vector2.UP * 110
	if _resume.get("phase") == "defense":
		king.global_position = Vector2(_resume.king_x, _resume.king_y)
		king.hp = clampi(int(_resume.king_hp), 1, king.max_hp)
	king.face(Vector2.DOWN)
	player.show()
	king.show()
	$World/RitualPedestal.show()
	$World/Grimoire.hide()
	camera.make_current()
	camera.snap_to_target()
	player.reset_physics_interpolation()
	king.reset_physics_interpolation()


func _stage_flight() -> void:
	_blend_background(VAULT_SOUND, -12.0)
	# Original tracks use the centre of the uncut basement painting as origin.
	_flight = FLIGHT.instantiate()
	_flight.position = bounds.get_center()
	add_child(_flight)
	player.hide()
	king.hide()
	# Align the live reader with the last walking frame before the camera cut.
	king.global_position = marker("king") + Vector2.UP * 59
	king.reset_physics_interpolation()
	$World/RitualPedestal.hide()
	$World/Grimoire.hide()
	var lens := _flight.get_node("camera") as Camera2D
	lens.enabled = true
	lens.make_current()
	var anim := _flight.get_node("AnimationPlayer") as AnimationPlayer
	anim.play("BasementAnimation")
	# Dissolve from the last illustration instead of waiting on the old black lead-in.
	anim.seek(4.9, true)
	_flight.reset_physics_interpolation()


func _play_flight() -> void:
	var anim := _flight.get_node("AnimationPlayer") as AnimationPlayer
	var next_step := 5.6
	# Skip the old painted blackout and the tiny interpolated half-turn beneath it.
	var cut := 0
	# Cut before camera rotation starts. The second sprite flip lands at 15.167.
	var shots := [10.94, 14.94]
	var settled := [11.11, 15.21]
	_flight.get_node("CanvasLayer/ColorRect").hide()
	var warned := false
	while anim.is_playing() and not _skip_flight:
		var t := anim.current_animation_position
		if cut < shots.size() and t >= shots[cut]:
			anim.seek(settled[cut], true)
			# Apply the nested walk cycles before rendering the new angle.
			(_flight.get_node("KingSpriteSheet/kingAnimationPlayer") as AnimationPlayer).advance(0.0)
			(_flight.get_node("KnateSprite/khanteAnimationPlayer") as AnimationPlayer).advance(0.0)
			_flight.reset_physics_interpolation()

			cut += 1
		_siege_db = lerpf(-16, -35, inverse_lerp(5, 18, t))
		if t >= 12.0 and not warned:
			warned = true
			_shout("Down here! The old king went into the basement!",2.3)
		if t >= next_step and t < 16.6:
			Audio.sfx("step", -11.0, 0.12)
			next_step = t + (0.17 if t > 7.5 and t < 15.0 else 0.29)
		await get_tree().process_frame
	_siege_db = -60.0
	if not _skip_flight:
		Audio.set_music_level(-21.0, 0.42)
		await Director.say([
			"knate/worried: Grandpa, those are our soldiers!",
			"king: They are not ours anymore.",
			"knate/worried: Why are they chasing us?",
			"king: Because someone wants your crown.",
			"king: The Grimoire can open a portal. It can take you to another world.",
			"knate/worried: You're coming with me, right?",
			"narrator: Grandpa didn't answer.",
			"king: Hold the passage, Knate. Fall back to me if they break through!",
			"knate/determined: I'll hold them off.",
		])
	if not _skip_flight:
		# Save the actual final stair positions before the ritual track resets its cast.
		for id in ["enemy","enemy3","enemy2","enemy4","enemy5","enemy6"]:
			var foot: Vector2 = _flight.get_node("enemy/" + id).global_position
			if foot.y > marker("defend").y + 620.0 and foot.y < bounds.end.y:
				_opening_ranks.append(foot)
		_flight.get_node("CanvasLayer/ColorRect").show()
		# Start the defense score on Aldric’s turn toward the altar.
		Audio.play_music("four_seals", 0.32, -10.0)
		anim.play("BasementScene_2")
		anim.advance(0)
		var lens := _flight.get_node("camera") as Camera2D
		var lifted := false
		var lit := false
		_flight.reset_physics_interpolation()
		while anim.is_playing() and not _skip_flight:
			var t := anim.current_animation_position
			var closeup := smoothstep(0.0, 1.85, t) * (1.0 - smoothstep(2.05, 3.45, t))
			# Widen with the outward pulse, keeping the side lamps inside the shot.
			var wide := maxf(0.54, lens.get_viewport_rect().size.x / bounds.size.x)
			lens.zoom = Vector2.ONE * lerpf(1.0 + 0.42 * closeup, wide, smoothstep(4.0, 6.4, t))
			if t >= 1.6 and not is_instance_valid(_reader):
				_flight.get_node("KingSpriteSheet").hide()
				_read_book()
				Audio.sfx("book", -10.0)
			if t >= 2.75 and not lifted:
				lifted = true
				Audio.set_music_level(-7.0, 1.1)
				Audio.sfx("stone_drag", -12.0)
			if t >= 3.9 and not lit:
				lit = true
				Audio.sfx("boom", -12.0, 0.0, 0.86)
				Audio.set_music_level(-5.5, 0.4)
				_seal.age = 0.0
				Audio.sfx("cast", -10.0)
			# The spell starts just after the original lift track settles at 3.8 s.
			_ritual(0.96 * smoothstep(3.9, 4.5, t) - 0.24 * smoothstep(4.5, 6.6, t))
			await get_tree().process_frame
	await UI.fade_out(0.18)
	_place_defenders()
	_flight.queue_free()
	_flight = null
	UI.fade_in(0.35)


func _setup_palace_backdrop() -> void:
	_palace_backdrop = CanvasLayer.new()
	_palace_backdrop.name = "PalaceStoryBackdrop"
	_palace_backdrop.layer = 75
	add_child(_palace_backdrop)
	var page := ColorRect.new()
	page.name = "Page"
	page.theme = ThemeBuilder.get_theme()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.color = Color("#100b17")
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palace_backdrop.add_child(page)
	_story_heading = ThemeBuilder.label("THE BOY WHO DIDN'T WANT TO BE KING", 29, ThemeBuilder.GOLD, ThemeBuilder.serif)
	_story_heading.anchor_right = 1.0
	_story_heading.anchor_top = 0.034
	_story_heading.anchor_bottom = 0.085
	_story_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_story_heading)

	_story_skip = Menus.button("Skip intro", _skip_storyboard)
	_story_skip.focus_mode = Control.FOCUS_NONE
	_story_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_story_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_story_skip.offset_right = -40
	_story_skip.offset_left = -280
	_story_skip.offset_top = 16
	_story_skip.add_theme_font_size_override("font_size", 23)
	page.add_child(_story_skip)

	_story_stage = Control.new()
	_story_stage.anchor_left = 0.058
	_story_stage.anchor_top = 0.104
	_story_stage.anchor_right = 0.942
	_story_stage.anchor_bottom = 0.76
	_story_stage.clip_contents = true
	_story_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_story_stage)
	_story_previous = _create_story_layer()
	_story_art = _create_story_layer()
	_story_art.name = "StoryboardArt"

	_story_caption = ThemeBuilder.label("", 31, ThemeBuilder.INK, ThemeBuilder.serif)
	_story_caption.anchor_left = 0.08
	_story_caption.anchor_top = 0.772
	_story_caption.anchor_right = 0.92
	_story_caption.anchor_bottom = 0.894
	_story_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_story_caption)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.08
	bar.anchor_right = 0.92
	bar.anchor_top = 0.902
	bar.anchor_bottom = 0.969
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 24)
	page.add_child(bar)
	_story_back = Menus.button("Back", func() -> void: _step_storyboard(-1))
	_story_back.custom_minimum_size.x = 165
	_story_back.focus_mode = Control.FOCUS_NONE
	bar.add_child(_story_back)
	_story_count = ThemeBuilder.label("", 25, ThemeBuilder.GOLD, ThemeBuilder.serif)
	_story_count.custom_minimum_size.x = 100
	_story_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_story_count)
	_story_next = Menus.button("Next", func() -> void: _step_storyboard(1))
	_story_next.custom_minimum_size.x = 240
	_story_next.focus_mode = Control.FOCUS_NONE
	bar.add_child(_story_next)


func _create_story_layer() -> TextureRect:
	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_stage.add_child(art)
	return art


func _blend_background(stream: AudioStreamOggVorbis = null, gain := -20.0) -> void:
	if is_instance_valid(_story_bed):
		if _story_bed.stream == stream:
			return
		_bed_fade.kill()
		var old := _story_bed
		var fade := old.create_tween().set_ignore_time_scale(true)
		fade.tween_property(old, "volume_db", -60.0, 0.9)
		fade.tween_callback(old.queue_free)
		_story_bed = null
	if stream == null:
		return
	stream.loop = true
	_story_bed = AudioStreamPlayer.new()
	_story_bed.stream = stream
	_story_bed.bus = "Ambience"
	_story_bed.volume_db = -52.0
	add_child(_story_bed)
	_story_bed.play()
	_bed_fade = _story_bed.create_tween().set_ignore_time_scale(true)
	_bed_fade.tween_property(_story_bed, "volume_db", gain, 1.2)


func _palace_story() -> void:
	var atlas: Texture2D = load("res://assets/ui/palace_storyboard.png")
	if atlas == null:
		_palace_backdrop.hide()
		Audio.play_music("prince_at_dusk", 0.55, -8.0)
		await Director.say([
			"narrator: Prince Knate never wanted the throne. He trusted a relative who took control of the palace soldiers.",
			"king: Knate! Get up! We have to go. Now!",
			"narrator: They fled into the palace basement as the soldiers closed in.",
		])
	else:
		_story_atlas = atlas
		_story_page = clampi(int(Game.flag("palace_page", 0)), 0, STORY_PAGES.size() - 1)
		_story_active = true
		if not UI.touch_mode():
			_story_skip.text = "Skip intro   [%s]" % UI.key_label("skip")
		_show_storyboard_page(false)
		await storyboard_finished
	if not _story_skipped:
		_stage_flight()
	else:
		_place_defenders()
	var page := _palace_backdrop.get_node("Page") as ColorRect
	if _story_dissolve:
		_story_dissolve.kill()
	var reveal := create_tween().set_ignore_time_scale(true)
	reveal.tween_property(page, "modulate:a", 0.0, 0.46)
	await reveal.finished
	_palace_backdrop.queue_free()


func _show_story_frame(index: int, dissolve: float, cold := false) -> void:
	# Keep the previous image beneath the incoming one, not a black flash between slides.
	if _story_dissolve:
		_story_dissolve.kill()
	_story_previous.texture = _story_art.texture
	_story_previous.pivot_offset = _story_art.pivot_offset
	_story_previous.scale = _story_art.scale
	# Atlas is two columns by three rows. The inset removes the printed dividers.
	var tile := Vector2(_story_atlas.get_width() / 2.0, _story_atlas.get_height() / 3.0)
	var cell := Vector2(index % 2, floori(index / 2.0))
	var frame := AtlasTexture.new()
	frame.atlas = _story_atlas
	frame.region = Rect2((cell * tile).floor() + Vector2(4, 5), tile.floor() - Vector2(8, 10))
	if STORY_INSERTS.has(_story_page):
		var insert: Array = STORY_INSERTS[_story_page]
		frame.atlas = insert[0]
		var step := frame.atlas.get_height() / 3.0
		var y := roundi(step * int(insert[1]))
		frame.region = Rect2(3, y+4, frame.atlas.get_width()-6, floorf(step)-8)
	frame.filter_clip = true
	_story_art.texture = frame
	# The palace-hall shot has its pursuers at the far left; don't push them out of frame.
	var focus_x := 0.12 if index == 4 else (0.52 if index % 2 == 0 else 0.46)
	_story_art.pivot_offset = _story_stage.size * Vector2(focus_x, 0.45)
	_story_art.scale = Vector2.ONE * (1.15 if cold else 1.01)
	_story_art.modulate.a = 0.0
	_story_dissolve = create_tween().set_parallel().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	_story_dissolve.tween_property(_story_art, "modulate:a", 1.0, dissolve)
	_story_dissolve.tween_property(_story_art, "scale", Vector2.ONE * (1.22 if cold else 1.054), 1.55 if cold else 4.5)


func _show_storyboard_page(play_sound := true) -> void:
	var frame: int = STORY_PAGES[_story_page][0]
	var previous_frame: int = STORY_PAGES[_story_page - 1][0] if _story_page > 0 else -1
	_show_story_frame(frame, 0.13 if frame == 3 else 0.30)
	_story_caption.text = STORY_PAGES[_story_page][1]
	_story_heading.text = _story_part_title(_story_page)
	_story_count.text = "%02d / %02d" % [_story_page + 1, STORY_PAGES.size()]
	_story_back.disabled = _story_page == 0
	_story_next.text = "Continue" if _story_page + 1 == STORY_PAGES.size() else "Next"
	if frame < 2:
		Audio.play_music("prince_at_dusk", 0.95, -7.0)
	elif frame == 2:
		Audio.play_music("borrowed_trust", 1.3, -8.0)
	else:
		Audio.play_music("chase", 0.27, -14.0)
	match frame:
		0: _blend_background(GARDEN_SOUND, -15.0)
		1: _blend_background(MARKET_SOUND, -20.0)
		5: _blend_background(VAULT_SOUND, -12.0)
		_: _blend_background()
	# The palace is under attack from the night page on.
	_siege_db = [-60.0, -60.0, -60.0, -16.0, -19.0, -23.0][frame]
	if not play_sound or frame == previous_frame:
		return
	if frame == 3:
		Audio.sfx("slam", -10.0, 0.0, 0.9)
		Audio.sfx("heartbeat", -12.0, 0.0, 0.88)
	elif frame == 4:
		Audio.sfx("step", -9.0, 0.0, 0.84)
	elif frame == 5:
		Audio.sfx("heartbeat", -14.0, 0.0, 0.92)


func _story_part_title(page: int) -> String:
	if page < 5:
		return "PART ONE  /  THE BOY WHO DIDN'T WANT TO BE KING"
	if page < 8:
		return "PART TWO  /  THE BETRAYAL"
	return "PART THREE  /  THE NIGHT OF THE ESCAPE"


func _step_storyboard(direction: int) -> void:
	if not _story_active:
		return
	var next := _story_page + direction
	if next < 0:
		return
	if next >= STORY_PAGES.size():
		_finish_storyboard()
		return
	_story_page = next
	Game.set_flag("palace_page", next)
	Game.save_game()
	_show_storyboard_page(direction > 0)


func _skip_storyboard() -> void:
	if _story_active:
		_story_skipped = true
		_finish_storyboard()


func _finish_storyboard() -> void:
	_story_active = false
	_story_next.disabled = true
	_story_back.disabled = true
	_story_skip.disabled = true
	storyboard_finished.emit()


func _input(event: InputEvent) -> void:
	if not _finishing or _leaving or not is_instance_valid(_skip_hint):
		return
	var area := _skip_hint.get_global_rect().grow(32)
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and _skip_finger == -1 and area.has_point(event.position):
			_skip_finger = event.index
			get_viewport().set_input_as_handled()
		elif event.index == _skip_finger and (not event.pressed or event.canceled):
			_skip_finger = -1
	elif event is InputEventScreenDrag and event.index == _skip_finger and not area.has_point(event.position):
		_skip_finger = -1


func _unhandled_input(event: InputEvent) -> void:
	if _flight and event.is_action_pressed("skip") and _flight.get_node("AnimationPlayer").is_playing():
		_skip_flight = true
		get_viewport().set_input_as_handled()
		return
	if not _story_active or event.is_echo():
		return
	if event.is_action_pressed("skip"):
		get_viewport().set_input_as_handled()
		_skip_storyboard()
	elif event.is_action_pressed("advance") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_step_storyboard(1)
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step_storyboard(-1)


func _two_shot(a: Node2D, b: Node2D) -> Vector2:
	return (a.global_position + b.global_position) * 0.5 + Vector2(0, -72)


func _begin_defense() -> void:
	_blend_background()
	_read_book()
	_seal.progress = 0.0
	_seal.danger_side = 0
	_ritual(0.72)
	Quests.start("defend", "Protect Grandpa", "Protect Grandpa while he lights all four circles.", 100)
	king.team = Actor.Team.PLAYER
	# During the fight the NPC is a damageable actor, not part of the stone/walls.
	king.collision_layer = Combat.LAYER_ALLY
	# Keep Knate outside the reader without blocking sword rays or pathfinding.
	var feet := king.get_node("Feet") as CollisionShape2D
	feet.shape = feet.shape.duplicate()
	feet.shape.radius = 58.0
	player.collision_mask |= Combat.LAYER_ALLY
	king.invulnerable = false
	king.knockback_resist = 1.0
	king.hurt_iframes = 1.35
	king.blink_on_hit = false
	_interrupted = false
	_recover_t = 0.0
	_hits = 0
	_hit_reset = 0.0
	_defense_bar = DEFENSE_BAR.new()
	_defense_bar.threshold = BREAK_HITS
	_defense_bar.name = "DefenseBar"
	UI.hud.add_child(_defense_bar)
	Quests.set_text("defend", "Protect Grandpa until all four circles are lit.")
	king._make_hurtbox()
	king.hp_changed.connect(_king_health)
	king.damaged.connect(_king_hit)
	king.died.connect(_king_fell)
	_clear_defense_camera()
	camera.zoom = Vector2.ONE * camera_zoom * 0.78
	_king_health(king.hp, king.max_hp)
	Game.set_objective(null)
	charge = 0.0
	_warning_t = 0.0
	_last_push = false
	_wave = 0
	_orders_heard.clear()
	_order_delay = 0.0
	_last_pct = -1
	Quests.set_progress("defend", 0)
	_charging = true
	player.basement_melee = true
	UI.hud.defense_mode(true)
	if _resume.is_empty():
		FX.ring(marker("defend"), 270, Color("e9c26a"), 1.1)
	_spawn_t = 0.0
	if not _outside.playing:
		_outside.volume_db = -38.0
		_outside.play()
		create_tween().tween_property(_outside, "volume_db", -6.0, 1.1)
	# play_music keeps the current track running, or starts it on skip/resume.
	Audio.play_music("four_seals", 0.38, -8.0)
	Audio.set_music_level(-8.0, 0.55)
	Audio.sfx("magic_charge", -4.0)


func _king_health(hp: int, maximum: int) -> void:
	_defense_bar.health(hp, maximum)


func _remove_defense_bar() -> void:
	if is_instance_valid(_defense_bar):
		_defense_bar.hide()
		_defense_bar.queue_free()
		_defense_bar = null


func _exit_tree() -> void:
	if is_instance_valid(_skip_hint):
		_skip_hint.queue_free()
	if is_instance_valid(UI.hud):
		UI.hud.defense_mode(false)
	_remove_defense_bar()


func _king_hit(amount: int) -> void:
	if not _charging:
		return
	_reader.flinch()
	if amount > 0:
		_reader.pain(float(king.hp) / king.max_hp)
	_seal.impact = 1.0
	_king_danger_hold = 1.6
	if _interrupted:
		_recover_t = RECOVERY_TIME
		return
	_hits += 1
	_hit_reset = RECOVERY_TIME
	if _hits >= BREAK_HITS:
		Audio.sfx_at("stone_drag", king.global_position, -14.0)
		_interrupt_ritual(RECOVERY_TIME)
		_soldier_order("He’s down! Keep him away from the book!")


func _interrupt_ritual(seconds: float) -> void:
	_hits = 0
	_hit_reset = 0.0
	Audio.set_music_level(-15.0, 0.22)
	Audio.sfx("heartbeat", -10.0)
	_reader.interrupted = true
	_recover_t = seconds
	_interrupted = true
	_defense_bar.recovery = seconds
	Quests.set_text("defend", "Keep Grandpa safe for %d seconds so he can resume." % int(RECOVERY_TIME))


func _hold_ritual(delta: float) -> void:
	# Distraction and knockback work too. Only damage restarts recovery.
	_ritual(move_toward(_seal.power, 0.0, delta * 2.6))
	_recover_t = maxf(0.0, _recover_t - delta)
	_defense_bar.recovery = _recover_t
	if _recover_t > 0.0:
		return
	_interrupted = false
	_reader.interrupted = false
	Audio.set_music_level(-8.0 + _seal.circles_lit() * 0.9, 0.58)
	_seal.age = 0.0
	_spawn_t = maxf(_spawn_t, 3.0)
	Quests.set_text("defend", "Protect Grandpa until all four circles are lit.")
	Audio.sfx_at("magic_charge", king.global_position, -9.0)


func _update_defense_camera(delta: float) -> void:
	# Let the player see the split and hear a squad coming from below.
	_boot_timer -= delta
	_warning_t -= delta
	var threat := INF
	_defense_bar.direction = Vector2.ZERO
	_seal.danger_side = 0
	var approaching: Enemy
	var distance := 3200.0
	_king_danger_hold = maxf(0.0, _king_danger_hold - delta)
	for node in get_tree().get_nodes_in_group("enemies"):
		var guard := node as Enemy
		if not is_instance_valid(guard) or guard.dead:
			continue
		var gap := guard.global_position.distance_to(player.global_position)
		if guard.state == Enemy.S.CHASE and guard.velocity.length() > 220.0 and gap < distance:
			approaching = guard
			distance = gap
		var remaining := guard.global_position.distance_to(king.global_position)
		if guard.target == king and remaining < threat and remaining < 3650:
			threat = remaining
			_seal.danger_side = int(guard.guard_ritual_side)
			var screen := get_viewport().get_canvas_transform() * guard.global_position
			var rect := get_viewport_rect()
			_defense_bar.direction = Vector2.ZERO if rect.grow(-65).has_point(screen) else (screen - rect.get_center()).normalized()
			if _warning_t <= 0 and guard.global_position.y < player.global_position.y - 400 and remaining < 2650:
				_warning_t = 8.0
				Audio.sfx("heartbeat",-10.0)
		if guard.target == king and remaining < 670.0:
			_king_danger_hold = maxf(_king_danger_hold, 1.25)
	if approaching and _boot_timer <= 0.0:
		_boot_timer = randf_range(0.18, 0.25)
		Audio.sfx_at("step_stone_%d" % (randi() % 2), approaching.global_position, -17.0, 0.12)
	var danger := _king_danger_hold > 0.0 or _interrupted
	# Quick on the way out, slow on the way back; hits cannot cause a zoom pulse each frame.
	_king_camera_weight = move_toward(_king_camera_weight, 1.0 if danger else 0.0, delta / (0.36 if danger else 0.90))
	var weight := smoothstep(0.0, 1.0, _king_camera_weight)
	var separation := king.global_position - player.global_position
	var frame := (separation * 0.5).limit_length(365.0)
	# Leave room below the ring to see the two approaches before they converge.
	var watching_ring := 1.0 - smoothstep(390.0, 760.0, separation.length())
	# When Knate moves south to intercept, keep Aldric below his health panel.
	var ring_offset := clampf(135.0 + separation.y, -225.0, 135.0)
	var safe_extent := get_viewport_rect().size * Vector2(0.72, 0.55)
	var fit := minf(safe_extent.x / (absf(separation.x) + 180.0), safe_extent.y / (absf(separation.y) + 180.0))
	var opening := 1.0 - smoothstep(2.6, 5.0, charge * CHARGE_TIME)
	var focus := Vector2.DOWN * 198.0 * opening + frame * weight
	focus.y = lerpf(focus.y, ring_offset, watching_ring)
	camera.follow_focus_offset = focus
	var base_zoom := camera_zoom * (0.92 - 0.14 * opening)
	camera.zoom = Vector2.ONE * lerpf(base_zoom, clampf(fit, camera_zoom * 0.52, camera_zoom * 0.75), weight)


func _clear_defense_camera() -> void:
	_king_danger_hold = 0.0
	_king_camera_weight = 0.0
	camera.follow_focus_offset = Vector2.ZERO


func _king_fell(_actor: Actor) -> void:
	if not _charging:
		return
	_opening_ranks.clear()
	_charging = false
	_interrupted = false
	$World/RitualPedestal.position.x = _stone_x
	_remove_defense_bar()
	Game.set_objective(null)
	if is_instance_valid(_reader):
		# The actor is freed on death. Keep his fall on screen until the retry.
		var fallen := _reader
		var anchor := Node2D.new()
		world.add_child(anchor)
		anchor.global_position = king.global_position
		king.shadow.reparent(anchor)
		fallen.reparent(anchor)
		fallen.collapse = true
		king.hide()
		king.queue_free()
		_reader = null
		anchor.name = "FallenKing"
		anchor.reset_physics_interpolation()
	_seal.progress = 0.0
	_ritual(0.0)
	_clear_defense_camera()
	# Show the fall even if Knate is still in the lower passage.
	camera.follow = false
	camera.position_smoothing_enabled = false
	var focus := king.global_position + Vector2.UP * 65
	if camera.global_position.distance_to(focus) > 650:
		_cut_to(focus, 0.95)
	Director.pan(focus, 0.68, 1.16)
	_retry_defense.call_deferred()


func _retry_defense() -> void:
	if player.dead:
		return
	player.set_controls(false)
	player.invulnerable = true
	for guard in get_tree().get_nodes_in_group("enemies"):
		if guard is Enemy:
			_brace_guard(guard)
	Audio.stop_music(0.44)
	Audio.sfx("heartbeat", -8.0, 0.0, 0.76)
	_shout("Grandpa fell. Retrying…", 1.2)
	await get_tree().create_timer(1.42, false).timeout
	await UI.fade_out(0.32)
	for child in world.get_children():
		if child.name == "FallenKing" or (child is Pickup and child.item == "heart"):
			child.queue_free()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	_spawn_king()
	king.global_position = marker("king") + Vector2.UP * 110
	king.reset_physics_interpolation()
	player.global_position = marker("defend")
	player.face(Vector2.DOWN)
	camera.follow = true
	camera.position_smoothing_enabled = true
	camera.snap_to_target()
	player.state = Player.State.MOVE
	player._combo_buffer = false
	player._dash_cd = 0.0
	player.iframes = 0.0
	player.stun = 0.0
	player.heal(player.max_hp)
	player.knock = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	player.invulnerable = false
	player.set_controls(true)
	_begin_defense()
	UI.fade_in(0.32)


func _process(delta: float) -> void:
	if _finishing and not _leaving:
		_skip_time = _skip_time + delta if Input.is_action_pressed("skip") or _skip_finger >= 0 else 0.0
		_skip_hint.text = "Hold to skip   %d%%" % mini(100,int(_skip_time*100)) if _skip_time > 0 else ("Hold to skip" if UI.touch_mode() else "Hold %s to skip" % UI.key_label("skip"))
		if _skip_time >= 1.0:
			_leave_basement(true)
			return
	if _siege_db <= -59.0:
		return
	_siege_t -= delta
	if _siege_t > 0.0:
		return
	_siege_t = randf_range(0.9, 1.9) if _story_active else randf_range(0.35, 1.1)
	Audio.sfx(SIEGE_SOUNDS.pick_random(), _siege_db + randf_range(-4.0, 0.0), 0.12, randf_range(0.55, 0.8))
	if randf() < 0.18 and _siege_db > -16.0:
		Director.shake(0.06)


func _physics_process(delta: float) -> void:
	if not _charging or Director.busy or player.dead or king.dead:
		return
	_order_delay = maxf(0.0, _order_delay - delta)
	_update_defense_camera(delta)
	# A quiet spell clears the streak even if the same guard is still nearby.
	_hit_reset = maxf(0.0, _hit_reset - delta)
	if _hit_reset <= 0.0:
		_hits = 0
	_defense_bar.hits = _hits
	_defense_bar.reset_fraction = _hit_reset / RECOVERY_TIME
	_reader.health = float(king.hp) / king.max_hp
	_reader.ritual_breath(delta)
	king.hurtbox.position.y = -_reader.height
	_seal.progress = charge
	_dust_timer -= delta
	if _dust_timer <= 0 and not _interrupted:
		_dust_timer = lerpf(2.6,0.75,charge)
		var center := camera.get_screen_center_position()
		var edge := 710.0 if center.y < 3700 else 292.0
		var side := -1.0 if _wave % 2 == 0 else 1.0
		FX.dust(Vector2(marker("circle").x+edge*side,center.y-220.0),Color(0.71,0.61,0.79,0.37),5)
	if charge >= 0.95:
		$World/RitualPedestal.position.x = _stone_x + sin(_seal.age * 34.0) * 2.5 * Settings.screen_shake
	if _interrupted:
		_defense_bar.progress = charge
		_hold_ritual(delta)
		return
	# Each quarter of the saved charge is one clockwise seal.
	var before := _seal.circles_lit()
	var previous_charge := charge
	charge = minf(1.0, charge + delta / CHARGE_TIME)
	_seal.progress = charge
	if _seal.circles_lit() > before:
		Audio.sfx("chime", -13.0, 0.0, [0.75, 0.89, 1.0, 1.125][before])
		Audio.set_music_level(-8.0 + (before + 1) * 0.9, 1.0)
		match before:
			0: _soldier_order("The first seal’s lit! Get past the prince!")
			1: _soldier_order("Two seals! Take the book!")
			2: _soldier_order("One seal left! Break through!")
		# Give the next pair a chance to arrive as the new circle starts.
		if before < 3:
			_spawn_t = minf(_spawn_t, 0.6)
	_defense_bar.progress = charge
	var pct := int(charge * 100.0)
	if charge < 1.0 and pct != _last_pct:
		_last_pct = pct
		Quests.set_progress("defend", pct)
	_ritual(move_toward(_seal.power, 0.45 + charge * 0.22 + 0.23 * smoothstep(0.86,1.0,charge), delta * 1.35))
	if enemies_alive() == 0 and _spawn_t > 0.35:
		_spawn_t = 0.35
	_spawn_t -= delta
	var remaining := (1.0 - charge) * CHARGE_TIME
	var alive := enemies_alive()
	# The last patrol reaches the medallion as the west seal closes. Cross the
	# threshold once, including across interruptions and a saved game reload.
	var patrol_at := 1.0 - 4.3 / CHARGE_TIME
	if previous_charge < patrol_at and charge >= patrol_at and alive < _guard_limit():
		for i in mini(2, _guard_limit() - alive):
			var patrol := spawn("squire", marker(STAIR_LANES[i*2])) as Enemy
			_configure_guard(patrol, false, i)
			patrol.face(Vector2.UP)
		Audio.sfx("step_stone_1", -12.0, 0.0, 0.84)
	# Support the earlier runner only if the previous wave is clear.
	var support := _last_push and remaining > 8.0 and alive < 3 and king.hp > 3
	if not _last_push and remaining <= 13.0 and remaining > 7.0 and alive < 6:
		_last_push = true
		var runner := spawn("squire", marker("spawn_s")) as Enemy
		_configure_guard(runner, false, 0)
		runner.face(Vector2.UP)
		_soldier_order("All of you, on the king! Now!")
		Audio.sfx("slam",-10.0)
	elif _spawn_t <= 0.0 and (remaining > 15.0 or support) and alive < _guard_limit():
		_spawn_wave()
	if _seal.circles_lit() == 4:
		_resolve_defense.call_deferred()


func _resolve_defense() -> void:
	if _charging and _seal.circles_lit() == 4 and not player.dead and not king.dead and not Game.transitioning:
		_charging = false
		_finale()


func _guard_limit() -> int:
	return 6 if _last_push or charge >= 0.87 else 5


func _spawn_wave() -> void:
	_wave += 1
	_spawn_t = [3.6, 3.15, 2.85, 2.55][mini(_seal.circles_lit(), 3)]
	# Stagger pressure after the vanguard. Alternate a pincer with an escort.
	var pincer := _wave > 1 and _wave % 3 == 0 and not _last_push
	var count := OPENING_GUARDS if _wave == 1 else (1 if _last_push else 2)
	var limit := OPENING_GUARDS if _wave == 1 else _guard_limit()
	var escorts := 0
	for guard in get_tree().get_nodes_in_group("enemies"):
		if guard is Enemy and not guard.dead and guard.guard_prefers_player:
			escorts += 1
	for i in mini(count, limit - enemies_alive()):
		var lane := (i + _wave - 1) % STAIR_LANES.size()
		if pincer:
			lane = i * 2
		var intercept := (lane == 1 if _wave == 1 else not pincer and escorts < 2 and i == 0)
		if intercept:
			escorts += 1
		var entry := marker(STAIR_LANES[lane])
		if not _skip_flight and not _opening_ranks.is_empty():
			entry = _opening_ranks.pop_front()
		elif _wave == 1 and i < STAIR_LANES.size():
			# Two distinct ranks on the staircase even when the player skips the flight.
			entry.y -= 190.0
		var e := spawn("knight" if intercept else "squire", entry) as Enemy
		_configure_guard(e, intercept, i)
		if pincer:
			e.guard_ritual_side = -1.0 if i == 0 else 1.0
		elif _wave > 1 and not intercept and i == 0:
			# Break for the shoulder Knate has left open.
			e.guard_ritual_side = -1.0 if player.global_position.x > king.global_position.x else 1.0
		e.face(Vector2.UP)
	if _wave == 1:
		_soldier_order("Stop the king first! I’ll handle the prince!")
	elif pincer:
		_soldier_order("Split up! Take him from both sides!")


func _soldier_order(words: String) -> void:
	if _order_delay > 0.0 or _orders_heard.has(words) or enemies_alive() == 0:
		return
	_orders_heard[words] = true
	_order_delay = 5.0
	_order_label = _shout("Soldier   /   " + words, 2.35)


func _configure_guard(soldier: Enemy, intercept: bool, order: int) -> void:
	var stone := marker("circle")
	soldier.guard_bypass.assign([
		stone + Vector2(-296.0, 248.0), stone + Vector2(-296.0, -129.0),
		stone + Vector2(296.0, 248.0), stone + Vector2(296.0, -129.0),
	])
	soldier.collision_mask |= Combat.LAYER_ALLY
	soldier.guard_objective = king
	soldier.guard_interceptor = player
	soldier.guard_prefers_player = intercept
	var offset := soldier.global_position.x - stone.x
	soldier.guard_ritual_side = signf(offset) if absf(offset) > 70.0 else (-1.0 if (_wave + order) % 2 == 0 else 1.0)
	soldier.target = player if intercept else king
	soldier.aggro_range = bounds.size.y
	var squire := not intercept
	soldier.move_speed = 395.0 if squire else 345.0
	soldier.attack_cooldown = 0.78 if squire else 1.05
	soldier.recover_time = 0.40 if squire else 0.54
	soldier.max_hp = 9 if squire else 14
	soldier.hp = soldier.max_hp
	soldier.knockback_resist = 0.10 if squire else 0.25
	soldier.lunge_speed = 400.0 if squire else 310.0
	soldier.attack_damage = 1
	soldier.attack_sfx = "rite_guard"
	soldier.hit_sfx = "" # Knate plays the armor impact once per swing.
	soldier._cd = 0.25 + order * 0.4
	soldier.guard_role = "knight" if intercept else "runner"
	soldier.add_child(preload("res://src/levels/ritual_guard_pose.gd").new())
	soldier.state = Enemy.S.CHASE


func _leave_basement(skipped := false) -> void:
	if _leaving:
		return
	_leaving = true
	_skip_hint.queue_free()
	if skipped:
		Director.skipping = true
		UI.dialogue._hide_all()
		if UI.dialogue._waiting:
			UI.dialogue._waiting = false
			UI.dialogue.advanced.emit()
		Audio.unduck_music(0.2)
		process_mode = Node.PROCESS_MODE_DISABLED
	_remove_defense_bar()
	Game.set_flag("prologue_done")
	Game.finish_prologue()


const QUAKE := preload("res://src/levels/ritual_quake.gd")


func _quake_floor(source: Vector2, radius: float) -> void:
	var effect := QUAKE.new()
	effect.setup(source, radius, $Walls/Wall0.polygon)
	add_child(effect)


func _brace_guard(guard: Enemy) -> void:
	guard.drop_heart_chance = 0.0
	if guard.dead:
		return
	guard.scripted = true
	guard.state = Enemy.S.RECOVER
	guard._clear_guard_warning()
	guard._set_tint(0.0)
	guard.velocity = Vector2.ZERO
	guard.knock = Vector2.ZERO
	guard.invulnerable = true
	guard.play_anim("idle")


func _blast_guard(guard: Enemy, center: Vector2, source: Vector2) -> void:
	var ray := guard.global_position - center
	await Director.wait(guard.global_position.distance_to(source) / QUAKE.SPEED)
	if _leaving or not is_instance_valid(guard) or guard.dead:
		return
	guard._guard_fall_right = ray.x >= 0.0
	guard.knock = ray.normalized() * 780.0
	guard.hp = 0
	guard.flash(Color("d4c3ff"), 0.16, 0.72)
	FX.hit_spark(guard.global_position + Vector2.UP * 90, Color("c9afff"), true)
	guard.die()


func _final_blow() -> void:
	var center := marker("circle")
	var foot := player.global_position
	player.cancel_combat()
	player.stun = 0.0
	player.knock = Vector2.ZERO
	player.face(king.global_position - foot)
	var guards: Array[Enemy] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.dead:
			_brace_guard(e)
			guards.append(e)
	for child in world.get_children():
		if child is Pickup and child.item == "heart":
			child.queue_free()
	camera.follow = false
	camera.position_smoothing_enabled = false
	_cut_to(center + Vector2.DOWN*42, 0.76)
	Director.pan(center, 1.14, 0.88)
	Audio.stop_music(0.84)
	Audio.sfx("ritual_fracture", -3.0, 0.0)
	Audio.sfx("stone_drag", -15.0, 0.0, 0.68)
	Director.shake(0.29)
	_ritual(1.0)
	_quake_floor(center, 0)
	await Director.wait(1.04)
	if _leaving:
		return
	Director.flash(Color(0.85, 0.7, 1.0, 0.46), 0.52)
	Director.shake(0.86)
	Audio.sfx("boom", -12.0, 0.0, 0.82)
	FX.ring(center, 1540, Color("cddaff"), 0.8, 1.55)
	if guards.is_empty():
		_quake_floor(center, 1150)
		await Director.wait(1.0)
		return
	# Follow the blast down the hall. Fit each cluster and its falls in frame.
	guards.sort_custom(func(a: Enemy,b: Enemy): return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	await Director.wait(0.32)
	while not guards.is_empty() and not _leaving:
		var bounds := Rect2(guards[0].global_position, Vector2.ZERO)
		var group: Array[Enemy] = []
		for guard in guards:
			var expanded := bounds.expand(guard.global_position)
			if expanded.size.x <= 1340 and expanded.size.y <= 640:
				bounds = expanded
				group.append(guard)
		var focus := bounds.get_center()
		var framing := minf(1.24, 1020.0 / (bounds.size.y + 490))
		_cut_to(focus + Vector2.UP*82, framing)
		var source := center.move_toward(focus, maxf(0, center.distance_to(focus) - 730))
		if Geometry2D.is_point_in_polygon(source, $Walls/Wall0.polygon):
			source = group[0].global_position
		_quake_floor(source, 1760)
		Audio.sfx("slam", -9.0, 0.04, 0.72)
		var last_hit := 0.0
		for guard in group:
			guards.erase(guard)
			last_hit = maxf(last_hit, source.distance_to(guard.global_position)/QUAKE.SPEED)
			_blast_guard(guard, center, source)
		Director.shake(0.52)
		await Director.wait(last_hit + 0.92)


func _run_to_grandpa(origin: Vector2, flank: float) -> void:
	var start := player.global_position
	var stop := origin + Vector2(120 * flank, -10)
	var route := []
	# Pass through the narrow doorways and round the stone on the nearer side.
	for y in [9550, 5430, 3900]:
		if start.y > y + 150:
			route.append(Vector2(origin.x, y))
	if start.y > origin.y + 210 and (absf(start.x - origin.x) < 300 or not route.is_empty()):
		route.append(origin + Vector2(300 * flank, minf(445, start.y - origin.y)))
	if start.distance_to(stop) > 8.0:
		route.append(stop)
	# If both characters are already in frame, hold the two-shot through the
	# short approach instead of cutting out and zooming back in immediately.
	if start.distance_to(origin) < 430.0:
		if not route.is_empty():
			Audio.sfx("step_stone_0", -12.0)
			await Director.walk_path(player, route, 520.0)
		player.face(origin - player.global_position)
		await Director.pan(origin + Vector2(0,-82), 0.28, 1.27)
		return
	camera.follow = true
	camera.position_smoothing_enabled = true
	var tracking := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tracking.set_parallel().set_trans(Tween.TRANS_SINE)
	tracking.tween_property(camera, "follow_focus_offset", Vector2(0,-75), 0.45)
	tracking.tween_property(camera, "zoom", Vector2.ONE * 0.91, 0.55)
	var steps := create_tween().set_loops()
	steps.tween_callback(Audio.sfx.bind("step_stone_0",-12.0))
	steps.tween_interval(0.18)
	steps.tween_callback(Audio.sfx.bind("step_stone_1",-12.0))
	steps.tween_interval(0.18)
	await Director.walk_path(player, route, 760.0)
	steps.kill()
	tracking.kill()
	player.face(origin - player.global_position)
	camera.follow = false
	camera.global_position = camera.get_screen_center_position()
	camera.position_smoothing_enabled = false
	_clear_defense_camera()
	await Director.pan(origin + Vector2(0,-82), 0.65, 1.27)


func _finale() -> void:
	await Director.begin(false)
	$World/RitualPedestal.position.x = _stone_x
	_seal.danger_side = 0
	_finishing = true
	_skip_hint = ThemeBuilder.label("",22,ThemeBuilder.INK,ThemeBuilder.sans_bold)
	UI.dialogue.add_child(_skip_hint)
	_skip_hint.custom_minimum_size = Vector2(260, 64)
	_skip_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	get_window().focus_exited.connect(func() -> void: _skip_finger = -1)
	_skip_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip_hint.position = Vector2(get_viewport_rect().size.x-304,24)
	_strength_left = king.hp
	_defense_bar.reparent(UI.hud.get_parent(), false)
	_defense_bar.hide()
	UI.hud.modulate.a = 0.0
	UI.hud.defense_mode(false)
	_clear_defense_camera()
	player.basement_melee = false
	player.invulnerable = true
	player.collision_mask = 0
	king.invulnerable = true
	Game.set_objective(null)
	Quests.complete("defend")
	_siege_db = -60.0
	var quiet := create_tween()
	quiet.tween_property(_outside, "volume_db", -48.0, 1.4)
	quiet.tween_callback(_outside.stop)
	await _final_blow()
	if _leaving:
		return
	var afterglow := create_tween().set_trans(Tween.TRANS_SINE)
	afterglow.tween_method(_ritual, 1.0, 0.48, 1.25)
	Audio.play_music("aldric_promise", 0.12, -6.0)
	var origin := king.global_position
	var flank := -1.0 if player.global_position.x <= origin.x else 1.0
	var book := $World/Grimoire as Sprite2D
	_cut_to(origin + Vector2.UP*94, 1.0)
	Director.pan(origin + Vector2.UP*95, 2.0, 1.31)
	await _last_strength(book)
	if _leaving:
		return
	await Director.wait(0.55)
	if _leaving:
		return
	if player.global_position.distance_to(origin) >= 430.0:
		_cut_to(player.global_position + Vector2.UP*75, 1.15)
		await Director.wait(0.26)
	if _leaving:
		return
	await _run_to_grandpa(origin, flank)
	if _leaving:
		return
	_ritual(0.18)
	Director.pan(origin + Vector2(-24,-62), 1.16, 1.34)
	await Director.walk(player, origin + Vector2(78 * flank,0), 465.0)
	player.hide()
	king.hide()
	_reader.queue_free()
	var shade := Sprite2D.new()
	shade.texture = FX.soft_tex()
	shade.modulate = Color(0.05,0.015,0.1,0.82)
	shade.scale = Vector2(340,56) / shade.texture.get_size()
	shade.z_index = 1
	world.add_child(shade)
	shade.global_position = origin + Vector2.UP * 10
	var contact := preload("res://src/levels/ritual_contact.gd").new()
	contact.z_index = 1
	world.add_child(contact)
	contact.global_position = origin
	contact.scale.x = flank
	var farewell := Sprite2D.new()
	farewell.name = "LastPromise"
	farewell.flip_h = flank < 0.0
	farewell.z_index = 2
	farewell.self_modulate = Color(1.16,1.16,1.12)
	world.add_child(farewell)
	farewell.global_position = origin
	farewell.vframes = 2
	farewell.texture = preload("res://assets/levels/prologue/cast/last_embrace.png")
	farewell.hframes = 3
	farewell.scale = Vector2.ONE * 0.50
	# Each cell has different transparent margins. Scale from the floor line.
	var anchors := [Vector2(-5,-215),Vector2(0,-210),Vector2(-8,-200),
		Vector2(-14,-202),Vector2(-3,-202),Vector2(0,-203)]
	farewell.offset = anchors[0]
	farewell.frame_changed.connect(func() -> void:
		if farewell.hframes == 3:
			farewell.offset = anchors[farewell.frame]
			contact.pose = 4 + farewell.frame
			contact.queue_redraw()
	)
	var breathing := farewell.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breathing.tween_property(farewell,"scale:y",0.507,0.84)
	breathing.tween_property(farewell,"scale:y",0.50,0.94)
	await Director.wait(0.24)
	farewell.frame = 1
	await Director.wait(0.27)
	farewell.frame = 2
	await Director.wait(0.36)
	await Director.say([
		"knate/worried: Grandpa?",
		"king: You are not ready to be king.",
		"knate/shock: But I'm going to be king.",
		"king: Being a king isn't about wearing a crown.",
	], true)
	farewell.frame = 3
	await Director.pan(origin + Vector2(-20,-58), 0.74, 1.24)
	farewell.frame = 4
	await Director.say([
		"king: One day, you will understand.",
		"knate/worried: Understand what?",
		"king: What it means to protect people.",
	], true)
	var gate := await _open_well(book)
	Audio.sfx("slam", -10.0)
	Director.shake(0.16)
	await Director.pan(origin + Vector2(0,58), 0.8, 1.15)
	await Director.say([
		"king: Take the Grimoire. It has already chosen its keeper.",
		"knate/cry: Grandpa, wait!",
		"king: You must go.",
		"knate/cry: No!",
		"king: I'll come back for you.",
		"knate/worried: Promise?",
	], true)
	Audio.sfx("step_stone_1",-16.0,0.0,0.72)

	await Director.pan(origin + Vector2(-25,-58),0.75,1.21)
	await Director.say(["king: I promise."], true)
	Audio.stop_music(0.60)
	farewell.frame = 5
	Audio.sfx("heartbeat",-9.0)
	await Director.wait(0.55)
	var ranks := await _reinforcements()
	_cut_to(origin + Vector2(0,180),0.89)
	breathing.kill()
	farewell.flip_h = false
	contact.scale.x = 1.0
	farewell.texture = preload("res://assets/levels/prologue/cast/last_promise.png")
	farewell.hframes = 2
	farewell.offset = Vector2(25,-234)
	contact.pose = 10
	contact.queue_redraw()
	farewell.scale = Vector2.ONE * 0.39
	farewell.frame = 3
	_shout("Grandpa   /   GO!",0.92)
	await _cross_gate(gate, book, ranks)
	_leave_basement()


func _open_well(book: Sprite2D) -> GATE:
	var pedestal := $World/RitualPedestal as Polygon2D
	var center := pedestal.global_position
	var gate := GATE.new()
	gate.name = "HeartwoodWell"
	world.add_child(gate)
	gate.global_position = center
	gate.z_index = 1
	pedestal.z_index = 2
	book.z_index = 3
	var sink := ShaderMaterial.new()
	sink.shader = preload("res://shaders/stone_sink.gdshader")
	sink.set_shader_parameter("center",center)
	await Director.pan(center + Vector2.UP*158, 1.05, 1.04)
	pedestal.material = sink
	Audio.sfx("stone_drag", -7.0)
	Director.shake(0.2)
	var lower := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	lower.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lower.tween_property(book,"global_position",center + Vector2(-198,-151),1.28)
	lower.tween_property(gate,"socket",1.0,0.5)
	lower.tween_property(pedestal,"position:y",pedestal.position.y + 350,2.05)
	await lower.finished
	pedestal.hide()
	Audio.sfx("portal", -6.0)
	_seal.age = 0.0
	var opening := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	opening.tween_property(gate,"opening",1.0,1.15)
	opening.tween_method(_ritual,0.18,0.42,1.15)
	await opening.finished
	await Director.wait(0.45)
	return gate


func _last_strength(book: Sprite2D) -> void:
	# This is the cost of a completed spell. Never trigger the combat death/retry.
	_defense_bar.sacrifice = true
	_reader.final_effort()
	_defense_bar.show()
	Audio.sfx("heartbeat", -6.0)
	Audio.sfx("magic_charge", -16.0)
	var drain := create_tween()
	drain.tween_method(_spend_strength, float(king.hp), 1.0, 1.45)
	await drain.finished
	_reader.flinch()
	Audio.sfx("heartbeat", -5.0, 0.0, 0.78)
	await Director.wait(0.54)
	if _leaving:
		return
	_remove_defense_bar()
	UI.letterbox(true)
	book.global_position = king.global_position + _reader.position + Vector2.UP * 79
	book.modulate.a = 0.0
	book.show()
	_reader.collapse = true
	var land := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	land.tween_property(_reader, "strength", 0.0, 0.85)
	land.tween_property(book, "modulate:a", 1.0, 0.10)
	# Clear his hands to the right before settling over the stone.
	var start := book.global_position
	var end := marker("circle") + Vector2.UP * 46
	land.tween_method(func(t: float) -> void:
		book.global_position = start.lerp(end, t) + Vector2.RIGHT * 155.0 * sin(PI * t)
		book.rotation = 0.32 * sin(TAU * t)
	, 0.0, 1.0, 0.95).set_trans(Tween.TRANS_LINEAR)
	await land.finished


func _spend_strength(value: float) -> void:
	if king.hp != roundi(value):
		FX.ring(king.global_position + Vector2.DOWN*55, 112.0 + 15.0 * king.hp, Color(1,0.85,0.54,0.54),0.42)
		king.hp = roundi(value)
		_reader.health = float(king.hp) / king.max_hp
		king.hp_changed.emit(king.hp, king.max_hp)
		Director.shake(0.08)


func _cut_to(point: Vector2, magnification: float) -> void:
	camera.global_position = point
	camera.zoom = Vector2.ONE * magnification
	camera.reset_physics_interpolation()


const CAPTAIN := preload("res://src/levels/traitor_captain.gd")
var _captain: CAPTAIN


func _reinforcements() -> Array[Enemy]:
	await UI.fade_out(0.18)
	var ranks: Array[Enemy] = []
	for i in 15:
		var soldier := spawn("knight" if i % 2 == 0 else "squire", marker("spawn_s")) as Enemy
		soldier.scripted = true
		soldier.collision_layer = 0
		soldier.collision_mask = 0
		soldier.face(Vector2.UP)
		soldier.play_anim("run", true, 1.18 + (i%3)*0.04)
		soldier.sprite.frame = i % 3
		ranks.append(soldier)
	_captain = CAPTAIN.new()
	ranks[1].sprite.hide()
	ranks[1].add_child(_captain)
	_siege_db = -24.0
	Audio.play_music("last_charge", 0.025, -3.0, false)
	Audio.sfx("iron_column", -5.0, 0.0)
	Audio.sfx("slam",-12.0)
	# Cut on the brass accents into a reverse tracking shot, then back to the medallion.
	_stage_charge(0.0, ranks)
	_reset_column(ranks)
	UI.fade_in(0.16)
	var march := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	march.tween_method(_stage_charge.bind(ranks),0.0,1.55,1.55)
	march.tween_callback(_turn_column.bind(ranks, true))
	march.tween_method(_stage_charge.bind(ranks),3.4,5.05,1.65)
	march.tween_callback(_turn_column.bind(ranks, false))
	march.tween_method(_stage_charge.bind(ranks),6.5,8.85,2.35)
	var steps := create_tween()
	for i in 34:
		steps.tween_callback(_footfall.bind(i,ranks))
		steps.tween_interval(0.16)
	await march.finished
	return ranks


func _turn_column(ranks: Array[Enemy], reverse: bool) -> void:
	camera.ignore_rotation = not reverse
	camera.shot_rotation = PI if reverse else 0.0
	camera.rotation = camera.shot_rotation
	for i in ranks.size():
		var guard := ranks[i]
		guard.rotation = camera.shot_rotation
		guard.z_index = (18 - i) if reverse else 0
		guard.set_facing(Vector2.DOWN if reverse else Vector2.UP)
		guard.play_anim("run", true, 1.23 + 0.04 * (i%3))
		guard.sprite.frame = i%3
	_captain.play("pursuit" if reverse else "sprint")
	if reverse:
		_shout("Captain   /   Cut him off! Take the book!", 2.1)
		Audio.sfx("metal_break", -16.0, 0.0, 0.85)
	_stage_charge(3.4 if reverse else 6.5, ranks)
	_reset_column(ranks)
	camera.reset_physics_interpolation()



func _shout(words: String, duration: float) -> Label:
	if is_instance_valid(_order_label):
		_order_label.queue_free()
	var line := ThemeBuilder.label(words, 32, ThemeBuilder.INK, ThemeBuilder.sans_bold, 0 if _finishing else 6)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.dialogue.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _finishing:
		# Center the captain and king's calls in the lower cinema bar.
		line.anchor_top = 1.0
		line.offset_top = -120.0
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		line.anchor_top = 0.85
	tree_exiting.connect(line.queue_free)
	var fade := line.create_tween()
	fade.tween_interval(duration)
	fade.tween_property(line,"modulate:a",0.0,0.18)
	fade.tween_callback(line.queue_free)
	return line


# Each file enters at its own intervals. The second swordsmen overtake the
# middle file before the medallion. Keep enough room between shields.
const STAIR_GAPS := [265,0,156,555,410,706,936,828,1120,1240,1500,1410,1590,1800,1970]
const HALL_GAPS := [132,0,242,374,308,516,664,602,812,902,870,1080,1208,1160,1370]
const RING_GAPS := [106,0,34,308,226,242,523,445,464,756,666,703,998,896,948]


func _stage_charge(t: float, ranks: Array[Enemy]) -> void:
	var center := marker("spawn_s").x
	var front := 10710.0 - 810.0*t
	for i in ranks.size():
		var lane := i%3-1
		var gap := lerpf(STAIR_GAPS[i],HALL_GAPS[i],smoothstep(0.4,4.8,t))
		gap = lerpf(gap,RING_GAPS[i],smoothstep(5.4,8.85,t))
		var y := front + gap
		var width := 204.0 + 100.0*smoothstep(9560,10540,y) + 75.0*(1.0-smoothstep(3460,4500,y))
		var shoulder := 26.0*sin(i*2.71) + 32.0*cos(i*2.2)*smoothstep(1.0,5.0,t)
		var guard := ranks[i]
		guard.visible = y < 10665
		guard.global_position = Vector2(center + lane*width + shoulder,y)
		var size_factor := 1.0 + 0.26*smoothstep(9580,10630,y)
		guard.scale = Vector2.ONE * size_factor
	# Catch the first pair at the top of the steps, let the others pass underneath.
	if camera.shot_rotation != 0.0:
		var push := smoothstep(3.4, 5.05, t)
		camera.global_position = Vector2(center + lerpf(-54, 28, push), front + lerpf(264, 166, push))
		camera.zoom = Vector2.ONE * lerpf(1.14, 1.47, push)
	elif t < 5.0:
		camera.global_position = Vector2(center,front + 145 - 900*pow(maxf(0.0,1.0-t/1.82),2))
		camera.zoom = Vector2.ONE * lerpf(1.02,0.87,smoothstep(0.35,2.1,t))
	else:
		var lead := smoothstep(6.52,8.85,t)
		camera.global_position = Vector2(center,front + lerpf(104,-215,lead))
		camera.zoom = Vector2.ONE * lerpf(1.01,0.76,lead)


func _reset_column(ranks: Array[Enemy]) -> void:
	for guard in ranks:
		guard.reset_physics_interpolation()


func _footfall(i: int, ranks: Array[Enemy]) -> void:
	Audio.sfx("step_stone_%d" % (i%2), -11.0, 0.15, 0.82)
	if i%4 == 0:

		Director.shake(0.075)
	FX.dust(ranks[1 if i < 5 else (i*5+1)%7].global_position,Color(0.72,0.62,0.79,0.45),5)


# Break into two flanking groups. The captain reaches for Knate at the near lip.
func _assault(ranks: Array[Enemy], center: Vector2) -> Array[Tween]:
	var charges: Array[Tween] = []
	_captain.play("sprint")
	_siege_db = -17.0
	for i in ranks.size():
		var soldier := ranks[i]
		soldier.z_index = 3 if i == 1 else 2
		var lane := i%3-1
		var row := floorf(i/3.0)
		var flank := lane != 0
		var target := center + Vector2(lane*(272 + 45*sin(i)), 158 + row*206)
		if flank:
			target.y += -215 if lane < 0 else -175
		else:
			target.x += -87 if i == 1 else 92 + 26*sin(i)
		var duration := 2.28 if i == 1 else 2.33 + 0.10*sin(i*2.4) + row*0.08
		var rush := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		charges.append(rush)
		soldier.play_anim("run",true,1.35 + 0.1*sin(i))
		soldier.sprite.frame = i%3
		var via := soldier.global_position.lerp(target,0.81)
		via.x += lane * 103
		rush.tween_property(soldier,"global_position",via,duration-0.48)
		rush.tween_callback(_windup.bind(soldier,center,i))
		rush.tween_property(soldier,"global_position",target,0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if i < 3:
			rush.tween_callback(_strike_well.bind(soldier,center,i))
		else:
			rush.tween_callback(soldier.play_anim.bind("idle"))
	var steps := create_tween()
	for i in 12:
		steps.tween_callback(_footfall.bind(i,ranks))
		steps.tween_interval(0.16)
	return charges


func _windup(soldier: Enemy, center: Vector2, i: int) -> void:
	if i < 3:
		soldier.set_facing(center - soldier.global_position + Vector2.UP*55)
		soldier.play_anim("attack",true,0.74)

		if i == 1:
			_captain.play("windup")


func _strike_well(soldier: Enemy, center: Vector2, i: int) -> void:
	var point := soldier.global_position + Vector2.UP*78
	var direction := (center-point).normalized()
	if i == 1:
		_captain.play("slash")
		Audio.sfx("metal_break", -8.0, 0.0, 1.12)
		Audio.sfx("cast", -11.0, 0.0, 0.78)
		_ward.impact = 0.45 + 0.55 * Settings.flash_strength
		FX.ring(center, 265.0 + _strength_left*22.0,Color("ffc981"),0.44)

		Director.shake(0.31)
	FX.blade_arc(point,direction,153,i == 1,i == 0)
	FX.hit_spark(point + direction*112,Color("ffda8a"),true)



func _repel(soldier: Enemy, i: int) -> void:
	if i == 1:
		_captain.play("recover")
		Audio.sfx("thud", -8.0, 0.0, 0.76)
		_siege_db = -60.0
	if i != 1 and soldier.has_anim("hurt_guard"):
		soldier.sprite.play("hurt_guard")
	else:
		soldier.play_anim("hurt",true)
	FX.dust(soldier.global_position,Color(0.7,0.59,0.84,0.55),5)


func _cross_gate(gate: GATE, book: Sprite2D, ranks: Array[Enemy]) -> void:
	var origin := king.global_position
	_ward = preload("res://src/levels/last_ward.gd").new()
	world.add_child(_ward)
	_ward.global_position = gate.global_position
	_ward.z_index = 6
	_ward.stored = _strength_left
	_ward.hide()
	var ward_time := create_tween()
	ward_time.tween_interval(2.01)
	ward_time.tween_callback(_ward.show)
	ward_time.tween_interval(0.82)
	ward_time.tween_property(_ward,"modulate:a",0.0,0.44)
	var charges := _assault(ranks,gate.global_position)
	player.global_position = origin + Vector2(-72,0)
	player.z_index = 4
	player.show()
	player.face(Vector2.UP)
	player.reset_physics_interpolation()
	Director.pan(origin + Vector2(0,238), 1.0, 0.89)
	Audio.sfx("book", -5.0)
	book.z_index = 5
	create_tween().tween_property(book,"scale",book.scale * 0.44,0.72)
	var catch := create_tween()
	catch.tween_property(book,"global_position",player.global_position + Vector2.UP*92,0.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	catch.tween_property(book,"modulate:a",0.0,0.19)
	await catch.finished
	player.face(Vector2.DOWN)
	Audio.sfx("realm_gale", -7.0)
	var crossing := ShaderMaterial.new()
	crossing.shader = preload("res://shaders/portal_crossing.gdshader")
	crossing.set_shader_parameter("center",gate.global_position)
	player.sprite.material = crossing
	Director.pan(gate.global_position + Vector2.UP*54,1.05,1.03)
	await Director.walk(player,gate.global_position + Vector2.UP*115,265.0)
	player.scripted = true
	player.face(Vector2.DOWN)
	player.play_anim("run",true,0.78)
	FX.dust(player.global_position,Color("ded1ff"),8)
	var fall := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	fall.tween_property(player.shadow,"modulate:a",0.0,0.26)
	fall.tween_property(player,"global_position",gate.global_position + Vector2.DOWN*306,1.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(player.sprite,"position:y",player.sprite.position.y-48,0.31).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fall.tween_property(player.sprite,"position:y",player.sprite.position.y,0.32).set_delay(0.31)
	fall.tween_property(player.sprite,"scale",player.sprite.scale*0.64,0.62).set_delay(0.46)
	# Reveal the back rank before the wave reaches it.
	fall.tween_callback(Director.pan.bind(gate.global_position + Vector2.DOWN*330,0.85,0.61)).set_delay(0.56)
	fall.tween_property(gate,"flare",0.85,0.23).set_delay(0.85)
	await fall.finished
	player.hide()

	for charge_tween in charges:
		charge_tween.kill()
	_siege_db = -60.0
	Audio.sfx("whoosh", -3.0, 0.0, 0.73)
	Audio.sfx("boom", -7.0, 0.0, 0.86)
	Director.shake(0.25)
	var burst := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	burst.tween_property(gate,"flare",0.0,0.62)
	burst.tween_property(gate,"wave_radius",GATE.WAVE_SPEED * 1.24,1.24)
	for i in ranks.size():
		var guard := ranks[i]
		var start := guard.global_position
		var ray := (start - gate.global_position) / GATE.PROJECTION
		var delay := ray.length() / GATE.WAVE_SPEED
		var direction := ray.normalized() * GATE.PROJECTION
		# Fan out the files so the captain stays visible between the flanks.
		direction.x += (i%3 - 1) * 0.17
		var travel := direction.normalized() * (get_viewport_rect().size.length() / 1.22 + 400.0)
		var spin := (1.0 if direction.x > 0 else -1.0) * (3.9 + 0.58*(i%5))
		burst.tween_callback(_repel.bind(guard,i)).set_delay(delay)
		burst.tween_method(_fling.bind(guard,start,travel,spin),0.0,1.0,1.08).set_delay(delay)
		burst.tween_callback(guard.hide).set_delay(delay+1.09)
	await burst.finished
	await Director.pan(gate.global_position + Vector2.UP*110,0.94,0.92)
	await Director.wait(0.68)


func _fling(t: float, guard: Enemy, start: Vector2, travel: Vector2, spin: float) -> void:
	# Rotate around the torso while the feet lift off the moving ground shadow.
	var pivot := Vector2.UP * 92.0
	var floor_point := start + travel * (t * (1.32 - 0.32*t))
	var lift := 4.0*t*(1.0-t)
	guard.rotation = spin * t
	guard.global_position = floor_point + Vector2.UP*345.0*lift + pivot - pivot.rotated(guard.rotation)
	guard.shadow.global_position = floor_point
	guard.shadow.global_rotation = 0.0
	guard.shadow.modulate.a = 0.78 * (1.0-lift)
