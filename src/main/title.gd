extends Control
## Both episodes launch from the same editor-authored title scene.

const T = preload("res://src/ui/theme_builder.gd")


func _ready() -> void:
	T.fonts()
	UI.hud_visible(false)
	UI.vignette(false)
	Director.reset()
	Game.level = null
	Game.player = null
	var latest := Game.latest_save()
	%Continue.disabled = latest.is_empty()
	if not latest.is_empty():
		%Continue.text = "Continue\n" + Game.describe_save(latest)
		%Continue.add_theme_font_size_override("font_size", 26)
	_wire(%Continue, func():
		if not Game.continue_latest():
			UI.toast("Could not open this save."))
	_wire(%NewGame, _new_journey)
	if Game.has_save():
		%EpisodeOne.subtitle = "Continue · " + Game.save_summary()
	if Game.has_save(true):
		%EpisodeTwo.subtitle = "Continue · " + Game.save_summary(true)
	_wire(%Prologue, _choose_prologue)
	# The Prologue button's label turns gold like the other buttons' text.
	for sig in ["mouse_entered", "focus_entered", "mouse_exited", "focus_exited"]:
		%Prologue.connect(sig, func() -> void: _tint_prologue.call_deferred())
	_wire(%EpisodeOne, _choose_episode.bind(false))
	_wire(%EpisodeTwo, _choose_episode.bind(true))
	_wire(%Settings, func(): UI.open_modal(Menus.settings(%Settings.grab_focus)))
	_wire(%Controls, func(): UI.open_modal(Menus.controls(%Controls.grab_focus)))
	_wire(%Credits, _credits)
	_wire(%Quit, get_tree().quit)
	%Quit.visible = not OS.has_feature("web")
	if %Continue.disabled:
		%NewGame.grab_focus()
	else:
		%Continue.grab_focus()
	Audio.play_ambience("")
	Audio.play_music("theme_title", 1.0)
	UI.fade_in(0.45)


func _new_journey() -> void:
	if Game.latest_save().is_empty():
		Game.new_game(true, true)
		return
	var modal := Menus.make_modal("Start a new game?", 820)
	var root: Control = modal[0]
	var body: VBoxContainer = modal[1]
	var note := T.label("Start at the palace. This replaces your prologue progress now and your episode saves as you reach each episode.", 26, T.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(note)
	var cancel := Menus.button("Cancel", func():
		root.queue_free()
		%NewGame.grab_focus())
	body.add_child(cancel)
	body.add_child(Menus.button("Start New Game", func():
		root.queue_free()
		Game.new_game(true, true)))
	UI.open_modal(root)
	cancel.grab_focus()


func _tint_prologue() -> void:
	var lit: bool = %Prologue.has_focus() or %Prologue.is_hovered()
	%Name.add_theme_color_override("font_color", T.GOLD if lit else T.INK)


func _wire(button: Button, callback: Callable) -> void:
	button.pressed.connect(func():
		Audio.sfx("ui_confirm", -4.0)
		callback.call())


func _choose_episode(snow: bool) -> void:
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


## The Prologue starts a full journey that carries on into Episode I and II.
## With an Episode I checkpoint on file, the player can still just replay it.
func _choose_prologue() -> void:
	if Game.latest_save().is_empty():
		Game.new_game(true, true)
		return
	var modal := Menus.make_modal("Prologue", 840)
	var root: Control = modal[0]
	var body: VBoxContainer = modal[1]
	var note := T.label("A new journey replaces your prologue progress. Your Episode I checkpoint is replaced once Knate reaches the Heartwood.", 26, T.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(note)
	var journey := Menus.button("Begin a new journey", func():
		root.queue_free()
		Game.new_game(true, true))
	body.add_child(journey)
	body.add_child(Menus.button("Replay the Prologue only", func():
		root.queue_free()
		Game.new_game(true)))
	body.add_child(Menus.button("Back", func():
		root.queue_free()
		%Prologue.grab_focus()))
	UI.open_modal(root)
	journey.grab_focus()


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
	UI.open_modal(root)
	back.grab_focus()
