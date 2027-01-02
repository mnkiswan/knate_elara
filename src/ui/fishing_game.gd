class_name FishingGame
extends Control
## Two-stage fishing minigame:
##  1) Wait for the bite — press Interact the instant "!" appears.
##  2) Reel — hold Interact to lift the catch zone and keep the fish inside
##     it until the progress ring fills. Works on keyboard, pad and touch.

signal bite
signal reeling
signal resolved(success: bool)
signal finished(success: bool)

const T = preload("res://src/ui/theme_builder.gd")

var hook_delay := 0.0
var _stage := 0
var _t := 0.0
var _bite_at := 0.0
var _panel: PanelContainer
var _hint: Label
var _title: Label
var _bar: Control
var _zone: Panel
var _fish: TextureRect
var _progress: ProgressBar
var _zone_y := 0.0
var _zone_v := 0.0
var _fish_y := 0.5
var _fish_target := 0.5
var _prog := 0.35
const BAR_H := 520.0
var ZONE_H := 150.0


func _ready() -> void:
	if Life.free_time() and Game.flag("rod_pair"): ZONE_H = 185.0
	add_to_group("fishing_game")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = T.get_theme()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", T.panel(Color(0.07, 0.03, 0.11, 0.9), T.GOLD_DIM, 22, 2, 20))
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -420
	_panel.offset_right = -120
	_panel.offset_top = 0
	_panel.offset_bottom = 0
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	_panel.visible = not Audio.nature_only
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_panel.add_child(v)
	_title = T.label("Waiting for a bite…", 26, T.GOLD, T.serif)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(240, 70)
	v.add_child(_title)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	_bar = Panel.new()
	_bar.custom_minimum_size = Vector2(110, BAR_H)
	var water := StyleBoxFlat.new()
	water.bg_color = Color(0.1, 0.35, 0.5, 0.9)
	water.set_corner_radius_all(16)
	water.border_color = Color(0.5, 0.8, 0.95)
	water.set_border_width_all(3)
	_bar.add_theme_stylebox_override("panel", water)
	h.add_child(_bar)
	_zone = Panel.new()
	var zs := StyleBoxFlat.new()
	zs.bg_color = Color(0.6, 1.0, 0.6, 0.35)
	zs.border_color = Color(0.75, 1.0, 0.7)
	zs.set_border_width_all(3)
	zs.set_corner_radius_all(12)
	_zone.add_theme_stylebox_override("panel", zs)
	_zone.size = Vector2(94, ZONE_H)
	_zone.position = Vector2(8, BAR_H - ZONE_H - 8)
	_bar.add_child(_zone)
	_fish = TextureRect.new()
	_fish.texture = load("res://assets/props/fish.png")
	_fish.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fish.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fish.size = Vector2(80, 56)
	_fish.position = Vector2(15, BAR_H / 2)
	_bar.add_child(_fish)
	_progress = ProgressBar.new()
	_progress.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_progress.custom_minimum_size = Vector2(28, BAR_H)
	_progress.max_value = 1.0
	_progress.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = T.LEAF
	fill.set_corner_radius_all(10)
	_progress.add_theme_stylebox_override("fill", fill)
	h.add_child(_progress)
	var hint := HBoxContainer.new()
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	if not UI.touch_mode():
		hint.add_child(T.keycap("interact", 20))
	_hint = T.label(" Press on bite" if not UI.touch_mode() else "Tap on bite", 20, T.MUTED)
	hint.add_child(_hint)
	v.add_child(hint)
	_bar.visible = false
	_progress.visible = false
	_bite_at = randf_range(1.4, 3.2)
	if Life.free_time() and int(Game.flag("bait_count",0)) > 0:
		Game.set_flag("bait_count",int(Game.flag("bait_count"))-1)
		_bite_at = 0.95
	_zone_y = BAR_H - ZONE_H - 8


var _touches := 0
var _tapped := false


## Phones: touch and hold anywhere on the screen to reel.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches += 1
			_tapped = true
		else:
			_touches = maxi(0, _touches - 1)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	var holding := Input.is_action_pressed("interact") or Input.is_action_pressed("attack") or _touches > 0
	var pressed := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or _tapped
	_tapped = false
	match _stage:
		0:
			if pressed and _t > 0.3:
				_finish(false, "Too early! The fish fled.")
			elif _t >= _bite_at:
				_stage = 1
				_t = 0.0
				_title.text = "!  BITE  !"
				_title.add_theme_color_override("font_color", Color(1, 0.45, 0.35))
				Audio.sfx("bite")
				bite.emit()
				Game.shake(0.15)
		1:
			if pressed:
				hook_delay = _t
				_stage = 2
				_t = 0.0
				_title.text = "Keep the fish\nin the green zone"
				_hint.text = " Hold to lift, release to lower"
				_title.add_theme_color_override("font_color", T.GOLD)
				_bar.visible = true
				_progress.visible = true
				reeling.emit()
				Audio.sfx("reel")
			elif _t > (1.55 if Audio.nature_only else 0.75):
				_finish(false, "Too slow…")
		2:
			# On arrival, read the rod itself and hold through the pull.
			if Audio.nature_only:
				if holding and _t > 0.85:
					_finish(true, "")
				elif not holding and _t > 0.24:
					_finish(false, "")
				return
			# Catch zone physics
			_zone_v += (-2000.0 if holding else 1400.0) * delta
			_zone_v = clampf(_zone_v, -900.0, 900.0)
			_zone_y = clampf(_zone_y + _zone_v * delta, 8.0, BAR_H - ZONE_H - 8.0)
			if _zone_y <= 8.0 or _zone_y >= BAR_H - ZONE_H - 8.0:
				_zone_v *= -0.25
			_zone.position.y = _zone_y
			# Fish wanders erratically
			if randf() < delta * 1.2:
				_fish_target = randf_range(0.05, 0.95)
			_fish_y = move_toward(_fish_y, _fish_target, delta * 0.45)
			var fy := _fish_y * (BAR_H - 70.0) + 7.0
			_fish.position.y = fy
			_fish.rotation = sin(_t * 12.0) * 0.15
			var inside := fy + 28.0 > _zone_y and fy + 28.0 < _zone_y + ZONE_H
			_prog = clampf(_prog + (0.42 if inside else -0.12) * delta, 0.0, 1.0)
			_progress.value = _prog
			(_zone.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(0.6, 1.0, 0.6, 0.45) if inside else Color(1.0, 0.6, 0.5, 0.3)
			if _prog >= 1.0:
				_finish(true, "Caught one!")
			elif _prog <= 0.0:
				_finish(false, "It slipped the hook!")


func _finish(ok: bool, msg: String) -> void:
	if _stage == 9:
		return
	_stage = 9
	_hint.get_parent().hide()
	resolved.emit(ok)
	_title.text = msg
	_title.add_theme_color_override("font_color", T.LEAF if ok else T.DANGER)
	Audio.sfx("quest_done" if ok else "ui_deny", -4.0)
	await get_tree().create_timer(0.6).timeout
	finished.emit(ok)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
