extends Node2D
## Aldric's ritual pose. Only the artwork rises, leaving the actor and shadow grounded.
const CONTACT := preload("res://src/levels/ritual_contact.gd")
const FALL := preload("res://assets/levels/prologue/cast/aldric_fall.png")
# Contact points in each 512px cell, measured at the boots, knees or hands.
const BASE := [459,470,475,460,444,444]
const KING := preload("res://assets/levels/prologue/cast/KingNew.png")
const BOOK := preload("res://assets/levels/prologue/cast/MagicalBook.png")
const POSES := [
	Rect2(75,37,147,190), Rect2(318,45,159,183), Rect2(542,70,185,170),
	Rect2(804,72,157,160), Rect2(1027,63,185,170), Rect2(1292,50,159,183),
	Rect2(1529,37,147,190)
]
const ANCHORS := [4, 1, 3, 5, 3, 1, 4]
var age := 0.0
var health := 1.0
var strength := 1.0
var _light := PointLight2D.new()
var _page := 0
var interrupted := false
var _hit_time := 1.0
var _side := 1.0
var shadow: Sprite2D
var collapse := false
var height := 0.0
var pose_index := -1
var _speed := 0.0
var _ground_time := 0.0
var _recover := 0.0
var _book_rest := 0.0
var _falling := false
var _landed := false


# One local voice follows the reader through levitation, interruption and fall.
var voice := AudioStreamPlayer2D.new()
var breath_wait := 5.5
var _breath_index := 0
var _hit_index := 0
var _voice_rng := RandomNumberGenerator.new()


func _vocal(cue: String, gain: float, pitch: float) -> void:
	voice.stop()
	voice.stream = Audio._load(Audio.SFX_DIR + "aldric_" + cue)
	voice.volume_db = gain
	voice.pitch_scale = pitch + _voice_rng.randf_range(-0.035, 0.035)
	voice.play()


func pain(ratio: float) -> void:
	_hit_index += 1
	var take := 1 + _hit_index % 2
	if ratio <= 0.3:
		take = 4 if ratio <= 0.1 or _hit_index % 2 == 1 else 3
	elif ratio <= 0.6:
		take += 1
	_vocal("hit" + str(take), lerpf(-2.0, -6.0, ratio), lerpf(0.94, 1.03, ratio))
	breath_wait = lerpf(1.05, 3.8, ratio)


func ritual_breath(delta: float) -> void:
	breath_wait -= delta
	if breath_wait > 0 or voice.playing or collapse:
		return
	var strain := clampf(1.0 - health + (0.2 if interrupted else 0.0), 0.0, 1.0)
	_breath_index += 1
	var gasp := strain >= 0.35 and _breath_index % 2 == 0
	var take := 1 + (_breath_index / 2) % 2 if gasp else (2 if strain >= 0.65 else 1)
	var gain := lerpf(-19.0, -5.5, strain) - (3.0 if gasp else 0.0)
	_vocal(("gasp" if gasp else "breath") + str(take), gain, 1.04 - strain * 0.09)
	breath_wait = lerpf(8.5, 1.45, strain) * _voice_rng.randf_range(0.89, 1.12)
	breath_wait = maxf(breath_wait, voice.stream.get_length() / voice.pitch_scale + 0.32)


func final_effort() -> void:
	_vocal("breath2", -5.0, 0.96)


func flinch() -> void:
	_hit_time = 0.0
	_side = -_side


func _ready() -> void:
	voice.bus = "SFX"
	voice.max_distance = 4200.0
	voice.attenuation = 0.7
	add_child(voice)
	_light.texture = FX.soft_tex()
	_light.texture_scale = 8.0
	_light.color = Color("ffcb85")
	add_child(_light)
	z_index = 2


func _process(delta: float) -> void:
	_hit_time += delta
	var down := interrupted or collapse
	if down and not _falling:
		_ground_time = 0.0
		_landed = false
		_speed = minf(0.0, _speed)
	elif not down and _falling:
		_recover = 0.62
		_speed = 0.0
	_falling = down
	_book_rest = move_toward(_book_rest, 1.0 if interrupted else 0.0, delta / (0.38 if interrupted else 0.62))
	if down:
		# Ballistic descent. Keep the floor contact fixed after impact.
		_speed -= 1360.0 * delta
		height = maxf(0.0, height + _speed * delta)
		pose_index = 1
		if height <= 0.0:
			if not _landed:
				if _speed < -115.0:
					Audio.sfx_at("thud",global_position,-10.0)
					FX.dust(get_parent().global_position,Color(0.70,0.64,0.77,0.32),4)
				_landed = true
				_speed = 0.0
			_ground_time += delta
			pose_index = 2 if _ground_time < 0.13 else 3
			if collapse and _ground_time > 0.32:
				pose_index = 4 if _ground_time < 0.52 else 5
	elif _recover > 0.0:
		_recover = maxf(0.0, _recover - delta)
		pose_index = 3 if _recover > 0.50 else (2 if _recover > 0.24 else 1)
	else:
		age += delta
		var rise := smoothstep(0.55, 2.15, age)
		var target := rise * (60.0 + 28.0 * health + 5.0 * sin(age * 2.15))
		# Damped spring softens changes of lift after a hit.
		_speed += (target - height) * 44.0 * delta
		_speed *= exp(-9.0 * delta)
		height = maxf(0.0, height + _speed * delta)
		pose_index = 0 if height > 9.0 else -1
	var recoil := sin(PI * minf(_hit_time / 0.34, 1.0))
	var airborne := smoothstep(0.0, 80.0, height)
	position = Vector2(_side * recoil * 12.0 + airborne * sin(age * 1.7) * 3.0, -height)
	rotation = airborne * (_side * 0.15 * recoil + 0.026 * sin(age * 1.9))
	modulate = Color.WHITE.lerp(Color("ff776e"), 0.65 * recoil)
	if is_instance_valid(shadow):
		var width := 280.0 if pose_index >= 4 else (206.0 if pose_index >= 2 else 164.0)
		shadow.scale = Vector2(width, 48.0).lerp(Vector2(115,32),airborne) / shadow.texture.get_size()
		shadow.modulate.a = lerpf(0.92,0.42,airborne)
		shadow.position.y = -5.0
	var turn := int((age + 1.43) / 2.85)
	if turn != _page:
		_page = turn
		Audio.sfx_at("book", global_position, -17.0, 0.06)
	_light.position = Vector2(0, -80)
	_light.energy = (0.22 + 0.05 * sin(age * 3.5)) * smoothstep(0.0, 0.6, age) * strength * (0.0 if down else 1.0)
	queue_redraw()


func _draw() -> void:
	var phase := fmod(age, 2.85)
	var index := clampi(int((phase - 0.35) * 3.6), 0, 6)
	var nod := 0.0
	if pose_index < 0:
		var pose: Rect2 = POSES[index]
		nod = 190.0 - pose.size.y
		var corner := Vector2(-pose.size.x * 0.5 + ANCHORS[index], -pose.size.y)
		draw_texture_rect_region(KING, Rect2(corner, pose.size), pose)
	else:
		var cell := Vector2(pose_index % 3, floori(pose_index / 3.0)) * 512.0
		var size := Vector2(0.50,0.50)
		if pose_index == 3:
			size.y += 0.009 * sin(_ground_time * 4.2)
		var base := Vector2(256,BASE[pose_index])
		if pose_index >= 2:
			CONTACT.paint(self, pose_index - 2)
		draw_texture_rect_region(FALL, Rect2(-base * size,Vector2(512,512) * size),Rect2(cell,Vector2(512,512)))
	var opening := smoothstep(0.0, 0.46, age) * strength
	if collapse:
		return
	opening = maxf(opening, _book_rest)
	if opening <= 0.0:
		return
	var center := Vector2(0, -79 + nod * 0.35 + 3.5 * sin(age * 3.5))
	var rest := smoothstep(0.0, 1.0, _book_rest)
	center = center.lerp(Vector2(119, -12),rest)
	draw_set_transform(center, 0.028 * sin(age * 2.2) + rest * 0.28, Vector2(0.35 + 0.65 * opening, opening * (1.0 - rest * 0.55)))
	# The viewer sees the outside covers. Only the leaf above the V is visible.
	if rest == 0.0:
		_draw_leaf(smoothstep(1.18, 2.12, phase))
	draw_texture_rect(BOOK, Rect2(-111,-67,222,125), false)
	draw_set_transform(Vector2.ZERO)


func _draw_leaf(turn: float) -> void:
	if turn <= 0.0 or turn >= 1.0:
		return
	var angle := turn * PI
	var lift := sin(angle)
	var side := cos(angle)
	var spine := Vector2(-1, -13)
	# Lag the outer corner as the page bends, with both ends inside the cover.
	var edge := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		var x := 43.0 * u * side + 8.0 * sin(PI * u) * lift
		var y := -17.0 * u - lift * (25.0 * u + 6.0 * sin(PI * u))
		edge.append(spine + Vector2(x, y))
	var paper := Color("ffedc5").lerp(Color("d8af79"), 0.48 * (1.0 - side))
	# Short strips stay well-defined as the leaf passes edge-on.
	for i in 12:
		var a := edge[i]
		var b := edge[i+1]
		if absf(a.x - b.x) < 0.01:
			continue
		draw_colored_polygon(PackedVector2Array([a,b,Vector2(b.x,-6),Vector2(a.x,-6)]),paper)
	draw_polyline(edge, Color("5e3831"), 2.8, true)
	draw_polyline(edge, Color("ffe4a1"), 1.35, true)
	draw_circle(edge[12], 2.2 * lift, Color(1.0,0.92,0.65,lift))
