extends Node
## Articulates the supplied four drawn views at runtime. SpriteFrames provides
## timing and strike events; the shader moves feet, upper body and accessories.

const SHADER := preload("res://shaders/snow_actor.gdshader")
const CANVAS := Vector2i(576, 608)
const ART_HEIGHT := 492.0
const BANK_LIMIT := 14
const DIRECTIONS := ["down", "right", "left", "up"]
const CLIPS := {
	"idle": [24, 11.0, true, 0], "walk": [12, 16.0, true, 1],
	"run": [10, 20.0, true, 2], "work": [18, 14.0, true, 3],
	"talk": [14, 17.0, true, 4], "windup": [12, 20.0, true, 5],
	"hurt": [8, 20.0, false, 6], "attack": [9, 20.0, false, 7],
	"cast": [12, 20.0, false, 8], "rest": [22, 11.0, true, 9],
	"death": [11, 20.0, false, 10], "sniff": [16, 13.0, true, 11],
}

static var _bank := {}
var actor: Actor
var base_position := Vector2.ZERO
var activity := 0
var quadruped := false


static func make_sprite(sheet: Texture2D, height: float) -> AnimatedSprite2D:
	var key := sheet.resource_path
	if not _bank.has(key):
		_bank[key] = _make_clips(sheet)
		if _bank.size() > BANK_LIMIT:
			_bank.erase(_bank.keys()[0])
	var node := AnimatedSprite2D.new()
	node.name = "Sprite"
	node.sprite_frames = _bank[key]
	node.scale = Vector2.ONE * height / ART_HEIGHT
	node.position.y = -(CANVAS.y * 0.5 - 38.0) * node.scale.y
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return node


static func _make_clips(sheet: Texture2D) -> SpriteFrames:
	var image := sheet.get_image()
	var cell := image.get_size() / 2
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for view in range(4):
		var part := image.get_region(Rect2i(Vector2i(view % 2, view / 2) * cell, cell))
		part.convert(Image.FORMAT_RGBA8)
		var pixels := part.get_data()
		var low := cell
		var high := Vector2i(-1, -1)
		for y in range(cell.y):
			for x in range(cell.x):
				if pixels[(y * cell.x + x) * 4 + 3] > 140:
					var point := Vector2i(x, y)
					low = low.min(point)
					high = high.max(point)
		if high.x >= low.x and high.y >= low.y:
			part = part.get_region(Rect2i(low, high - low + Vector2i.ONE))
		var ratio := minf(ART_HEIGHT / part.get_height(), 460.0 / part.get_width())
		part.resize(roundi(part.get_width() * ratio), roundi(part.get_height() * ratio), Image.INTERPOLATE_LANCZOS)
		var padded := Image.create_empty(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
		padded.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()),
			Vector2i((CANVAS.x - part.get_width()) / 2, CANVAS.y - 38 - part.get_height()))
		var art := ImageTexture.create_from_image(padded)
		for clip: String in CLIPS:
			var animation := StringName(clip + "_" + str(DIRECTIONS[view]))
			var spec: Array = CLIPS[clip]
			frames.add_animation(animation)
			frames.set_animation_speed(animation, spec[1])
			frames.set_animation_loop(animation, spec[2])
			for frame in range(spec[0]):
				frames.add_frame(animation, art)
	return frames


func install(on_actor: Actor, work_style := 0, animal := false) -> void:
	name = "Motion"
	actor = on_actor
	activity = work_style
	quadruped = animal
	base_position = actor.sprite.position
	# The view is nudged every rendered frame, so it must not be physics-interpolated.
	actor.sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	actor.mat.shader = SHADER
	actor.mat.set_shader_parameter("noise_tex", FX.noise_tex())
	actor.mat.set_shader_parameter("activity", activity)
	actor.mat.set_shader_parameter("quadruped", quadruped)
	actor.add_child(self)


func _process(delta: float) -> void:
	var view := actor.sprite
	var name_ := String(view.animation)
	var clip := name_.get_slice("_", 0)
	var spec: Array = CLIPS.get(clip, CLIPS["idle"])
	var phase_value := (view.frame + view.frame_progress) / float(spec[0])
	var mode: int = spec[3]
	var side := 1.0 if name_.ends_with("_right") else (-1.0 if name_.ends_with("_left") else 0.0)
	actor.mat.set_shader_parameter("phase", phase_value)
	actor.mat.set_shader_parameter("pose", mode)
	actor.mat.set_shader_parameter("side", side)
	var bounce := pow(absf(sin(phase_value * TAU)), 1.3)
	var offset := Vector2.ZERO
	var angle := 0.0
	match clip:
		"walk", "run":
			offset.y = -bounce * actor.body_height * (0.044 if clip == "walk" else 0.074)
			angle = side * (0.038 if clip == "walk" else 0.085)
		"attack":
			offset = actor.facing * sin(phase_value * PI) * actor.body_height * 0.17
			angle = side * sin(phase_value * PI) * 0.21
		"hurt":
			angle = -side * sin(phase_value * PI) * 0.13
		"rest":
			offset.y = actor.body_height * 0.032
		"death":
			angle = lerpf(0.0, side if side != 0.0 else 0.6, phase_value) * 0.56
	view.position = view.position.lerp(base_position + offset, minf(delta * 22.0, 1.0))
	view.rotation = lerpf(view.rotation, angle, minf(delta * 24.0, 1.0))
