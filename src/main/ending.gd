extends Control
## Episode end: stats, next-episode teaser, credits roll, back to title.

const T = preload("res://src/ui/theme_builder.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = T.get_theme()
	UI.hud_visible(false)
	Game.level = null
	Game.player = null
	if Game.current_level_id == "snow_ending":
		Game.save_game()
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := TextureRect.new()
	art.texture = load("res://assets/snow_realm/maps/throne_concept.png" if Game.current_level_id == "snow_ending" else "res://assets/ui/key_art.png")
	if Game.current_level_id == "snow_ending" and Game.flag("snow_redesign"):
		art.texture = load("res://assets/snow_realm/maps/hamlet.png")
	art.size = Vector2(1920, 1080)
	art.scale = Vector2(0.96, 0.96)
	art.position = Vector2(400, 44)
	art.modulate = Color(0.55, 0.5, 0.7, 0.0)
	add_child(art)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.01, 0.05, 0.97))
	g.set_color(1, Color(0.03, 0.01, 0.05, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.3, 0.5)
	gt.fill_to = Vector2(0.62, 0.5)
	shade.texture = gt
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	var fx := Node2D.new()
	fx.position = Vector2(960, 540)
	add_child(fx)
	FX.ambient("spirits", fx)
	Audio.play_music("theme_title", 2.0)
	UI.fade_in(1.5)
	_run(art)


func _run(art: TextureRect) -> void:
	var snow := Game.current_level_id == "snow_ending"
	await UI.chapter_card("Episode II" if snow else "Episode I", "Complete", 2.4)
	var t := create_tween()
	t.tween_property(art, "modulate:a", 1.0, 2.0)
	var v := VBoxContainer.new()
	v.position = Vector2(110, 180)
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var secs := int(Game.play_time)
	v.add_child(T.label("Your journey so far", 54, T.GOLD, T.serif, 10))
	v.add_child(T.label("Time played:  %d:%02d" % [secs / 60, secs % 60], 32, T.INK))
	v.add_child(T.label("Times fallen:  %d" % Game.deaths, 32, T.INK))
	v.add_child(T.label("Souls bound to the Grimoire:  %d  (+1 sealed page)" % _souls_bound(snow), 32, T.INK))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 40)
	v.add_child(sp)
	v.add_child(T.label("NEXT — THE SHATTERED SEA" if snow else "NEXT — EPISODE II", 28, T.GOLD, T.sans_bold, 8))
	var ending := "Rebel Town has grain for tonight and seed for the spring.\nAt the foot of the peaks, a boat waits on the dark water." if snow else "In Willowmere, Rook is home with his brother.\nBeyond Thornhold, a trail of pink blossoms leads up into the Frostveil Peaks.\nSomewhere past the snow and the Shattered Sea, Elara is still cooking —\nand counting the days."
	var teaser := T.label(ending, 30, T.MUTED, T.serif_italic)
	v.add_child(teaser)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 40)
	v.add_child(sp2)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var b := Menus.button("Credits", func() -> void: _roll())
	if not snow:
		_next_button = Menus.button("Continue to Episode II", _continue_to_episode_two)
		h.add_child(_next_button)
	h.add_child(b)
	h.add_child(Menus.button("Return to Title", func() -> void: Game.goto_title()))
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 1.2)
	b.grab_focus()


## Episode II carries this run on (souls, flasks, time played). An older
## Episode II checkpoint is only opened or replaced when the player says so.
var _next_button: Button


func _continue_to_episode_two() -> void:
	if not Game.has_campaign_save():
		Game.start_snow_realm(true)
		return
	var m := Menus.make_modal("Episode II", 840)
	var root: Control = m[0]
	var box: VBoxContainer = m[1]
	var carry := Menus.button("Carry on this journey", func() -> void:
		root.queue_free()
		Game.start_snow_realm(true))
	box.add_child(carry)
	var note := T.label("This replaces your Episode II checkpoint.", 24, T.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	box.add_child(Menus.button("Continue · " + Game.save_summary(true), func() -> void:
		if Game.load_game(true):
			root.queue_free()
		else:
			UI.toast("Could not open this checkpoint.")))
	box.add_child(Menus.button("Back", func() -> void:
		root.queue_free()
		_next_button.grab_focus()))
	UI.open_modal(root)
	carry.grab_focus()


## Counts the pages the Grimoire actually holds at the end of each episode.
func _souls_bound(snow: bool) -> int:
	if snow:
		# Episode II's book: the Swordsman from Elara's garden, then Elsin and Runa.
		return 1 + int(bool(Game.flag("snow_archer_bound"))) + int(bool(Game.flag("snow_shield_bound")))
	var count := 0
	for kind in ["dead_swordsman", "dead_archer", "dead_spearman"]:
		if Game.flag("bound_" + kind):
			count += 1
	return count


func _roll() -> void:
	var m := Menus.make_modal("Credits", 980)
	var root: Control = m[0]
	var box: VBoxContainer = m[1]
	for line in Credits.LINES:
		var l := T.label(line[1], 26, T.GOLD if line[0] == "h" else T.INK, T.serif if line[0] == "h" else T.sans)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var back := Menus.button("Close", func() -> void: root.queue_free())
	box.add_child(back)
	UI.open_modal(root)
	back.grab_focus()
