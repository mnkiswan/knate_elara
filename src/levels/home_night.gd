extends Node2D
## Dinner and optional free-play sleep share the same two beds.
const WAKE := preload("res://assets/levels/tree_home/waking.png")
const NIGHT := Color(0.42,0.46,0.73)
var quilts: Array[ShaderMaterial] = []
var sleepers: Array[Sprite2D] = []
var guests: Array[Actor] = []
var pillows: Array[Vector2] = []
var sides: Array[Vector2] = []

func _cloth(value: float, index: int, parameter: String) -> void:
	quilts[index].set_shader_parameter(parameter,value)

func _pose(index: int, frame: int) -> void:
	var s := sleepers[index]
	var elf := int(s.get_meta("elf"))
	var size := WAKE.get_size()/Vector2(4,2)
	s.region_rect = Rect2((Vector2(frame,elf)*size).floor(),size.floor())
	s.position = pillows[index]+Vector2(0,[0,-2,-11,-17][frame])

func _bed(room: Level, actor: Actor, elf: bool) -> void:
	guests.append(actor)
	var x: float = room.get_node("ElaraBed").position.x if elf else 729.0
	pillows.append(Vector2(x,534))
	sides.append(Vector2(x+177,692))
	var s := Sprite2D.new()
	s.texture = WAKE
	s.set_meta("elf",elf)
	s.region_enabled = true
	s.region_filter_clip_enabled = true
	s.scale = Vector2.ONE*0.345
	s.hide()
	add_child(s)
	sleepers.append(s)
	_pose(sleepers.size()-1,0)
	# Draw the folded edge above the sleeper and below the bedposts.
	var quilt := Sprite2D.new()
	quilt.texture = room.get_node("Ground/Painting").texture
	quilt.region_enabled = true
	quilt.region_rect = Rect2(619,534,220,174)
	quilt.position = Vector2(x,621)
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://shaders/home_quilt.gdshader")
	cloth.set_shader_parameter("release",1.0)
	quilt.material = cloth
	quilts.append(cloth)
	quilt.z_index = 1
	add_child(quilt)

func play(room: Level, after_day: int) -> void:
	UI.hud_visible(false)
	z_index = 3
	_bed(room,room.player,room.player_character=="elara")
	if room.buddy: _bed(room,room.buddy,room.player_character!="elara")
	var walks := []
	for i in guests.size():
		var guest := guests[i]
		guest.scripted = true
		guest.velocity = Vector2.ZERO
		walks.append([guest,[Vector2(sides[i].x,907+54*i),sides[i]]])
	room.camera.pan_to(Vector2(957,630),1.65,1.46)
	room.set_tint(Color(0.72,0.63,0.74),1.35)
	Audio.stop_music(1.3)
	await Director.walk_all(walks,232)
	for guest in guests: guest.face(Vector2.LEFT)
	await Director.wait(0.18)
	await UI.fade_out(0.46)
	for i in guests.size():
		guests[i].hide()
		sleepers[i].show()
		quilts[i].set_shader_parameter("release",0.0)
	room.set_tint(NIGHT,0.06)
	await UI.fade_in(0.5)
	var breath := create_tween().set_parallel()
	for i in guests.size():
		breath.tween_method(_cloth.bind(i,"breath"),0.0,2.3,0.72+i*0.1).set_trans(Tween.TRANS_SINE)
		breath.tween_property(sleepers[i],"position:y",531,0.72+i*0.1).set_trans(Tween.TRANS_SINE)
	await breath.finished
	Audio.forest_weather(false,true)
	Audio.play_ambience("")
	await UI.fade_out(0.5)
	# The saved checkpoint remains on the previous evening until sunrise.
	if after_day == 1:
		Game.set_flag("first_supper","")
		Life.start_calendar()
	elif after_day > 1:
		if Life.day() == after_day: Life.advance_to(after_day+1)
		Game.flags.erase("bedtime_day")
	else:
		Jobs.new_day()
	room.set_tint(Color(1.0,0.79,0.61),0.32)
	Audio.play_music("glade_wakeup",0.45,-4.0,false)
	await UI.fade_in(0.88)
	room.set_tint(Life.MORNING_TINT,2.2)
	for f in [1,2,3]:
		for i in guests.size():
			_pose(i,f)
			create_tween().set_trans(Tween.TRANS_SINE).tween_method(_cloth.bind(i,"lift"),[0.0,0.0,0.14,0.62][f],[0.0,0.14,0.62,1.0][f],0.32)
			await Director.wait(0.13)
		await Director.wait(0.26 if f < 3 else 0.45)
	# Sit up, swing out on the open side and stand with feet on the floor.
	var get_up := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in guests.size():
		var guest := guests[i]
		var s := sleepers[i]
		_pose(i,3)
		guest.position = sides[i]-Vector2(72,60)
		guest.face(Vector2.DOWN)
		guest.modulate.a = 0
		guest.show()
		var delay := 0.15*i
		get_up.tween_method(_cloth.bind(i,"release"),0.0,1.0,0.27).set_delay(delay+0.34)
		get_up.tween_property(s,"position",sides[i]-Vector2(75,158),0.34).set_delay(delay)
		get_up.tween_property(s,"modulate:a",0.0,0.16).set_delay(delay+0.18)
		get_up.tween_property(guest,"modulate:a",1.0,0.18).set_delay(delay+0.18)
		get_up.tween_property(guest,"position",sides[i],0.36).set_delay(delay+0.18)
	await get_up.finished
	walks.clear()
	for i in guests.size():
		var guest := guests[i]
		guest.heal(guest.max_hp)
		walks.append([guest,[Vector2(sides[i].x,845),Vector2(1010+130*i,936)]])
	Game.refill_flasks()
	room.camera.pan_to(Vector2(1020,920),1.26,1.25)
	await Director.walk_all(walks,222)
	for guest in guests: guest.scripted = false
	if room.buddy:
		room.buddy.reset_trail()
		room.player.face(room.buddy)
		room.buddy.face(room.player)
	if after_day == 0: await room.camera.zoom_to(room.camera_zoom,0.45)
