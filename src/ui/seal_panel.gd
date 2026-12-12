extends ColorRect

const T = preload("res://src/ui/theme_builder.gd")
var seal: Interactable
var painting: Node2D
var buttons: Array[Button] = []
var hint: Label
var turning := false
var complete := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.045, 0.025, 0.08, 0.96)
	theme = T.get_theme()
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	box.add_theme_constant_override("separation", 12)
	var title := T.label("Seal of the " + seal.symbol.capitalize(), 48, T.GOLD, T.serif)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	hint = T.label("Turn each ring to restore the upright portrait.", 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(640, 640)
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(canvas)
	painting = seal.make_mural()
	painting.scale = Vector2.ONE * 0.48
	painting.position = Vector2(320,320)
	canvas.add_child(painting)
	canvas.gui_input.connect(_pick)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in 5:
		var b := Menus.button(["Outer","Ring 2","Ring 3","Ring 4","Center"][i], _turn.bind(i), false)
		b.custom_minimum_size.x = 162
		row.add_child(b)
		buttons.append(b)
		b.focus_entered.connect(_highlight.bind(i))
		b.focus_exited.connect(_clear_highlight)
	var back := Menus.button("Back", _close)
	back.custom_minimum_size.x = 150
	row.add_child(back)
	buttons[0].grab_focus()

func _clear_highlight() -> void:
	for i in 5:
		painting.get_child(i+1).self_modulate = Color.WHITE

func _highlight(i: int) -> void:
	_clear_highlight()
	if not complete:
		painting.get_child(i+1).self_modulate = Color(1.32,1.28,1.12)

func _pick(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var distance: float = event.position.distance_to(painting.position) / painting.scale.x
		for i in range(4,-1,-1):
			if distance <= seal.RADII[i]:
				buttons[i].grab_focus()
				_turn(i)
				return

func _turn(i: int) -> void:
	if turning or complete:
		return
	turning = true
	Audio.sfx("ui_confirm", -5)
	complete = seal.rotate_piece(i)
	var piece := painting.get_child(i+1)
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(piece, "rotation", piece.rotation + PI/2, 0.19).set_trans(Tween.TRANS_SINE)
	await tween.finished
	turning = false
	if complete:
		_clear_highlight()
		hint.text = "Portrait restored"
		hint.modulate = T.GOLD
		Audio.sfx("whoosh", -4)
		await get_tree().create_timer(0.85).timeout
		_close()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed("interact") and not event.is_action_pressed("ui_accept"):
		var focus := get_viewport().gui_get_focus_owner()
		if focus is Button and is_ancestor_of(focus):
			get_viewport().set_input_as_handled()
			focus.pressed.emit()

func _close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	queue_free()
	if complete:
		UI.toast(Game.seal_message(Game.level.level_id), T.GOLD)

