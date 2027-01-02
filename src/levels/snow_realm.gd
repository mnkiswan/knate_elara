extends Level

const Layouts = preload("res://src/levels/snow_layouts.gd")
const Roster = preload("res://src/actors/snow_roster.gd")
const SnowFX = preload("res://src/fx/snow_effects.gd")
const PathGuide = preload("res://src/levels/snow_path_guide.gd")
const BRIDGE_POST := [.805,.479]
const BRIDGE_LATCH := [.889,.491]
const MILL_SHOT_POST := [.548,.582]
const MILL_GATE_PIN := [.683,.547]
const FOLDER := "res://assets/snow_realm/"
const QUEST := "snow_realm"
const COURIER := "snow_courier"
const EAVES := "snow_eaves"
const MEDICINE := "snow_medicine"
const PRISONERS := "snow_prisoners"
const LAST_PATROL := "snow_last_patrol"
const MILL_ORDER := ["brake", "sluice", "clutch"]
const SEAL_ORDER := ["hearth", "watch", "bell"]
const PUZZLE_NAMES := {"brake": "Wheel brake", "sluice": "Water gate", "clutch": "Bridge clutch",
	"hearth": "Hearth seal", "watch": "Watch seal", "bell": "Bell seal"}
const ROUTE := {
	"snow_pass": ["snow_cabin", [.95,.193]],
	"snow_cabin": ["snow_workers", [.963,.494]],
	"snow_workers": ["snow_hamlet", [.038,.198]],
	"snow_hamlet": ["snow_mill", [.951,.493]],
	"snow_mill": ["snow_gate", [.951,.516]],
	"snow_gate": ["snow_entry", [.5,.287]],
	"snow_entry": ["snow_first", [.5,.055]],
	"snow_first": ["snow_main", [.5,.06]],
}
const BACK = Layouts.BACK

const WORKERS := [
	["19", "Displaced Farmhand", [.81,.887], [.704,.804], 152.0,
		"We thought you were here to take the last of our food."],
	["20", "Hamlet Elder", [.633,.847], [.686,.743], 140.0,
		"If you find seed grain, save some for spring."],
	["21", "Barefoot Forager", [.55,.798], [.405,.629], 144.0,
		"The woods are picked clean. Even the dried roots are gone."],
]

var _ground: Node2D
var _walls: StaticBody2D
var _props: Texture2D
var _guides := {}
var _actors := {}
var _boss_active := false
var _sequence_step := 0
var _mill_weight: PushBlock
var _mill_plate: PressurePlate
var _mill_plate_label: Label
var _mill_weight_label: Label
var _puzzle_labels := {}
var _village_barrier: CollisionShape2D
var _village_gate: Sprite2D
var _path_guide := PathGuide.new()
var _guide_target: Node2D
var _guide_timer := 0.0
var _bridge_barrier: CollisionShape2D
var _bridge_chain: Line2D
var _bridge_glow: ColorRect
var _archer_target_label: Label
var _archer_target_glow: ColorRect
var _storage_gate: Sprite2D
var _storage_shelf: Sprite2D
var _storage_barrier: CollisionShape2D


func _ready() -> void:
	level_id = Game.current_level_id
	var spec := _room_spec(level_id)
	if spec.is_empty():
		level_id = _default_room()
		spec = _room_spec(level_id)
	var path: String = spec[0]
	if level_id == "snow_cabin":
		# The furnished concept has Knate painted into it. Use its clean source.
		path = "references/SnowRegionScene1(4)"
	var art: Texture2D = load(FOLDER + path + ".png")
	if spec.size() > 5:
		var crop: Rect2 = spec[5]
		var cropped := AtlasTexture.new()
		cropped.atlas = art
		cropped.filter_clip = true
		cropped.region = Rect2(crop.position * art.get_size(), crop.size * art.get_size())
		art = cropped
	var ratio := float(spec[2]) / art.get_width()
	bounds = Rect2(Vector2.ZERO, art.get_size() * ratio)
	_configure_room(path)
	camera_zoom = 0.9
	if spec.size() > 5:
		var viewport_height := float(ProjectSettings.get_setting("display/window/size/viewport_height", 1080))
		camera_zoom = maxf(camera_zoom, viewport_height / bounds.size.y)
	show_banner = false
	_ground = Node2D.new()
	add_child(_ground)
	var background := Sprite2D.new()
	background.texture = art
	background.centered = false
	background.scale = Vector2.ONE * ratio
	_ground.add_child(background)
	_walls = StaticBody2D.new()
	_walls.collision_layer = Combat.LAYER_WORLD
	_walls.collision_mask = 0
	add_child(_walls)
	markers = Node2D.new()
	markers.name = "Markers"
	add_child(markers)
	_marker("start", spec[4])
	_build_boundary(spec[3])
	_room_markers(spec)
	_enter_level()


func _enter_level() -> void:
	super._ready()


func _room_spec(id: String) -> Array:
	return Layouts.ROOMS.get(id, [])


func _default_room() -> String:
	return "snow_pass"


func _configure_room(path: String) -> void:
	music = "snow_trail" if level_id in ["snow_pass","snow_cabin","snow_workers","snow_mill","snow_gate"] else "frost_crypt"
	if path.begins_with("maps/") and not path.ends_with("_concept") or level_id in ["snow_cabin","snow_workers"]:
		ambient_fx = "snow"
	if level_id == "snow_hamlet":
		music = "snow_town"


func _room_markers(spec: Array) -> void:
	if ROUTE.has(level_id):
		var exit_arrival := [.113,.22] if level_id == "snow_workers" else _arrival(ROUTE[level_id][1], spec[3])
		_marker("east", exit_arrival)
	match level_id:
		"snow_main":
			_marker("library", [.081,.292])
			_marker("storage", [.921,.291])
			_marker("boss", [.51,.095])
		"snow_first":
			_marker("dining", [.075,.49])
			_marker("kitchen", [.923,.49])
		"snow_entry":
			_marker("barracks", [.81,.49])
			_marker("chapel", [.186,.49])
		"snow_library":
			_marker("lab", [.88,.236])
		"snow_hamlet":
			_marker("return", [.518,.625])


func _exit_tree() -> void:
	if _boss_active and is_instance_valid(UI) and is_instance_valid(UI.hud):
		UI.hide_boss_bar()


func _party() -> Array:
	return ["knate", ""]


func _spawn_party() -> void:
	super._spawn_party()
	player.move_speed = 430.0
	player.accel = 7100.0
	player.friction = 9600.0
	player.max_slides = 7
	player.close_range_assist = 145.0
	var feet := player.get_node("Feet") as CollisionShape2D
	feet.shape = feet.shape.duplicate()
	(feet.shape as CircleShape2D).radius = 19.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_guide_target) or not is_instance_valid(player):
		return
	_guide_timer -= delta
	if _guide_timer <= 0.0:
		_guide_timer = 0.18
		Game.set_objective(_path_guide.next_point(_walls, bounds, player.global_position, _guide_target.global_position))


func _p(coord: Array) -> Vector2:
	return Vector2(coord[0], coord[1]) * bounds.size


func _marker(id: String, coord: Array) -> void:
	var mark := Marker2D.new()
	mark.name = id
	mark.position = _p(coord)
	markers.add_child(mark)


func _arrival(coord: Array, walk: Array) -> Array:
	var anchor := Vector2(coord[0], coord[1])
	if anchor.x > 0.9:
		anchor.x -= 0.041
	elif anchor.y < 0.10:
		anchor.y += 0.042
	else:
		anchor.y += 0.065
	var polygon := PackedVector2Array()
	for vertex in walk:
		polygon.append(Vector2(vertex[0], vertex[1]))
	return [anchor.x, anchor.y] if Geometry2D.is_point_in_polygon(anchor, polygon) else coord


func _build_boundary(points: Array) -> void:
	var polygon := CollisionPolygon2D.new()
	var vertices := PackedVector2Array()
	for vertex in points:
		vertices.append(_p(vertex))
	polygon.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	polygon.polygon = vertices
	_walls.add_child(polygon)


func _solid(rect: Rect2) -> CollisionShape2D:
	var node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	node.shape = shape
	node.position = rect.get_center()
	_walls.add_child(node)
	return node


func _blocks(rects: Array) -> void:
	for values in rects:
		_solid(Rect2(_p(values.slice(0, 2)), _p(values.slice(2, 4))))


func _castle_texture(id: String) -> AtlasTexture:
	if _props == null:
		_props = load(FOLDER + "castle/props.png")
	var entry: Array = Layouts.ATLAS[id]
	var scale_to_sheet := _props.get_size() / Vector2(3583, 2846)
	var image := AtlasTexture.new()
	image.atlas = _props
	image.filter_clip = true
	image.region = Rect2(Vector2(entry[0], entry[1]) * scale_to_sheet, Vector2(entry[2], entry[3]) * scale_to_sheet)
	return image


func _prop(id: String, coord: Array, width: float, solid := false, flat := false) -> Sprite2D:
	return _place_prop(_castle_texture(id), coord, width, solid, flat)


func _place_prop(image: Texture2D, coord: Array, width: float, solid: bool, flat: bool) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = image
	item.scale = Vector2.ONE * (bounds.size.x * width / image.get_width())
	item.position = _p(coord)
	var size := image.get_size() * item.scale
	item.offset = Vector2(0, -image.get_height() * 0.5)
	(_ground if flat else world).add_child(item)
	if solid:
		var depth := minf(100.0, size.y * 0.32)
		_solid(Rect2(item.position - Vector2(size.x * 0.44, depth), Vector2(size.x * 0.88, depth)))
	return item


func _decorate(entries: Array) -> void:
	for item in entries:
		_prop(item[0], item[1], item[2], item[3], item[4] if item.size() > 4 else false)


func _npc(id: String, name_: String, coord: Array, line: String, action := Callable(), height := 155.0, station: Array = []) -> void:
	var scene: PackedScene = load(Roster.DIRECTORY + Roster.CITIZENS[id] + ".tscn")
	var npc: NPC = scene.instantiate()
	npc.display_name = name_
	npc.talk_prompt = "Talk to " + name_
	npc.body_height = height
	npc.shadow_size = Vector2(height * 0.43, height * 0.14)
	npc.custom_talk = action.is_valid()
	npc.lines = PackedStringArray(["villager: " + line]) if not line.is_empty() else PackedStringArray()
	if not station.is_empty():
		npc.set("action_position", _p(station))
	if action.is_valid():
		npc.talked.connect(func(_actor: NPC) -> void: action.call())
	add_actor(npc, _p(coord))
	_actors[name_] = npc


func _enemy(id: String, name_: String, coord: Array, health: int, defeated := Callable()) -> Enemy:
	var scene: PackedScene = load(Roster.DIRECTORY + Roster.FOES[id] + ".tscn")
	var enemy: Enemy = scene.instantiate()
	enemy.display_name = name_
	enemy.max_hp = health
	if defeated.is_valid():
		enemy.died.connect(func(_actor: Actor) -> void: defeated.call())
	add_actor(enemy, _p(coord))
	return enemy


func _interact(id: String, prompt: String, coord: Array, run: Callable, enabled := true) -> Interactable:
	var spot := Interactable.new()
	spot.prompt = prompt
	spot.position = _p(coord)
	spot.radius = 166.0
	spot.prompt_height = 120.0
	spot.enabled = enabled
	spot.interacted.connect(func(_actor: Node) -> void: run.call())
	add_child(spot)
	_guides[id] = spot
	return spot


func _portal(id: String, target: String, coord: Array, entry := "start", enabled := true) -> void:
	_interact(id, Game.door_prompt(level_id, id, target, entry), coord,
		func() -> void: Game.use_door(level_id, id, target, entry), enabled)


func _guide(target: String) -> void:
	_guide_node(_guides.get(target, _actors.get(target)))


func _guide_node(node: Node2D) -> void:
	_guide_target = node
	_guide_timer = 0.0
	Game.set_objective(_guide_target.global_position if is_instance_valid(_guide_target) else null)


func _set_enabled(id: String, enabled: bool) -> void:
	(_guides[id] as Interactable).set_enabled(enabled)


func _encounter(flag: String, roster: Array, cleared: Callable) -> void:
	var remaining := [roster.size()]
	for foe in roster:
		_enemy(foe[0], foe[1], foe[2], foe[3], func() -> void:
			remaining[0] -= 1
			if remaining[0] == 0:
				Game.set_flag(flag)
				cleared.call()
				Game.save_game())


func _try_sequence(id: String, order: Array, task: String, solved: Callable) -> void:
	var spot: Interactable = _guides[id]
	if id != order[_sequence_step]:
		FX.ring(spot.position, 115.0, Color("#ed8b75"), 0.45)
		if order.find(id) < _sequence_step:
			UI.toast(PUZZLE_NAMES[id] + " is already set.")
		else:
			var help := "Ask the miller for the next step." if level_id == "snow_mill" else "Read the notes at the manifest lock."
			UI.toast("That’s out of order. Your progress is safe. " + help)
		return
	_sequence_step += 1
	FX.ring(spot.position, 115.0, Color("#a5e7fc"), 0.6)
	_update_puzzle_labels(order)
	if _sequence_step < order.size():
		Game.set_flag("snow_puzzle_step_" + level_id, _sequence_step)
		UI.toast("%s · %d / %d" % [task, _sequence_step, order.size()])
		if level_id == "snow_mill":
			_show_mill_step()
		else:
			Quests.set_text(QUEST, "Set the Laboratory seals using the morning watch notes (%d / 3)." % _sequence_step)
		Game.save_game()
		return
	for control in order:
		_set_enabled(control, false)
	solved.call()
	Game.save_game()


func _puzzle_label(text: String, pos: Vector2, tint := Color("#ffe4af")) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size.x = 280
	label.position = pos - Vector2(140, 155)
	label.add_theme_font_size_override("font_size", 25)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", Color("#261f29"))
	label.add_theme_constant_override("outline_size", 6)
	fx_layer.add_child(label)
	return label


func _update_puzzle_labels(order: Array) -> void:
	for i in order.size():
		var label: Label = _puzzle_labels[order[i]]
		var label_text: String = PUZZLE_NAMES[order[i]]
		label.text = label_text + ("  ✓" if i < _sequence_step else "")
		label.modulate = Color("#a6e9c3") if i < _sequence_step else Color.WHITE


func _phase() -> int:
	return int(Game.flag("snow_phase", 0))


func _progress(phase: int, text: String) -> void:
	Game.set_flag("snow_phase", phase)
	Quests.set_text(QUEST, text)
	Game.save_game()


func _setup() -> void:
	if not Quests.is_active(QUEST) and not Quests.is_done(QUEST):
		Quests.start(QUEST, "Find Elara", "Follow the road to the fisherman and look for Elara’s trail.")
	if BACK.has(level_id):
		var back: Array = BACK[level_id]
		_portal("back", back[0], back[1], back[2])
	if ROUTE.has(level_id):
		var forward: Array = ROUTE[level_id]
		var unlocked := (level_id != "snow_cabin" or bool(Game.flag("snow_archer_bound"))) and (level_id != "snow_hamlet" or _phase() >= 1)
		_portal("forward", forward[0], forward[1], "start", unlocked)
		_guide("forward")
	match level_id:
		"snow_pass":
			_npc("15", "Ice Fisher", [.322,.857], "Elara hid the cloth where he couldn't see. Blue wool against the white snow. She wanted someone to follow.")
			if Game.flag("snow_trail_story") and not Game.flag("snow_elara_ribbon"):
				_set_enabled("forward", false)
				var ribbon := Line2D.new()
				ribbon.position = _p([.28,.843])
				ribbon.width = 8.0
				ribbon.default_color = Color("#6b97cc")
				ribbon.points = PackedVector2Array([Vector2(-16, 0), Vector2(-2, -8), Vector2(12, -2), Vector2(4, 8), Vector2(21, 13)])
				_ground.add_child(ribbon)
				_mission_object("elara_ribbon", "Pick up Elara’s ribbon", [.28,.843], _read_elara_ribbon)
				(_guides["elara_ribbon"] as Interactable).interacted.connect(func(_actor: Node) -> void: ribbon.hide())
				_guide("elara_ribbon")
			_enemy("11", "Ice Raider", [.61,.75], 12)
			_npc("18", "Snow Hare", [.51,.45], "A winter hare watches quietly from the snow.", Callable(), 91.0)
		"snow_cabin":
			_cabin()
		"snow_workers":
			_workers_quarter()
		"snow_hamlet":
			_hamlet()
		"snow_mill":
			_mill()
		"snow_gate":
			_blocks([[.20,.39,.077,.068], [.725,.35,.053,.053], [.64,.70,.092,.074]])
			_npc("04","Castle Guard",[.59,.355],"",_speak_gate_guard)
			_set_enabled("forward", _phase() >= 2 or Game.flag("snow_guard_admitted"))
			if not _guides["forward"].enabled:
				_guide("Castle Guard")
		"snow_entry":
			_decorate([["runner",[.50,.97],.18,false,true], ["seat",[.24,.43],.122,true],
				["seat",[.76,.43],.122,true], ["candle",[.31,.54],.053,true],
				["candle",[.69,.54],.053,true], ["plant",[.16,.525],.051,true]])
			_npc("13","Castle Steward",[.77,.51],"",_talk_steward)
			_portal("barracks","snow_barracks",[.901,.498])
			_portal("chapel","snow_chapel",[.085,.49])
		"snow_first":
			_decorate([["runner",[.50,.96],.13,false,true], ["rug",[.222,.51],.224,false,true],
				["rug",[.778,.51],.224,false,true], ["bookcase",[.268,.36],.13,true],
				["desk",[.22,.482],.15,true], ["fireplace",[.76,.354],.133,true],
				["seat",[.775,.477],.091,true], ["window",[.20,.244],.041,false,true],
				["candle",[.58,.69],.038,true]])
			_portal("dining","snow_dining",[.039,.49])
			_portal("kitchen","snow_kitchen",[.963,.49])
			if _phase() == 1 and _relay_count() < SEAL_ORDER.size():
				_set_enabled("forward", false)
				_npc("04", "Royal Checkpoint Guard", [.505,.153],
					"No runners past this post without the morning records. The Kitchen, Barracks, and Chapel keep them.")
				_guide("")
		"snow_main":
			_main_hall()
		"snow_dining":
			_dining()
		"snow_library":
			_library()
		"snow_lab":
			_lab()
		"snow_storage":
			_storage()
		"snow_boss":
			_throne()
		"snow_barracks":
			_blocks([[.123,.32,.116,.128],[.123,.51,.116,.118],[.123,.705,.116,.12],
				[.76,.32,.114,.128],[.76,.51,.114,.118],[.76,.705,.114,.12]])
			_npc("04","Off-duty Guard",[.56,.36],"Most of us grew up in Frostveil. Hunger doesn't stop at the castle wall.")
			_relay_record("watch", "Read the watch roster", [.49,.48],
				"The watch horn sounds before the chapel bell. Below the rota Isolde has written: ‘Detain anyone who helps a ration thief. Leave their doors open so the street can see.’")
			_prisoner_mission()
			_guide("back")
		"snow_kitchen":
			_blocks([[.09,.29,.068,.52],[.29,.435,.326,.125],[.68,.286,.151,.078],[.724,.733,.15,.11]])
			_npc("08","Castle Cook",[.32,.685],"There is broth on the fire. If you bring enough grain, we can feed the hamlet.",Callable(),155.0,[.45,.627])
			_relay_record("hearth", "Read the kitchen dispatch", [.54,.64],
				"The ovens are lit before the morning watch comes for bread. The hearth is the first signal.")
			_guide("back")
		"snow_chapel":
			_blocks([[.416,.244,.174,.087],[.241,.426,.159,.093],[.596,.426,.16,.09],
				[.241,.565,.159,.09],[.596,.565,.16,.09]])
			_npc("05","Keeper of the Chapel",[.307,.723],"I used to light these candles for a mild winter. Now I light them to guide people home.")
			_relay_record("bell", "Read the chapel register", [.50,.39],
				"The bell sounds after the watch changes. Its last toll announces that the gates are open.")
			_interact("satchel", "Search the courier’s satchel", [.706,.75], _find_courier,
				Quests.is_active(COURIER) and not Game.flag("snow_courier_found"))
			if Quests.is_active(MEDICINE) and not Game.flag("snow_medicine_recovered"):
				_mission_object("medicine", "Recover the confiscated medicine", [.30,.64], _recover_medicine)
			_guide("back")


func _start() -> void:
	if not Game.flag("seen_" + level_id):
		Game.set_flag("seen_" + level_id)
		UI.banner(Game.LEVEL_NAMES.get(level_id, "Frostveil Peaks"), "Episode II")
	if level_id == "snow_pass" and not Game.flag("snow_intro"):
		await Director.begin()
		await Director.pan(_p([.32,.84]), 0.8, 1.02)
		await Director.say([
			"knate: Mortis took Elara north. If he makes it across the sea with her, I lose the trail.",
			"ice fisher: I saw them last night. She left a strip of blue cloth on the rail when he turned away.",
			"knate: Show me. I taught her that signal when we got separated in the forest.",
		])
		await Director.zoom(camera_zoom, 0.35)
		await Director.end()
		Game.set_flag("snow_intro")
		Game.save_game()
	if level_id == "snow_workers" and not (_guides["forward"] as Interactable).enabled:
		UI.toast("The workers are defending their homes. Make them back down to pass.")


func _read_elara_ribbon() -> void:
	if Director.busy:
		return
	await Director.say([
		"narrator: The ribbon is tied with Elara’s knot. One loop for ‘I was here,’ two for ‘follow me.’ There are two.",
		"ice fisher: They went to the crossing. Ask for Icetusk if you reach the hamlet. The man who took her was looking for a boat.",
		"knate: Then I'll find the boatman.",
	])
	Game.set_flag("snow_elara_ribbon")
	_set_enabled("elara_ribbon", false)
	_set_enabled("forward", true)
	Quests.set_text(QUEST, "Follow Elara’s trail to the crossing. Icetusk the boatman lives in the hamlet beyond.")
	_guide("forward")
	Game.save_game()


func _cabin() -> void:
	var props: Texture2D = load(FOLDER + "references/WreckedHouses.png")
	var shelter := AtlasTexture.new()
	shelter.atlas = props
	shelter.filter_clip = true
	shelter.region = Rect2(props.get_size() * Vector2(.255,0), props.get_size() * Vector2(.311,1))
	_place_prop(shelter, [.68,.46], .07, true, false)
	var ghost_point := [.68,.54]
	var bridge_locked := bool(Game.flag("snow_trail_story")) and _phase() == 0 and not bool(Game.flag("snow_bridge_lowered"))
	if not Game.flag("snow_archer_bound"):
		_npc("06","Dead Archer",ghost_point,"",_bind_archer)
		_guide("Dead Archer")
	else:
		_guide("forward")
	if bridge_locked:
		_bridge_barrier = _solid(Rect2(_p([.851,.401]), _p([.009,.182])))
		_bridge_chain = Line2D.new()
		_bridge_chain.width = 8
		_bridge_chain.default_color = Color("#7b5438")
		_bridge_chain.points = PackedVector2Array([_p([.853,.425]), _p([.872,.456]), _p(BRIDGE_LATCH)])
		world.add_child(_bridge_chain)
		_prop("shield", [.805,.456], .014)
		_bridge_glow = SnowFX.beacon(_ground, _p(BRIDGE_POST), Vector2(175, 105), Color("#93d3f2b0"))
		_puzzle_labels["bridge_post"] = _puzzle_label("Shooting post", _p(BRIDGE_POST))
		_show_archer_target("Bridge rope", BRIDGE_LATCH)
		_set_enabled("forward", false)
		_interact("bridge_post", "Signal the Dead Archer", BRIDGE_POST,
			_signal_archer.bind(BRIDGE_POST, BRIDGE_LATCH, _open_bridge), Game.flag("snow_archer_bound"))
		if Game.flag("snow_archer_bound"):
			_guide("bridge_post")


func _bind_archer() -> void:
	if Game.flag("snow_archer_bound") or Director.busy:
		return
	await Director.say([
		"dead archer: I kept this crossing before the queen replaced its watch. I saw a girl pull at the road sign as they took her over.",
		"knate: Elara. Can you get me across?",
		"dead archer: The far latch is held by a rope. At the shooting post, face the rope and signal me. I’ll shoot where you’re looking.",
	])
	Game.set_flag("snow_archer_bound")
	Game.set_flag("snow_summon", "dead_archer")
	Game.set_flag("grimoire_awakened")
	Game.add_necro(65.0)
	UI.toast("Dead Archer bound. " + ("RT / LT" if UI.using_gamepad else "1 / 2") + " selects a soul. " + UI.key_label("summon") + " summons it.")
	(_actors["Dead Archer"] as NPC).queue_free()
	if _guides.has("bridge_post"):
		_set_enabled("bridge_post", true)
		Quests.set_text(QUEST, "At the glowing post, face the bridge rope. Interact to signal the Dead Archer.")
		_guide("bridge_post")
	else:
		_set_enabled("forward", true)
		Quests.set_text(QUEST, "Cross the bridge and find Icetusk in the hamlet.")
		_guide("forward")
	Game.save_game()


func _show_archer_target(text: String, target_coord: Array) -> void:
	var target := _p(target_coord)
	_archer_target_label = _puzzle_label(text, target + Vector2(0, 45), Color("#a9e5ff"))
	_archer_target_glow = SnowFX.beacon(_ground, target, Vector2(110, 90), Color("#86ddffb0"))


func _signal_archer(post_coord: Array, target_coord: Array, on_hit: Callable) -> void:
	if Director.busy:
		return
	var from := _p(post_coord)
	var target := _p(target_coord)
	var direction := from.direction_to(target)
	if player.facing.dot(direction) < 0.72:
		FX.ring(target, 86.0, Color("#a9e5ff"), 0.6)
		UI.toast("Face the blue target, then signal the Dead Archer again.")
		return
	_npc("06", "Called Archer", post_coord, "")
	var archer: NPC = _actors["Called Archer"]
	await Director.begin(false)
	archer.scripted = true
	archer.set_facing(direction)
	archer.play_anim("attack", true)
	FX.ring(from, 82.0, Color("#c9e8ff"), 0.35)
	await Director.wait(0.24)
	var arrow := Sprite2D.new()
	arrow.texture = preload("res://assets/fx/arrow.png")
	arrow.position = from - Vector2(0, 70)
	arrow.rotation = arrow.position.direction_to(target).angle() + PI * 0.5
	fx_layer.add_child(arrow)
	Audio.sfx_at("swing", from)
	var shot := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	shot.tween_property(arrow, "position", target, 0.32)
	await shot.finished
	arrow.queue_free()
	archer.queue_free()
	_archer_target_label.hide()
	_archer_target_glow.hide()
	FX.dust(target, Color("#dfe9ee"), 12)
	on_hit.call()
	await Director.end()


func _open_bridge() -> void:
	_bridge_chain.hide()
	_bridge_glow.hide()
	_puzzle_labels["bridge_post"].hide()
	_bridge_barrier.disabled = true
	_path_guide.invalidate()
	Director.shake(0.25)
	Game.set_flag("snow_bridge_lowered")
	_set_enabled("bridge_post", false)
	_set_enabled("forward", true)
	Quests.set_text(QUEST, "The bridge is open. Ask for Icetusk at the hamlet gate.")
	_guide("forward")
	Game.save_game()


func _workers_quarter() -> void:
	_blocks([[.053,.282,.156,.03],[.677,.348,.083,.018]])
	var forward: Interactable = _guides["forward"]
	var has_hostiles := false
	for worker in WORKERS:
		var id: String = worker[0]
		if _phase() > 0 or Game.flag("snow_worker_yielded_" + id):
			_npc(id, worker[1], worker[3], worker[5], Callable(), worker[4])
		else:
			has_hostiles = true
			_enemy(id + "-furious", worker[1], worker[2], 5, _worker_yielded.bind(id))
	forward.set_enabled(not has_hostiles)
	if has_hostiles:
		_guide("")
		if _phase() == 0:
			Quests.set_text(QUEST, "The workers think you came for their grain. Defend yourself until they stand down.")
	if _phase() <= 1 and not Game.flag("snow_elder_helped"):
		_interact("beam", "Lift the beam off the shelter stair", [.676,.793], _help_elder, not has_hostiles)
		if not has_hostiles and not Quests.is_done(EAVES):
			Quests.start(EAVES, "Beneath the Eaves", "Help lift the beam blocking the elder’s shelter stair.")
	if Quests.is_active(LAST_PATROL) and not Game.flag("snow_last_patrol_cleared"):
		_encounter("snow_last_patrol_cleared", [
			["07", "Royal Patrol Leader", [.59,.68], 18],
			["07", "Royal Patrol Soldier", [.59,.73], 14],
		], _last_patrol_cleared)
		_guide("")


func _worker_yielded(id: String) -> void:
	Game.set_flag("snow_worker_yielded_" + id)
	Game.save_game()
	for worker in WORKERS:
		if not Game.flag("snow_worker_yielded_" + worker[0]):
			return
	(_guides["forward"] as Interactable).set_enabled(true)
	if _guides.has("beam"):
		_set_enabled("beam", true)
		Quests.start(EAVES, "Beneath the Eaves", "Help lift the beam blocking the elder’s shelter stair.")
	Quests.set_text(QUEST, "The workers yielded. Check on the elder or follow the road to Icetusk’s hamlet.")
	_guide("forward")
	UI.toast("The workers back down. The way to the hamlet is open.")
	Game.save_game()


func _help_elder() -> void:
	if Director.busy:
		return
	var p := _p([.676,.793])
	await Director.begin()
	await Director.pan(p - Vector2(0, 90), 0.55)
	FX.dust(p, Color("#c6dce9"), 14)
	Director.shake(0.35)
	await Director.say([
		"forager: The watch kicked the brace out. I could hear him under the stair when you came down the road.",
		"knate: It’s clear. Take my hand.",
		"elder: Tell the gatekeeper Nessa saw you help. She won’t say it herself unless someone asks.",
	])
	await Director.end()
	Game.set_flag("snow_elder_helped")
	_set_enabled("beam", false)
	Quests.complete(EAVES)
	Game.save_game()


func _mission_object(id: String, prompt: String, coord: Array, interaction: Callable) -> void:
	var spot := _interact(id, prompt, coord, interaction)
	var glint := SnowFX.beacon(_ground, spot.position, Vector2(210, 155), Color("#f9d482b0"))
	spot.interacted.connect(func(_actor: Node) -> void: glint.hide())


func _mill() -> void:
	var restored := _phase() >= 2 or bool(Game.flag("snow_mill_restored"))
	var cleared := restored or bool(Game.flag("snow_mill_cleared"))
	_npc("09", "Hamlet Miller", [.46,.55], "", _speak_miller, 155.0, [.46,.55])
	_interact("brake", "Lift the wheel brake", [.31,.54],
		_try_sequence.bind("brake", MILL_ORDER, "Mill wheel", _restore_mill), cleared and not restored)
	var gate_prompt := "Signal the Dead Archer" if Game.flag("snow_archer_bound") else "Open the water gate"
	_interact("sluice", gate_prompt, MILL_SHOT_POST, _signal_mill_archer, cleared and not restored)
	_interact("clutch", "Engage the bridge clutch", [.795,.55], _try_mill_clutch, false)
	_prop("barrel", [.31,.505], .025, false)
	_prop("crates", [.55,.545], .032, false)
	_prop("barrel", [.79,.515], .028, false)
	_set_enabled("forward", restored)
	if restored:
		if _phase() == 1 and not Game.flag("snow_guard_admitted") and not Game.flag("snow_seizure_order"):
			_prepare_order()
		else:
			_guide("forward")
		return
	_mill_weight = PushBlock.new()
	_mill_weight.texture = _castle_texture("crates")
	_mill_weight.position = _p([.833,.563])
	world.add_child(_mill_weight)
	_mill_plate = PressurePlate.new()
	_mill_plate.position = _mill_weight.position + Vector2.RIGHT * _mill_weight.step * 2.0
	# The plate’s floor sprites must draw above the painted map background.
	_mill_plate.z_index = 8
	_ground.add_child(_mill_plate)
	_mill_plate.changed.connect(_mill_plate_changed)
	_interact("reset_weight", "Return the crate to its starting spot", [.765,.591], _reset_mill_weight, cleared)
	_sequence_step = clampi(int(Game.flag("snow_puzzle_step_" + level_id, 0)), 0, MILL_ORDER.size() - 1)
	if _sequence_step < 2 and Game.flag("snow_archer_bound"):
		_show_archer_target("Water gate pin", MILL_GATE_PIN)
		_archer_target_label.visible = cleared
		_archer_target_glow.visible = cleared
	for id in MILL_ORDER:
		_puzzle_labels[id] = _puzzle_label(PUZZLE_NAMES[id], _guides[id].position)
		_puzzle_labels[id].visible = cleared
	_update_puzzle_labels(MILL_ORDER)
	_mill_plate_label = _puzzle_label("Floor plate", _mill_plate.position, Color("#aff0fa"))
	_mill_plate_label.visible = cleared
	_mill_weight_label = _puzzle_label("Push crate →", _mill_weight.position + Vector2(0, -40))
	_mill_weight_label.reparent(_mill_weight, true)
	_mill_weight_label.z_index = 10
	_mill_weight_label.visible = cleared
	if cleared:
		_show_mill_step()
	else:
		_guide("")
		_encounter("snow_mill_cleared", [
			["11", "Bridge Raider", [.59,.55], 12],
			["17", "Mill Golem", [.753,.555], 26],
		], _mill_cleared)


func _speak_miller() -> void:
	if Director.busy:
		return
	if Game.flag("snow_mill_restored") or _phase() >= 2:
		await Director.say(["miller: The wheel will pull Frostia's food carts through. Get to the castle before the captain sees it turning."])
		return
	await Director.say([
		"miller: They left me here with a golem to keep the villagers back. The watch took the grain over this bridge. I heard them say Icetusk's boat was next.",
		"miller: Lift the brake first. The watch jammed the water gate with a pin across the channel. Your archer can knock it loose. Then push the crate onto the floor plate.",
		"miller: When the plate lights up, pull the bridge clutch. If the crate gets stuck, the reset lever puts it back.",
	])


func _mill_cleared() -> void:
	for control in MILL_ORDER:
		_puzzle_labels[control].show()
	_set_enabled("brake", true)
	_set_enabled("sluice", true)
	_set_enabled("reset_weight", true)
	_mill_plate_label.show()
	_mill_weight_label.show()
	if is_instance_valid(_archer_target_label):
		_archer_target_label.show()
		_archer_target_glow.show()
	_show_mill_step()


func _show_mill_step() -> void:
	_set_enabled("clutch", _sequence_step == 2 and _mill_plate.pressed)
	match _sequence_step:
		0:
			Quests.set_text(QUEST, "Mill 1/3 · Lift the wheel brake on the west bank.")
			_guide("brake")
		1:
			var clue := "Face the blue pin and signal the Dead Archer." if Game.flag("snow_archer_bound") else "Open the water gate near the bridge."
			Quests.set_text(QUEST, "Mill 2/3 · " + clue)
			_guide("sluice")
		2:
			if _mill_plate.pressed:
				Quests.set_text(QUEST, "Mill 3/3 · The plate is lit. Pull the bridge clutch.")
				_guide("clutch")
			else:
				Quests.set_text(QUEST, "Mill 3/3 · Walk into the crate from the left. Push it onto the floor plate, then pull the clutch.")
				_guide_node(_mill_plate)


func _signal_mill_archer() -> void:
	var open_gate := _try_sequence.bind("sluice", MILL_ORDER, "Mill wheel", _restore_mill)
	if _sequence_step != 1 or not Game.flag("snow_archer_bound"):
		open_gate.call()
		return
	_signal_archer(MILL_SHOT_POST, MILL_GATE_PIN, open_gate)


func _mill_plate_changed(pressed: bool) -> void:
	_mill_weight.locked = pressed
	_mill_weight_label.visible = not pressed and Game.flag("snow_mill_cleared")
	_mill_plate_label.text = "Floor plate  ✓" if pressed else "Floor plate"
	if _sequence_step == 2:
		_show_mill_step()


func _reset_mill_weight() -> void:
	if not _mill_weight.get("_moving"):
		_mill_weight.reset_to_origin()
		_mill_weight.locked = false
		UI.toast("The counterweight is back at the start.")


func _try_mill_clutch() -> void:
	if not _mill_plate.pressed or _mill_weight.get("_moving"):
		UI.toast("Walk into the crate from its left side until it clicks onto the floor plate.")
		return
	_try_sequence("clutch", MILL_ORDER, "Mill wheel", _restore_mill)


func _restore_mill() -> void:
	Game.set_flag("snow_mill_restored")
	for label in _puzzle_labels.values():
		label.hide()
	_mill_plate_label.hide()
	_mill_weight_label.hide()
	_set_enabled("reset_weight", false)
	Director.shake(0.3)
	_prepare_order()
	UI.toast("The wheel catches. The crossing is open.")


func _prepare_order() -> void:
	_set_enabled("forward", false)
	_mission_object("seizure_order", "Take the queen’s seizure order", [.885,.528], _take_order)
	_prop("crates", [.89,.505], .029)
	Quests.set_text(QUEST, "The mill is running. Search the abandoned grain cart for the seizure order.")
	_guide("seizure_order")


func _take_order() -> void:
	if Director.busy:
		return
	await Director.say([
		"narrator: Isolde’s seal is pressed into black wax. The order directs the watch to empty the workers’ shelters before dawn.",
		"narrator: Icetusk’s boat is listed beside the grain. The guard who signed the order is posted at Snow Castle’s outer gate.",
	])
	Game.set_flag("snow_seizure_order")
	_set_enabled("seizure_order", false)
	_set_enabled("forward", true)
	Quests.set_text(QUEST, "Show the seizure order to the guard at the castle gate.")
	_guide("forward")
	Game.save_game()


func _speak_gate_guard() -> void:
	if Director.busy:
		return
	if _phase() >= 2 or Game.flag("snow_guard_admitted"):
		await Director.say(["castle guard: I can hold this gate until the captain checks the watch. Make it count."])
		return
	await Director.begin()
	await Director.pan(_actors["Castle Guard"].global_position - Vector2(0, 70), 0.65)
	await Director.say([
		"knate: You signed for Icetusk’s boat. The miller saw your watch take it. Where is it?",
		"castle guard: I signed the receipt. Isolde gave Mortis leave to take it, then blamed the workers when it went missing. The Laboratory keeps the real shipping record.",
		"castle guard: My mother lives under those houses. Take my runner’s tally. Ask for the service records in the Kitchen, Barracks, and Chapel.",
	])
	await Director.end()
	Game.set_flag("snow_guard_admitted")
	Quests.set_text(QUEST, "Find where Mortis took Elara. Read the service records in the Kitchen, Barracks, and Chapel.")
	_set_enabled("forward", true)
	_guide("forward")
	Game.save_game()


func _hamlet() -> void:
	_blocks([[.372,.305,.105,.127],[.56,.28,.088,.136],[.356,.61,.087,.107],
		[.59,.626,.088,.09],[.489,.471,.058,.091],[.59,.724,.075,.04]])
	_npc("03","Icetusk",[.343,.52],"",_meet_icetusk)
	_npc("02","Frostia",[.538,.59],"",_talk_frostia)
	_npc("05","Snow Villager",[.287,.55],"Icetusk brought me broth yesterday. I think he gave me his share.")
	_npc("10","Rebel Medic",[.56,.649],"",_talk_medic,155.0,[.567,.616])
	_npc("14","Rebel Blacksmith",[.232,.52],"",_talk_blacksmith,155.0,[.261,.532])
	_npc("12","Snow Hound",[.069,.565],"The hound sniffs your boot, then settles in the lee of the path.",Callable(),92.0)
	var admitted := _phase() >= 1 or bool(Game.flag("snow_village_admitted"))
	if not admitted:
		_village_barrier = _solid(Rect2(_p([.161,.399]), _p([.015,.354])))
		_village_gate = _prop("gate_closed", [.167,.597], .067)
		_npc("04", "Hamlet Gatekeeper", [.118,.535], "", _meet_gatekeeper)
	if _phase() <= 0:
		_guide("Icetusk" if admitted else "Hamlet Gatekeeper")
	elif _phase() >= 4:
		_guide("Rebel Medic" if _phase() == 4 and not Game.flag("snow_grain_distributed") else "Frostia")
	if _phase() >= 5:
		_enable_departure()


func _meet_gatekeeper() -> void:
	if Director.busy:
		return
	if Game.flag("snow_village_admitted"):
		await Director.say(["gatekeeper: Icetusk is inside. Follow the lane."])
		return
	await Director.begin()
	await Director.pan(_p([.145,.515]), 0.55)
	if Game.flag("snow_elder_helped"):
		await Director.say([
			"gatekeeper: Nessa said you lifted the beam off the old man’s stair. She still wants you to keep your sword sheathed.",
			"knate: I can do that. I’m looking for a girl who came through with a man carrying castle silver.",
			"gatekeeper: Follow the lane to Icetusk. Give him the same account you gave me.",
		])
	else:
		await Director.say([
			"gatekeeper: Word from the lower road says you fought three of ours. State your business from there.",
			"knate: Elara left a strip of blue cloth at the crossing. The man with her paid in castle silver.",
			"gatekeeper: Wait here while Icetusk checks that story.",
		])
		await Director.pan(_actors["Icetusk"].global_position - Vector2(0, 75), 0.65)
		await Director.say(["icetusk: I know the coin he’s talking about. Let him as far as the well."])
	await Director.end()
	Game.set_flag("snow_village_admitted")
	_village_barrier.set_deferred("disabled", true)
	_path_guide.invalidate()
	_village_gate.texture = _castle_texture("gate_open")
	Quests.set_text(QUEST, "Follow the public lane to Icetusk. The hamlet is still closed to visitors beyond the lane.")
	if Quests.is_active(EAVES):
		Quests.set_text(EAVES, "Return to the workers’ houses if you want to help clear the shelter stair.")
	_guide("Icetusk")
	Game.save_game()


func _enable_departure() -> void:
	_interact("departure","Leave for the Shattered Sea",[.954,.493],
		func() -> void: Game.use_door(level_id, "departure", "snow_ending"))
	if _guides.has("forward"):
		(_guides["forward"] as Interactable).set_enabled(false)
	_guide("departure")


func _meet_icetusk() -> void:
	if Director.busy or (_phase() == 0 and not Game.flag("snow_village_admitted")):
		return
	if _phase() != 0:
		await Director.say(["icetusk: Frostia has people ready to carry the food as soon as the castle lets us through."])
		return
	await Director.begin()
	await Director.pan(_actors["Icetusk"].global_position - Vector2(0, 85), 0.55)
	await Director.say([
		"icetusk: The watch took my boat. I saw Mortis bring Elara aboard. They sailed out before dawn.",
		"knate: Can you get me there?",
		"icetusk: If we get my boat back. The castle guard who signed the seizure keeps the key.",
	])
	await Director.pan(_actors["Frostia"].global_position - Vector2(0, 80), 0.85)
	await Director.walk(_actors["Frostia"], _p([.538,.55]), 215.0)
	await Director.say([
		"frostia: That same watch took our winter grain. The miller saw them do it, but he hasn’t come home.",
		"knate: I'll find him. If he's still at the mill, he can tell us where they took the grain and the boat.",
	])
	await Director.end()
	_progress(1, "Find the missing miller east of the hamlet. He saw the watch take Icetusk’s boat.")
	(_guides["forward"] as Interactable).set_enabled(true)
	_guide("forward")


func _talk_frostia() -> void:
	if _phase() < 4:
		await Director.say(["frostia: Grain for tonight. Seeds for the spring. Keep the two sacks separate."])
		return
	if _phase() == 4:
		if not Game.flag("snow_grain_distributed"):
			await Director.say(["frostia: Take the grain sack to the medic first. She has broth on the fire. I'll put the seed away when you return."])
			return
		await Director.begin()
		await Director.pan(_actors["Frostia"].global_position - Vector2(0, 80), 0.55)
		var lines := [
			"frostia: One sack went into the broth. This one goes under the chapel floor until planting season.",
			"icetusk: The guard brought my boat down with the carts. Mortis paid for a berth at the far quay. That's where we'll start.",
			"knate/determined: Elara left us a trail once. We can find it again.",
		]
		if Quests.is_done(COURIER):
			lines.insert(1, "frostia: Iven's list told us which doors to knock on first. His mother is coming down to help with the rest.")
		await Director.say(lines)
		await Director.end()
		Game.remove_item("snow_seeds")
		Game.set_flag("episode2_complete")
		_progress(5, "Leave the hamlet for the Shattered Sea.")
		Quests.complete(QUEST)
		Game.save_game()
		_enable_departure()
	else:
		await Director.say(["frostia: Go on, Knate. We'll take care of each other here."])


func _talk_medic() -> void:
	if Director.busy:
		return
	if _phase() > 0 and Game.flag("snow_medicine_recovered") and Quests.is_active(MEDICINE):
		await Director.say([
			"medic: The chapel kept this after the watch raided my shelves. Set it beside the basin. I can dress the miller’s burns now.",
		])
		Quests.complete(MEDICINE)
		player.heal(player.max_hp)
		Game.add_necro(20.0)
		Game.save_game()
		if _phase() != 4 or Game.flag("snow_grain_distributed"):
			return
	if _phase() != 4 or Game.flag("snow_grain_distributed"):
		if _phase() in [1, 2, 3] and not Quests.is_active(MEDICINE) and not Quests.is_done(MEDICINE):
			await Director.say([
				"medic: The watch emptied my shelves. The chapel keeper managed to hide a tin of dressings when they carried it in. If you get inside the castle, bring it back.",
			])
			Quests.start(MEDICINE, "What the Watch Took", "Recover the medicine hidden in the castle chapel and return it to the medic.")
			Game.save_game()
		else:
			await Director.say(["medic: When the carts arrive, we'll feed the workers' houses and the mill first."])
		return
	await Director.say([
		"medic: Set the winter grain here. There are two pots on the fire. Once these boil, we'll send the first ladles down to the workers' houses.",
		"knate: The miller asked if you could spare a bowl for him.",
		"medic: He'll get one. Take the seed to Frostia before anyone opens that sack by mistake.",
	])
	Game.remove_item("snow_grain")
	Game.set_flag("snow_grain_distributed")
	Quests.set_text(QUEST, "Bring the spring seed to Frostia.")
	_guide("Frostia")
	Game.save_game()


func _talk_blacksmith() -> void:
	if Director.busy:
		return
	if _phase() < 4:
		await Director.say(["blacksmith: When this is over, I owe the miller a new wheel pin. First we need the grain."])
	elif Quests.is_done(LAST_PATROL):
		await Director.say(["blacksmith: The families have gone back inside. The repaired doors will hold tonight."])
	elif Game.flag("snow_last_patrol_cleared"):
		await Director.say([
			"blacksmith: Nessa saw the last soldier cross the ridge. She’s taking hot broth down with the medic.",
			"knate: Tell her to send word to the gate if the patrol comes back.",
		])
		Quests.complete(LAST_PATROL)
		Game.add_necro(20.0)
		Game.save_game()
	elif Quests.is_active(LAST_PATROL):
		await Director.say(["blacksmith: Follow the road back under the workers’ houses. The patrol has been waiting between the shelters."])
	else:
		await Director.say([
			"blacksmith: Two of Isolde’s soldiers went back to the shelters. They say her old order still stands and they’ll take the grain when it arrives.",
			"knate: I’ll meet them on the road before the first cart gets there.",
		])
		Quests.start(LAST_PATROL, "The Last Patrol", "Stop the queen’s soldiers at the workers’ houses, then report back to the blacksmith.")
		Game.save_game()


func _last_patrol_cleared() -> void:
	Quests.set_text(LAST_PATROL, "The shelters are clear. Report back to the hamlet blacksmith.")
	_guide("forward")
	UI.toast("The patrol is down. The shelter road is clear.")


func _recover_medicine() -> void:
	if Director.busy:
		return
	await Director.say(["narrator: The medicine tin bears the hamlet’s mark. Someone packed it into the chapel’s spare linens."])
	Game.set_flag("snow_medicine_recovered")
	_set_enabled("medicine", false)
	Quests.set_text(MEDICINE, "Return the dressings to the hamlet medic.")
	Game.save_game()


func _talk_steward() -> void:
	if Director.busy:
		return
	if Quests.is_done(PRISONERS):
		await Director.say(["steward: They reached the lower road. I struck their names off the evening count."])
	elif Quests.is_active(PRISONERS):
		await Director.say(["steward: Use the door at the east end of this hall. They’ve stopped bringing meals to the detainees."])
	else:
		await Director.say([
			"steward: The queen’s watch seized two carriers for giving bread away from a royal cart. The barracks jailer has their key.",
			"knate: How long have they been down there?",
			"steward: Long enough that the watch stopped asking for an inventory of their belongings.",
		])
		Quests.start(PRISONERS, "The Queen’s Prisoners", "Defeat the jailer and free the two food carriers in the Barracks.")
		Game.save_game()


func _prisoner_mission() -> void:
	if Quests.is_done(PRISONERS):
		_prop("gate_open", [.493,.285], .20)
		return
	if not Quests.is_active(PRISONERS):
		return
	var gate := _prop("gate_closed", [.493,.285], .20)
	var cleared := bool(Game.flag("snow_jailer_down"))
	_interact("cell", "Unlock the carriers’ cell", [.49,.331], _free_prisoners.bind(gate), cleared)
	if not cleared:
		_encounter("snow_jailer_down", [
			["07", "Royal Jailer", [.46,.522], 18],
			["07", "Royal Enforcer", [.65,.69], 15],
		], func() -> void:
			_set_enabled("cell", true)
			_guide("cell"))


func _free_prisoners(gate: Sprite2D) -> void:
	if Director.busy:
		return
	_set_enabled("cell", false)
	await Director.begin()
	await Director.pan(_p([.49,.32]), 0.55)
	gate.texture = _castle_texture("gate_open")
	_npc("05", "Detained Carrier", [.45,.33], "")
	_npc("09", "Detained Miller’s Hand", [.54,.33], "")
	await Director.say([
		"carrier: The jailer said the queen wanted us left here until someone brought her the rest of the names.",
		"knate: The steward can get you out through the servants’ hall. Go while the watch is still looking for me.",
	])
	await Director.walk_all([[_actors["Detained Carrier"], _p([.45,.44])],
		[_actors["Detained Miller’s Hand"], _p([.54,.44])]], 195.0)
	await Director.end()
	Quests.complete(PRISONERS)
	Game.add_necro(25.0)
	_guide("back")
	Game.save_game()


func _main_hall() -> void:
	_decorate([["runner",[.50,.977],.144,false,true], ["runner",[.50,.653],.144,false,true],
		["runner",[.50,.329],.144,false,true], ["column",[.401,.64],.055,true],
		["column",[.601,.64],.055,true],["short_column",[.401,.81],.042,true],
		["short_column",[.601,.81],.042,true],["candle",[.343,.81],.035,true],
		["candle",[.658,.81],.035,true], ["window",[.097,.237],.044,false,true],
		["window",[.899,.237],.044,false,true], ["shield",[.51,.12],.06,false,true]])
	_portal("library","snow_library",[.041,.293])
	var storage_open := _phase() >= 3 or (_phase() == 2 and bool(Game.flag("snow_captain_down")))
	_portal("storage","snow_storage",[.954,.291],"start",storage_open)
	_portal("boss","snow_boss",[.50,.045],"start",_phase() >= 3)
	if _phase() <= 2 and not Game.flag("snow_captain_down"):
		_encounter("snow_captain_down", [
			["07","Snow Castle Captain",[.50,.55],25],
			["07","Royal Hall Sentry",[.57,.49],15],
		], func() -> void:
			if _phase() == 2:
				_set_enabled("storage", true)
				_guide("storage")
				Quests.set_text(QUEST, "The captain dropped the store key. Enter the Storage Room in the east wing."))
	_guide("boss" if _phase() >= 3 else ("storage" if storage_open else ("library" if _phase() < 2 else "")))


func _dining() -> void:
	_decorate([["rug_large",[.57,.898],.605,false,true], ["table",[.572,.664],.57,true],
		["chair",[.389,.544],.059,true],["chair",[.566,.544],.059,true],["chair",[.748,.544],.059,true],
		["chair",[.389,.753],.059,true],["chair",[.566,.753],.059,true],["chair",[.748,.753],.059,true],
		["window",[.427,.272],.05,false,true], ["window",[.649,.272],.05,false,true],
		["candle",[.827,.40],.052,true]])
	_npc("08","Banquet Cook",[.34,.855],"",_speak_courier_contact)
	_guide("back")


func _speak_courier_contact() -> void:
	if Director.busy:
		return
	if Quests.is_done(COURIER):
		await Director.say(["cook: I'll take Iven's letter down to his mother when the carts come through."])
	elif Game.flag("snow_courier_found"):
		await Director.say([
			"cook: He left the satchel in the chapel? Then he must have made it past the watch.",
			"knate: There's a letter for his mother. The rest names the houses that never received their rations.",
			"cook: Give those names to Frostia when you get back. I'll see his mother gets the letter.",
		])
		Quests.complete(COURIER)
		Game.add_necro(35.0)
		UI.toast("Iven’s Last Round complete. Necromancy restored.")
		Game.save_game()
	elif not Quests.is_active(COURIER):
		await Director.say([
			"cook: Iven carried bread from this table to the workers' houses. When the watch came for him, he went toward the chapel.",
			"knate: I'll look for him.",
		])
		Quests.start(COURIER, "Iven’s Last Round", "Look for the missing courier’s satchel in the castle chapel.")
		Game.save_game()
	else:
		await Director.say(["cook: The chapel is off the Entry Hall. That's where I last saw Iven."])


func _find_courier() -> void:
	if Director.busy:
		return
	await Director.say([
		"narrator: The satchel holds a list of missed deliveries and a letter still sealed with flour paste.",
		"narrator: ‘Ma, I crossed with the last of the kitchen bread. When the watch stops looking, I'll take the lower road home.’",
	])
	Game.set_flag("snow_courier_found")
	_set_enabled("satchel", false)
	Quests.set_text(COURIER, "Bring Iven’s letter to the banquet cook in the Dining Hall.")
	Game.save_game()


func _relay_record(id: String, prompt: String, coord: Array, clue: String) -> void:
	_interact("record_" + id, prompt, coord, _read_relay.bind(id, clue))


func _relay_count() -> int:
	var total := 0
	for id in SEAL_ORDER:
		if Game.flag("snow_relay_" + id):
			total += 1
	return total


func _read_relay(id: String, clue: String) -> void:
	if Director.busy:
		return
	await Director.say(["narrator: " + clue])
	if _phase() != 1 or Game.flag("snow_relay_" + id):
		return
	Game.set_flag("snow_relay_" + id)
	var count := _relay_count()
	Quests.set_text(QUEST, "Use the service records to unlock the Laboratory manifest." if count == SEAL_ORDER.size()
		else "Read the service records in the Kitchen, Barracks, and Chapel (%d / %d)." % [count, SEAL_ORDER.size()])
	Game.save_game()


func _library() -> void:
	_decorate([["rug",[.45,.831],.47,false,true], ["bookcase",[.216,.663],.15,true],
		["bookcase",[.386,.663],.15,true], ["bookcase",[.567,.661],.15,true],
		["bookcase",[.282,.267],.15,true], ["bookcase",[.461,.267],.15,true],
		["desk",[.443,.794],.17,true], ["books",[.434,.753],.038,false], ["candle",[.735,.838],.049,true]])
	_portal("lab","snow_lab",[.88,.19])
	_guide("lab" if _phase() < 2 else "back")


func _lab() -> void:
	_decorate([["lab_shelf",[.32,.392],.32,true], ["chalkboard",[.628,.356],.19,true],
		["desk",[.48,.686],.285,true], ["flasks",[.44,.618],.049,false],
		["books",[.536,.621],.046,false], ["candle",[.725,.671],.045,true]])
	_npc("16","Royal Frost Mage",[.253,.748],"The manifest was sealed with the morning watch sequence. Find the three service records. Then sound the stations in the order the castle wakes.",Callable(),155.0,[.34,.737])
	var released := bool(Game.flag("snow_manifest_open"))
	var use_controls := _phase() == 1 and _relay_count() == SEAL_ORDER.size() and not released
	_sequence_step = clampi(int(Game.flag("snow_puzzle_step_" + level_id, 0)), 0, SEAL_ORDER.size() - 1)
	for control in [["hearth", "Hearth seal", [.327,.52]], ["watch", "Watch seal", [.60,.53]], ["bell", "Bell seal", [.761,.73]]]:
		_prop("candle", [control[2][0], control[2][1] - .019], .043)
		_interact(control[0], "Turn the " + control[1], control[2],
			_try_sequence.bind(control[0], SEAL_ORDER, "Manifest lock", _release_manifest), use_controls)
		_puzzle_labels[control[0]] = _puzzle_label(control[1], _p(control[2]))
		_puzzle_labels[control[0]].visible = use_controls
	_update_puzzle_labels(SEAL_ORDER)
	var ledger := _interact("ledger","Read the sealed manifest",[.485,.725],_read_ledger,_phase() == 1 and released)
	_interact("inspect_lock", "Review the morning watch notes", [.515,.781], _explain_lock, _phase() == 1 and not released)
	if ledger.enabled:
		_guide("ledger")
	else:
		_guide("inspect_lock" if _phase() == 1 else "back")
		if use_controls:
			Quests.set_text(QUEST, "Set the three Laboratory seals. Review the morning watch notes for the order (%d / 3)." % _sequence_step)


func _explain_lock() -> void:
	if Director.busy:
		return
	var count := _relay_count()
	if count == SEAL_ORDER.size():
		await Director.say([
			"narrator: Your notes put the hearth first. The watch horn sounds second. The chapel bell comes last.",
			"narrator: Turn the Hearth, Watch, and Bell seals in that order. A green check marks a seal that’s already set.",
		])
		_guide(SEAL_ORDER[_sequence_step])
	else:
		await Director.say(["narrator: The lock has slots for three watch records. Check the Kitchen, Barracks, and Chapel."])
		Quests.set_text(QUEST, "Read the service records in the Kitchen, Barracks, and Chapel (%d / %d)." % [count, SEAL_ORDER.size()])


func _release_manifest() -> void:
	Game.set_flag("snow_manifest_open")
	_set_enabled("inspect_lock", false)
	_set_enabled("ledger", true)
	Quests.set_text(QUEST, "The lock is open. Read the manifest on the Laboratory desk.")
	_guide("ledger")
	UI.toast("The manifest lock opens.")


func _read_ledger() -> void:
	if _phase() >= 2 or Director.busy:
		return
	await Director.begin()
	await Director.pan(_p([.485,.62]), 0.55, 1.03)
	await Director.say([
		"narrator: The sealed manifest records two loads on the same date. The first is Frostveil's winter grain and spring seed, held in the east store.",
		"narrator: The second is a paid passage across the Shattered Sea. One passenger listed by name. Elara.",
		"knate: Isolde's seal is on both. I'll take the grain, then I'll ask her who was waiting on the other shore.",
	])
	await Director.zoom(camera_zoom, 0.35)
	await Director.end()
	_progress(2, "Recover the grain and spring seed from the east store. The Main Hall captain holds the key.")
	(_guides["ledger"] as Interactable).set_enabled(false)
	_guide("back")


func _storage() -> void:
	_decorate([["runner",[.172,.975],.15,false,true], ["door",[.171,.286],.085,false,true],
		["food",[.445,.427],.139,true],
		["cask",[.759,.476],.135,true], ["cask",[.866,.476],.125,true],
		["barrel",[.441,.854],.068,true], ["crates",[.841,.903],.064,true]])
	_storage_gate = _prop("gate_open" if _phase() >= 3 else "gate_closed",[.178,.736],.205)
	_storage_shelf = _prop("empty_shelf" if _phase() >= 3 else "grain",[.608,.427],.139,true)
	if _phase() < 3:
		_storage_barrier = _solid(Rect2(_p([.074,.712]), _p([.21,.025])))
	var guarded := _phase() == 2 and not bool(Game.flag("snow_store_cleared"))
	var supplies := _interact("supplies","Take grain and seeds",[.604,.481],_take_supplies,_phase() == 2 and not guarded)
	_guide("supplies" if supplies.enabled else ("" if guarded else "back"))
	if guarded:
		Quests.set_text(QUEST, "Defeat the guards in the store, then collect the winter grain and spring seed.")
		_encounter("snow_store_cleared", [
			["07","Storekeeper’s Guard",[.77,.604],19],
			["17","Store Golem",[.59,.591],23],
		], func() -> void:
			_set_enabled("supplies", true)
			_guide("supplies"))


func _take_supplies() -> void:
	if _phase() != 2 or Director.busy:
		return
	await Director.say([
		"narrator: Someone has chalked ‘for planting’ on the smaller sack. You tie a cord around its mouth so the sacks stay separate.",
		"knate: Two sacks won't feed the whole mountain. Isolde has to open the store before Frostia's carts arrive.",
	])
	Game.add_item("snow_grain")
	Game.add_item("snow_seeds")
	_progress(3, "Face Isolde in the Throne Room at the north end of the Main Hall.")
	_storage_gate.texture = _castle_texture("gate_open")
	_storage_shelf.texture = _castle_texture("empty_shelf")
	_storage_barrier.set_deferred("disabled", true)
	_path_guide.invalidate()
	(_guides["supplies"] as Interactable).set_enabled(false)
	_guide("back")


func _throne() -> void:
	_decorate([["runner",[.50,.964],.17,false,true], ["throne",[.50,.255],.16,true],
		["candle",[.35,.38],.053,true], ["candle",[.66,.38],.053,true],
		["column",[.233,.50],.05,true], ["column",[.765,.50],.05,true],
		["column",[.233,.69],.05,true], ["column",[.765,.69],.05,true]])
	if _phase() >= 4:
		_open_return_route()
	else:
		_npc("01","Isolde",[.50,.42],"",_start_duel,185.0)
		_guide("Isolde")


func _start_duel() -> void:
	if Director.busy or _phase() != 3:
		return
	await Director.begin()
	await Director.pan(_p([.50,.39]), 0.75, 1.08)
	await Director.say([
		"knate: I read the manifest. You sold Mortis passage across the sea. Why was Elara aboard?",
		"isolde: She was the price. She heard me agree to it. Mortis asked for a quiet crossing, so I posted men at every dock.",
		"knate: And when the workers hid seed grain, you took their fuel.",
		"isolde: I had the first house stripped at noon so the other houses would see. Two villages delivered their grain by nightfall.",
		"knate: Tell me where you sent her.",
		"isolde: You’ve learned enough. No one who came in with you leaves this hall.",
	])
	Director.flash(Color(0.43, 0.67, 0.88, 0.23), 0.3)
	await Director.zoom(camera_zoom, 0.4)
	await Director.end()
	(_actors["Isolde"] as NPC).queue_free()
	(_guides["back"] as Interactable).set_enabled(false)
	Audio.play_music("boss", 0.7)
	Quests.set_text(QUEST,"Defeat Isolde. Dodge her frost bolts before closing in.")
	var boss := _enemy("01","Isolde, the Snow Queen",[.50,.41],64,_win_duel)
	boss.hp_changed.connect(_duel_second_phase.bind(boss), CONNECT_DEFERRED)
	_boss_active = true
	UI.show_boss_bar(boss)
	Game.set_objective(null)


func _duel_second_phase(hp: int, max_hp: int, boss: Enemy) -> void:
	if not is_instance_valid(boss) or boss.dead or hp <= 0 or hp > max_hp / 2 or boss.get_meta("ward_called", false):
		return
	boss.set_meta("ward_called", true)
	boss.invulnerable = true
	var ward := SnowFX.sigil(boss, boss.global_position + Vector2(0, -24.0), 164.0, Color("#79d7f2b9"))
	ward.z_index = -1
	FX.ring(boss.global_position, 215.0, Color("#bcecff"), 0.9)
	UI.toast("Isolde raises a ward. Break her two frost sentinels.")
	Quests.set_text(QUEST, "Destroy the two frost sentinels to break Isolde’s ward.")
	var remaining := [2]
	for x in [.33,.67]:
		_enemy("17", "Frost Sentinel", [x,.60], 11, func() -> void:
			remaining[0] -= 1
			if remaining[0] == 0 and is_instance_valid(boss):
				boss.invulnerable = false
				ward.queue_free()
				FX.ring(boss.global_position, 170.0, Color("#bcecff"), 0.55)
				Quests.set_text(QUEST, "Isolde’s ward is down. Finish the duel."))


func _win_duel() -> void:
	_boss_active = false
	UI.hide_boss_bar()
	for effect in fx_layer.get_children():
		if effect is Projectile and effect.team == 1:
			effect.queue_free()
	await Director.begin()
	await Director.pan(_p([.50,.42]), 0.65)
	await Director.say([
		"knate: You can hear the carts outside. Your steward has opened the service gate. Where did Mortis take her?",
		"isolde: The far quay. The harbor master was told to watch for a lantern over the water.",
		"knate: Give me the master key. The second gate stays open too.",
		"isolde: Take it. When the cold comes back, see how long they thank you for it.",
	])
	await Director.end()
	_progress(4,"Return to the hamlet. Give the winter grain to the medic and the spring seed to Frostia.")
	(_guides["back"] as Interactable).set_enabled(true)
	_open_return_route()


func _open_return_route() -> void:
	_interact("return","Escort the supplies back to Frostia",[.50,.814],
		func() -> void: Game.use_door(level_id, "return", "snow_hamlet", "return"))
	_guide("return")
