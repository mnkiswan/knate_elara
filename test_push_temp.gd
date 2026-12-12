extends Node
var room
var a
func _ready():
	Game.room_preview=true
	Game.flags.clear()
	Game.current_level_id="vault"
	Game.next_spawn="start"
	Game.set_flag("vault_cleared")
	Game.set_flag("vault_thorn")
	room=load(Game.LEVELS.vault).instantiate()
	add_child(room)
	a=room.player
	for i in 150:
		await get_tree().process_frame
		if UI.dialogue._waiting: UI.dialogue._advance()
		if not room.blocks[0].locked:break
	assert(not room.blocks[0].locked)
	var b=room.blocks[0]
	a.position=b.position+Vector2(86,0)
	room.camera.snap_to_target()
	await get_tree().create_timer(3.5).timeout
	Input.action_press("move_left")
	await get_tree().create_timer(0.46).timeout
	RenderingServer.force_draw()
	var img=get_viewport().get_texture().get_image()
	img.save_png("C:/Users/vkrm0/Downloads/CrystalStance.png")
	var pos=get_viewport().get_canvas_transform()*a.global_position
	img.get_region(Rect2i(Vector2i(pos)-Vector2i(230,220),Vector2i(400,310))).save_png("C:/Users/vkrm0/Downloads/KnateFramesCheck.png")
	get_tree().quit()
