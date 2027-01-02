extends Node
## Global game state: story flags, inventory, level routing, checkpoints,
## save/load and "game feel" helpers (hitstop, camera shake).

signal flag_changed(flag: String, value: Variant)
signal inventory_changed(item: String, amount: int)
signal coins_changed(coins: int)
signal level_loaded(level: Node)
signal necro_changed(value: float, max_value: float)

const SAVE_PATH := "user://savegame.json"
const SNOW_SAVE_PATH := "user://episode2.json"
const CAMPAIGN_SAVE_PATH := "user://frostveil_campaign.json"

## Stable level IDs are shared by checkpoints and Map Flow.
const LEVELS := {
	"thorn_home": "res://scenes/levels/thorn_home.tscn",
	"living_room": "res://scenes/levels/living_room.tscn",
	"kitchen": "res://scenes/levels/kitchen.tscn",
	# Episode I · Aldermere and Heartwood
	"prologue": "res://scenes/levels/prologue_basement.tscn",
	"clearing": "res://scenes/levels/heartwood_clearing.tscn",
	"falls": "res://scenes/levels/whispering_falls.tscn",
	"maze": "res://scenes/levels/berry_maze.tscn",
	"forest_bridge": "res://scenes/levels/forest_bridge.tscn",
	"forest_farm": "res://scenes/levels/forest_farm.tscn",
	"forest_lake": "res://scenes/levels/forest_lake.tscn",
	"forest_south": "res://scenes/levels/forest_south.tscn",
	"forest_bank": "res://scenes/levels/forest_bank.tscn",
	"forest_crossroads": "res://scenes/levels/forest_crossroads.tscn",
	"home": "res://scenes/levels/elara_home.tscn",
	"forest_east": "res://scenes/levels/forest_east.tscn",
	"forest_bend": "res://scenes/levels/forest_bend.tscn",
	"village": "res://scenes/levels/treefolk_village.tscn",
	# Episode I · Castle Thornhold
	"path": "res://scenes/levels/thornwood_path.tscn",
	"castle_front": "res://scenes/levels/castle_front.tscn",
	"grounds": "res://scenes/levels/castle_grounds.tscn",
	"prison": "res://scenes/levels/castle_prison.tscn",
	"prison_hall": "res://scenes/levels/prison_hall.tscn",
	"prison_entrance": "res://scenes/levels/prison_entrance.tscn",
	"vault": "res://scenes/levels/castle_vault.tscn",
	"castle_prison_east": "res://scenes/levels/castle_prison_east.tscn",
	"castle_training": "res://scenes/levels/castle_training.tscn",
	"castle_west": "res://scenes/levels/castle_west.tscn",
	"castle_sword1": "res://scenes/levels/castle_sword1.tscn",
	"castle_sword2": "res://scenes/levels/castle_sword2.tscn",
	"castle_middle": "res://scenes/levels/castle_middle.tscn",
	"castle_spear1": "res://scenes/levels/castle_spear1.tscn",
	"castle_spear2": "res://scenes/levels/castle_spear2.tscn",
	"castle_east": "res://scenes/levels/castle_east.tscn",
	"castle_bow1": "res://scenes/levels/castle_bow1.tscn",
	"castle_bow2": "res://scenes/levels/castle_bow2.tscn",
	"throne": "res://scenes/levels/throne_arena.tscn",
	"ending": "res://scenes/main/ending.tscn",
	# Episode II · Frostveil Peaks
	"snow_valley": "res://scenes/levels/snow/snow_valley.tscn",
	"snow_mountain": "res://scenes/levels/snow/snow_mountain.tscn",
	"snow_colony": "res://scenes/levels/snow/snow_colony.tscn",
	"snow_longhouse": "res://scenes/levels/snow/snow_longhouse.tscn",
	"snow_ruins": "res://scenes/levels/snow/snow_ruins.tscn",
	"snow_flats": "res://scenes/levels/snow/snow_flats.tscn",
	"snow_rebel_gate": "res://scenes/levels/snow/snow_rebel_gate.tscn",
	"snow_rebel_town": "res://scenes/levels/snow/snow_rebel_town.tscn",
	"snow_assembly": "res://scenes/levels/snow/snow_assembly.tscn",
	"snow_memorial": "res://scenes/levels/snow/snow_memorial.tscn",
	"snow_crypt": "res://scenes/levels/snow/snow_crypt.tscn",
	"snow_last_post": "res://scenes/levels/snow/snow_last_post.tscn",
	"snow_defences": "res://scenes/levels/snow/snow_defences.tscn",
	"snow_castle_front": "res://scenes/levels/snow/snow_castle_front.tscn",
	"snow_service": "res://scenes/levels/snow/snow_service.tscn",
	"snow_basement": "res://scenes/levels/snow/snow_basement.tscn",
	"snow_supply_vault": "res://scenes/levels/snow/snow_supply_vault.tscn",
	"snow_throne_room": "res://scenes/levels/snow/snow_throne_room.tscn",
	"snow_assault": "res://scenes/levels/snow/snow_assault.tscn",
	"snow_ending": "res://scenes/main/ending.tscn",
	# Earlier Episode II checkpoints
	"snow_pass": "res://scenes/levels/snow_realm.tscn",
	"snow_cabin": "res://scenes/levels/snow_realm.tscn",
	"snow_workers": "res://scenes/levels/snow_realm.tscn",
	"snow_hamlet": "res://scenes/levels/snow_realm.tscn",
	"snow_mill": "res://scenes/levels/snow_realm.tscn",
	"snow_gate": "res://scenes/levels/snow_realm.tscn",
	"snow_entry": "res://scenes/levels/snow_realm.tscn",
	"snow_first": "res://scenes/levels/snow_realm.tscn",
	"snow_main": "res://scenes/levels/snow_realm.tscn",
	"snow_dining": "res://scenes/levels/snow_realm.tscn",
	"snow_library": "res://scenes/levels/snow_realm.tscn",
	"snow_lab": "res://scenes/levels/snow_realm.tscn",
	"snow_storage": "res://scenes/levels/snow_realm.tscn",
	"snow_boss": "res://scenes/levels/snow_realm.tscn",
	"snow_barracks": "res://scenes/levels/snow_realm.tscn",
	"snow_kitchen": "res://scenes/levels/snow_realm.tscn",
	"snow_chapel": "res://scenes/levels/snow_realm.tscn",
}
const LEVEL_NAMES := {
	"thorn_home": "Thorn's Treehouse",
	"living_room": "Elara's Living Room",
	"kitchen": "Elara's Kitchen",
	"castle_prison_east": "East Prison",
	"castle_training": "Training Hall",
	"castle_west": "West Hall",
	"castle_middle": "Central Hall",
	"castle_east": "East Hall",
	"castle_sword1": "Swordsman Passage",
	"castle_sword2": "Swordsman Room",
	"castle_spear1": "Spearman Passage",
	"castle_spear2": "Spearman Room",
	"castle_bow1": "Archer Passage",
	"castle_bow2": "Archer Room",
	"forest_bridge": "River Bridge",
	"forest_farm": "Forest Farm",
	"forest_lake": "Lakeside Dock",
	"forest_south": "Sandy Approach",
	"forest_bank": "East Riverbank",
	"forest_crossroads": "Forest Crossroads",
	"forest_east": "Eastern Road",
	"forest_bend": "Market Approach",
	"prologue": "Aldermere Keep — Undercroft",
	"clearing": "Heartwood Clearing",
	"falls": "Whispering Falls",
	"maze": "Bramble Maze",
	"village": "Willowmere Market",
	"home": "Elara's Glade",
	"path": "Thornwood Path",
	"castle_front": "Castle Front",
	"grounds": "Castle Thornhold",
	"prison": "Thornhold Dungeon",
	"prison_hall": "Prison Hall",
	"prison_entrance": "Prison Entrance",
	"vault": "Dungeon Crossroads",
	"throne": "Throne of the Forest King",
	"snow_pass": "Frostveil Pass",
	"snow_cabin": "Abandoned Crossing",
	"snow_workers": "Workers’ Housing",
	"snow_hamlet": "Snowbound Hamlet",
	"snow_mill": "Frozen Mill Crossing",
	"snow_gate": "Snow Castle Forecourt",
	"snow_entry": "Snow Castle Entry Hall",
	"snow_first": "Snow Castle First Hall",
	"snow_main": "Snow Castle Main Hall",
	"snow_dining": "Snow Castle Dining Hall",
	"snow_library": "Snow Castle Library",
	"snow_lab": "Snow Castle Laboratory",
	"snow_storage": "Snow Castle Storage Room",
	"snow_boss": "Isolde's Throne Room",
	"snow_barracks": "Snow Castle Barracks",
	"snow_kitchen": "Snow Castle Kitchen",
	"snow_chapel": "Snow Castle Chapel",
	"snow_valley": "Arrival Valley",
	"snow_mountain": "Mountain Ambush",
	"snow_colony": "Workers’ Colony",
	"snow_longhouse": "Communal Longhouse",
	"snow_ruins": "Destroyed Settlement",
	"snow_flats": "Barren Flats",
	"snow_rebel_gate": "Rebel Town Gate",
	"snow_rebel_town": "Rebel Town",
	"snow_assembly": "Assembly Square",
	"snow_memorial": "Fallen Soldiers’ Memorial",
	"snow_crypt": "Frozen Watch Crypt",
	"snow_last_post": "The Archer’s Last Post",
	"snow_defences": "Castle Outer Defenses",
	"snow_castle_front": "Snow Castle Front Gate",
	"snow_service": "Castle Service Hall",
	"snow_basement": "Basement Mechanisms",
	"snow_supply_vault": "Royal Supply Vault",
	"snow_throne_room": "The Frozen Throne Room",
	"snow_assault": "Assault on Assembly Square",
	"snow_ending": "Episode II Complete",
}

## Elara's Flasks (Sweet Fresh Water). Knate carries at most `flask_slots()`
## flasks. The first flask opens FLASK_BASE_SLOTS slots; story beats (later:
## one per recipe learned) add more with add_flask_slot(), up to FLASK_MAX_SLOTS.
## Rest points and a respawn after death refill every slot.
const FLASK_ITEM := "water"
const FLASK_BASE_SLOTS := 2
const FLASK_MAX_SLOTS := 3
const FLASK_SLOTS_FLAG := "flask_slots"
## Levels that refill the flasks when entered: safe hubs and the last calm room
## before a hard stretch.
const FLASK_REFILL_LEVELS := [
	"home", "village", "path", "vault",
	"snow_longhouse", "snow_rebel_town", "snow_last_post",
]

var flags := {}
var inventory := {}
## Whose bag each kind of item is in: item -> "knate" | "elara" (see Items).
var holders := {}
## The household purse, shared by Knate and Elara.
var coins := 0
var room_preview := false
var current_level_id := ""
var next_spawn := "start"
var level: Node = null            ## current Level node
var player: Node = null           ## currently controlled actor
var camera: Node = null           ## current CameraRig
var play_time := 0.0
var necro := 0.0
var necro_max := 100.0
var transitioning := false
var deaths := 0
var objective_text := ""
var objective = null           ## Vector2 world point the HUD guides toward (or null)
var _hitstop_until := 0
var _refill_on_load := false      ## set by respawn(): refill flasks in the next level


func forest_demo() -> bool:
	return OS.has_feature("forest_demo") or bool(ProjectSettings.get_setting("application/forest_demo_test", false))


func story_mode() -> bool:
	return forest_demo() or bool(flag("linear_forest"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()


func _process(delta: float) -> void:
	if level and not get_tree().paused:
		play_time += delta
		_autosave_time += delta
		if _autosave_time >= 5.0 and _can_resume_here():
			_autosave_time = 0.0
			save_game()
	if _hitstop_until > 0 and Time.get_ticks_msec() >= _hitstop_until:
		_hitstop_until = 0
		Engine.time_scale = 1.0


# ------------------------------------------------------------------ flags
func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)


func flag(flag_name: String, default: Variant = false) -> Variant:
	return flags.get(flag_name, default)


# -------------------------------------------------------------- inventory
## Adds items and returns how many were actually added. Flasks stop at the
## slot cap, so this can be less than `amount`.
func add_item(item: String, amount := 1) -> int:
	if item == FLASK_ITEM:
		return add_flasks(amount)
	if not holders.has(item):
		holders[item] = Items.default_owner(item)
	inventory[item] = inventory.get(item, 0) + amount
	inventory_changed.emit(item, inventory[item])
	return amount


## Who carries this item ("knate" or "elara").
func holder(item: String) -> String:
	return str(holders.get(item, Items.default_owner(item)))


## The item ids in one person's bag, in a stable order.
func bag(who: String) -> Array:
	var out := []
	for k in Items.DB.keys() + inventory.keys():
		if not k in out and item_count(k) > 0 and holder(k) == who:
			out.append(k)
	return out


## Hand an item kind over to the other person's bag.
func give_item(item: String, to: String) -> void:
	holders[item] = to
	inventory_changed.emit(item, item_count(item))


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func item_count(item: String) -> int:
	return inventory.get(item, 0)


func remove_item(item: String, amount := 1) -> void:
	inventory[item] = maxi(0, inventory.get(item, 0) - amount)
	inventory_changed.emit(item, inventory[item])


# ----------------------------------------------------------------- flasks
func flask_slots() -> int:
	return int(flag(FLASK_SLOTS_FLAG, 0))


func has_flasks() -> bool:
	return flask_slots() > 0


## Fills empty flask slots. The very first flask opens the base slots.
## Returns how many flasks were added (0 when every slot is already full).
func add_flasks(amount := 1) -> int:
	if not has_flasks():
		set_flag(FLASK_SLOTS_FLAG, FLASK_BASE_SLOTS)
	var have := item_count(FLASK_ITEM)
	var added := clampi(amount, 0, maxi(0, flask_slots() - have))
	inventory[FLASK_ITEM] = have + added
	inventory_changed.emit(FLASK_ITEM, inventory[FLASK_ITEM])
	return added


## Opens one more flask slot (up to FLASK_MAX_SLOTS). Returns true if it grew.
func add_flask_slot() -> bool:
	var slots := mini(maxi(flask_slots(), FLASK_BASE_SLOTS) + 1, FLASK_MAX_SLOTS)
	if slots == flask_slots():
		return false
	set_flag(FLASK_SLOTS_FLAG, slots)
	return true


## Tops every flask slot back up. Returns how many flasks were refilled.
func refill_flasks() -> int:
	if not has_flasks():
		return 0
	var missing := flask_slots() - item_count(FLASK_ITEM)
	if missing <= 0:
		return 0
	inventory[FLASK_ITEM] = flask_slots()
	inventory_changed.emit(FLASK_ITEM, inventory[FLASK_ITEM])
	return missing


## Saves from before the slot cap: give them slots that fit what they carry.
func _migrate_flasks() -> void:
	var have := item_count(FLASK_ITEM)
	if not has_flasks() and have > 0:
		set_flag(FLASK_SLOTS_FLAG, clampi(have, FLASK_BASE_SLOTS, FLASK_MAX_SLOTS))
	if has_flasks() and have > flask_slots():
		inventory[FLASK_ITEM] = flask_slots()


# ------------------------------------------------------------ necro power
func add_necro(amount: float) -> void:
	if not flag("grimoire_awakened"):
		return
	necro = clampf(necro + amount, 0.0, necro_max)
	necro_changed.emit(necro, necro_max)


func spend_necro(amount: float) -> bool:
	if necro < amount:
		return false
	necro -= amount
	necro_changed.emit(necro, necro_max)
	return true


# --------------------------------------------------------------- routing
## A full journey has its own opening save. Standalone replays never write.
var standalone_prologue := false
## A run started from the Prologue carries on into Episode I after the portal,
## then into Episode II from the Episode I ending.
var prologue_continues := false


## prologue_only plays the opening; then_heartwood carries the run on into
## Episode I instead of returning to the title.
func new_game(prologue_only := false, then_heartwood := false, linear_story := false) -> void:
	if transitioning:
		return
	# Clear the title theme under the fade, before the first story sound.
	Audio.stop_music(0.28)
	_reset_progress()
	if linear_story:
		set_flag("linear_forest")
	standalone_prologue = prologue_only
	prologue_continues = prologue_only and then_heartwood
	if prologue_only:
		goto_level("prologue", "start", 0.45)
	else:
		_start_heartwood()


func _start_heartwood() -> void:
	set_flag("prologue_intro")
	set_flag("prologue_done")
	set_flag("map_seen_prologue")
	goto_level("clearing", "start", 0.45)


## Called when the portal closes at the end of the Prologue.
func finish_prologue() -> void:
	if standalone_prologue and not prologue_continues:
		goto_title()
		return
	# From here on the run checkpoints into the Episode I slot as usual.
	standalone_prologue = false
	prologue_continues = false
	goto_level("clearing", "start", 1.2)


func _reset_progress() -> void:
	_pending_save = {}
	_autosave_time = 0.0
	standalone_prologue = false
	prologue_continues = false
	room_preview = false
	flags.clear()
	inventory.clear()
	holders.clear()
	coins = 0
	play_time = 0.0
	necro = 0.0
	deaths = 0
	Quests.reset()


func start_snow_realm(continue_story := false) -> void:
	if not continue_story:
		_reset_progress()
	set_flag("grimoire_awakened")
	set_flag("snow_trail_story")
	set_flag("snow_redesign")
	goto_level("snow_valley")


var map_connections = preload("res://data/world/map_connections.tres")

const SEAL_ROUTES := {
	"castle_west": "castle_sword1",
	"castle_middle": "castle_spear1",
	"castle_east": "castle_bow1",
}


const PASSAGE_SEALS := {
	"castle_sword1": "seal_sword",
	"castle_spear1": "seal_spear",
	"castle_bow1": "seal_bow",
}


func seal_message(room: String) -> String:
	var passage: String = SEAL_ROUTES[room]
	if flag(PASSAGE_SEALS[passage]):
		return "The %s is open." % LEVEL_NAMES[passage]
	return "Restore the floor portrait in %s to open this door." % LEVEL_NAMES[room]


func _sealed(room: String, route: Array) -> bool:
	if room not in SEAL_ROUTES or route.size() != 2 or SEAL_ROUTES[room] != route[0]:
		return false
	return not flag(PASSAGE_SEALS[route[0]])


func use_door(room: String, door: String, target: String, arrival := "start", fade := 0.6) -> void:
	var route: Array = map_connections.route(room, door, target, arrival)
	if (story_mode() or Audio.nature_only) and not Life.allow_passage(room, door, route):
		return
	if route.size() != 2 or not LEVELS.has(route[0]):
		UI.toast("This door is closed.")
		return
	if _sealed(room, route):
		UI.toast(seal_message(room))
		return
	goto_level(route[0], route[1], fade)


func door_prompt(room: String, door: String, target: String, arrival: String) -> String:
	var route: Array = map_connections.route(room, door, target, arrival)
	if _sealed(room, route):
		return "Sealed door"
	return "Travel to " + str(LEVEL_NAMES.get(route[0], route[0])) if route.size() == 2 else "Closed door"


func goto_level(id: String, spawn := "start", fade_time := 0.6) -> void:
	if forest_demo() and id.begins_with("snow_"):
		return
	if transitioning or not LEVELS.has(id):
		return
	transitioning = true
	next_spawn = spawn
	get_tree().paused = false
	Engine.time_scale = 1.0
	# Load the next level on a worker thread while the screen fades, so big
	# backgrounds don't freeze the game on the black frame.
	var path: String = LEVELS[id]
	var threaded := ResourceLoader.load_threaded_request(path) == OK
	await UI.fade_out(fade_time)
	Director.reset()
	UI.hud_visible(false)
	current_level_id = id
	level = null
	player = null
	camera = null
	set_objective(null)
	var packed: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene if threaded else null
	var err := get_tree().change_scene_to_packed(packed) if packed else get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Failed to load level %s" % id)
	transitioning = false


## Called by Level._ready once the new scene is in the tree.
func register_level(l: Node) -> void:
	level = l
	level_loaded.emit(l)
	if not flag("map_seen_" + current_level_id) and LEVELS.has(current_level_id):
		set_flag("map_seen_" + current_level_id)
	var refilled := 0
	if _refill_on_load or (_pending_save.is_empty() and current_level_id in FLASK_REFILL_LEVELS):
		refilled = refill_flasks()
	_refill_on_load = false
	if refilled > 0:
		UI.toast("Flasks refilled — Sweet Fresh Water ×%d" % flask_slots(), ThemeBuilder.LEAF)
	if l.get("checkpoint") and current_level_id != "":
		save_game()


func set_objective(pos, text := "") -> void:
	objective = pos
	objective_text = text


func goto_title() -> void:
	if _can_resume_here():
		save_game()
	transitioning = true
	await UI.fade_out(0.6)
	Director.reset()
	UI.hud_visible(false)
	level = null
	player = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	standalone_prologue = false
	prologue_continues = false
	get_tree().change_scene_to_file("res://scenes/main/title.tscn")
	transitioning = false


func respawn() -> void:
	deaths += 1
	_refill_on_load = true
	goto_level(current_level_id, next_spawn, 0.8)


# -------------------------------------------------------------- feel
## Freeze-frame on impact. Short values (0.04–0.12s) sell heavy hits.
func hitstop(duration := 0.06, scale := 0.05) -> void:
	Engine.time_scale = scale
	_hitstop_until = Time.get_ticks_msec() + int(duration * 1000.0)


func shake(trauma := 0.3) -> void:
	if camera and camera.has_method("add_trauma"):
		camera.add_trauma(trauma * Settings.screen_shake)
	# Controller rumble follows the same hits, scaled by the screen-shake setting.
	if UI.using_gamepad and Settings.screen_shake > 0.0:
		var strength := clampf(trauma * Settings.screen_shake * 1.4, 0.0, 1.0)
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, strength * 0.6, strength, 0.12 + strength * 0.2)


# -------------------------------------------------------------- saving
func _save_path(episode_two: bool, legacy_snow := false) -> String:
	if not episode_two:
		return SAVE_PATH
	return CAMPAIGN_SAVE_PATH if not legacy_snow and has_campaign_save() else SNOW_SAVE_PATH


func has_campaign_save() -> bool:
	return FileAccess.file_exists(CAMPAIGN_SAVE_PATH)


func has_save(episode_two := false, legacy_snow := false) -> bool:
	return FileAccess.file_exists(_save_path(episode_two, legacy_snow))


const JOURNEY_PATH := "user://palace_journey.json"
var _pending_save := {}
var _autosave_time := 0.0


func _can_resume_here() -> bool:
	return not transitioning and not room_preview and is_instance_valid(level) and level.checkpoint \
		and is_instance_valid(player) and player.controls_enabled and not player.dead and player.hp > 0 \
		and not Director.busy and not (standalone_prologue and not prologue_continues)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if is_inside_tree() and _can_resume_here():
			save_game()


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or (not LEVELS.has(data.get("level")) and data.get("level") != "realm_fall"):
		return {}
	for key in ["inventory", "holders", "flags", "quests", "position"]:
		if not data.get(key, {}) is Dictionary:
			return {}
	return data


func latest_save() -> Dictionary:
	var newest := {}
	var stamp := -1
	for path in [SAVE_PATH, CAMPAIGN_SAVE_PATH, SNOW_SAVE_PATH, JOURNEY_PATH]:
		var data := _read_save(path)
		if data.is_empty():
			continue
		var time := int(data.get("saved_ms", FileAccess.get_modified_time(path) * 1000))
		if time > stamp:
			newest = data
			stamp = time
	return newest


func continue_latest() -> bool:
	return _load_data(latest_save())


func restore_party(room: Level) -> void:
	var pos: Dictionary = _pending_save.get("position", {})
	_pending_save = {}
	var lead := room.player
	if not lead or pos.is_empty() or pos.get("character") != lead.character_id:
		return
	var point := Vector2(pos.x, pos.y)
	if not point.is_finite() or not room.bounds.has_point(point):
		return
	lead.global_position = point
	lead.face(Vector2(pos.dx, pos.dy))
	lead.hp = clampi(int(pos.hp), 1, lead.max_hp)
	lead.reset_physics_interpolation()
	if room.buddy:
		room.buddy.global_position = Vector2(pos.get("bx", point.x - 80), pos.get("by", point.y + 30))
		room.buddy.hp = clampi(int(pos.get("bhp", room.buddy.max_hp)), 1, room.buddy.max_hp)
		room.buddy.reset_trail()
		room.buddy.reset_physics_interpolation()
	if room.has_method("restore_journey"):
		room.restore_journey(pos)


func save_game() -> bool:
	if room_preview or (standalone_prologue and not prologue_continues) or transitioning or not LEVELS.has(current_level_id) or not _pending_save.is_empty():
		return false
	var data := {
		"version": 2,
		"saved_ms": int(Time.get_unix_time_from_system() * 1000),
		"level": current_level_id,
		"spawn": next_spawn,
		"flags": flags,
		"inventory": inventory,
		"holders": holders,
		"coins": coins,
		"quests": Quests.serialize(),
		"play_time": play_time,
		"necro": necro,
		"deaths": deaths,
		"timestamp": Time.get_datetime_string_from_system(),
	}
	if _can_resume_here():
		var pos := {"character": player.character_id, "x": player.global_position.x, "y": player.global_position.y,
			"dx": player.facing.x, "dy": player.facing.y, "hp": player.hp}
		if is_instance_valid(level.buddy):
			pos.merge({"bx": level.buddy.global_position.x, "by": level.buddy.global_position.y, "bhp": level.buddy.hp})
		if level.has_method("record_journey"):
			level.record_journey(pos)
		data.position = pos
	var route := JOURNEY_PATH if current_level_id == "prologue" else SAVE_PATH
	if current_level_id.begins_with("snow_"):
		route = CAMPAIGN_SAVE_PATH if flag("snow_redesign") else SNOW_SAVE_PATH
	# Replace only after a complete write, leaving the last save intact on failure.
	var temp := route + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(temp, route) == OK


func load_game(episode_two := false, legacy_snow := false) -> bool:
	return _load_data(_read_save(_save_path(episode_two, legacy_snow)))


func _load_data(data: Dictionary) -> bool:
	if transitioning or data.is_empty():
		return false
	standalone_prologue = false
	prologue_continues = false
	_autosave_time = 0.0
	flags = data.get("flags", {})
	inventory = data.get("inventory", {})
	for k in inventory.keys():
		inventory[k] = int(inventory[k])
	holders = data.get("holders", {})
	coins = int(data.get("coins", 0))
	if flags.has(FLASK_SLOTS_FLAG):
		flags[FLASK_SLOTS_FLAG] = int(flags[FLASK_SLOTS_FLAG])
	_migrate_flasks()
	play_time = data.get("play_time", 0.0)
	necro = data.get("necro", 0.0)
	deaths = int(data.get("deaths", 0))
	Quests.deserialize(data.get("quests", {}))
	Life.migrate_save()
	# Older saves stored directions to the farm before the gardeners moved.
	if Quests.is_active("farm_help"):
		Quests.set_text("farm_help", Heartwood.SEEDLING_HINT)
	if Quests.is_active("fav_rake"):
		Quests.set_text("fav_rake", Jobs.DB["fav_rake"].text)
	var saved_level: String = data.get("level", "prologue")
	if saved_level == "realm_fall" or (saved_level == "prologue" and int(data.get("version", 1)) < 2):
		# Earlier builds checkpointed the basement in the Episode I slot.
		Quests.reset()
		_start_heartwood()
	else:
		_pending_save = data
		if saved_level == "prologue":
			standalone_prologue = true
			prologue_continues = true
		goto_level(saved_level, data.get("spawn", "start"))
	return true


func save_summary(episode_two := false) -> String:
	return describe_save(_read_save(_save_path(episode_two)))


func describe_save(data: Dictionary) -> String:
	if data.is_empty():
		return ""
	var t := int(data.get("play_time", 0))
	var location: String = data.get("level", "")
	if location in ["prologue", "realm_fall"] and int(data.get("version", 1)) < 2:
		location = "clearing"
	return "%s  ·  %02d:%02d:%02d" % [LEVEL_NAMES.get(location, "Unknown"), t / 3600, (t / 60) % 60, t % 60]
