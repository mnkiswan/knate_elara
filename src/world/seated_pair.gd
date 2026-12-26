extends Node2D
## Seat anchors are points on the cushion, independent of floor collisions.
const SHEET := preload("res://assets/characters/seated.png")
const FOOD := preload("res://assets/characters/eating.png")
const X := [0,314,627,941,1254]
const Y := [0,320,630,943,1254]
const CENTERS := [[157,471,785,1098],[156,470,784,1098],[159,475,785,1100],[149,462,775,1089]]
const HIPS := [[244,244,244,244],[555,555,555,555],[869,869,869,869],[1181,1181,1181,1181]]
var actors := []

static func place(lvl: Level, left: Vector2, right: Vector2, left_dir := 0, right_dir := 0) -> Node2D:
	var scene := new()
	scene.z_index = 3
	lvl.world.add_child(scene)
	scene.actors = [lvl.player]
	if lvl.buddy: scene.actors.append(lvl.buddy)
	for actor in scene.actors:
		actor.hide()
		var elf: bool = (actor == lvl.player) == (lvl.player_character == "elara")
		scene._seat(elf,right if elf else left,right_dir if elf else left_dir)
	return scene

func _seat(elf: bool, anchor: Vector2, direction: int) -> void:
	var row := (2 if elf else 0) + int(direction != 0)
	var frames := SpriteFrames.new()
	_clip(frames,"default",SHEET,row,[0,1,2,0,3,1],[1.25,0.52,0.13,0.46])
	frames.add_animation("eat")
	_clip(frames,"eat",FOOD,row,[0,1,2,3],[0.36,0.19,0.31,1.06])
	var pose := AnimatedSprite2D.new()
	pose.name = 'Elara' if elf else 'Knate'
	pose.sprite_frames = frames
	pose.position = anchor
	pose.offset = Vector2(0,-77)
	pose.scale = Vector2.ONE * (0.54 if elf else 0.56)
	pose.flip_h = direction < 0
	pose.speed_scale = 0.92 if elf else 1.06
	add_child(pose)
	pose.play("default")
	if elf: pose.set_frame_and_progress(1,0.1)

func _exit_tree() -> void:
	for actor in actors:
		if is_instance_valid(actor): actor.show()

func _clip(frames: SpriteFrames, clip: StringName, sheet: Texture2D, row: int, order: Array, timing: Array) -> void:
	frames.set_animation_speed(clip,1)
	for i in order:
		var cell := AtlasTexture.new()
		cell.atlas = sheet
		cell.region = Rect2(X[i],Y[row],X[i+1]-X[i],Y[row+1]-Y[row])
		cell.filter_clip = true
		var dx: int = 168 - (int(CENTERS[row][i])-X[i])
		var dy: int = 245 - (int(HIPS[row][i])-Y[row])
		cell.margin = Rect2(dx,dy,336-cell.region.size.x,336-cell.region.size.y)
		frames.add_frame(clip,cell,timing[i])


func eat() -> void:
	for child in get_children():
		if child is AnimatedSprite2D:
			child.play("eat")
			if child.name == "Elara":
				child.set_frame_and_progress(3,0.68)
	# Let both finish a bite before the dialogue or narration can be advanced.
	await get_tree().create_timer(1.55,false).timeout
