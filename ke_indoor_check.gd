extends Node
func _ready():
	Game.room_preview=true
	Game.flags.clear()
	Game.inventory.clear()
	Game.coins=85
	Game.set_flag("first_bed","bench")
	Game.set_flag("tour_market")
	Game.set_flag("life_step","rest")
	Game.set_flag("roam_morning_1")
	Game.next_spawn="start"
	Game.current_level_id="living_room"
	for id in ["rice","flour","carrot","apple","egg","mushroom","fish","ember_root","cinnamon"]:
		Game.set_flag("pantry_"+id,2)
	Game.set_flag("home_decor",{"Kitchen table":6,"Window ledge":3,"Kitchen counter":0,"Breakfast nook":5,"Wall shelf":7,"Bedside stool":1,"Dining table":4,"Window seat":2})
	var room=load(Game.LEVELS.living_room).instantiate()
	add_child(room)
	room.player.position=Vector2(768,856)
	room.camera.snap_to_target()
	room.buddy.position=Vector2(1000,953)
	room.buddy.reset_trail()
	await snap("living_room")
	print("BED ",room.player._focus.prompt)
	room.player._focus.interact(room.player)
	await get_tree().create_timer(0.27).timeout
	print("CHOICES ",UI.dialogue._choices.get_child_count())
	UI.dialogue.choice_made.emit(0)
	await snap("sleep")
	await get_tree().create_timer(3.8).timeout
	print("MORNING ",Jobs.day()," ",room.player.position," ",room.player.visible," ",Director.busy)
	get_tree().quit()
func snap(key):
	await get_tree().create_timer(1.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/GameProject/FOTF/Backups/ElaraHouse-20261213/"+key+".png")
