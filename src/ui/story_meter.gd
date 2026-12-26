extends CanvasLayer

signal hit
var target := 0.0
var cursor := 0.0
var elapsed := 0.0
var margin := 0.13
var needle: ColorRect
var zone: ColorRect
var action: Button
var ready_for_input := false
var caption: String

func run(labels: Array) -> void:
	layer = 97
	add_to_group("day_meter")
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -265
	panel.offset_bottom = -106
	var style := StyleBoxFlat.new()
	style.bg_color = Color("201632f5")
	style.border_color = Color("d7ac68")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel",style)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var track := ColorRect.new()
	track.color = Color("49395f")
	track.custom_minimum_size.y = 32
	box.add_child(track)
	zone = ColorRect.new()
	zone.color = Color("efbb52")
	track.add_child(zone)
	needle = ColorRect.new()
	needle.color = Color.WHITE
	needle.size = Vector2(8,40)
	track.add_child(needle)
	action = Button.new()
	action.custom_minimum_size.y = 72
	action.add_theme_font_size_override("font_size",22)
	action.pressed.connect(strike)
	box.add_child(action)
	for i in labels.size():
		target = 0.68 if i % 2 == 0 else 0.32
		elapsed = 0
		margin = 0.13
		caption = labels[i]
		action.text = caption + "   •   Tap in gold / E"
		ready_for_input = true
		await hit
		ready_for_input = false
		action.text = "Perfect!"
		await get_tree().create_timer(0.4,false).timeout
	queue_free()

func _process(delta: float) -> void:
	if not ready_for_input: return
	elapsed += delta
	cursor = 0.5 - 0.5*cos(elapsed*3.0)
	var width := zone.get_parent_control().size.x
	zone.position.x = (target-margin)*width
	zone.size = Vector2(2*margin*width,32)
	needle.position = Vector2(cursor*width-4,-4)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("advance") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		strike()

func strike() -> void:
	if not ready_for_input or elapsed < 0.2: return
	if absf(cursor-target) > margin:
		margin = minf(0.29,margin+0.035)
		action.text = caption + "   •   Try again in gold"
		return
	Audio.sfx("ui_confirm")
	hit.emit()
