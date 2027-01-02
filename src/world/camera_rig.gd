class_name CameraRig
extends Camera2D
## Smooth follow camera with look-ahead, trauma-based shake and cinematic pans.

var target: Node2D = null
var trauma := 0.0
var shot_rotation := 0.0
var look_ahead := 70.0
var follow := true
# Optional framing bias for encounters; the player remains the follow target.
var follow_focus_offset := Vector2.ZERO
var _noise := FastNoiseLite.new()
var _t := 0.0


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 6.0
	_noise.frequency = 1.6
	Game.camera = self
	make_current()


func set_bounds(r: Rect2) -> void:
	limit_left = int(r.position.x)
	limit_top = int(r.position.y)
	limit_right = int(r.end.x)
	limit_bottom = int(r.end.y)


func snap_to_target() -> void:
	if target:
		global_position = target.global_position + Vector2(0, -70)
		reset_smoothing()
		reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_t += delta
	if follow and target and is_instance_valid(target):
		var ahead := Vector2.ZERO
		var v = target.get("velocity")
		if v is Vector2:
			ahead = (v as Vector2).limit_length(400.0) / 400.0 * look_ahead
		global_position = target.global_position + Vector2(0, -70) + ahead + follow_focus_offset
	trauma = maxf(0.0, trauma - delta * 1.6)
	var s := trauma * trauma
	offset = Vector2(_noise.get_noise_2d(_t * 60.0, 0.0), _noise.get_noise_2d(0.0, _t * 60.0)) * 46.0 * s
	rotation = shot_rotation + _noise.get_noise_2d(_t * 40.0, 99.0) * 0.03 * s


func add_trauma(a: float) -> void:
	trauma = clampf(trauma + a, 0.0, 1.0)


## Cinematic pan to a point (await it). Disables follow until `resume_follow`.
func pan_to(pos: Vector2, time := 1.5, zoom_to := -1.0) -> void:
	follow = false
	position_smoothing_enabled = false
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "global_position", pos, time)
	if zoom_to > 0.0:
		t.tween_property(self, "zoom", Vector2.ONE * zoom_to, time)
	await t.finished


func zoom_to(z: float, time := 1.0) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "zoom", Vector2.ONE * z, time)
	await t.finished


func resume_follow(time := 0.8) -> void:
	if target:
		var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(self, "global_position", target.global_position + Vector2(0, -70), time)
		await t.finished
	position_smoothing_enabled = true
	follow = true
