extends Node
## Walk-through thresholds. Keep the balcony in the same scene as the kitchen
## so the running recipe, inventory and counter stay exactly as they were.
const OFFSET := Vector2(4100,0)
const DECK := [
	Vector2(945,755),Vector2(1120,659),Vector2(1300,745),Vector2(1510,785),
	Vector2(1790,785),Vector2(1940,748),Vector2(2160,660),Vector2(2320,757),
	Vector2(2200,1005),Vector2(1990,1100),Vector2(1600,1150),Vector2(1270,1100),
	Vector2(1080,996),Vector2(945,755)]
var room: Level
var outside := false
var deck: Node2D
var ready_to_walk := false
var old_objective
var old_text := ""
var old_tint: Color
var strip_visible := false
var wind: CanvasLayer

func install(lvl: Level) -> void:
	room = lvl
	if Game.next_spawn == "descending" and room.level_id == "living_room":
		await Director.begin(false)
		await _walk(Vector2(364,980),Vector2(255,885),185)
		await Director.end()
	elif Game.next_spawn == "ascending" and room.level_id == "kitchen":
		await Director.begin(false)
		await _walk(Vector2(548,573),Vector2(390,615),201)
		await Director.end()
	ready_to_walk = true

func _physics_process(_delta: float) -> void:
	if not ready_to_walk or Game.transitioning or Director.busy: return
	var p := room.player.position
	var input := room.player.move_input
	if room.level_id == "living_room":
		if p.x > 145 and p.x < 508 and p.y < 865 and input.y < -0.2:
			_depart("kitchen","ascending",Vector2(355,315),Vector2(264,447),193)
		elif absf(p.x-1035)<140 and p.y > 1600 and input.y > 0.2:
			_depart("home","door",Vector2(1080,1740),Vector2(980,1692),220)
	elif outside:
		var local := p-OFFSET
		if absf(local.x-1640)<120 and local.y < 846 and input.y < -0.2:
			_cross(false)
	elif p.x < 433 and p.y < 717 and p.y > 505 and (input.x < -0.2 or input.y > 0.2):
		_depart("living_room","descending",Vector2(290,812),Vector2(378,743),175)
	elif absf(p.x-1118)<238 and p.y > 1500 and input.y > 0.2:
		_cross(true)

func _walk(a: Vector2,b: Vector2,speed: float) -> void:
	var moves := [[room.player,a]]
	if room.buddy: moves.append([room.buddy,b])
	var masks := []
	for move in moves:
		masks.append(move[0].collision_mask)
		move[0].collision_mask = 0
	await Director.walk_all(moves,speed)
	for i in moves.size(): moves[i][0].collision_mask = masks[i]
	Life._reset_trail(room)

func _depart(to: String,spawn: String,a: Vector2,b: Vector2,speed: float) -> void:
	ready_to_walk = false
	await Director.begin(false)
	Game.set_objective(null)
	if to == "home": Audio.sfx("gate_open",-7)
	await _walk(a,b,speed)
	Game.goto_level(to,spawn,0.23)

func _build_deck() -> void:
	deck = Node2D.new()
	deck.name = "UpperBalcony"
	deck.position = OFFSET
	deck.z_index = -30
	room.add_child(deck)
	# Take only the painted scenery, never the glade's exits, NPCs or collisions.
	var glade := (load("res://scenes/levels/elara_home.tscn") as PackedScene).instantiate()
	deck.add_child(glade.get_node("Ground").duplicate(0))
	var scenery := Node2D.new()
	scenery.y_sort_enabled = true
	deck.add_child(scenery)
	for prop in glade.get_node("World").get_children():
		if prop is Sprite2D:
			scenery.add_child(prop.duplicate(0))
	glade.free()
	var fence := StaticBody2D.new()
	var edge := CollisionPolygon2D.new()
	edge.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	edge.polygon = PackedVector2Array(DECK)
	fence.add_child(edge)
	deck.add_child(fence)
	if room.arrival_wind():
		var storm := preload("res://src/levels/glade_arrival.gd").new()
		deck.add_child(storm)
		storm.z_index = 530
		storm.ground = [Rect2(1100,805,1080,240),Rect2(1330,1050,565,64)]
		storm.rain = 1.0
		storm._windows()
		wind = preload("res://src/fx/dry_gale.gd").new()
		wind.set("strength",1.0)
		room.add_child(wind)

func _cross(out: bool) -> void:
	ready_to_walk = false
	await Director.begin(false)
	Audio.sfx("gate_open",-7)
	if out:
		old_objective = Game.objective
		old_text = Game.objective_text
		old_tint = room.modulate_node.color
		Game.set_objective(null)
		strip_visible = is_instance_valid(room.get("recipe_strip")) and room.get("recipe_strip").visible
		if strip_visible: room.get("recipe_strip").hide()
		await _walk(Vector2(1165,1690),Vector2(1050,1640),255)
	else:
		await _walk(OFFSET+Vector2(1690,734),OFFSET+Vector2(1590,765),220)
	await UI.fade_out(0.22)
	if not deck: _build_deck()
	outside = out
	deck.visible = out
	deck.process_mode = Node.PROCESS_MODE_INHERIT if out else Node.PROCESS_MODE_DISABLED
	if wind:
		Audio.balcony_weather(out)
		wind.visible = out
		wind.set("strength",1.0 if out else 0.0)
		if not out: room.modulate = Color.WHITE
	room.camera.set_bounds(Rect2(OFFSET,Vector2(4096,4096)) if out else room.bounds)
	room.modulate_node.color = Color.WHITE if out else old_tint
	room.player.position = OFFSET+Vector2(1690,823) if out else Vector2(1165,1548)
	if room.buddy: room.buddy.position = OFFSET+Vector2(1580,819) if out else Vector2(1050,1548)
	room.camera.snap_to_target()
	Life._reset_trail(room)
	UI.fade_in(0.35)
	if out:
		await _walk(OFFSET+Vector2(1710,999),OFFSET+Vector2(1570,971),215)
	else:
		await _walk(Vector2(1165,1370),Vector2(1040,1430),235)
		if strip_visible: room.get("recipe_strip").show()
		Game.set_objective(old_objective,old_text)
	await Director.end()
	ready_to_walk = true
