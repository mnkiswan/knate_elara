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
	for i in 350:
		await get_tree().process_frame
		if UI.dialogue._waiting: UI.dialogue._advance()
		if not room.blocks[0].locked:break
	assert(not room.blocks[0].locked)
	var b=room.blocks[0]
	for dir in ["left","right","down","up"]:
		await hold(b,dir,1)
		room._reset()
	print("Four directions passed")
	for i in 3:
		b=room.blocks[i]
		if i!=1:await hold(b,"left" if i==0 else "right",2)
		await hold(b,"down",6)
	for i in 200:
		await get_tree().process_frame
		if UI.dialogue._waiting: UI.dialogue._advance()
	assert(Game.flag("vault_open"))
	for block in room.blocks:assert(block.locked)
	print("Solved and locked")
	get_tree().quit()
func hold(b,key,count):
	var dir={"left":Vector2.LEFT,"right":Vector2.RIGHT,"up":Vector2.UP,"down":Vector2.DOWN}[key]
	var start=b.position
	a.position=start-dir*85.0
	a.velocity=Vector2.ZERO
	await get_tree().create_timer(0.15).timeout
	Input.action_press("move_"+key)
	await get_tree().create_timer(0.24).timeout
	print(key," stance ",a.sprite.scale," ",a.position)
	assert(a.sprite.scale.y<1.0 and start==b.position)
	for i in 240:
		await get_tree().process_frame
		if (b.position-start).length()>96*count-50:break
	if count==6:await get_tree().create_timer(0.7).timeout
	Input.action_release("move_"+key)
	await get_tree().create_timer(0.55).timeout
	print("movement ",b.position-start)
	assert(b.position==start+dir*96.0*count and is_equal_approx(a.sprite.scale.y,1.0))
