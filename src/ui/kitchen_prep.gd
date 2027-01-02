extends Node2D
## Two cooks share a worktop. All progress is local until the dish is served.
signal finished(success: bool)
# The open side of the L runs from x=1507 to 1790. Use the same
# two seats for walking, boards, burners and steam.
const LEFT_X := 1578
const RIGHT_X := 1716
const LEFT_PREP := Vector2(LEFT_X,765)
const RIGHT_PREP := Vector2(RIGHT_X,765)
const PREP_FOCUS := Vector2(1647,703)
const AISLE := 1850
const T := preload("res://src/ui/theme_builder.gd")
const SHEET := preload("res://assets/characters/cooking.png")
const KNIVES := [preload("res://assets/audio/sfx/knife_board_0.wav"), preload("res://assets/audio/sfx/knife_board_1.wav"), preload("res://assets/audio/sfx/knife_board_2.wav")]
const Cinema := preload("res://src/ui/pie_cinema.gd")
var cinema: Cinema
var mixed_food: Array[Texture2D] = []
var motion := preload("res://src/ui/kitchen_motion.gd").new()
var cue_label: Label
const DOUGH := preload("res://assets/characters/pie_knead_cut.png")
const PIES := preload("res://assets/characters/pie_fold_bake.png")
const TRAY := preload("res://assets/audio/sfx/plate_on.wav")
const LIFT := preload("res://assets/audio/sfx/plate_off.wav")
var crusts: Array[Polygon2D] = []
var stage := "ready"
var dish: String
var story: bool
var strokes := 0
var elapsed := 0.0
var held := false
var locked := true
var cancelled := false
const TASKS := preload("res://assets/characters/kitchen_tasks.png")
var room: Level
var cooks: Array[Actor] = []
var poses: Array[Sprite2D] = []
var knate: Sprite2D
var elara: Sprite2D
var action: Label
var hint: Label
var track: ColorRect
var fill: ColorRect
var zone: ColorRect
var pin: ColorRect
var bowl: AudioStreamPlayer
var pan: AudioStreamPlayer
var knife: AudioStreamPlayer
var station: Control
var steam: Array[Sprite2D] = []
var groceries: Array[Sprite2D] = []


func _box(parent: Node, rect: Rect2, color: Color) -> ColorRect:
	var box := ColorRect.new()
	parent.add_child(box)
	box.position = rect.position
	box.size = rect.size
	box.color = color
	return box


func _label(y: int, size: int, color: Color) -> Label:
	var label := T.label("", size, color, null, 7)
	station.add_child(label)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0, y)
	label.size = Vector2(900, size + 18)
	return label


func _art(tex: Texture2D, pos: Vector2, width: float) -> Sprite2D:
	var pic := Sprite2D.new()
	pic.texture = tex
	pic.position = pos
	pic.scale = Vector2.ONE * width / tex.get_width()
	add_child(pic)
	return pic


func _sound(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	sound.volume_db = db
	sound.bus = "SFX"
	add_child(sound)
	return sound


func _show_actors() -> void:
	for i in cooks.size():
		cooks[i].sprite.show()
		poses[i].hide()


const Steps := preload("res://src/ui/supper_steps.gd")
var guiding := false
var pressed := false
var route_ready := false
var partner_cue: Label
var step_index := -1
var portion := 0.0


func _partner_walk(path: Array) -> void:
	await Director.walk_path(room.buddy, path, 375 if stage == "carry" else 238)
	room.buddy.face(room.player)
	route_ready = true


# Keep the camera and steering on Knate. Only the last few pixels are
# aligned to the artwork after the player accepts the station.
func _reach(left: Vector2, right: Vector2, focus: Vector2, title: String) -> void:
	_show_actors()
	guiding = true
	pressed = false
	held = false
	stage = "approach"
	station.show()
	track.hide()
	action.text = title
	var path := []
	if room.buddy:
		var p := room.buddy.position
		if p.x < 1375 and p.y < 945:
			path.append(Vector2(1250, 1070))
		if p.y > 850 or p.x < 1375:
			if p.x < 1825: path.append(Vector2(AISLE, 1070))
			path.append(Vector2(AISLE, 725))
	path.append(right)
	route_ready = not room.buddy
	if room.buddy: _partner_walk(path)
	var lead := room.player
	lead.kitchen_walk = true
	UI.touch.kitchen_walk(true)
	lead.scripted = false
	await room.camera.resume_follow(0.32)
	var time := 0.0
	while not cancelled:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
		var offset := left - lead.position
		var near := offset.length() < 100 and lead.position.x > 1480
		var turn := "left" if offset.x < 0 else "right"
		if absf(offset.y) > absf(offset.x):
			turn = "up" if offset.y < 0 else "down"
		if (lead.position.x < 1375 or (lead.position.y > 975 and lead.position.x < 1825)):
			turn = "down around the desk" if lead.position.y < 975 else "right along the desk"
		hint.text = "Walk " + turn + " to the " + title.to_lower() if not near else ("Tap Use to begin" if UI.touch_mode() else "E / A or click to begin")
		if route_ready and room.buddy:
			room.buddy.face(lead)
			if not near and time > 5.0: hint.text = "Elara: This way, Knate. Walk " + turn + "."
		if near and pressed: break
		pressed = false
	lead.kitchen_walk = false
	UI.touch.kitchen_walk(false)
	lead.scripted = true
	lead.velocity = Vector2.ZERO
	station.hide()
	guiding = false
	if not cancelled:
		Director.pan(focus, 0.55, 1.58)
		await Director.walk(lead, left, 192)
	while not route_ready:
		await get_tree().physics_frame
	for cook in cooks: cook.face(Vector2.DOWN)
	held = false
	pressed = false


# Recipe group -> first use. Index the recipe group rather than the
# preferred item, so fruit and fish substitutions keep their own artwork.
const FIRST_USE := {
	"pilaf": [0,1,2], "porridge": [2,5,0], "fruit_salad": [0,1,3,2],
	"garden_omelet": [4,0,1], "herb_trout": [0,1,0], "curry": [0,1,3,4],
	"berry_tart": [0,6,6], "apple_cakes": [0,2,2,2], "honey_pancakes": [2,9,4,0],
	"mushroom_broth": [3,9,0,0], "tomato_rice": [0,1,6], "veg_stew": [0,1,3,5]
}


func _bring(portions: Array, stove: bool) -> void:
	var helper := room.buddy
	var origin := helper.position
	helper.sprite.show()
	elara.hide()
	if stove:
		await Director.walk(helper, Vector2(1620, 694), 335)
	helper.face(Vector2.LEFT)
	Audio.sfx("rustle", -11)
	var lift := create_tween().set_parallel()
	for i in portions.size():
		var item: Sprite2D = portions[i]
		lift.tween_property(item, "global_position", helper.global_position + Vector2(-34+i*27,-73), 0.31)
		lift.tween_property(item, "scale", item.scale * 0.68, 0.31)
	await lift.finished
	for item in portions: item.reparent(helper)
	if stove: await Director.walk(helper, origin, 335)
	helper.face(room.player)
	var pass_food := create_tween().set_parallel()
	for i in portions.size():
		var item: Sprite2D = portions[i]
		item.reparent(self)
		pass_food.tween_property(item,"position",room.player.position+Vector2(32+i*32,-85),0.28)
	await pass_food.finished
	for item in portions: item.hide()
	route_ready = true


func _daily_recipe() -> bool:
	var instructions: Array = Steps.PLANS[dish]
	partner_cue = _label(-48, 23, T.LEAF)
	var last := -1
	for i in instructions.size():
		var part: Array = instructions[i]
		var site: int = part[0]
		if site != last:
			partner_cue.text = ""
			match site:
				Steps.BOARD:
					await _reach(LEFT_PREP, RIGHT_PREP, PREP_FOCUS,"Preparation counter")
				Steps.STOVE:
					await _reach(Vector2(1614,524),Vector2(1750,524),Vector2(1675,470),"Kitchen stove")
			if cancelled: break
			station.show()
			last = site
		step_index = i
		await _do_step(part, instructions.size())
		if cancelled: break
	if serving and not cancelled:
		for item in groceries: item.hide()
		partner_cue.text = ""
		return await _deliver()
	return not cancelled


# Advice belongs to a particular beat, so it never queues up after
# the cook has already moved on. Leave quiet stretches between tips.
const NOTES := {
	"pilaf": {1:"Hollis leaves the caps thick. I like the way they brown.", 10:"Hear that little crackle? That's the part we fought over as kids."},
	"porridge": {0:"One melts into the rice. The other stays in little bites.", 6:"Mum let me draw the spiral. Your turn."},
	"fruit_salad": {1:"Save that juice for the dressing.", 6:"Fold from underneath so the fruit keeps its shape."},
	"herb_trout": {0:"Blot the skin again. That's how we get it crisp.", 6:"See the edge lift? Slip the spatula under there."},
	"garden_omelet": {2:"When the juice thickens, I'll take the pan.", 8:"Leave half bare. That's our lid."},
	"curry": {3:"Keep those spices moving. They catch quickly.", 6:"Slide the fish in along the side of the pot."},
	"berry_tart": {1:"Just enough to hold it together.", 9:"Over, under. I'll lift the next strip."},
	"apple_cakes": {0:"How thin did your grandfather cut his?", 6:"Let the extra batter drip back into my bowl."},
	"honey_pancakes": {4:"Five minutes. Enough time to find where I put the honey.", 7:"Watch the edges. The middle will still be soft."},
	"mushroom_broth": {6:"Those little brown bits are where the flavour is.", 9:"Small strips. They'll swell in the broth."},
	"tomato_rice": {3:"Cut side down. Leave them until the edges colour.", 9:"I'll take the crispy bits on the left."},
	"veg_stew": {7:"Stop when the flour disappears.", 9:"Leave that lid on. The steam does the work."}
}


func _do_step(part: Array, total: int) -> void:
	var kind: int = part[1]
	var stove: bool = part[0] == Steps.STOVE
	var count: int = part[3] if part.size() > 3 else (4 if kind == Steps.CUT else 1)
	var move: String = ["cut","mix","pour","turn","place","heat","timer"][kind]
	var task := str(part[2]).to_lower()
	if task.begins_with("raise the heat"): move = "heat"
	elif task.begins_with("lift"): move = "lift"
	elif task.begins_with("fold"): move = "fold"
	elif task.begins_with("mash") or task.begins_with("crack"): move = "press"
	elif task.begins_with("roll"): move = "roll"
	elif task.begins_with("knead"): move = "knead"
	elif task.begins_with("mix "): move = "mix"
	elif task.begins_with("weave"): move = "brush"
	var partner: String = NOTES[dish].get(step_index, "")
	partner_cue.text = ""
	stage = "recipe"
	action.text = "%d/%d    %s" % [step_index+1,total,part[2]]
	action.add_theme_font_size_override("font_size",25)
	track.show()
	fill.show()
	zone.hide()
	pin.hide()
	pressed = false
	held = false
	guiding = true
	strokes = 0
	portion = 0.0
	var clock := 0.0
	var idle := 0.0
	var beat := 0.0
	var started := false
	var partner_time := 0.0
	var portions := []
	if room.buddy:
		var groups: Array = HomeLife.RECIPES[dish].need
		for i in groups.size():
			if FIRST_USE[dish][i] != step_index: continue
			for item in groceries:
				if item.get_meta("ingredient") in groups[i][0]: portions.append(item)
	if not portions.is_empty():
		for ingredient in portions:
			var icon := Items.icon(ingredient.get_meta("ingredient"))
			if icon and not mixed_food.has(icon): mixed_food.append(icon)
		route_ready = false
		partner_cue.text = "Elara: I'll bring the " + Items.name_of(portions[0].get_meta("ingredient")).to_lower() + "."
		_bring(portions, stove)
	hint.text = ""
	while not cancelled:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		if not route_ready:
			pressed = false
			held = false
			hint.text = "Elara is bringing the ingredients"
			fill.size.x = 0
			pin.position.x = 0
			continue
		if clock == 0:
			partner_cue.text = "Elara: " + partner if not partner.is_empty() else ""
			hint.text = ""
		clock += dt
		idle += dt
		beat = maxf(0,beat-dt)
		if not motion.visible and not started and strokes<count and beat<=0:
			var food: Texture2D
			if move in ["place","cut"] and not portions.is_empty(): food = Items.icon(portions[0].get_meta("ingredient"))
			if move=="cut" and count==1: food=Items.icon(dish)
			_begin_motion(move,food,count)
			if count>1: hint.text += "    %d / %d" % [strokes+1,count]
		if motion.visible:
			motion.tick(dt)
			cue_label.text = motion.feedback if motion.feedback else ("Drag the cream handle along the guide" if UI.touch_mode() else "Drag at bottom right   /   WASD or stick")
			held = motion.movement>0
			if held: idle=0
			portion = (strokes+motion.progress)/count
			if kind==Steps.REST: portion *= 0.2
			if kind==Steps.COOK and motion.progress>0 and not pan.playing: pan.play()
			if kind==Steps.STIR:
				if held and not bowl.playing: bowl.play()
				elif not held: bowl.stop()
			if motion.progress>=1:
				_end_motion()
				held = false
				if kind==Steps.REST:
					started=true
					hint.text = "Resting"
				else:
					strokes+=1
					beat=0.16
				if kind==Steps.CUT:
					knife.stream=KNIVES[(strokes-1)%3]
					knife.play()
				else: Audio.sfx("rustle",-9)
		if started:
			portion=minf(1,portion+dt/0.8)
			if portion>=1: strokes=1
		fill.size.x=portion*720
		if stove and kind in [Steps.COOK,Steps.STIR]:
			for j in steam.size():
				var f := fposmod(clock * 0.65 + j * 0.2,1)
				steam[j].visible = portion > 0.05
				steam[j].position = Vector2(1675 + sin(f*7+j)*19,350-115*f)
				steam[j].modulate.a = sin(f*PI)*0.3
		var frame := 0
		if motion.visible:
			var sweep := motion.progress if move != "pour" else motion.heat
			frame = int(sweep*8)%4 if move == "mix" else mini(3,int(sweep*4))
		elif beat > 0: frame = mini(3,int(beat*10))
		_pose(knate, 2 if stove else (0 if kind == Steps.CUT else 1), clampi(frame,0,3),stove)
		# Elara starts a little before Knate, keeps her own rhythm and
		# pauses to look at him if he stops or needs another try.
		if elara:
			if idle > 2.4 and not started:
				elara.hide()
				room.buddy.sprite.show()
				room.buddy.face(room.player)
			else:
				partner_time += dt * (4.4 if held or beat > 0 else 2.1)
				_pose(elara, 3 if stove or kind == Steps.CUT else 2, int(partner_time)%4, stove)
		if strokes >= count and beat <= 0: break
	_end_motion()
	while not route_ready:
		await get_tree().physics_frame
	guiding = false
	pan.stop()
	bowl.stop()
	for puff in steam: puff.hide()
	held = false
	if not cancelled: await Director.wait(0.14)


func _walk_pair(left: Vector2, right: Vector2, focus: Vector2) -> void:
	if serving:
		await _reach(left, right, focus, "Preheat the oven" if stage == "ready" else ("Kitchen stove" if left.y < 600 else "Preparation counter"))
		return
	_show_actors()
	Director.pan(focus, 0.85, 1.78)
	var paths := []
	for cook in cooks:
		var target := left if cook == cooks[0] else right
		var route := []
		# Approach the work aisle around the lower end of the L-shaped counter.
		if cook.position.y > 807:
			if cook.position.x < 1825:
				route.append(Vector2(cook.position.x, 1090))
				route.append(Vector2(AISLE, 1090))
			route.append(Vector2(AISLE, 725))
		elif cook.position.x < 1375:
			route.append_array([Vector2(1250, 1100), Vector2(AISLE, 1100), Vector2(AISLE, 725)])
		route.append(target)
		paths.append([cook, route])
	await Director.walk_all(paths, 260)
	for cook in cooks:
		cook.face(Vector2.DOWN)
	await Director.wait(0.09)


func _at_pantry() -> void:
	var items := HomeLife.ingredients(dish).keys()
	if story:
		items = room.get("gathered").keys()
	elif serving:
		for item in room.get("props").get_children():
			if str(item.name).begins_with("Portion_"):
				item.hide()
	for i in items.size():
		var pos := Vector2(1985, 562 + 94 * i) if i < cooks.size() else Vector2(1436, 701 - 72 * i)
		if serving or Steps.PLANS.has(dish):
			pos = Vector2(1434, 701 - 72 * i)
		groceries.append(_art(Items.icon(items[i]), pos, 74))
		groceries.back().set_meta("ingredient", items[i])
	if serving or Steps.PLANS.has(dish):
		return
	await _walk_pair(Vector2(1868, 635), Vector2(1868, 799), Vector2(1740, 625))
	for cook in cooks:
		cook.face(Vector2.RIGHT)
	for tick in 8:
		for i in cooks.size():
			var f := clampi(tick - i * 2, 0, 3)
			_pose(poses[i], i, f, true)
			if tick == 2 + i * 2:
				Audio.sfx("rustle", -8)
				groceries[i].hide()
		await Director.wait(0.16)


func play(id: String, first := false, sweet := false) -> bool:
	room = get_parent() as Level
	var had_hud := UI.hud.visible
	UI.hud_visible(false)
	z_index = 5
	dish = id
	story = first
	sweet_sauce = sweet
	serving = story or (Life.free_time() and Life.dinner() == id and not Life.plated())
	var is_knate := room.player_character == "knate"
	cooks.append(room.player if is_knate or not room.buddy else room.buddy)
	if room.buddy:
		cooks.append(room.buddy if is_knate else room.player)
	for cook in cooks:
		cook.scripted = true
		cook.velocity = Vector2.ZERO
		var sprite := Sprite2D.new()
		sprite.hide()
		add_child(sprite)
		poses.append(sprite)
	knate = poses[0] if is_knate or room.buddy else null
	elara = poses.back() if not is_knate or room.buddy else null
	var hud := CanvasLayer.new()
	hud.layer = 84
	add_child(hud)
	station = Control.new()
	hud.add_child(station)
	station.mouse_filter = Control.MOUSE_FILTER_IGNORE
	station.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	station.offset_left = -450
	station.offset_top = -190
	var caption := Panel.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_stylebox_override("panel",T.panel(Color("251825bd"),Color.TRANSPARENT,22,0,4))
	caption.position = Vector2(4,-6)
	caption.size = Vector2(892,180)
	station.add_child(caption)
	hud.add_child(motion)
	cue_label = _label(128, 20, T.LEAF)
	action = _label(0, 30, T.GOLD)
	hint = _label(90, 24, T.INK)
	action.text = HomeLife.PAGES[id].title
	if first:
		hint.text = "Trout, egg, flour, berries" + (" and honey" if sweet else "")
	else:
		var supplies := HomeLife.ingredients(id)
		var names := PackedStringArray()
		for item in supplies:
			names.append("%d x %s" % [supplies[item], Items.name_of(item)])
		hint.text = ", ".join(names)
	track = _box(station, Rect2(90, 60, 720, 16), Color("37233d"))
	fill = _box(track, Rect2(0, 0, 0, 16), T.LEAF)
	zone = _box(track, Rect2(0, 0, 1, 16), T.GOLD)
	pin = _box(track, Rect2(0, -8, 7, 32), Color.WHITE)
	track.hide()
	zone.hide()
	pin.hide()
	knife = _sound(KNIVES[0], -10)
	bowl = _sound(preload("res://assets/audio/sfx/bowl_mix.wav"), -5)
	pan = _sound(preload("res://assets/audio/sfx/sizzle.wav"), -12)
	for i in 5:
		var puff := _art(FX.soft_tex(), Vector2.ZERO, 62)
		puff.hide()
		steam.append(puff)
	if dish == "fish_pie":
		station.hide()
		if story:
			cinema = Cinema.new()
			add_child(cinema)
			await cinema.open_book()
			var chatter := preload("res://src/ui/pie_banter.gd").new()
			add_child(chatter)
			chatter.teach(self, sweet)
		await _walk_pair(Vector2(1614,524),Vector2(1741,524),Vector2(1675,470))
		_oven()
		station.show()
		track.show()
		action.text = "Preheat the oven to 200 C"
		_begin_motion("dial")
		stage = "preheat"
		for pic in poses: _pie_pose(pic, 3)
		locked = false
		if not cancelled: await preheated
		locked = true
		_show_actors()
		track.hide()
		station.hide()
		stage = "walking"
	await _at_pantry()
	station.hide()
	if not serving and not Steps.PLANS.has(dish):
		for i in cooks.size():
			groceries[i].reparent(cooks[i])
			groceries[i].position = Vector2(-30, -48)
			groceries[i].scale *= 0.75
			groceries[i].show()
	if Steps.PLANS.has(dish):
		var prepared := await _daily_recipe()
		station.hide()
		_show_actors()
		for cook in cooks: cook.scripted = false
		if room.buddy: room.buddy.reset_trail()
		await Director.zoom(room.camera_zoom, 0.48)
		UI.hud_visible(had_hud)
		queue_free()
		return prepared
	await _walk_pair(LEFT_PREP, RIGHT_PREP, PREP_FOCUS)
	if not serving:
		for i in cooks.size():
			groceries[i].reparent(self)
			create_tween().tween_property(groceries[i], "position", Vector2(1434, 701 - i * 72), 0.36).set_trans(Tween.TRANS_SINE)
	station.show()
	track.show()
	_work_start("measure")
	locked = false
	var success := false
	if not cancelled:
		success = await finished
	locked = true
	station.hide()
	_show_actors()
	for cook in cooks:
		cook.scripted = false
	if room.buddy:
		room.buddy.reset_trail()
	await Director.zoom(room.camera_zoom, 0.48)
	UI.hud_visible(had_hud)
	queue_free()
	return success


func _to_stove() -> void:
	held = false
	stage = "walking"
	locked = true
	station.hide()
	for item in groceries:
		item.hide()
	await _walk_pair(Vector2(1614, 524), Vector2(1741, 524), Vector2(1675, 470))
	if cancelled:
		finished.emit(false)
		return
	for cook in cooks:
		cook.face(Vector2.UP)
	station.show()
	locked = false
	_pie_step("load")


func _done() -> void:
	stage = "done"
	bowl.stop()
	pan.stop()
	for puff in steam:
		puff.hide()
	track.hide()
	for item in groceries:
		item.hide()
	action.text = "Ready for the table"
	hint.text = "Tap to finish" if serving else "Tap to pack your meal"


func _exit_tree() -> void:
	if is_instance_valid(UI.touch) and UI.touch.kitchen_mode:
		if is_instance_valid(room) and is_instance_valid(room.player):
			room.player.kitchen_walk = false
		UI.touch.kitchen_walk(false)


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	# A single tap can generate both touch and an emulated click.
	if UI.touch_mode() and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if stage == "done" and not locked and event is InputEventScreenTouch and event.pressed and not event.canceled:
		get_viewport().set_input_as_handled()
		locked = true
		finished.emit(true)
		return
	if motion.visible and not event.is_action_pressed("ui_cancel"):
		if motion.handle(event) or event.is_action("interact") or event.is_action("ui_accept"):
			get_viewport().set_input_as_handled()
		return
	if guiding:
		if stage in ["carry","choose_place"] and event.is_pressed() and (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
			var target: Vector2 = room.get_canvas_transform().affine_inverse() * event.position
			if Rect2(285,990,395,359).has_point(target):
				requested_place = int(target.x >= 473) + 2*int(target.y >= 1175)
				get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel") and not story and stage not in ["setting","serve"]:
			cancelled = true
		elif not event.is_echo() and (event.is_action("interact") or event.is_action("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
			held = event.is_pressed()
			if held: pressed = true
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if locked:
			if not story:
				cancelled = true
			get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		if not story:
			locked = true
			if stage == "preheat":
				cancelled = true
				preheated.emit()
			else:
				finished.emit(false)
		return
	if locked:
		return
	if not (event.is_action("interact") or event.is_action("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	held = event.is_pressed()
	if stage == "done" and held:
		locked = true
		finished.emit(true)


func _pose(pic: Sprite2D, row: int, frame: int, task := false) -> void:
	if not pic:
		return
	var actor := cooks[poses.find(pic)]
	if task and pic == elara and row == 0:
		row = 1
	var key := row * 4 + frame + (16 if task else 0)
	if pic.visible and pic.get_meta("pose", -1) == key:
		return
	var entering := not pic.visible
	pic.set_meta("pose", key)
	pic.texture = TASKS if task else SHEET
	var top := [0, 318, 631, 940, 1254] if task else [0, 317, 636, 944, 1254]
	var left := [0, 314, 627, 941, 1254]
	pic.region_enabled = true
	pic.region_filter_clip_enabled = true
	pic.region_rect = Rect2(left[frame], top[row], left[frame+1]-left[frame], top[row+1]-top[row])
	pic.scale = Vector2.ONE * 0.53
	if entering:
		pic.position = actor.global_position + Vector2(0, -80)
		if not task:
			# Lean over the worktop without snapping the board into place.
			var pos := Vector2(LEFT_X if pic == knate else RIGHT_X, 748)
			create_tween().tween_property(pic, "position", pos, 0.26).set_trans(Tween.TRANS_SINE)
	pic.flip_h = task and row == 3
	actor.sprite.hide()
	pic.show()


func _process(delta: float) -> void:
	if locked or guiding:
		return
	elapsed += delta
	if motion.visible:
		motion.tick(delta)
		cue_label.text = motion.feedback if motion.feedback else ("Drag the cream handle along the guide" if UI.touch_mode() else "Drag at bottom right   /   WASD or stick")
	if stage in WORK:
		_work_tick(delta)
		return
	if stage == "preheat":
		fill.size.x = 720 * motion.progress
		action.text = "Preheat oven   -   %d / 200 C" % int(20 + 180*motion.progress)
		if motion.progress >= 1:
			_end_motion()
			Audio.sfx("chime",-10)
			preheated.emit()
		return
	if stage == "rest":
		fill.size.x = minf(720, elapsed*240)
		action.text = "Rest the dough   •   %d / 10 min" % mini(10,int(elapsed*10/3))
		if elapsed >= 3: _work_start("roll")
		return
	if stage in ["knead", "slice", "fold", "load", "bake"]:
		_pie_tick(delta)


# The boards line up at the same edge even where the two sheets have
# slightly different gutters. Oven poses are anchored at the boots instead.
func _pie_pose(pic: Sprite2D, frame: int) -> void:
	if not pic: return
	var oven := stage in ["preheat", "load", "bake", "unload"]
	var second := oven or stage == "fold"
	var row := (2 if oven or stage == "slice" else 0) + int(pic == elara)
	var key := 32 + int(second) * 16 + row * 4 + frame
	if pic.visible and pic.get_meta("pose", -1) == key: return
	var actor := cooks[poses.find(pic)]
	var bounds := [0, 319, 631, 941, 1254]
	var bottom := [310, 625, 930, 1244] if second else [310, 619, 933, 1246]
	var left := [0, 314, 627, 941, 1254]
	pic.set_meta("pose", key)
	pic.texture = PIES if second else DOUGH
	pic.region_enabled = true
	pic.region_filter_clip_enabled = true
	var w: int = left[frame + 1] - left[frame]
	var h: int = bounds[row + 1] - bounds[row]
	pic.region_rect = Rect2(left[frame], bounds[row], w, h)
	pic.scale = Vector2.ONE * 0.53
	pic.flip_h = false
	var anchor := actor.global_position + Vector2(5, 0) if oven else Vector2(LEFT_X if pic == knate else RIGHT_X, 827)
	pic.position = anchor - Vector2(0, bottom[row] - bounds[row] - h * 0.5) * pic.scale
	actor.sprite.hide()
	pic.show()


func _begin_motion(kind: String, food: Texture2D = null, count := 4) -> void:
	motion.ingredients = mixed_food
	motion.begin(kind, strokes, food, cinema != null and stage not in ["preheat","serve"],count)
	hint.text = motion.hint
	cue_label.text = ("Drag the cream handle along the guide" if UI.touch_mode() else "Drag at bottom right   /   WASD or stick")


func _end_motion() -> void:
	motion.stop()
	cue_label.text = ""


func _pie_step(next: String) -> void:
	stage = next
	elapsed = 0
	strokes = 0
	held = false
	fill.size.x = 0
	action.text = {"knead":"Knead both dough balls","slice":"Slice the boneless fish",
		"fold":"Fold both pies","load":"Load the oven","bake":"Bake 22-28 min   -   74 C in the center"}[stage]
	if stage == "slice":
		for item in groceries:
			if item.get_meta("ingredient") in ["flour","trout","perch","fish"]: item.hide()
	if stage == "bake":
		for puff in steam: puff.show()
		pan.play()
		hint.text = "Watch for golden edges"
	else: _next_stroke()
	for pic in poses: _pie_pose(pic,3 if stage == "bake" else 0)


func _next_stroke() -> void:
	match stage:
		"knead": _begin_motion("knead")
		"slice": _begin_motion("cut")
		"fold": _begin_motion(["lift","fold","crimp"][strokes])
		"load": _begin_motion("push")
	if stage != "load": hint.text += "    %d / %d" % [strokes+1,4 if stage == "slice" else 3]


func _pie_tick(delta: float) -> void:
	if stage == "bake":
		var browning := minf(1,elapsed/3.2)
		if cinema: cinema.show_frame("bake",mini(3,int(browning*4)),0.16)
		for pie in crusts: pie.modulate = Color.WHITE.lerp(Color("ffa551"),browning)
		fill.size.x = 720*browning
		for i in steam.size():
			var t := fposmod(elapsed * 0.72 + i * 0.2, 1.0)
			steam[i].position = Vector2(1675 + sin(t * 7 + i) * 19, 350 - 115 * t)
			steam[i].modulate.a = sin(PI * t) * 0.36
		if not pan.playing: pan.play()
		if browning >= 1:
			if not motion.visible: _begin_motion("pull")
			elif motion.progress >= 1:
				_end_motion()
				_unload()
		return
	var p := motion.progress
	var count := 4 if stage == "slice" else (1 if stage == "load" else 3)
	fill.size.x = 720*(strokes+p)/count
	var frame := mini(3,int(p*4))
	if stage == "fold": frame = strokes + int(p>=0.5)
	if stage == "knead":
		if motion.movement>0 and not bowl.playing: bowl.play(0.24)
		elif motion.movement<=0: bowl.stop()
	if stage == "load":
		for i in crusts.size(): crusts[i].visible = p >= 0.83 + i * 0.09
	_pie_pose(knate,frame)
	_pie_pose(elara,maxi(0,frame-1) if p<0.9 and fmod(p*4,1.0)<0.18 and stage!="fold" else frame)
	if cinema: cinema.show_frame(stage,frame,0.16)
	if p<1: return
	bowl.stop()
	if stage in ["slice","load"]:
		knife.stream = TRAY if stage=="load" else KNIVES[strokes%3]
		knife.play()
	else: Audio.sfx("rustle",-12)
	_end_motion()
	strokes += 1
	if strokes<count:
		_next_stroke()
		return
	match stage:
		"knead":
			stage = "rest"
			elapsed = 0
			hint.text = "Let the dough relax before rolling"
			for pic in poses: _pie_pose(pic,0)
		"slice": _work_start("season")
		"fold": _work_start("egg")
		"load": _pie_step("bake")


func _oven() -> void:
	# Slide an iron baking insert over the open cooking pot.
	var insert := Node2D.new()
	add_child(insert)
	insert.position = Vector2(1675, 337)
	insert.z_index = -1
	insert.draw.connect(_draw_oven.bind(insert))
	# Mask the crimped edge so the cutting board stays at the counter.
	var edge := PackedVector2Array([Vector2(1051,285), Vector2(1059,274), Vector2(1076,267),
		Vector2(1092,266), Vector2(1110,266), Vector2(1127,270), Vector2(1140,279),
		Vector2(1145,287), Vector2(1139,292), Vector2(1056,292)])
	for x in [-46, 46]:
		var pie := Polygon2D.new()
		pie.texture = PIES
		pie.uv = edge
		pie.polygon = edge
		pie.offset = Vector2(-1098,-279)
		pie.scale = Vector2(0.88,1)
		pie.position = Vector2(x, 14)
		pie.hide()
		insert.add_child(pie)
		crusts.append(pie)
	insert.modulate.a = 0
	create_tween().tween_property(insert, "modulate:a", 1.0, 0.25)


func _draw_oven(insert: Node2D) -> void:
	var colors := ["271924", "604241", "966756", "38252b", "20141e"]
	for i in colors.size():
		var r := 112.0 - i * 4
		var arch := PackedVector2Array([Vector2(-r, 52 - 3*i)])
		for j in 33:
			arch.append(Vector2(-r * cos(j * PI / 32), 1 - (r - 42) * sin(j * PI / 32)))
		arch.append(Vector2(r, 52 - 3*i))
		insert.draw_colored_polygon(arch, Color(colors[i]))
	insert.draw_line(Vector2(-96, 31), Vector2(96, 31), Color("dc8042"), 5)
	insert.draw_line(Vector2(-96, 37), Vector2(96, 37), Color("926258"), 4)
	for i in 9:
		var a := PI * (i + 1) / 10
		insert.draw_line(Vector2(-101*cos(a), 1-59*sin(a)), Vector2(-110*cos(a), 1-68*sin(a)), Color("493032"), 2)


func _unload() -> void:
	locked = true
	stage = "unload"
	track.hide()
	action.text = "Golden and ready"
	hint.text = ""
	pan.stop()
	knife.stream = LIFT
	knife.play()
	for frame in [2, 1, 0]:
		for i in poses.size():
			crusts[i].hide()
			_pie_pose(poses[i], frame)
		await Director.wait(0.20)
	for pic in poses: _pie_pose(pic, 3)
	locked = false
	if cancelled:
		finished.emit(false)
		return
	for puff in steam: puff.hide()
	station.hide()
	locked = true
	await _walk_pair(LEFT_PREP, RIGHT_PREP, PREP_FOCUS)
	# Two little brass spirit burners on the worktop under the saucepans.
	for i in cooks.size():
		var burner := Node2D.new()
		add_child(burner)
		burner.position = Vector2(LEFT_X if poses[i] == knate else RIGHT_X, 827)
		burner.draw.connect(_draw_burner.bind(burner))
		burner.add_to_group("pie_burners")
	if cancelled:
		finished.emit(false)
		return
	station.show()
	locked = false
	_work_start("sauce")

# Each ingredient gets a separate gesture.
const MIX_ROLL := preload("res://assets/characters/pie_mix_roll.png")
const FILL_WASH := preload("res://assets/characters/pie_fill_wash.png")
const SAUCE_PLATE := preload("res://assets/characters/pie_sauce_plate.png")
const CARRY := preload("res://assets/characters/pie_carry_serve.png")
const SEASON_EGG := preload("res://assets/characters/pie_season_egg.png")
const WORK := {
	"season": [SEASON_EGG, 0, "Season the diced fish", [
		"Take a pinch of salt", "Raise it over the fish", "Sprinkle evenly", "Finish seasoning"], "fill"],
	"egg": [SEASON_EGG, 2, "Beat one egg for both pies", [
		"Take one egg", "Crack it over the bowl", "Whisk the yolk and white", "Beat until smooth"], "wash"],
	"measure": [MIX_ROLL, 0, "Mix the dough", [
		"Add 160 g flour and a pinch of salt", "Pour in 45 ml oil",
		"Pour in 55 ml warm water", "Mix until the dough comes together"], "knead"],
	"roll": [MIX_ROLL, 2, "Roll two thin rounds", [
		"Divide the dough in half", "Press down gently", "Roll outwards", "Roll the second round"], "slice"],
	"fill": [FILL_WASH, 0, "Fill both pies", [
		"Scoop up the filling", "Divide 220 g between the rounds",
		"Spoon into the centers", "Leave the edges clear"], "fold"],
	"wash": [FILL_WASH, 2, "Brush with beaten egg", [
		"Dip the brushes", "Brush the left edges", "Sweep across the tops", "Lift the brushes"], "load"],
	"sauce": [SAUCE_PLATE, 0, "Blackberry sauce", [
		"Add 90 g blackberries", "Add 2 tbsp water", "Simmer for 5 minutes", "Mash and check the sauce"], "plate"],
	"plate": [SAUCE_PLATE, 2, "Plate the trout pockets", [
		"Lift the pies", "Set one on each plate", "Spoon sauce beside each pie", "Pick up the plates"], "carry"],
}
signal preheated
var sweet_sauce := false
var work_time := 0.0
var serving := false


func _work_start(next: String) -> void:
	stage = next
	strokes = 0
	held = false
	work_time = 0
	fill.size.x = 0
	fill.show()
	track.show()
	action.text = WORK[stage][2]
	_work_hint()
	_work_frame(0)


const MOVES := {
	"measure":["place","pour","pour","mix"], "season":["lift","place","salt","salt"],
	"roll":["cut","press","roll","roll"], "fill":["lift","place","place","crimp"],
	"egg":["lift","press","mix","mix"], "wash":["press","brush","brush","lift"],
	"sauce":["place","pour","heat","press"], "plate":["lift","place","place","lift"]
}


func _work_hint() -> void:
	var cue: String = WORK[stage][3][strokes]
	if stage == "sauce" and strokes == 3 and sweet_sauce: cue = "Mash with 1 tsp honey"
	var goods := {"measure":"flour","egg":"egg","sauce":"berries"}
	_begin_motion(MOVES[stage][strokes],Items.icon(goods[stage]) if strokes==0 and stage in goods else null)
	hint.text = cue + "   -   " + motion.hint


func _work_frame(frame: int) -> void:
	for i in poses.size():
		var pic := poses[i]
		var row: int = WORK[stage][1] + int(pic == elara)
		var end := [314, 626, 936, 1248]
		if stage in ["sauce", "plate", "season", "egg"]: end = [317, 631, 940, 1253]
		# Elara cracks the single egg while Knate keeps his pie on the board.
		if stage == "egg" and frame < 2 and cooks.size() == 2 and pic == knate:
			continue
		var top: int = [0, 323, 637, 946][row]
		var h: int = end[row] - top
		pic.texture = WORK[stage][0]
		pic.region_enabled = true
		pic.region_filter_clip_enabled = true
		pic.region_rect = Rect2(roundi(frame * 313.5), top, 313, h)
		pic.scale = Vector2.ONE * 0.53
		pic.position = Vector2(LEFT_X if pic == knate else RIGHT_X, 827 - h * 0.265)
		pic.flip_h = false
		pic.set_meta("pose", -1)
		cooks[i].sprite.hide()
		pic.show()


func _work_tick(delta: float) -> void:
	var t := motion.progress
	if cinema and stage != "sauce":
		var drawing := strokes
		if stage in ["roll","wash","fill","plate","season"] and t < 0.48: drawing = maxi(0,strokes-1)
		cinema.show_frame(stage,drawing,0.16)
	if t <= 0:
		if cinema and stage == "sauce": cinema.show_frame("simmer",mini(strokes,3),0.16)
		return
	if work_time == 0:
		_work_frame(strokes)
		if strokes == 0 and stage in ["measure", "egg"]:
			for item in groceries:
				if item.get_meta("ingredient") == ("flour" if stage == "measure" else "egg"):
					item.hide()
		if stage == "plate" and strokes == 1:
			knife.stream = TRAY
			knife.play()
		elif stage == "sauce" and strokes == 2:
			pan.play()
			for puff in steam: puff.show()
		elif motion.mode in ["mix","press"]:
			bowl.play(0.24)
		else:
			Audio.sfx("rustle", -14)
	bowl.stream_paused = motion.movement<=0
	work_time += delta
	if cinema:
		if stage == "sauce":
			if strokes <= 1: cinema.show_frame("simmer",strokes)
			elif strokes == 2:
				cinema.show_frame("simmer",2 if t < 0.44 else 3)
			elif sweet_sauce and t < 0.5:
				cinema.show_frame("honey",int(t*8))
			else:
				cinema.show_frame("mash",int((t-0.5)*8) if sweet_sauce else int(t*4))
	fill.size.x = 180 * (strokes + t)
	if stage == "sauce" and strokes == 2:
		action.text = "Simmer berries   •   %d / 5 min" % int(5*t)
		for i in steam.size():
			var f := fposmod(work_time + i*0.2, 1.0)
			steam[i].position = Vector2(LEFT_X if i%2 == 0 else RIGHT_X, 795 - f*72)
			steam[i].modulate.a = sin(f*PI)*0.32
	if stage == "egg" and strokes >= 2:
		_work_frame(2 + int(t*6)%2)
	if stage == "sauce" and strokes == 3:
		_work_frame(2 if t < 0.78 else 3)
	if t < 1: return
	pan.stop()
	bowl.stop()
	for puff in steam: puff.hide()
	work_time = 0
	strokes += 1
	_end_motion()
	held = false
	if strokes < 4:
		action.text = WORK[stage][2]
		_work_hint()
		return
	match WORK[stage][4]:
		"load": _to_stove()
		"plate", "fill", "wash":
			if stage == "sauce": get_tree().call_group("pie_burners","queue_free")
			_work_start(WORK[stage][4])
		"carry":
			if serving: _carry_start()
			else: _done()
		_: _pie_step(WORK[stage][4])


const Supper := preload("res://src/ui/supper_pose.gd")
var portions_held: Array[Sprite2D] = []
const WALK_PLATE := preload("res://assets/levels/tree_home/dinner_walk.png")
const DINNER_SET := preload("res://assets/levels/tree_home/dinner_set.png")
const SEAT_X := [391,555]
var stride := [0.0,0.0]
var previous: Array[Vector2] = []
var bearing := [Vector2.DOWN,Vector2.DOWN]
var requested_place := -1


static func dinner_pose(pic: Sprite2D, row: int, col: int, feet: Vector2, sheet: Texture2D = DINNER_SET) -> void:
	var cell := Vector2(col,row)*313.5
	pic.texture = sheet
	pic.region_enabled = true
	pic.region_filter_clip_enabled = true
	pic.region_rect = Rect2(cell.round(),Vector2(313,313))
	pic.flip_h = false
	pic.scale = Vector2.ONE*0.55
	var x: int = [166,474,783,1090][col]
	var y: int = [306,615,931,1238][row]
	pic.position = feet - (Vector2(x,y)-cell.round()-Vector2(156.5,156.5))*pic.scale
	pic.show()


func _carrying() -> void:
	for i in cooks.size():
		var cook := cooks[i]
		var diff := cook.position-previous[i]
		previous[i] = cook.position
		if diff.length() > 0.05:
			stride[i] += diff.length()
			bearing[i] = diff
		var dir: Vector2 = bearing[i]
		var frame := int(stride[i]/31.0)%4 if diff.length() > 0.05 else 1
		var pic := poses[i]
		cook.sprite.hide()
		if not portions_held.is_empty():
			var meal := portions_held[i]
			if absf(dir.x) > absf(dir.y):
				Supper.side_step(pic,meal,dish,i,frame,cook.position,dir.x < 0)
			else:
				dinner_pose(pic,i + (2 if dir.y < 0 else 0),frame,cook.position,Supper.WALK)
				# Facing away, the plate is obscured by the cloak.
				if dir.y < 0: meal.hide()
				else: Supper.front_step(meal,dish,i,cook.position)
			continue
		if absf(dir.x) > absf(dir.y):
			pic.texture = CARRY
			pic.region_enabled = true
			pic.region_filter_clip_enabled = true
			pic.region_rect = Rect2(roundi(frame*313.5),316*i,313,306)
			pic.scale = Vector2.ONE*0.55
			pic.flip_h = dir.x < 0
			pic.position = cook.position - Vector2(0,78)
			pic.show()
		else:
			dinner_pose(pic,i + (2 if dir.y < 0 else 0),frame,cook.position,WALK_PLATE)


func _carry_start() -> void:
	var ok := await _deliver()
	finished.emit(ok)


func _deliver() -> bool:
	stage = "carry"
	strokes = 0
	guiding = true
	pressed = false
	held = false
	track.hide()
	station.show()
	cue_label.text = "Drag the left stick to walk" if UI.touch_mode() else "Move freely with WASD or the stick"
	action.text = "Carry dinner to the table"
	previous.clear()
	for cook in cooks:
		previous.append(cook.position)
		if Supper.PORTIONS.has(dish):
			var meal := Supper.portion(dish)
			add_child(meal)
			portions_held.append(meal)
	route_ready = not room.buddy
	if room.buddy:
		_partner_walk([Vector2(AISLE,705),Vector2(AISLE,1100),Vector2(816,1100),Vector2(895,912)])
	var lead := room.player
	lead.kitchen_walk = true
	UI.touch.kitchen_walk(true)
	lead.scripted = false
	_follow_tray()
	room.camera.resume_follow(0.42)
	room.camera.zoom_to(1.28,0.42)
	while not cancelled:
		await get_tree().physics_frame
		var p := lead.position
		var near := Rect2(170,855,680,620).has_point(p)
		hint.text = "Bring your dish to the table"
		if p.x < 1815 and p.y < 810 and p.x > 1350:
			hint.text = "Walk around the counter on the right"
		if near:
			hint.text = ("Tap Use to choose a chair" if UI.touch_mode() else "E / A to choose a place, or click any chair") if route_ready else "Wait for Elara to reach the table"
		if near and route_ready and (pressed or requested_place >= 0): break
		pressed = false
		requested_place = -1
	lead.kitchen_walk = false
	UI.touch.kitchen_walk(false)
	lead.scripted = true
	lead.velocity = Vector2.ZERO
	pressed = false
	while not route_ready:
		await get_tree().physics_frame
	if cancelled:
		guiding = false
		return false
	stage = "choose_place"
	var choice := int(lead.position.x >= 473) + 2*int(lead.position.y >= 1175)
	action.text = "Where will you sit?"
	cue_label.text = "Tap a chair at the table to serve" if UI.touch_mode() else "WASD / stick to choose    E / A to serve"
	while requested_place < 0 and not cancelled:
		hint.text = "Choose any of the four chairs" if UI.touch_mode() else ["Top left","Top right","Bottom left","Bottom right"][choice] + " chair for Knate"
		await get_tree().physics_frame
		if Input.is_action_just_pressed("move_left"): choice = choice & 2
		if Input.is_action_just_pressed("move_right"): choice = choice | 1
		if Input.is_action_just_pressed("move_up"): choice = choice & 1
		if Input.is_action_just_pressed("move_down"): choice = choice | 2
		if pressed and requested_place < 0: requested_place = choice
	if cancelled:
		guiding = false
		return false
	Game.set_flag("dinner_chair",requested_place)
	cue_label.text = ""
	hint.text = ""
	station.hide()
	stage = "setting"
	room.camera.pan_to(Vector2(610,1050),0.75,1.55)
	var masks := []
	var moves := []
	var near_side := requested_place >= 2
	for i in cooks.size():
		var cook := cooks[i]
		masks.append(cook.collision_mask)
		cook.collision_mask = 0
		var front := near_side and i == 0
		var x: int = SEAT_X[(requested_place%2)^i]
		var path := table_path(cook.position,x,front)
		path.append(Vector2(x,1280 if front else 1130))
		moves.append([cook,path])
	room.call("_cover_table",Rect2(282,1105,394,102),self)
	await Director.walk_all(moves,380)
	stage = "serve"
	for i in cooks.size():
		var cook := cooks[i]
		if near_side and i == 0:
			poses[i].z_index = 2
			dinner_pose(poses[i],2,1,cook.position,Supper.WALK)
			continue
		cook.face(Vector2.DOWN)
		if portions_held.is_empty(): dinner_pose(poses[i],i,0,cook.position)
		else: Supper.lower(poses[i],portions_held[i],dish,i,0,cook.position)
	if room.buddy: _lower_plate(1,SEAT_X[1-requested_place%2])
	if near_side:
		var meal: Node2D = plated_pie() if portions_held.is_empty() else portions_held[0]
		if not meal.get_parent(): add_child(meal)
		else: meal.scale = Vector2.ONE*Supper.width(dish)/meal.texture.get_width()
		meal.show()
		meal.position = Vector2(SEAT_X[requested_place%2],1240)
		await create_tween().tween_property(meal,"position:y",1141.0,0.42).finished
		await Director.wait(0.65)
	else:
		await _lower_plate(0,SEAT_X[requested_place])
	_show_actors()
	moves.clear()
	for i in cooks.size():
		var front := near_side and i == 0
		var x: int = SEAT_X[(requested_place%2)^i]
		moves.append([cooks[i],[Vector2(x+76,1380 if front else 992),Vector2(x+105,1370 if front else 940)]])
	await Director.walk_all(moves,370)
	for i in cooks.size(): cooks[i].collision_mask = masks[i]
	guiding = false
	return true


static func table_path(start: Vector2, x: int, front: bool) -> Array:
	var path := []
	var y := 1370 if front else 980
	var side := 217 if start.x < 473 else 758
	if (start.y < 1320 if front else start.y > 1010):
		if start.x > 274 and start.x < 685: path.append(Vector2(side,start.y))
		path.append(Vector2(side,y))
	path.append(Vector2(x+75,y))
	return path


func _follow_tray() -> void:
	while stage in ["carry","choose_place","setting"] and not cancelled:
		_carrying()
		await get_tree().physics_frame


func _lower_plate(i: int, x: int) -> void:
	var cook := cooks[i]
	var pic := poses[i]
	if not portions_held.is_empty():
		var meal := portions_held[i]
		var beat := 0.19 if dish in Supper.BOWLS else 0.145
		for f in [1,2]:
			# Lean over the table as the palms drop, with knees masked by its edge.
			Supper.lower(pic,meal,dish,i,f,cook.position+Vector2(0,13*f))
			await Director.wait(beat)
		var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		settle.tween_property(meal,"position",Vector2(x,1160),beat*2)
		settle.tween_property(meal,"scale",Vector2.ONE*Supper.width(dish)/meal.texture.get_width(),beat*2)
		await Director.wait(beat*0.7)
		Supper.lower(pic,meal,dish,i,3,cook.position+Vector2(0,14))
		await settle.finished
		knife.stream = TRAY
		knife.play()
		await Director.wait(beat)
		dinner_pose(pic,2+i,0,cook.position)
		return
	var portion: Node2D
	if dish == "fish_pie":
		for frame in [1,2]:
			dinner_pose(pic,i,frame,cook.position)
			await Director.wait(0.15)
		portion = plated_pie()
		dinner_pose(pic,i,3,cook.position)
	else:
		var food := Sprite2D.new()
		food.texture = Items.icon(dish)
		food.scale = Vector2.ONE*85/food.texture.get_width()
		portion = food
		pic.hide()
	add_child(portion)
	portion.position = cook.position + Vector2(0,-25)
	await create_tween().tween_property(portion,"position",Vector2(x,1160),0.32).set_trans(Tween.TRANS_SINE).finished
	knife.stream = TRAY
	knife.play()
	if dish == "fish_pie": dinner_pose(pic,2+i,0,cook.position)
	await Director.wait(0.18)


static func plated_pie() -> Polygon2D:
	var dish_node := Polygon2D.new()
	dish_node.texture = SAUCE_PLATE
	var outline := PackedVector2Array([Vector2(728,901),Vector2(737,890),Vector2(770,881),
		Vector2(788,867),Vector2(804,865),Vector2(823,876),Vector2(844,899),
		Vector2(840,911),Vector2(821,920),Vector2(790,925),Vector2(753,922),Vector2(733,914)])
	dish_node.uv = outline
	dish_node.polygon = outline
	dish_node.offset = Vector2(-786,-901)
	dish_node.scale = Vector2.ONE*0.72
	return dish_node


func _draw_burner(burner: Node2D) -> void:
	for i in 3:
		burner.draw_rect(Rect2(-34+i*2,-6+i,68-4*i,13-i*3),Color(["332332","ad7848","483342"][i]))
	for x in [-17,-8,1,10,19]:
		burner.draw_circle(Vector2(x,-3),3,Color("ffb651"))
