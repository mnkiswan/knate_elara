extends Level
## PROLOGUE — "The Fall of the Crown"
## Knate's family has betrayed the crown. He fights through the palace basement
## and holds the line while his grandfather opens a portal to another world.

signal storyboard_finished

signal basement_escape_finished
const RUN_OBSTACLE = preload("res://src/world/basement_obstacle.gd")
const RUN_HINTS := [
	"Grandpa: To the right! Use A / D or the arrows to steer around the rubble.",
	"Grandpa: Now left! Press Space / B to dash if you need it.",
	"Grandpa: Break the crates! Get close and left-click / X to swing.",
	"Grandpa: That's it. Keep running!",
	"Grandpa: In here. Quickly!",
]
var _escape_running := false
var _run_best_y := INF
var _run_hint := 0
var _crate_lane_open := false
var _crate_lane_x := 0.0
var _run_pursuers: Array[Enemy] = []
var _pursuit_age := 0.0
var _guard_footfalls := PackedFloat32Array()
var _run_pulse := 0.0
var _last_chase_y := INF
var _run_effort := 0.0
## Standing still lets the soldiers close in; they catch Knate after a short grace.
var _run_stall := 0.0
var _run_checkpoint := 0
var times_caught := 0
var _bark_queue: Array[String] = []
var _bark_wait := 0.0
var _bark_stage := 0
const CATCH_DISTANCE := 96.0
## Restart points on the run, from the stairwell foot to the crate line (y only).
const RUN_CHECKPOINTS := [9350.0, 7900.0, 6200.0]
## Spoken while running (Part Three of the opening story). Shown as subtitles, not
## cutscenes, so the chase never stops.
const CHASE_BARKS := [
	["soldier: Find them!", "soldier: Don't let them escape!", "knate: Grandpa\u2026 those are our soldiers!", "king: Keep running, Prince!"],
	["knate: But they're OUR soldiers!", "king: They are not ours anymore."],
	["knate: Grandpa, what did I do?", "king: You did nothing.", "knate: Then why are they chasing us?", "king: Because someone wants your crown."],
]
const BARK_COLORS := {"king": Color(0.98, 0.84, 0.52), "knate": Color(0.93, 0.93, 1.0), "soldier": Color(0.98, 0.52, 0.45)}

## The storybook told before play: [illustration frame, caption]. Text follows
## the owner's opening story (Parts One to Three). Frames are the six panels of
## palace_storyboard.png: 0 tree, 1 market, 2 keys, 3 night alarm, 4 hall chase, 5 stairs.
const STORY_PAGES := [
	[0, "Once upon a time, there was a young prince named Knate. He had a palace, soldiers and servants. He had everything a prince could want."],
	[0, "But Knate didn't want gold. He didn't want power. He didn't even want the throne. He wanted to climb trees, swim, eat fruit and watch the sunset from somewhere high."],
	[0, "\u201cKnate, what will you do when you become king?\u201d He would smile. \u201cI don't know.\u201d And then he would run away."],
	[1, "Knate was kind. If an old woman dropped her basket, he helped her. If a child fell down, he ran to help. To Knate, everyone was equal."],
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
const SIEGE_SOUNDS := ["boom", "hit_armor", "slam", "enemy_swing", "metal_break", "hit_heavy"]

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

const CHARGE_TIME := 55.0

var king: NPC
var _palace_backdrop: CanvasLayer
var glows: Array[Sprite2D] = []
var charge := 0.0
var _charging := false
var _spawn_t := 0.0
var _wave := 0
var _bark_i := 0
var _last_pct := -1
var _king_danger_hold := 0.0
var _king_camera_weight := 0.0
var _book_hover: Tween
const BARKS := [
	"king: The stone drinks my strength… hold them, Prince!",
	"knate: More of them — they just keep coming!",
	"king: Half way! The old words are answering!",
	"knate: Is that all you've got, traitors?!",
	"king: Almost there, Knate!",
]


func _setup() -> void:
	# Do not reveal the basement, or its location banner, during the palace story.
	show_banner = false
	_setup_palace_backdrop()
	_spawn_king()
	var entrance := marker("start")
	player.global_position = entrance + Vector2(-92.0, 0.0)
	player.face(Vector2.UP)
	king.global_position = entrance + Vector2(110.0, -65.0)
	king.face(Vector2.UP)
	for n in ["RitualGlowA", "RitualGlowB", "RitualGlowC"]:
		var g := get_node_or_null("Ground/" + n) as Sprite2D
		if g:
			glows.append(g)
	# Grimoire resting on the central pedestal
	var book := Sprite2D.new()
	book.texture = load("res://assets/props/grimoire_closed.png")
	book.scale = Vector2(0.32, 0.32)
	book.position = marker("circle") + Vector2(0, -40)
	book.name = "Grimoire"
	book.z_index = 2
	world.add_child(book)
	_book_hover = book.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops()
	_book_hover.tween_property(book, "position:y", book.position.y - 14.0, 1.4).set_trans(Tween.TRANS_SINE)
	_book_hover.tween_property(book, "position:y", book.position.y, 1.4).set_trans(Tween.TRANS_SINE)


func _spawn_king() -> void:
	king = spawn("king_npc", marker("king")) as NPC
	king.custom_talk = true
	king.interact.set_enabled(false)
	king.face(Vector2.DOWN)


var _resume := {}
var _training := false
var _restarting := false
var _duelist: Enemy
var _lesson: Label
var _lesson_box: PanelContainer
var _lesson_tween: Tween
var _defense_time := 0.0



func record_journey(pos: Dictionary) -> void:
	pos.phase = "defense" if _charging else "chase"
	if is_instance_valid(_duelist) and not _duelist.dead:
		pos.phase = "duel"
		pos.enemy_hp = _duelist.hp
		pos.enemy_x = _duelist.position.x
		pos.enemy_y = _duelist.position.y
	pos.king_x = king.global_position.x
	pos.king_y = king.global_position.y
	pos.king_hp = king.hp
	pos.charge = charge
	pos.wave = _wave
	pos.lane = _crate_lane_x
	pos.broken = []
	for i in range(1, 4):
		var crate := world.get_node_or_null("EscapeCrate%d" % i)
		if not crate or not crate.visible:
			pos.broken.append(i)


func restore_journey(pos: Dictionary) -> void:
	if pos.has("phase"):
		_resume = pos
		king.global_position = Vector2(pos.king_x, pos.king_y)
		king.hp = clampi(int(pos.king_hp), 1, king.max_hp)


func _start() -> void:
	_training = Game.flag("basement_training")
	if _training:
		_build_lesson()
	if not _resume.is_empty():
		_palace_backdrop.queue_free()
		if _training and _resume.phase == "duel":
			_begin_duel()
			_resume = {}
			return
		if _resume.phase == "defense":
			_begin_defense()
			charge = float(_resume.charge)
			_wave = int(_resume.wave)
			_bark_i = int(charge / 0.18)
			_resume = {}
			return
	player.set_controls(false)
	UI.hud_visible(false)
	await Director.begin(false)
	if _resume.is_empty():
		if _training and Game.flag("tutorial_retry"):
			_palace_backdrop.queue_free()
		else:
			await _palace_story()
			if _training and not _story_skipped:
				await _tutorial_opening()
	var pursuers := await _basement_chase()
	Game.set_flag("prologue_intro")
	await _chamber_scene()
	await Director.end()
	UI.hud_visible(true)
	player.set_controls(true)
	if _training:
		# The first soldier breaks ranks. Reinforcements wait for a real win.
		for soldier in pursuers:
			soldier.queue_free()
		_begin_duel()
		Game.save_game()
		return
	UI.toast("Attack: J / X    Dash: Space / B", ThemeBuilder.GOLD)
	_begin_defense()
	Game.save_game()
	if not pursuers.is_empty():
		_spawn_t = 4.0
	for i in pursuers.size():
		_configure_guard(pursuers[i], i == 1, i)


func _tutorial_opening() -> void:
	UI.letterbox(true)
	_siege_db = -16.0
	Audio.sfx("boom", -5.0)
	await Director.pan(_two_shot(player, king), 0.95, 1.30)
	Director.shake(0.42)
	UI.flash(Color(1.0,0.65,0.3,0.22), 0.45)
	FX.dust(player.position + Vector2(100,-140), Color(0.74,0.61,0.5), 16)
	king.face(player)
	player.face(king)
	await Director.say([
		"knate/worried: Grandpa... why did you lock the door? Those are our guards.",
		"king: Listen.",
		"traitor: Break it down! The prince is in the basement!",
		"king: Take my hand, Knate. We have one way out."
	])


func _build_lesson() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_lesson_box = PanelContainer.new()
	_lesson_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lesson_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lesson_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lesson_box.offset_top = 48
	_lesson_box.add_theme_stylebox_override("panel", ThemeBuilder.panel(Color("1c1029ef"), ThemeBuilder.GOLD_DIM, 18, 2, 7))
	layer.add_child(_lesson_box)
	_lesson = ThemeBuilder.label("", 24, ThemeBuilder.INK, ThemeBuilder.sans_bold)
	_lesson.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lesson_box.add_child(_lesson)
	_lesson_box.hide()


func _cue(text: String) -> void:
	if _lesson.text == text:
		return
	_lesson.text = text
	_lesson_box.show()
	if _lesson_tween:
		_lesson_tween.kill()
	_lesson_tween = create_tween()
	_lesson_tween.tween_property(_lesson_box, "modulate:a", 1.0, 0.18).from(0.3)


func _teach(delta: float) -> void:
	var touch := UI.touch_mode()
	var move := "Drag the stick" if touch else ("Left stick" if UI.using_gamepad else "W / Up")
	var dash := "Dash" if touch else UI.key_label("dash")
	var attack := "Attack" if touch else UI.key_label("attack")
	if _escape_running:
		if _run_best_y > 8840:
			_cue(move + "   /   Follow Grandpa")
		elif _run_best_y > 8060:
			_cue("Steer right around the fallen stones" if touch or UI.using_gamepad else "D / Right   /   Go around the rubble")
		elif _run_best_y > 7100:
			_cue(dash + "   /   Dash through the left gap")
		elif not _crate_lane_open:
			_cue(attack + "   /   Get close and break a crate")
		else:
			_cue(dash + "   /   Dash ahead to the ritual stone")
	elif is_instance_valid(_duelist) and not _duelist.dead:
		if _duelist.state == Enemy.S.WINDUP:
			_cue(dash + "   /   Red flash! Dash out of reach")
		elif _duelist.hp < _duelist.max_hp:
			_cue(attack + "   /   Tap again during a swing to chain hits")
		else:
			_cue(attack + "   /   Move close and strike the squire")
	elif _charging:
		_defense_time += delta
		if _defense_time < 5.0:
			_cue("Protect Grandpa until the portal opens")
		elif _defense_time < 10.0:
			_cue("Hit a guard to draw him away from Grandpa")
		elif _king_danger_hold > 0.0:
			_cue("Grandpa is under attack!")
		else:
			_lesson_box.hide()
			_lesson.text = ""


func _begin_duel() -> void:
	player.basement_melee = true
	player.basement_breakable_aim = false
	Quests.start("first_duel", "Hold the stairs", "Defeat the first soldier. Dash when he flashes red.")
	var at := marker("defend")
	if _resume.has("enemy_x"):
		at = Vector2(_resume.enemy_x, _resume.enemy_y)
	_duelist = spawn("squire", at) as Enemy
	_duelist.max_hp = 5
	_duelist.hp = clampi(int(_resume.get("enemy_hp", 5)),1,5)
	_duelist.attack_damage = 1
	_duelist.windup_time = 1.1
	_duelist.aggro_range = 3000
	_duelist.guard_interceptor = player
	_duelist.guard_prefers_player = true
	_duelist.target = player
	_duelist.state = Enemy.S.CHASE
	_duelist.died.connect(_duel_won, CONNECT_DEFERRED)
	Game.set_objective(at)


func _duel_won(_soldier: Actor) -> void:
	if _restarting or player.dead:
		return
	_duelist = null
	Quests.complete("first_duel")
	_begin_defense()
	_spawn_t = 2.5
	Game.save_game()


func restart_tutorial(reason: String) -> void:
	if _restarting or Game.transitioning:
		return
	_restarting = true
	_charging = false
	_escape_running = false
	player.set_controls(false)
	player.invulnerable = true
	if is_instance_valid(king):
		king.invulnerable = true
	_cue(reason)
	UI.flash(Color(0.8,0.14,0.12,0.5), 0.45)
	Audio.sfx("hit_armor", -6.0)
	await get_tree().create_timer(1.25, false, false, true).timeout
	Game.new_game(true, true, true)
	Game.set_flag("tutorial_retry")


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


func _palace_story() -> void:
	var atlas: Texture2D = load("res://assets/ui/palace_storyboard.png")
	if atlas == null:
		_palace_backdrop.hide()
		Audio.play_music("grimoire", 0.55, -17.0)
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
	# Set the live shot before the last illustration dissolves.
	camera.follow = false
	camera.position_smoothing_enabled = false
	if _training and not _story_skipped:
		camera.global_position = marker("start") + Vector2(0, -340)
		camera.zoom = Vector2.ONE * 1.65
	else:
		camera.global_position = _two_shot(player, king)
		camera.zoom = Vector2.ONE * 1.34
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
	# Pages that share a picture keep it and only change the words.
	if frame != previous_frame or _story_art.texture == null or not play_sound:
		_show_story_frame(frame, 0.13 if frame == 3 else 0.30)
	_story_caption.text = STORY_PAGES[_story_page][1]
	_story_heading.text = _story_part_title(_story_page)
	_story_count.text = "%02d / %02d" % [_story_page + 1, STORY_PAGES.size()]
	_story_back.disabled = _story_page == 0
	_story_next.text = "Run!" if _story_page + 1 == STORY_PAGES.size() else "Next"
	# The Grimoire theme is a quiet motif, reprised at the portal. Its first
	# interruption is the night alarm; the pursuit cue then carries into gameplay.
	if frame < 3:
		Audio.play_music("grimoire", 0.82, -17.0)
	else:
		Audio.play_music("chase", 0.27, -17.0)
	# The palace is under attack from the night page on.
	_siege_db = [-60.0, -60.0, -60.0, -11.0, -13.0, -18.0][frame]
	if not play_sound or frame == previous_frame:
		return
	if frame == 2:
		Audio.sfx("plate_on", -20.0, 0.0, 0.85)
	elif frame == 3:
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


func _unhandled_input(event: InputEvent) -> void:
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


func _basement_chase() -> Array[Enemy]:
	var entrance := marker("start")
	var run_speed := player.move_speed
	Audio.play_music("chase", 0.4, -17.0)
	if _resume.is_empty():
		# Keep the cue continuous from the illustrated stairwell to the live shot.
		Audio.duck_music(-23.0, 0.18)
		UI.letterbox(true, 0.20)
		Audio.sfx("step", -9.0, 0.0, 0.84)
		player.face(Vector2.DOWN)
		await Director.wait(0.25)
		Audio.sfx("slam", -12.0, 0.0, 0.82)
		Director.shake(0.28)
		player.face(Vector2.UP)
		king.face(Vector2.UP)
		Audio.set_music_level(-15.0, 0.65)
		# Match the motion in the illustration: both are already moving when control arrives.
		var knate_path := player.global_position + Vector2(0, -142)
		var aldric_path := king.global_position + Vector2(0, -144)
		camera.pan_to(knate_path + Vector2(38, -125), 0.37, camera_zoom)
		await Director.walk_all([[player, [knate_path]], [king, [aldric_path]]], 380.0)
	_build_run_obstacles(entrance.x)
	if not _resume.is_empty():
		_crate_lane_x = float(_resume.lane)
		_crate_lane_open = _crate_lane_x != 0.0
		for i in _resume.broken:
			var crate := world.get_node_or_null("EscapeCrate%d" % int(i))
			if crate:
				crate.queue_free()
		if player.global_position.y < entrance.y - 385.0:
			_spawn_pursuers(player.global_position + Vector2(0, 600))
		_resume = {}
	var king_layer := king.collision_layer
	king.collision_layer = Combat.LAYER_ALLY
	king.set_physics_process(false)
	await Director.end()
	player.move_speed = 465.0
	player.basement_melee = true
	player.basement_breakable_aim = true
	player.set_controls(true)
	UI.hud_visible(true)
	Quests.start("basement_escape", "Follow Grandpa", "Grandpa: This way! Hold W or Up to run deeper.", 0, false)
	if _training:
		Quests.set_text("basement_escape", "Follow Grandpa through the rubble and break through the crates.")
	_escape_running = true
	Game.save_game()
	await basement_escape_finished
	_escape_running = false
	if _training:
		_lesson_box.hide()
	_siege_db = -60.0
	camera.follow_focus_offset = Vector2.ZERO
	Audio.set_music_level(-16.0, 0.55)
	Quests.complete("basement_escape")
	Game.set_objective(null)
	player.set_controls(false)
	player.move_speed = run_speed
	player.basement_breakable_aim = false
	king.collision_layer = king_layer
	king.set_physics_process(true)
	king.velocity = Vector2.ZERO
	king.play_anim("idle")
	for guard in _run_pursuers:
		guard.play_anim("idle")
		guard.set_physics_process(true)
	await Director.begin()
	await camera.pan_to(_two_shot(player, king), 0.30, 1.26)
	return _run_pursuers


func _build_run_obstacles(x: float) -> void:
	# The stairwell is narrow here; alternate open lanes to teach steering.
	_add_run_obstacle("RubbleLeft", Vector2(x - 147.0, 8220.0), 560.0, RUN_OBSTACLE.Piece.LEFT_HEAP)
	_add_run_obstacle("RubbleRight", Vector2(x + 142.0, 7370.0), 570.0, RUN_OBSTACLE.Piece.RIGHT_HEAP)
	var pieces := [RUN_OBSTACLE.Piece.ROPE, RUN_OBSTACLE.Piece.CRACKED, RUN_OBSTACLE.Piece.BRACED]
	for lane in range(-1, 2):
		var crate := _add_run_obstacle("EscapeCrate%d" % (lane + 2), Vector2(x + lane * 292.0, 6460.0), 294.0, pieces[lane + 1])
		crate.broken.connect(_open_escape_lane)


func _add_run_obstacle(label: String, point: Vector2, width: float, piece: RUN_OBSTACLE.Piece) -> RUN_OBSTACLE:
	var obstacle := RUN_OBSTACLE.new()
	obstacle.name = label
	obstacle.width = width
	obstacle.piece = piece
	add_actor(obstacle, point)
	return obstacle


func _open_escape_lane(point: Vector2) -> void:
	if not _crate_lane_open:
		_crate_lane_open = true
		_crate_lane_x = point.x
		Quests.set_text("basement_escape", "Grandpa: That's it. Keep going!")
		Game.shake(0.18)


func _tick_basement_escape(delta: float) -> void:
	var y := player.global_position.y
	_run_best_y = minf(_run_best_y, y)
	var start := marker("start")
	var chamber := marker("defend")
	if _run_pursuers.is_empty() and _run_best_y < start.y - 385.0:
		_spawn_pursuers(start)

	var guide_y := maxf(chamber.y - 12.0, y - 220.0)
	if not _crate_lane_open:
		guide_y = maxf(guide_y, 6575.0)
	_move_run_actor(king, Vector2(_escape_route_x(guide_y, true), guide_y), 560.0, delta)
	Game.set_objective(king.global_position)

	if _last_chase_y != INF:
		var actual_pace := clampf((_last_chase_y - y) / maxf(delta * 465.0, 0.01), 0.0, 1.0)
		_run_effort = lerpf(_run_effort, actual_pace, 1.0 - exp(-delta * 9.0))
	_last_chase_y = y
	if not _run_pursuers.is_empty():
		_tick_pursuers(delta, maxf(y, king.global_position.y))

	var hint := 0
	if _run_best_y < 8700.0:
		hint = 1
	if _run_best_y < 7930.0:
		hint = 2
	if _run_best_y < 6980.0:
		hint = 3
	if _crate_lane_open and _run_best_y < 6330.0:
		hint = 4
	if _run_best_y < 4700.0:
		hint = 5
	if hint > _run_hint:
		_run_hint = hint
		if not _training:
			Quests.set_text("basement_escape", RUN_HINTS[hint - 1])
	if _bark_stage == 1 and _run_best_y < 7930.0:
		_queue_barks(1)
	elif _bark_stage == 2 and _crate_lane_open and _run_best_y < 6200.0:
		_queue_barks(2)
	_tick_barks(delta)
	for i in RUN_CHECKPOINTS.size():
		if _run_best_y < RUN_CHECKPOINTS[i] - 120.0 and (i != 2 or _crate_lane_open):
			_run_checkpoint = maxi(_run_checkpoint, i)
	if y <= chamber.y + 75.0 and _crate_lane_open:
		basement_escape_finished.emit()


func _spawn_pursuers(start: Vector2) -> void:
	for i in 3:
		# Knights and a squire charge together (the squire is quicker and lighter).
		var guard := spawn("squire" if i == 1 else "knight", start + Vector2((i - 1) * 85.0, 20.0 + i * 74.0)) as Enemy
		guard.name = "ChaseSoldier%d" % (i + 1)
		guard.set_physics_process(false)
		guard.set_facing(Vector2.UP)
		guard.play_anim("run", true)
		_run_pursuers.append(guard)
		_guard_footfalls.append(0.12 + i * 0.14)
	Audio.sfx_at("slam", start, -9.0)
	Audio.set_music_level(-10.0, 1.0)
	Game.shake(0.19)
	if not _training:
		Quests.set_text("basement_escape", "Grandpa: The guards are behind us! Keep running with W / Up.")
	_queue_barks(0)


func _tick_pursuers(delta: float, rear: float) -> void:
	_pursuit_age += delta
	var effort := _run_effort
	var at_crates := not _crate_lane_open and rear < 6800.0
	if effort < 0.3:
		_run_stall += delta
	else:
		_run_stall = maxf(0.0, _run_stall - delta * 2.0)
	var squeeze := clampf((_run_stall - (2.6 if at_crates else 1.3)) * 170.0, 0.0, 260.0)
	for i in _run_pursuers.size():
		var guard := _run_pursuers[i]
		var old := guard.global_position
		# Fast enough to close the gap, with a little room for the tutorial.
		# The spacing changes with Knate's speed; dashing can open the gap again.
		var pace := 570.0 - i * 25.0
		var gap := maxf(40.0, lerpf(194.0, 294.0, effort) + i * 84.0 - squeeze)
		var target_y := rear + gap
		if _pursuit_age < i * 0.12:
			continue
		var next_y := move_toward(old.y, target_y, pace * delta)
		# Guards tuck into the same gaps instead of crossing the rubble or crates.
		if not _crate_lane_open:
			next_y = maxf(next_y, 6555.0 + (CATCH_DISTANCE * 0.5 if i == 0 else 0.0))
		var lane := 45.0 if next_y < 8570.0 and next_y > 6250.0 else 112.0
		var aim_x := _escape_route_x(next_y, true) + (i - 1) * lane
		if i == 0:
			# The lead soldier closes on Knate himself once he stalls.
			aim_x = lerpf(aim_x, player.global_position.x, clampf(squeeze / 120.0, 0.0, 1.0))
		var motion := Vector2(move_toward(old.x, aim_x, 940.0 * delta), next_y) - old
		guard.global_position += motion
		if motion.length_squared() > 2.0:
			guard.set_facing(Vector2(motion.x * 0.65, minf(-2.0, motion.y)))
			guard.play_anim("run", false, 1.14 - 0.08 * i)
			_guard_footfalls[i] -= delta
			if _guard_footfalls[i] <= 0.0:
				_guard_footfalls[i] = 0.29 + i * 0.037
				Audio.sfx_at("step", guard.global_position, -8.0 - i * 2.5, 0.19)
				if i == 0:
					FX.dust(guard.global_position, Color(0.62, 0.51, 0.46, 0.40), 3)
		else:
			guard.play_anim("idle")
	var distance := _run_pursuers[0].global_position.y - rear
	var reach := _run_pursuers[0].global_position - player.global_position
	if absf(reach.y) < CATCH_DISTANCE and absf(reach.x) < 150.0 and _pursuit_age > 2.0:
		_caught.call_deferred()
		return
	var reveal := 1.0 - smoothstep(2.1, 4.0, _pursuit_age)
	var in_pursuit := 1.0 - smoothstep(515.0, 890.0, distance)
	var framing := maxf(reveal, in_pursuit)
	var blend := 1.0 - exp(-delta * 5.0)
	camera.zoom = camera.zoom.lerp(Vector2.ONE * lerpf(camera_zoom, camera_zoom * 0.83, framing), blend)
	camera.follow_focus_offset = camera.follow_focus_offset.lerp(Vector2(0.0, 222.0 * framing), blend)

	_run_pulse = maxf(0.0, _run_pulse - delta)
	if distance < 360.0 and _run_pulse <= 0.0:
		_run_pulse = lerpf(0.74, 1.18, smoothstep(190.0, 360.0, distance))
		Audio.sfx("heartbeat", lerpf(-15.0, -22.0, smoothstep(190.0, 360.0, distance)), 0.03, 0.96)


func _queue_barks(stage: int) -> void:
	if stage < _bark_stage:
		return
	_bark_stage = stage + 1
	for line in CHASE_BARKS[stage]:
		_bark_queue.append(line)


func _tick_barks(delta: float) -> void:
	_bark_wait -= delta
	if _bark_queue.is_empty() or _bark_wait > 0.0:
		return
	var line: String = _bark_queue.pop_front()
	var parts := line.split(": ", true, 1)
	var who := "Grandpa" if parts[0] == "king" else parts[0].capitalize()
	UI.toast("%s: %s" % [who, parts[1]], BARK_COLORS.get(parts[0], ThemeBuilder.INK))
	_bark_wait = 1.7 if parts[0] == "soldier" else 2.25


func _caught() -> void:
	if not _escape_running:
		return
	_escape_running = false
	times_caught += 1
	if _training:
		restart_tutorial("Caught! Keep moving past the guards.")
		return
	player.set_controls(false)
	Audio.sfx("hit_armor", -6.0)
	Director.shake(0.35)
	UI.flash(Color(0.9, 0.2, 0.15, 0.55), 0.4)
	UI.toast("A soldier grabbed Knate's cloak! Don't stop running.", Color(0.98, 0.52, 0.45))
	await get_tree().create_timer(0.55, false).timeout
	await UI.fade_out(0.3)
	var y: float = RUN_CHECKPOINTS[_run_checkpoint]
	player.global_position = Vector2(_escape_route_x(y, true), y)
	player.face(Vector2.UP)
	king.global_position = Vector2(_escape_route_x(y - 230.0, true), y - 230.0)
	for i in _run_pursuers.size():
		var guard := _run_pursuers[i]
		var gy := y + 620.0 + i * 90.0
		guard.global_position = Vector2(_escape_route_x(gy, true) + (i - 1) * 60.0, gy)
	_run_best_y = y
	_last_chase_y = INF
	_run_effort = 1.0
	_run_stall = 0.0
	camera.reset_smoothing()
	await UI.fade_in(0.3)
	player.set_controls(true)
	_escape_running = true


func _escape_route_x(y: float, use_open_lane: bool) -> float:
	var center := marker("start").x
	var gate_x := _crate_lane_x if use_open_lane and _crate_lane_open else center
	var route := [
		Vector2(center + 110.0, 9500.0), Vector2(center + 225.0, 8580.0),
		Vector2(center + 245.0, 8140.0), Vector2(center - 248.0, 7700.0),
		Vector2(center - 248.0, 7280.0), Vector2(gate_x, 6780.0),
		Vector2(gate_x, 6300.0), Vector2(center, 5830.0),
		Vector2(center + 88.0, 3070.0),
	]
	for i in range(1, route.size()):
		var from: Vector2 = route[i - 1]
		var to: Vector2 = route[i]
		if y >= to.y:
			return lerpf(from.x, to.x, clampf(inverse_lerp(from.y, to.y, y), 0.0, 1.0))
	return route[-1].x


func _move_run_actor(actor: Actor, point: Vector2, speed: float, delta: float) -> void:
	var motion := point - actor.global_position
	if motion.length_squared() > 15.0:
		actor.set_facing(motion)
		actor.global_position = actor.global_position.move_toward(point, speed * delta)
		actor.play_anim("run")
	else:
		actor.face(Vector2.UP)



func _two_shot(a: Node2D, b: Node2D) -> Vector2:
	return (a.global_position + b.global_position) * 0.5 + Vector2(0, -72)


func _show_the_pursuers() -> void:
	if _run_pursuers.is_empty():
		return
	var lead := _run_pursuers[0]
	var lead_pos := lead.global_position
	player.face(lead)
	king.face(lead)
	Audio.sfx_at("step", lead_pos, -4.0, 0.0)
	await Director.pan((lead_pos + _run_pursuers[-1].global_position) * 0.5 + Vector2(0, -68), 0.42, 1.38)
	Audio.sfx_at("hit_armor", lead_pos, -17.0)
	await Director.wait(0.25)
	await Director.pan(_two_shot(player, king), 0.36, 1.36)


func _chamber_scene() -> void:
	await _show_the_pursuers()
	player.face(king)
	king.face(player)
	await Director.say([
		"narrator: Knate finally understood. His own family had betrayed him.",
		"narrator: And now they wanted him dead.",
	])
	var stone := marker("circle")
	# Reveal the room as they separate: Aldric circles the stone, Knate watches the stairs.
	camera.pan_to(stone + Vector2(0, 295), 1.10, 0.84)
	await Director.walk_all([
		[king, [stone + Vector2(259, 270), stone + Vector2(259, -105), marker("king")]],
		[player, [stone + Vector2(-56, 385)]],
	], 465.0)
	await Director.pan(stone + Vector2(0, 125), 0.50, 1.21)
	player.face(king)
	king.face(player)
	await Director.say([
		"narrator: Grandpa could barely run anymore. He stopped beside an ancient stone.",
		"knate/worried: Where are we going?",
	])
	king.face(stone - king.global_position)
	await Director.pan(stone + Vector2(0, -65), 0.62, 1.63)
	Audio.sfx_at("stone_drag", stone, -13.0)
	if not glows.is_empty():
		var reveal := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for i in glows.size():
			reveal.tween_property(glows[i], "modulate:a", 0.43 - i * 0.10, 0.48).set_delay(i * 0.14)
	Audio.sfx_at("cast", stone, -12.0)
	await Director.wait(0.50)
	await Director.pan(_two_shot(player, king), 0.48, 1.22)
	king.face(player)
	await Director.say([
		"narrator: When his grandfather touched the stone, it began to glow.",
		"knate/shock: What is that?",
		"king: A portal.",
		"knate/worried: A portal to where?",
		"king: Another world.",
		"knate/worried: You're coming with me, right?",
		"narrator: Grandpa didn't answer.",
		"traitor: Down here! The old king went into the basement!",
		"king: The portal needs time to open, and they must not take the Grimoire.",
		"knate/determined: Then I'll hold them off.",
		"king: Hold the stairs, Prince!",
	])
	player.face(Vector2.DOWN)
	Audio.sfx("step", -7.0, 0.0, 0.76)
	await Director.pan(player.global_position + Vector2(0, 128), 0.46, camera_zoom)



func _begin_defense() -> void:
	Quests.start("defend", "Protect Grandpa", "Hold off the soldiers while the portal opens.", 100)
	king.team = Actor.Team.PLAYER
	# During the fight the NPC is a damageable actor, not part of the stone/walls.
	king.collision_layer = Combat.LAYER_ALLY
	king.invulnerable = false
	king.knockback_resist = 1.0
	king.hurt_iframes = 0.7
	king._make_hurtbox()
	king.hp_changed.connect(_king_health)
	king.damaged.connect(_king_hit)
	king.died.connect(_king_fell)
	_clear_defense_camera()
	camera.zoom = Vector2.ONE * camera_zoom
	_king_health(king.hp, king.max_hp)
	Game.set_objective(king.global_position)
	charge = 0.0
	_wave = 0
	_bark_i = 0
	_last_pct = -1
	Quests.set_progress("defend", 0)
	_charging = true
	player.basement_melee = true
	_spawn_t = 1.0
	Audio.play_music("siege", 0.8, -5.0)
	Audio.sfx("magic_charge", -4.0)


func _king_health(hp: int, maximum: int) -> void:
	Quests.set_text("defend", "Grandpa: %d/%d HP · Stop the soldiers before the portal opens." % [hp, maximum])


func _king_hit(_amount: int) -> void:
	if _charging:
		_king_danger_hold = maxf(_king_danger_hold, 1.6)


func _update_defense_camera(delta: float) -> void:
	# Only actual attack windups/strikes (not guards merely on the map) pull the camera back.
	_king_danger_hold = maxf(0.0, _king_danger_hold - delta)
	for node in get_tree().get_nodes_in_group("enemies"):
		var guard := node as Enemy
		if not is_instance_valid(guard) or guard.dead or guard.target != king:
			continue
		if guard.state in [Enemy.S.WINDUP, Enemy.S.ATTACK] and guard.global_position.distance_to(king.global_position) < 290.0:
			_king_danger_hold = maxf(_king_danger_hold, 1.25)
			break
	var danger := _king_danger_hold > 0.0
	# Quick on the way out, slow on the way back; hits cannot cause a zoom pulse each frame.
	_king_camera_weight = move_toward(_king_camera_weight, 1.0 if danger else 0.0, delta / (0.36 if danger else 0.90))
	var weight := smoothstep(0.0, 1.0, _king_camera_weight)
	var separation := king.global_position - player.global_position
	var frame := (separation * 0.5).limit_length(760.0)
	var safe_extent := get_viewport_rect().size * Vector2(0.72, 0.55)
	var fit := minf(safe_extent.x / (absf(separation.x) + 180.0), safe_extent.y / (absf(separation.y) + 180.0))
	camera.follow_focus_offset = frame * weight
	camera.zoom = Vector2.ONE * lerpf(camera_zoom, clampf(fit, camera_zoom * 0.52, camera_zoom * 0.75), weight)


func _clear_defense_camera() -> void:
	_king_danger_hold = 0.0
	_king_camera_weight = 0.0
	camera.follow_focus_offset = Vector2.ZERO


func _king_fell(_actor: Actor) -> void:
	if not _charging:
		return
	_charging = false
	_clear_defense_camera()
	camera.zoom_to(camera_zoom, 0.65)
	if _training:
		restart_tutorial.call_deferred("Grandpa fell. Keep the soldiers away from him.")
		return
	_retry_defense.call_deferred()


func _retry_defense() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	if player.dead:
		return
	player.set_controls(false)
	UI.toast("Grandpa fell. The portal closed. Try again!")
	await get_tree().create_timer(1.8, false).timeout
	if player.dead:
		return
	_spawn_king()
	player.global_position = marker("defend")
	player.heal(player.max_hp)
	player.set_controls(true)
	_begin_defense()


func _process(delta: float) -> void:
	if _escape_running:
		# Deeper means quieter: from the stairwell foot to the chamber.
		var depth := clampf(inverse_lerp(9400.0, 5200.0, player.global_position.y), 0.0, 1.0)
		_siege_db = lerpf(-21.0, -38.0, depth)
	if _siege_db <= -59.0:
		return
	_siege_t -= delta
	if _siege_t > 0.0:
		return
	_siege_t = randf_range(0.35, 1.1)
	Audio.sfx(SIEGE_SOUNDS.pick_random(), _siege_db + randf_range(-4.0, 0.0), 0.12, randf_range(0.55, 0.8))
	if randf() < 0.18 and _siege_db > -16.0:
		Director.shake(0.06)


func _physics_process(delta: float) -> void:
	if _training:
		if _restarting or player.dead:
			return
		if not Director.busy:
			_teach(delta)
	if _escape_running and not Director.busy:
		_tick_basement_escape(delta)
		return
	if not _charging or Director.busy:
		return
	_update_defense_camera(delta)
	charge = minf(1.0, charge + delta / CHARGE_TIME)
	var pct := int(charge * 100.0)
	if charge < 1.0 and pct != _last_pct:
		_last_pct = pct
		Quests.set_progress("defend", pct)
	for i in glows.size():
		glows[i].modulate.a = clampf(0.30 + charge * 1.4 - i * 0.2, 0.0, 1.0) * (0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0 + i))
	_spawn_t -= delta
	if _spawn_t <= 0.0 and enemies_alive() < 5:
		_spawn_wave()
	var bark_at := (_bark_i + 1) * 0.18
	if _bark_i < BARKS.size() and charge >= bark_at:
		_bark_i += 1
		UI.toast(BARKS[_bark_i - 1].split(": ", true, 1)[1], Color(0.85, 0.75, 1.0))
	if charge >= 1.0:
		_charging = false
		_finale()


func _spawn_wave() -> void:
	_wave += 1
	_spawn_t = 6.8 - minf(_wave * 0.45, 3.0)
	var points := ["spawn_s", "spawn_l", "spawn_r"]
	# The last stretch is a final push: the soldiers come two and three at a time.
	var count := 1 + mini(_wave / 3, 1) + (1 if charge >= 0.8 else 0)
	for i in count:
		var p := marker(points[(i + _wave) % points.size()]) + Vector2(randf_range(-80, 80), randf_range(-40, 40))
		# Knights and squires come one by one from the entrance, alternating.
		var e := spawn("squire" if (_wave + i) % 2 == 1 else "knight", p) as Enemy
		_configure_guard(e, (_wave + i) % 2 == 0, i)
		FX.smoke(p, Color(0.3, 0.25, 0.35, 0.8), 14, 0.8)


func _configure_guard(soldier: Enemy, intercept: bool, order: int) -> void:
	var stone := marker("circle")
	soldier.guard_bypass.assign([
		stone + Vector2(-296.0, 248.0), stone + Vector2(-296.0, -129.0),
		stone + Vector2(296.0, 248.0), stone + Vector2(296.0, -129.0),
	])
	soldier.guard_objective = king
	soldier.guard_interceptor = player
	soldier.guard_prefers_player = intercept
	var offset := soldier.global_position.x - stone.x
	soldier.guard_ritual_side = signf(offset) if absf(offset) > 70.0 else (-1.0 if (_wave + order) % 2 == 0 else 1.0)
	soldier.target = player if intercept else king
	soldier.aggro_range = 3000.0
	var squire := soldier.display_name == "Traitor Squire"
	soldier.max_hp = 5 if squire else 10
	soldier.hp = soldier.max_hp
	soldier.knockback_resist = 0.15 if squire else 0.23
	soldier.lunge_speed = 400.0 if squire else 310.0
	soldier.attack_damage = 1
	soldier._cd = 0.25 + order * 0.4
	soldier.state = Enemy.S.CHASE


func _finale() -> void:
	if _training:
		_lesson_box.hide()
		_training = false
		Game.set_flag("basement_training", false)
		Game.set_flag("tutorial_complete")
	_clear_defense_camera()
	player.basement_melee = false
	king.invulnerable = true
	Game.set_objective(null)
	Quests.complete("defend")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Actor and not e.dead:
			e.die()
	await Director.begin()
	Audio.play_music("lament", 2.0)
	for g in glows:
		create_tween().tween_property(g, "modulate:a", 1.0, 0.6)
	var stone := marker("circle")
	Audio.sfx_at("magic_charge", stone, -8.0)
	await Director.pan(stone + Vector2(0, -55), 0.55, 1.45)
	Director.shake(0.40)
	Director.flash(Color(0.75, 0.5, 1.0, 0.34), 0.65)
	await Director.walk(player, stone + Vector2(0, 190), 470.0)
	player.face(king)
	king.face(player)
	await Director.pan(_two_shot(player, king), 0.50, 1.48)
	await Director.say([
		"narrator: Knate grabbed his hand.",
		"knate/worried: Grandpa?",
		"king: You are not ready to be king.",
		"knate/shock: But I'm going to be king.",
		"narrator: His grandfather smiled sadly.",
		"king: Being a king isn't about wearing a crown.",
		"narrator: The soldiers were getting closer. Grandpa held Knate by the shoulders.",
		"king: One day, you will understand.",
		"knate/worried: Understand what?",
		"king: What it means to protect people.",
		"king: Take the Grimoire. It has already chosen its keeper.",
		"narrator: The portal became brighter. Knate became afraid.",
		"knate/cry: Grandpa, wait!",
		"king: You must go.",
		"knate/cry: No!",
		"king: I'll come back for you.",
		"knate/worried: Promise?",
		"narrator: Grandpa smiled.",
		"king: I promise.",
	])
	var reinforcements: Array = []
	var stairs := marker("defend") + Vector2(0, 275)
	# Show the source of the order instead of leaving the threat off-screen.
	Audio.sfx_at("slam", stairs, -9.0)
	await Director.pan(stairs + Vector2(0, -58), 0.42, 1.30)
	for i in 3:
		var lane := float(i - 1) * 142.0
		var soldier := spawn("knight", stairs + Vector2(lane, 365.0 + i * 60.0)) as Enemy
		soldier.face(Vector2.UP)
		reinforcements.append([soldier, [stairs + Vector2(lane, i * 55.0)]])
	await Director.walk_all(reinforcements, 490.0)
	await Director.say(["traitor: There! Seize the boy and the book!"])
	king.face(Vector2.DOWN)
	await Director.pan(_two_shot(player, king), 0.38, 1.32)
	await Director.say(["king: GO!"])
	for pair in reinforcements:
		var soldier := pair[0] as Enemy
		Director.walk(soldier, Vector2(soldier.global_position.x, stone.y + 620.0), 450.0)
	# Portal sphere engulfs Knate
	var sphere := Sprite2D.new()
	sphere.texture = FX.soft_tex()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/portal.gdshader")
	sphere.material = mat
	sphere.position = player.global_position + Vector2(0, -80)
	sphere.scale = Vector2(0.1, 0.1)
	sphere.z_index = 60
	fx_layer.add_child(sphere)
	var gm := world.get_node_or_null("Grimoire")
	if gm:
		if _book_hover:
			_book_hover.kill()
		Audio.sfx_at("book", stone, -8.0)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(gm, "global_position", player.global_position + Vector2(0, -90), 0.6).set_trans(Tween.TRANS_BACK)
	Audio.sfx("portal")
	var t := create_tween()
	t.tween_property(sphere, "scale", Vector2(7.0, 7.0), 1.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	Director.shake(0.9)
	await t.finished
	# A giant blast: white-out, shock rings and a long rumble.
	Director.flash(Color(1, 1, 1), 1.4)
	FX.ring(sphere.position, 900.0, Color(0.85, 0.6, 1.0, 1.0), 0.7)
	FX.ring(sphere.position, 1400.0, Color(1.0, 0.95, 1.0, 0.8), 1.1)
	Audio.sfx("whoosh", -4.0, 0.0, 0.6)
	player.visible = false
	if gm:
		gm.visible = false
	Audio.sfx("boom")
	await Director.pan(stone + Vector2(0, 145), 0.62, 0.93)
	await Director.wait(0.38)
	await Director.say([
		"narrator: The soldiers entered the basement. But Knate was gone.",
		"narrator: Only his grandfather remained.",
	])
	Game.set_flag("prologue_done")
	await Director.end()
	Game.finish_prologue()
