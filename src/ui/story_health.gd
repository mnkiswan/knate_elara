extends Control

const T = preload("res://src/ui/theme_builder.gd")
var _player: Player
var _status: Label
var _amount: Label
var _hit_text: Label
var _health: ProgressBar
var _trail: ProgressBar
var _fill: StyleBoxFlat
var _edge: ShaderMaterial
var _overlay: ColorRect
var _critical := false
var _damage_tween: Tween
var _trail_tween: Tween
var _last_hp := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_overlay = ColorRect.new()
	_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge = ShaderMaterial.new()
	_edge.shader = preload("res://shaders/health_impact.gdshader")
	_overlay.material = _edge
	add_child(_overlay)
	_overlay.hide()
	var position_ := Vector2(184, 69)
	_trail = _bar(position_, Color("#ed9565"), Color("#242137"))
	_health = _bar(position_, Color("#67cda7"), Color.TRANSPARENT)
	_fill = _health.get_theme_stylebox("fill") as StyleBoxFlat
	_status = T.label("", 24, T.INK, T.sans_bold, 5)
	_status.position = Vector2(184, 32)
	add_child(_status)
	_amount = T.label("", 24, T.INK, T.sans_bold, 5)
	_amount.position = Vector2(387, 32)
	_amount.custom_minimum_size.x = 140
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_amount)
	_hit_text = T.label("", 23, Color("#ffd2b9"), T.sans_bold, 5)
	_hit_text.position = Vector2(535, 61)
	add_child(_hit_text)


func _bar(position_: Vector2, color: Color, background: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.position = position_
	bar.size = Vector2(344, 20)
	bar.show_percentage = false
	bar.step = 0
	bar.add_theme_stylebox_override("background", T.panel(background, Color.TRANSPARENT, 9, 0, 0))
	bar.add_theme_stylebox_override("fill", T.panel(color, Color.TRANSPARENT, 9, 0, 0))
	add_child(bar)
	return bar


func bind(actor: Player) -> void:
	if is_instance_valid(_player):
		_player.hp_changed.disconnect(_sync)
		_player.hit_received.disconnect(_impact)
	if _damage_tween:
		_damage_tween.kill()
	if _trail_tween:
		_trail_tween.kill()
	_player = actor
	_edge.set_shader_parameter("impact", 0.0)
	_overlay.hide()
	_hit_text.hide()
	if actor == null:
		_edge.set_shader_parameter("danger", 0.0)
		return
	_last_hp = actor.hp
	_sync(actor.hp, actor.max_hp)
	actor.hp_changed.connect(_sync)
	actor.hit_received.connect(_impact)


func _sync(hp: int, maximum: int) -> void:
	var fraction := float(hp) / maxi(1, maximum)
	_status.text = "Vitality · " + ("Down" if hp == 0 else ("Critical" if fraction <= 0.25 else ("Wounded" if fraction < 0.65 else "Stable")))
	_status.modulate = Color("#ff9a94") if fraction <= 0.25 else Color.WHITE
	_amount.text = "%d / %d" % [hp, maximum]
	_fill.bg_color = Color("#ed665e") if fraction <= 0.25 else (Color("#e7ad6d") if fraction < 0.65 else Color("#67cda7"))
	_health.max_value = maximum
	_trail.max_value = maximum
	_health.value = hp
	if _trail_tween:
		_trail_tween.kill()
	if hp < _last_hp:
		_trail.value = maxf(_trail.value, _last_hp)
		_trail_tween = create_tween()
		_trail_tween.tween_property(_trail, "value", hp, 0.48).set_delay(0.2)
	else:
		_trail.value = hp
	_critical = hp > 0 and fraction <= 0.25
	_edge.set_shader_parameter("danger", 1.0 if _critical else 0.0)
	_overlay.visible = _critical or (_damage_tween != null and _damage_tween.is_running())
	_last_hp = hp


func _impact(amount: int, direction: Vector2) -> void:
	if _damage_tween:
		_damage_tween.kill()
	_hit_text.text = "−%d" % amount
	_hit_text.modulate.a = 1.0
	_hit_text.show()
	_overlay.show()
	_edge.set_shader_parameter("source_direction", direction)
	_edge.set_shader_parameter("impact", 1.0)
	_damage_tween = create_tween().set_parallel()
	_damage_tween.tween_method(func(value: float) -> void: _edge.set_shader_parameter("impact", value), 1.0, 0.0, 0.45)
	_damage_tween.tween_property(_hit_text, "modulate:a", 0.0, 0.42).set_delay(0.46)
	_damage_tween.finished.connect(func() -> void: _overlay.visible = _critical)
