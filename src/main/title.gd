extends Control
## Both episodes launch from the same editor-authored title scene.

const T = preload("res://src/ui/theme_builder.gd")


var _fade: Tween
var _snow := false


func _preview(snow: bool) -> void:
	%EpisodeOne.selected = not snow
	%EpisodeTwo.selected = snow
	if snow == _snow:
		return
	_snow = snow
	if _fade:
		_fade.kill()
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property($Frostveil, "modulate:a", float(snow), 0.48)


func _decorate() -> void:
	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.49, 1.0])
	wash.gradient.colors = PackedColorArray([Color("08181cc9"), Color("08181caa"), Color("08181c00"), Color.TRANSPARENT])
	$Shade.texture = wash
	var sketch := $Sketch as Control
	sketch.draw.connect(func():
		var ink := Color("ffcf97")
		sketch.draw_polyline(PackedVector2Array([Vector2(-4,144),Vector2(100,135),Vector2(330,123),Vector2(537,122),Vector2(633,124),Vector2(370,127),Vector2(171,137)]), ink, 2.5, true)
		for mark in [Vector3(660,46,18),Vector3(685,19,9),Vector3(698,63,6)]:
			var pos := Vector2(mark.x,mark.y)
			var line := PackedVector2Array()
			for i in 9:
				var r: float = mark.z if i % 2 == 0 else mark.z * 0.24
				line.append(pos + Vector2.from_angle(i * PI / 4 + 0.15) * r * Vector2(0.67,1))
			sketch.draw_polyline(line, ink, 2.0, true))
	for b: Button in [%Settings,%Controls,%Credits,%Quit]:
		T.journal_button(b, true)
		b.add_theme_font_size_override("font_size", 36)
		b.add_theme_font_override("font", T.hand)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	%EpisodeOne.focus_entered.connect(_preview.bind(false))
	%EpisodeTwo.focus_entered.connect(_preview.bind(true))
	_preview(false)


func _ready() -> void:
	T.fonts()
	_decorate()
	UI.hud_visible(false)
	UI.vignette(false)
	Director.reset()
	Game.level = null
	Game.player = null
	if Game.has_save():
		%EpisodeOne.subtitle = "Continue · " + Game.save_summary()
	if Game.has_save(true):
		%EpisodeTwo.subtitle = "Continue · " + Game.save_summary(true)
	_wire(%EpisodeOne, _choose_episode.bind(false))
	_wire(%EpisodeTwo, _choose_episode.bind(true))
	_wire(%Settings, func(): UI.open_modal(Menus.settings(%Settings.grab_focus)))
	_wire(%Controls, func(): UI.open_modal(Menus.controls(%Controls.grab_focus)))
	_wire(%Credits, _credits)
	_wire(%Quit, get_tree().quit)
	%Quit.visible = not OS.has_feature("web")
	%EpisodeOne.grab_focus()
	Audio.play_ambience("")
	Audio.play_music("title", 1.0)
	UI.fade_in(0.45)


func _wire(button: Button, callback: Callable) -> void:
	button.mouse_entered.connect(func():
		if not UI.menu_open():
			button.grab_focus())
	button.pressed.connect(func():
		Audio.sfx("ui_confirm", -4.0)
		callback.call())


func _choose_episode(snow: bool) -> void:
	_preview(snow)
	if not Game.has_save(snow):
		_start(snow)
		return
	var card: EpisodeCard = %EpisodeTwo if snow else %EpisodeOne
	var modal := Menus.make_modal(card.title, 840)
	var root: Control = modal[0]
	var body: VBoxContainer = modal[1]
	var resume: Button
	if not snow or Game.has_campaign_save():
		resume = Menus.button("Continue · " + Game.save_summary(snow), func():
			if Game.load_game(snow):
				root.queue_free()
			else:
				UI.toast("Could not open this checkpoint."))
		body.add_child(resume)
	if snow and Game.has_save(true, true):
		var earlier := Menus.button("Continue earlier Episode II", func():
			if Game.load_game(true, true):
				root.queue_free()
			else:
				UI.toast("Could not open this checkpoint."))
		body.add_child(earlier)
		if not resume:
			resume = earlier
	body.add_child(Menus.button("Start from the beginning", func():
		root.queue_free()
		if snow and not Game.has_campaign_save():
			_start(true)
		else:
			_confirm_restart(snow, card)))
	body.add_child(Menus.button("Back", func():
		root.queue_free()
		card.grab_focus()))
	UI.open_modal(root)
	resume.grab_focus()


func _confirm_restart(snow: bool, card: Button) -> void:
	var modal := Menus.make_modal("Restart this episode?", 840)
	var root: Control = modal[0]
	var body: VBoxContainer = modal[1]
	body.add_child(T.label("This replaces the current episode checkpoint.", 26, T.MUTED))
	var cancel := Menus.button("Cancel", func():
		root.queue_free()
		card.grab_focus())
	body.add_child(cancel)
	body.add_child(Menus.button("Restart", func():
		root.queue_free()
		_start(snow)))
	UI.open_modal(root)
	cancel.grab_focus()


func _start(snow: bool) -> void:
	if snow:
		Game.start_snow_realm()
	else:
		Game.new_game()


func _credits() -> void:
	var m := Menus.make_modal("Credits", 980)
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	for line in Credits.LINES:
		var l := T.label(line[1], 26 if line[0] == "" else 24, T.INK if line[0] == "" else T.MUTED, T.sans if line[0] == "" else T.sans_bold)
		if line[0] == "h":
			l = T.label(line[1], 26, T.GOLD, T.serif)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var back := Menus.button("Back", func() -> void:
		root.queue_free()
		%Credits.grab_focus())
	v.add_child(back)
	back.set_meta("menu_back", true)
	UI.open_modal(root)
	back.grab_focus()
