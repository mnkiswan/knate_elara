extends Resident
## The roaming colony cast, including Mabli, Ollo and Perrin. Stall merchants
## remain separate scene NPCs. Each sheet has four people in eight poses.
const Stories := preload("res://src/world/colony_stories.gd")
const Regions := preload("res://src/actors/colony_regions.gd")
const SHEETS := [
	preload("res://assets/characters/villagers/heartwood_0.png"),
	preload("res://assets/characters/villagers/heartwood_1.png"),
	preload("res://assets/characters/villagers/heartwood_2.png"),
	preload("res://assets/characters/villagers/heartwood_3.png"),
	preload("res://assets/characters/villagers/heartwood_4.png"),
	preload("res://assets/characters/villagers/heartwood_5.png"),
]
const CAST := [
	"Nettle", "Bluebell", "Bud", "Little Wick",
	"Rowan", "Reed", "Lark", "Burr",
	"Tilly", "Pippin", "Moss-Bean", "Little Moth",
	"Thistle", "Fennel", "Sorrel", "Daisy",
	"Pebble", "Twig", "Burdock", "Minnow",
	"Juniper", "Mabli", "Ollo", "Perrin",
]
const HEIGHTS := [119, 115, 117, 112, 161, 167, 156, 164, 113, 122, 110, 115,
	165, 163, 156, 118, 114, 161, 117, 110, 160, 158, 164, 166]
var _child := false
var _task_time := 0.0
var _next_task := 0.0


func _ready() -> void:
	var index := CAST.find(display_name)
	assert(index >= 0, "Unknown colony resident " + display_name)
	_child = display_name in Stories.CHILDREN
	folk = display_name.to_snake_case()
	body_height = HEIGHTS[index]
	shadow_size = Vector2(58, 18) if _child else Vector2(82, 24)
	var spr := AnimatedSprite2D.new()
	spr.name = "Sprite"
	var sheet: Texture2D = SHEETS[index / 4]
	var row: Array = Regions.ROWS[index]
	var poses: Array[AtlasTexture] = []
	for bounds in row:
		var tex := AtlasTexture.new()
		tex.atlas = sheet
		tex.filter_clip = true
		tex.region = Rect2(bounds[0], bounds[1], bounds[2], bounds[3])
		poses.append(tex)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_clip(frames, poses, "idle_down", [0, 1, 0], 1.0, [2.0, 0.14, 0.8])
	_clip(frames, poses, "run_down", [2, 0, 2, 0], 7.0)
	_clip(frames, poses, "run_right", [3, 4], 6.0)
	_clip(frames, poses, "run_up", [5, 5], 4.0)
	_clip(frames, poses, "work_down", [0, 6, 7, 6, 0], 1.0, [0.15, 0.42, 0.64, 0.46, 0.22])
	spr.sprite_frames = frames
	spr.animation = "idle_down"
	# Use the same uniform scale throughout a row, including crouched frames.
	spr.scale = Vector2.ONE * (body_height / poses[0].get_height())
	add_child(spr)
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18 if _child else 24
	feet.shape = circle
	feet.position.y = -6
	add_child(feet)
	super._ready()
	_next_task = randf_range(1.0, 3.5)
	sprite.frame_changed.connect(_align_frame)
	sprite.animation_changed.connect(_align_frame)
	_align_frame()
	sprite.frame_progress = randf()


func _clip(frames: SpriteFrames, poses: Array[AtlasTexture], clip: String, order: Array, speed: float, durations := []) -> void:
	frames.add_animation(clip)
	frames.set_animation_speed(clip, speed)
	for i in order.size():
		frames.add_frame(clip, poses[order[i]], durations[i] if durations else 1.0)


func _align_frame() -> void:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	sprite.offset.y = -tex.get_height() * 0.5 + 4
	if sprite.animation == &"run_down":
		sprite.flip_h = sprite.frame >= 2
	elif sprite.animation == &"run_up":
		sprite.flip_h = sprite.frame == 1


func _animate(delta: float) -> void:
	if Director.busy:
		_task_time = 0
		play_anim("idle")
		return
	if velocity.length() > 20:
		set_facing(velocity)
		play_anim("run", false, clampf(velocity.length() / 120.0, 0.8, 1.65))
		_align_frame()
		return
	_next_task -= delta
	if _next_task <= 0.0:
		_task_time = 1.89
		_next_task = randf_range(7.0, 12.0) if _child else randf_range(3.2, 5.5)
		_wait = maxf(_wait, _task_time + 0.15)
	if _task_time > 0:
		_task_time -= delta
		play_anim("work")
	else:
		play_anim("idle")
