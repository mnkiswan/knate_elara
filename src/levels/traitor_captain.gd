extends AnimatedSprite2D
## Foot pivots in source pixels keep the planted boot steady through the stride.
const FRONT := preload("res://assets/levels/prologue/cast/captain_front.png")
const FRONT_ROOTS := [
	Vector2(228,475),Vector2(727,469),Vector2(1216,469),
	Vector2(222,987),Vector2(722,978),Vector2(1220,976)
]
const RUN := preload("res://assets/levels/prologue/cast/captain_sprint.png")
const BLADE := preload("res://assets/levels/prologue/cast/captain_strike.png")
const RUN_ROOTS := [
	Vector2(235,411), Vector2(675,400), Vector2(1120,403), Vector2(1562,390),
	Vector2(235,837), Vector2(674,843), Vector2(1117,851), Vector2(1562,847)
]
const BLADE_ROOTS := [
	Vector2(247,398), Vector2(686,396), Vector2(1120,398), Vector2(1543,400),
	Vector2(199,823), Vector2(631,831), Vector2(1086,830), Vector2(1566,837)
]


func _ready() -> void:
	centered = false
	scale = Vector2.ONE * 0.60
	sprite_frames = SpriteFrames.new()
	_clip(&"sprint", RUN, [0,1,2,3,4,5,6,7], 15.0, true)
	_clip(&"pursuit", FRONT, [0,1,2,3,4,5], 12.0, true)
	_clip(&"windup", BLADE, [0,1,2,3], 8.33)
	_clip(&"slash", BLADE, [4,5], 7.0)
	_clip(&"recover", BLADE, [6,7,0], 7.5)
	frame_changed.connect(_plant)
	animation_changed.connect(_plant)
	play("sprint")


func _clip(clip: StringName, sheet: Texture2D, indices: Array, fps: float, loop := false) -> void:
	sprite_frames.add_animation(clip)
	sprite_frames.set_animation_loop(clip, loop)
	sprite_frames.set_animation_speed(clip, fps)
	for index: int in indices:
		var cel := AtlasTexture.new()
		cel.atlas = sheet
		cel.region = Rect2((index % 4)*443, (index >> 2)*444, 443, 443)
		if sheet == FRONT:
			cel.region = Rect2((index%3)*512, floori(index/3.0)*512, 512,512)
		cel.filter_clip = true
		var root: Vector2 = RUN_ROOTS[index] if sheet == RUN else BLADE_ROOTS[index]
		if sheet == FRONT:
			root = FRONT_ROOTS[index]
		cel.set_meta("pivot", root - cel.region.position)
		sprite_frames.add_frame(clip,cel)


func _plant() -> void:
	scale = Vector2.ONE * (0.49 if animation == &"pursuit" else 0.60)
	if frame < sprite_frames.get_frame_count(animation):
		offset = -Vector2(sprite_frames.get_frame_texture(animation,frame).get_meta("pivot"))
