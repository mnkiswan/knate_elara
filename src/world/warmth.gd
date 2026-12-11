extends Node2D
## Warmth meter for Episode II blizzard areas (the Frozen Flats, Isolde's phase 2).
##
##  * Drains while Knate is out in the blizzard; refills fast near a brazier.
##  * Low warmth: frost creeps in from the screen edges.
##  * Empty: Knate moves slower and loses 1 health every few seconds,
##    but the cold never takes his last heart (it's tension, not a death trap).
##
## Add it to a level with `add_actor(warmth, Vector2.ZERO)`, then `add_brazier(pos)`.
## Call `stop()` to end the blizzard (bar and overlay fade out).

const DRAIN := 2.8            ## warmth lost per second outside (100 = full) → ~35 s
const REFILL := 45.0          ## warmth gained per second near a fire
const FIRE_RADIUS := 260.0
const CHILL_EVERY := 4.0      ## seconds between frostbite ticks while empty
const SLOW := 0.6             ## move-speed multiplier while empty

var warmth := 100.0
var braziers: Array[Vector2] = []
var running := true

var _layer: CanvasLayer
var _bar: ProgressBar
var _label: Label
var _frost: ColorRect
var _chill_t := 0.0
var _base_speed := -1.0
var _was_empty := false
var _snow: CPUParticles2D


func _ready() -> void:
	z_index = 60
	_layer = CanvasLayer.new()
	_layer.layer = 11
	add_child(_layer)
	var frost_layer := CanvasLayer.new()
	frost_layer.layer = 9   # under the HUD (10)
	add_child(frost_layer)
	_frost = ColorRect.new()
	_frost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.72, 1.08, max(d.x, d.y * 0.92));
	COLOR = vec4(0.82, 0.92, 1.0, edge * amount * 0.6);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_frost.material = m
	frost_layer.add_child(_frost)
	var box := VBoxContainer.new()
	box.position = Vector2(186, 150)
	box.add_theme_constant_override("separation", 2)
	_layer.add_child(box)
	_label = Label.new()
	_label.text = "Warmth"
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color("#ffd7a8"))
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(232, 14)
	_bar.show_percentage = false
	_bar.max_value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ff9a52")
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.12, 0.75)
	bg.set_corner_radius_all(6)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", bg)
	box.add_child(_bar)
	if Game.level and Game.level.camera:
		_snow = FX.ambient("snow", Game.level.camera)
		_snow.amount = 220
		_snow.speed_scale = 2.2
	UI.toast("Blizzard! Your warmth drains out here. Stand near a brazier to warm up.", Color("#ffd7a8"))


func add_brazier(pos: Vector2) -> void:
	braziers.append(pos)
	var base := Polygon2D.new()
	base.color = Color("#4a4f5c")
	base.polygon = PackedVector2Array([Vector2(-34, 0), Vector2(34, 0), Vector2(26, -46), Vector2(40, -58),
		Vector2(-40, -58), Vector2(-26, -46)])
	base.position = pos
	var coals := Polygon2D.new()
	coals.color = Color("#ff8a3d")
	coals.polygon = PackedVector2Array([Vector2(-34, -58), Vector2(34, -58), Vector2(24, -70), Vector2(-24, -70)])
	base.add_child(coals)
	if Game.level:
		Game.level.world.add_child(base)
		var t := Torch.new()
		t.color = Color(1.0, 0.6, 0.28)
		t.position = pos + Vector2(0, -70)
		Game.level.world.add_child(t)
	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.65, 0.3, 0.35)
	for i in 33:
		var a := TAU * i / 32.0
		ring.add_point(pos + Vector2(cos(a), sin(a) * 0.55) * FIRE_RADIUS)
	ring.z_index = -1
	if Game.level:
		Game.level.world.add_child(ring)


func near_fire(p: Vector2) -> bool:
	for b in braziers:
		if p.distance_to(b) < FIRE_RADIUS:
			return true
	return false


func stop() -> void:
	running = false
	_restore_speed()
	if is_instance_valid(_snow):
		_snow.emitting = false
	var t := create_tween().set_parallel()
	t.tween_property(_bar, "modulate:a", 0.0, 0.8)
	t.tween_property(_label, "modulate:a", 0.0, 0.8)
	t.tween_method(func(v: float) -> void: (_frost.material as ShaderMaterial).set_shader_parameter("amount", v),
		_frost_amount(), 0.0, 0.8)
	t.chain().tween_callback(queue_free)


func _frost_amount() -> float:
	return clampf((45.0 - warmth) / 45.0, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	var p := Game.player
	if not running or p == null or not is_instance_valid(p) or p.dead:
		return
	if _base_speed < 0.0:
		_base_speed = p.move_speed
	if not Director.busy:
		if near_fire(p.global_position):
			warmth = minf(100.0, warmth + REFILL * delta)
		else:
			warmth = maxf(0.0, warmth - DRAIN * delta)
	_bar.value = warmth
	(_frost.material as ShaderMaterial).set_shader_parameter("amount", _frost_amount())
	var empty := warmth <= 0.0
	if empty and not _was_empty:
		UI.toast("You're freezing! Find a brazier.", Color("#bfe3ff"))
	_was_empty = empty
	p.move_speed = _base_speed * (SLOW if empty else 1.0)
	_label.text = "Warmth · freezing!" if empty else ("Warmth · warming up" if near_fire(p.global_position) else "Warmth")
	if empty and not Director.busy:
		_chill_t += delta
		if _chill_t >= CHILL_EVERY:
			_chill_t = 0.0
			if p.hp > 1:
				p.hp -= 1
				p.hp_changed.emit(p.hp, p.max_hp)
				p.flash(Color(0.7, 0.9, 1.0), 0.3)
				Audio.sfx("player_hurt", -10.0)
	else:
		_chill_t = 0.0


func _restore_speed() -> void:
	var p := Game.player
	if _base_speed > 0.0 and p and is_instance_valid(p):
		p.move_speed = _base_speed


func _exit_tree() -> void:
	_restore_speed()
