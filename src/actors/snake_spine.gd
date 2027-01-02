extends Node2D
## Track the raised neck in world space. Sample the trail by distance so the
## tail follows the same bends even if the snake slows or stops mid-turn.
const STEP := 4.0
# Neck anchor, radius, length, scales, underside, and head silhouette in
# pixels relative to each trimmed run_left cel. Keep the original painted face.
const ART := {
	"basic": [Vector2(53,90), 15.5, 108.0, "51933b", "295d19",
		[0,0, 81,0, 81,56, 68,71, 56,80, 54,104, 28,116, 0,111]],
	"speed": [Vector2(43,85), 7.5, 163.0, "ebdf5c", "a2933c",
		[0,0, 88,0, 88,57, 57,72, 44,78, 45,95, 0,96]],
	"tank": [Vector2(50,126), 17.5, 148.0, "569dcb", "335a87",
		[0,0, 96,0, 96,74, 63,99, 52,107, 47,149, 0,149]],
	"ambush": [Vector2(34,94), 10.0, 126.0, "d75e55", "8a393a",
		[0,0, 72,0, 72,58, 40,80, 34,86, 34,108, 0,108]],
	"spitter": [Vector2(52,98), 14.0, 110.0, "d0618a", "95385b",
		[0,0, 83,0, 83,57, 51,80, 47,88, 56,116, 0,116]],
}
# Mouth positions in the same trimmed left-facing cels as ART.
const MOUTH := {
	"basic": Vector2(6,53), "speed": Vector2(7,39),
	"tank": Vector2(7,54), "ambush": Vector2(7,36),
	"spitter": Vector2(6,58)
}
var _tongue := Node2D.new()
var _breath := 0.0
var _rest := 0.0
var _look := Vector2.LEFT
var _flick_wait := 0.0
var _flick := 0.0
var _idle_rng := RandomNumberGenerator.new()
var _history := PackedVector2Array()
var _heading := Vector2.LEFT
var _last := Vector2.ZERO
var _phase := 0.0
var _head := Polygon2D.new()
var _strokes: Array[Line2D] = []
var _length: float
var _radius: float
var _lift := 0.0
var _turn := 1.0
var _profile := 1.0
var _shadow := Line2D.new()
var _open_pose := PackedVector2Array()
var _start_head: Transform2D
var _coil_side := 1.0
var _reach := 0.0
var _aim := Vector2.LEFT


func setup(sprite: AnimatedSprite2D) -> void:
	var frame := sprite.sprite_frames.get_frame_texture("run_left", 0) as AtlasTexture
	var kind := frame.atlas.resource_path.get_base_dir().get_file().trim_prefix("snake_")
	var spec: Array = ART.get(kind, ART.basic)
	_radius = spec[1]
	_length = spec[2]
	var base := Color(spec[3])
	_shadow.z_index = -1
	_shadow.width = _radius * 2.25
	_shadow.default_color = Color(0.035, 0.01, 0.09, 0.32)
	_shadow.position.y = _radius * 0.63
	_shadow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_shadow.joint_mode = Line2D.LINE_JOINT_ROUND
	_shadow.antialiased = true
	add_child(_shadow)
	# Continuous tapered strips, from ink outline to the reflected light.
	for i in 4:
		var line := Line2D.new()
		line.width = [_radius * 2 + 4, _radius * 2, _radius * 1.62, 1.8][i]
		line.default_color = [Color("100c18"), Color(spec[4]), base, base.lightened(0.42)][i]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.antialiased = true
		line.width_curve = Curve.new()
		for point in [Vector2(0,0.96), Vector2(0.36,1.0), Vector2(0.68,0.78), Vector2(0.87,0.42), Vector2(1,0.045)]:
			line.width_curve.add_point(point)
		add_child(line)
		_strokes.append(line)
	_shadow.width_curve = _strokes[0].width_curve
	var vertices := PackedVector2Array()
	var pixels := PackedVector2Array()
	var coords: Array = spec[5]
	for i in range(0,coords.size(),2):
		var pixel := Vector2(coords[i],coords[i+1])
		vertices.append(pixel - spec[0])
		pixels.append(frame.region.position + pixel)
	_head.polygon = vertices
	_head.uv = pixels
	_head.texture = frame.atlas
	add_child(_head)
	_idle_rng.randomize()
	_breath = _idle_rng.randf_range(0,TAU)
	_tongue.position = MOUTH.get(kind,MOUTH.basic) - spec[0]
	_head.add_child(_tongue)
	for i in 2:
		var fork := Line2D.new()
		fork.width = 4.8 if i == 0 else 2.6
		fork.default_color = Color("3a1426") if i == 0 else Color("ff5971")
		fork.antialiased = true
		fork.joint_mode = Line2D.LINE_JOINT_ROUND
		fork.points = PackedVector2Array([Vector2(0,0), Vector2(-11,3), Vector2(-22,2),
			Vector2(-31,-2), Vector2(-22,2), Vector2(-31,7)])
		_tongue.add_child(fork)
	stop_flick()
	hide()


func stop_flick() -> void:
	_tongue.hide()
	_flick = 0.0
	_flick_wait = _idle_rng.randf_range(0.38,0.85)


func _taste_air(delta: float) -> void:
	_flick_wait -= delta
	if _flick_wait > 0:
		return
	_flick += delta
	if _flick >= 0.34:
		stop_flick()
		_flick_wait = _idle_rng.randf_range(1.25,3.1)
		return
	var extension := smoothstep(0.0,0.075,_flick) * (1.0-smoothstep(0.23,0.34,_flick))
	_tongue.visible = extension > 0.08
	_tongue.scale = Vector2(extension * (0.9 + 0.1*sin(48.0*_flick)),extension)
	_tongue.rotation = 0.14 * sin(40.0*_flick) - 0.07


func _idle_pose(curve: PackedVector2Array, delta: float, gaze: Vector2) -> void:
	_breath += delta * (1.7 + 0.025 * (18.0-_radius))
	_look = _look.lerp(gaze,1.0-exp(-delta*5.0))
	# Offset a fresh copy of the resting path. Never feed breathing back
	# into the motion history or the snake gradually creeps out of place.
	for i in curve.size():
		var t := float(i) / (curve.size()-1)
		var wave := sin(_breath - t*5.5)
		var tip := smoothstep(0.55,1.0,t)
		var neck := (1.0-t)*(1.0-t)
		curve[i].x += _rest * (wave*2.6 + neck*(_look.x-_heading.x)*12.0)
		curve[i].y += _rest * (wave*(2.0 + 2.8*tip) + 2.0*tip*sin(_breath*1.45) + neck*_look.y*4.0)



func reset() -> void:
	if _rest > 0.0 or _tongue.visible:
		stop_flick()
	_rest = 0.0
	hide()
	_history.clear()
	_open_pose.clear()
	modulate = Color.WHITE
	scale = Vector2.ONE
	position = Vector2.ZERO


func follow(delta: float, direction: Vector2, retreat: float, resting := false, gaze := Vector2.ZERO) -> void:
	var root := global_position
	var step := root - _last
	if _history.is_empty() or step.length() > 95.0:
		_heading = direction.normalized() if direction.length_squared() > 0.01 else Vector2.LEFT
		step = Vector2.ZERO
		_phase = 0.0
		_profile = -1.0 if _heading.x > 0 else 1.0
		_history.clear()
	if step.length() > 0.05:
		var angle := _heading.angle_to(step)
		if absf(angle) > 2.7:
			# Commit to one side of the hairpin until the head rounds it.
			angle = absf(angle) * _turn
		elif absf(angle) > 0.4:
			_turn = signf(angle)
		# Filter small course corrections without delaying a real reversal.
		var steer := angle * (1.0 - exp(-delta * 11.0))
		_heading = _heading.rotated(clampf(steer, -delta*9.5, delta*9.5)).normalized()
	_last = root
	var wavelength := _length * 0.78
	_phase += step.length() * TAU / wavelength
	_lift += delta * 3.8
	var sway := _radius * 0.52 + 10.0
	var lead := _heading * 30.0 * Vector2(1.0,0.72) + _heading.orthogonal() * sin(_phase) * sway
	var neck := root + lead - Vector2(0, _radius + 5.0)
	if _history.is_empty():
		for i in range(0, int(_length)+20, 4):
			_history.append(neck - _heading * i + _heading.orthogonal() * sin(-TAU*i/wavelength) * sway)
	var gap := neck.distance_to(_history[0])
	while gap >= STEP:
		_history.insert(0, _history[0].move_toward(neck,STEP))
		gap = maxf(0.0, gap - STEP)
	_history.resize(mini(_history.size(), int(_length/STEP)+5))
	# As the head enters the leaves, draw the last lengths of tail in after it.
	var count := maxi(2, roundi(_length * retreat / STEP))
	var curve := PackedVector2Array([neck-root])
	for i in range(1,count):
		var p := _history[i-1].lerp(_history[i], 1.0-gap/STEP)
		curve.append(p-root)
	for pass_id in 2:
		for i in range(1,curve.size()-1):
			curve[i] = (curve[i-1]+curve[i]*2.0+curve[i+1])*0.25
	if _rest == 0.0:
		_look = _heading
	_rest = move_toward(_rest, 1.0 if resting else 0.0, delta * (3.0 if resting else 6.5))
	if _rest > 0.0:
		_idle_pose(curve, delta, gaze if resting and not gaze.is_zero_approx() else _heading)
	if resting:
		_taste_air(delta)
	elif _tongue.visible or _flick > 0.0:
		stop_flick()
	_draw_body(curve)
	# Pivot around the throat. Foreshorten only the profile during a U-turn.
	# A small lateral sway on vertical runs must not swap the face each stride.
	var look := _heading.lerp(_look, _rest)
	if absf(look.x) > 0.22:
		_profile = -signf(look.x)
	var side := _profile
	_head.position = curve[0] + Vector2(0,sin(_lift)*1.2)
	# Ease out the profile tilt before changing sides at the centre line.
	var profile_turn := smoothstep(0.22,0.78,absf(look.x))
	var width := lerpf(0.55,0.67,_rest) + lerpf(0.45,0.33,_rest) * smoothstep(0.22,0.98,absf(look.x))
	var tilt := -side * look.y * lerpf(0.22*absf(look.x),0.32*profile_turn,_rest) + sin(_phase)*0.045
	if _tongue.visible:
		_tongue.scale.x *= 1.0 - 0.6*(1.0-profile_turn)
	var height := 1.0 + _rest * (0.023*sin(_breath-0.5) - 0.075*look.y)
	_head.transform = Transform2D(tilt, Vector2(side * width, height), 0.0, _head.position)
	show()


func _draw_body(curve: PackedVector2Array) -> void:
	_shadow.points = curve
	for i in 4:
		var points := curve.duplicate()
		if i >= 2:
			for j in points.size():
				var t := float(j) / (points.size()-1)
				points[j].y -= _radius * (0.16 if i == 2 else 0.78) * _strokes[1].width_curve.sample(t)
		_strokes[i].points = points


func begin_coil(aim: Vector2, reach: float) -> void:
	stop_flick()
	if not visible:
		follow(0.0, aim, 1.0)
	_open_pose = _strokes[0].points.duplicate()
	_start_head = _head.transform
	_coil_side = -signf(aim.x) if absf(aim.x) > 0.15 else _profile
	_aim = aim.normalized()
	_reach = move_toward(_length * 0.38, reach, 14.0)


func coil(progress: float, release := 0.0) -> void:
	if _open_pose.is_empty():
		return
	# Gather the neck first. The tail finishes winding a fraction later.
	var pose := _open_pose.duplicate()
	var lift := smoothstep(0.0, 0.8, progress)
	var radius := _length * 0.29
	for i in pose.size():
		var t := float(i) / (pose.size() - 1)
		# Loose overlapping coil. The neck crosses the lower loop and the
		# tapered tip curls away from the weight-bearing section.
		var angle := -3.65 + t * TAU * 1.28
		var spread := 0.52 + smoothstep(0.0, 0.75, t) * 0.83
		var loop := Vector2(0.60 + cos(angle) * spread, sin(angle) * spread * 0.48)
		loop.x += smoothstep(0.80, 1.0, t) * 1.38
		loop.y -= smoothstep(0.84, 1.0, t) * 0.42
		loop *= radius
		loop.x *= _coil_side
		loop.y -= _radius + 3.0
		var draw_in := smoothstep(0.16*t, 0.82 + 0.18*t, progress)
		pose[i] = pose[i].lerp(loop, draw_in)
		# The front third uncoils first while the tail remains braced.
		pose[i] += _aim * _reach * release * pow(1.0-t, 2.0)
	_draw_body(pose)
	var stretch := 1.0 + lift * 0.17 - release * 0.21
	var lean := _coil_side * (lift * 0.12 - release * (0.36 + _aim.y * 0.22))
	var head_scale := Vector2(_coil_side,stretch)
	var start_side := signf(_start_head.determinant())
	var tilt := _start_head.y.angle() - PI * 0.5
	if start_side != _coil_side:
		head_scale.x = (start_side if lift < 0.5 else _coil_side) * (0.5 + absf(lift-0.5))
	else:
		head_scale.x = lerpf(_start_head.x.length(),1.0,lift) * _coil_side
	_head.transform = Transform2D(lerp_angle(tilt,lean,lift), head_scale, 0.0, pose[0])
	modulate = Color.WHITE.lerp(Color(1.45,0.80,0.68),lift * (1.0-release))
