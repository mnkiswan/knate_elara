class_name Heartwood
extends RefCounted
## The Heartwood after the Bramble Maze: storyboard scenes 4–13.
##
##   4  River Bridge      — the flower garden. Pick flowers for the statues.
##   5  Forest Farm       — Hollis and Wren tending seedlings.
##   6  Lakeside Dock     — fruit grove. Optional: mango, banana, coconut.
##   7  Sandy Approach    — Thorn's home and the animals. Meet Thorn.
##   8  East Riverbank    — colony entrance, the Three Statues. Leave the flowers.
##   9  Forest Crossroads — the park and Elder Willowbark's tree. Meet the Elder.
##   11 Eastern Road      — Tree-Folk colony. Optional: catch Mother Moss's hens.
##   12 Market Approach   — colony and stalls. Optional: find Tilly's ball.
##   13 Willowmere Market — shopkeepers; then home for dinner.
##
## Every map is populated here in code (farmers, gardeners, children, the
## Elder, the market's merchants, animals, insects, extra foliage), so the
## painted scenes stay exactly as the Map Flow board exports them.
## Who is who: Hollis and Wren work the Forest Farm, the nine merchants
## keep their own stalls in Willowmere Market (see Market), the children play
## all over the colony, and Elder Willowbark lives under his tree in the
## Crossroads garden. Only the merchants use the painted villager portraits.
## Level.gd calls populate() before the fade-in and start() for maps that have
## no story script of their own.

const ART := "res://assets/props/heartwood/"
## Maps this module populates.
const Colony := preload("res://src/world/colony.gd")
const SEEDLING_HINT := "Optional: plant four seedlings in the west flower garden at River Bridge."
const MAPS := ["forest_bridge", "forest_farm", "forest_lake", "forest_south", "forest_bank",
	"forest_crossroads", "forest_east", "forest_bend", "village", "home", "clearing", "falls", "maze"]
const LEVELS_DIR := "res://assets/levels/"

# The opening walk ends at the tree house. The farm and market remain
# available to visit later, without claiming we met anyone there.
const ARRIVAL_ROUTE := ["clearing", "falls", "maze", "forest_bridge", "forest_bank",
	"forest_crossroads", "forest_east", "home"]


static func arrival_passage(room: String, dest: String) -> bool:
	var index := ARRIVAL_ROUTE.find(room)
	if index < 0 or index + 1 >= ARRIVAL_ROUTE.size() or dest != ARRIVAL_ROUTE[index + 1]:
		return false
	match room:
		"forest_crossroads", "forest_east": return Game.flag("met_elder")
	return true


## The guided route, in order. A stop is done when its flag is set.
const STOPS := [
	{"flag": "met_elder", "level": "forest_crossroads",
		"text": "Meet Elder Willowbark at his tree in the Crossroads park."},
	{"flag": "tour_home", "level": "home",
		"text": "Take the Eastern Road home with Elara for dinner."},
]

const STORM_LINES := {
	"forest_bridge": ["elara/happy: Third plank squeaks. I used to jump it on my way home so nobody heard me coming."],
	"forest_bank": ["elara/default: We come here to pray to the goddesses of Water, Land and Forest.", "elara/thinking: See those statues? Willowbark says one of them used to face the other way.", "knate/worried: Who moved it?", "elara/default: That’s where he always stops telling the story."],
	"forest_crossroads": ["elara/default: There. Under the big tree to the east. Looks like Willowbark’s been waiting."],
	"forest_east": ["elara/thinking: I can find my way home from here with my eyes shut. Tonight I’d rather keep them open."],
}

## Elara introduces each place the first time you arrive (storyboard:
## "with every board a dialogue starts introducing the place").
const INTROS := {
	"forest_bridge": [
		"elara/happy: The River Bridge! Mind the planks, the third one squeaks.",
		"elara/default: Basil and Bramble grew these gardens together. Every Tree-Folk child gets a flower planted in these gardens the day they're born.",
		"knate/thinking: Which one is yours?",
		"elara/flustered: …The loud orange one. Don't laugh.",
	],
	"forest_farm": [
		"elara/happy: The farm! Rice in the wet fields, roots in the dry ones.",
		"elara/default: The village helps Hollis and Wren plant every year. Wren can spot a crooked row from the other side of the river.",
	],
	"forest_lake": [
		"elara/excited: Lakeside! The fruit grove is just past the dock — mangoes, bananas, coconuts…",
		"knate/shock: Coconuts? In a forest?",
		"elara/laugh: The Heartwood grows whatever it likes. Nobody argues with it.",
	],
	"forest_south": [
		"elara/happy: And this is where Thorn lives — the tree with the ladder.",
		"elara/default: He looks after every animal in Willowmere. Cows, sheep, chickens… and one very angry goose.",
		"knate/worried: Where's the goose?",
		"elara/laugh: Exactly.",
	],
	"forest_bank": [
		"elara/default: The East Riverbank. This is where the colony begins.",
		"elara/thinking: We bring flowers here to the goddesses of Water, Land and Forest. I’ll tell you their story when the wind dies down.",
	],
	"forest_crossroads": [
		"elara/happy: The Crossroads park. The children play here all day long.",
		"elara/default: Elder Willowbark's tree is the big one on the east side. He'll want to meet you.",
		"knate/worried: Is he scary?",
		"elara/bliss: He's a thousand years old. He's mostly sleepy.",
	],
	"forest_east": [
		"elara/default: The Eastern Road. Half the colony lives along here.",
		"elara/thinking: Turn west here, Knate. My tree is just down the path. We can get inside before the next gust.",
	],
	"forest_bend": [
		"elara/happy: Market Approach — smell that? Fresh bread and sap-candy.",
		"elara/default: The market's straight south. Stay close, it gets busy.",
	],
}

## Pieces of the painted prop sheets that can be reused as extra foliage/decor.
const DECOR := {
	"sun_bloom": ["prayer", Rect2(209, 174, 114, 186)],
	"leaf_bloom": ["prayer", Rect2(377, 174, 114, 186)],
	"sky_bloom": ["prayer", Rect2(29, 174, 114, 186)],
	"lavender": ["forest_bridge", Rect2(497, 0, 56, 91)],
	"flower_pink": ["forest_bridge", Rect2(729, 0, 69, 79)],
	"flower_yellow": ["forest_bridge", Rect2(1131, 0, 81, 70)],
	"flower_red": ["forest_bridge", Rect2(1442, 0, 55, 55)],
	"flower_blue": ["forest_bridge", Rect2(1300, 0, 90, 61)],
	"mushroom_red": ["forest_bridge", Rect2(1715, 0, 43, 39)],
	"pebbles": ["forest_bridge", Rect2(1762, 0, 35, 35)],
	"viper_bush": ["clearing", Rect2(0, 0, 152, 133)],
	"shrub": ["forest_bridge", Rect2(1993, 0, 105, 80)],
	"bush_wide": ["forest_bridge", Rect2(2102, 0, 208, 78)],
	"bush_round": ["forest_bridge", Rect2(2314, 0, 80, 67)],
	"bush_big": ["forest_bridge", Rect2(2398, 0, 152, 133)],
	"stump": ["forest_bridge", Rect2(1876, 0, 113, 76)],
	"rocks": ["forest_south", Rect2(3226, 0, 239, 126)],
	"rocks_pair": ["forest_south", Rect2(3469, 0, 216, 118)],
	"barrel": ["forest_south", Rect2(1721, 0, 133, 159)],
	"hay": ["village", Rect2(572, 1355, 157, 78)],
	"hay_small": ["village", Rect2(1203, 1355, 95, 57)],
	"sign": ["forest_crossroads", Rect2(0, 0, 94, 124)],
	"stall_fruit": ["village", Rect2(3459, 0, 494, 546)],
	"stall_veg": ["village", Rect2(1847, 0, 942, 581)],
	"stall_crafts": ["village", Rect2(2194, 812, 599, 524)],
	"stall_spice": ["village", Rect2(1375, 812, 815, 528)],
	"crate_table": ["village", Rect2(2797, 812, 628, 238)],
}

const Guardian := preload("res://src/world/guardian.gd")
const PRAYER_BLOOMS := ["sky_bloom", "sun_bloom", "leaf_bloom"]
const PRAYER_COLORS := ["blue", "yellow", "green"]
const SHRINES := ["statue_water", "statue_land", "statue_forest"]
const PLANTS := preload("res://assets/props/heartwood/prayer_plants.png")
const BEDS := preload("res://assets/levels/forest_bank/clean_beds.png")


static func arrange_flowers(lvl: Level, bank: bool) -> void:
	# Retain the original foot and depth sorting of every tall map flower.
	for node in lvl.world.get_children():
		var stem := node as Sprite2D
		if not stem or not stem.region_enabled or not stem.name.begins_with("Prop"):
			continue
		var rect := stem.region_rect
		if rect.size not in [Vector2(109, 206), Vector2(111, 205), Vector2(109, 205)]:
			continue
		var x := stem.position.x
		var section := int(x >= (2000 if bank else 1450)) + int(x >= (2350 if bank else 3000))
		var kind: String = PRAYER_BLOOMS[section]
		var bottom := stem.offset.y + rect.size.y * 0.5 - 27
		stem.texture = PLANTS
		stem.region_rect = DECOR[kind][1]
		stem.offset.y = bottom - stem.region_rect.size.y * 0.5 + 4
		stem.set_meta("bloom", kind)


static func prayer_bouquet() -> Array:
	# Older saves may contain duplicate colors or only a generic flower count.
	var count := mini(3, Game.item_count("flower"))
	var planted: Dictionary = Game.flag("prayer_planted", {})
	var kept := []
	var saved: Array = Game.flag("prayer_bouquet", [])
	for kind in saved + PRAYER_BLOOMS:
		if kept.size() >= count:
			break
		if kind in PRAYER_BLOOMS and not kept.has(kind) and not planted.has(SHRINES[PRAYER_BLOOMS.find(kind)]):
			kept.append(kind)
	Game.set_flag("prayer_bouquet", kept)
	return kept

## Optional snake fights: one nest per forest map, off the story path. Nothing
## attacks until the player chooses to disturb it (see SnakeNest). Each map
## leans on one kind of snake; the later maps mix them.
const NESTS := {
	"forest_bridge": {"pos": Vector2(2816, 1730), "name": "Meadow Nest",
		"waves": [["basic", "basic"], ["basic", "basic", "speed"], ["basic", "spitter", "basic"]]},
	"forest_farm": {"pos": Vector2(2200, 1270), "name": "Paddy Nest",
		"waves": [["speed", "speed"], ["basic", "speed", "speed"], ["speed", "speed", "tank"]]},
	"forest_lake": {"pos": Vector2(1950, 760), "name": "Lakeshore Nest",
		"waves": [["spitter", "basic"], ["spitter", "spitter", "basic"], ["spitter", "spitter", "tank"]]},
	"forest_south": {"pos": Vector2(1540, 2290), "name": "Sandy Burrows",
		"waves": [["ambush", "basic"], ["ambush", "ambush"], ["ambush", "ambush", "speed", "basic"]]},
	"forest_bank": {"pos": Vector2(2970, 1690), "name": "Riverbank Nest",
		"waves": [["tank"], ["tank", "basic", "basic"], ["tank", "tank", "spitter"]]},
	"forest_crossroads": {"pos": Vector2(6450, 1720), "name": "Park Nest",
		"waves": [["basic", "speed", "spitter"], ["ambush", "tank", "basic"], ["speed", "speed", "spitter", "ambush"]]},
	"forest_east": {"pos": Vector2(2640, 1240), "name": "Roadside Nest",
		"waves": [["ambush", "spitter", "speed"], ["tank", "speed", "spitter"], ["tank", "ambush", "ambush", "spitter", "speed"]]},
	"forest_bend": {"pos": Vector2(2270, 2860), "name": "Market Nest",
		"waves": [["basic", "basic", "basic", "speed"], ["spitter", "spitter", "ambush"], ["tank", "tank", "speed", "speed"]]},
}

# One flag per roaming snake so leaving halfway through a patrol is safe.
const PATROLS := {
	"clearing": ["Snake0","Snake1"],
	"falls": ["Snake3","Snake4","Snake5","Snake6"],
	"maze": ["basic","speed","ambush","tank","spitter"],
}


static func wild_snake(snake: Snake, room: String, slot: String, hedge: Sprite2D = null) -> void:
	var key := "viper_" + room + "_" + slot
	if Game.flag(key):
		snake.queue_free()
		return
	snake.settle()
	if hedge:
		snake.take_hedge_cover(hedge)
	else:
		snake.take_cover(decor(Game.level, "viper_bush", snake.position, 1.3, true))
	snake.died.connect(func(_body):
		Game.set_flag(key)
		if patrol_left(room) == 0:
			UI.toast("%s is safe • %d/%d" % [Game.LEVEL_NAMES[room],safe_count(),area_count()], ThemeBuilder.LEAF)
	, CONNECT_ONE_SHOT)


static func patrol_left(room: String) -> int:
	var count := 0
	for slot in PATROLS[room]:
		if not Game.flag("viper_" + room + "_" + slot):
			count += 1
	return count


static func area_count() -> int:
	return NESTS.size() + PATROLS.size()


static func safe_count() -> int:
	var count := 0
	for id in NESTS:
		if int(Game.flag("nest_wins_" + id, 0)) > 0:
			count += 1
	for room in PATROLS:
		if patrol_left(room) == 0:
			count += 1
	return count


static func trail_report() -> String:
	var remaining := PackedStringArray()
	for room in PATROLS:
		var left := patrol_left(room)
		if left:
			remaining.append("%s (%d)" % [Game.LEVEL_NAMES[room],left])
	for id in NESTS:
		if int(Game.flag("nest_wins_" + id, 0)) == 0:
			remaining.append(NESTS[id].name)
	if remaining.is_empty():
		return "Every path is safe. The people of Willowmere can travel again."
	return "Still active • " + ", ".join(remaining)


## Music, ambience loop and drifting particles per map.
const MOOD := {
	"forest_bridge": ["heartwood", "brook_amb", "motes,petals"],
	"forest_farm": ["farm", "brook_amb", "motes,leaves"],
	"forest_lake": ["lake", "brook_amb", "motes"],
	"forest_south": ["heartwood", "meadow_amb", "motes,leaves"],
	"forest_bank": ["heartwood", "meadow_amb", "motes,leaves"],
	"forest_crossroads": ["treefolk", "meadow_amb", "motes,petals"],
	"forest_east": ["treefolk", "meadow_amb", "motes,leaves"],
	"forest_bend": ["treefolk", "market_amb", "motes"],
	"village": ["", "market_amb", ""],
	"home": ["", "meadow_amb", ""],
	"falls": ["", "brook_amb", ""],
	"maze": ["", "meadow_amb", ""],
}


# ======================================================================
# Entry points from Level
# ======================================================================
static func tour_on() -> bool:
	return Game.flag("tour_started") and not Game.flag("tour_home") and not Game.flag("abducted")


## Called from the Bramble Maze once the berries are in (and for old saves
## that were walking to the market under the earlier design).
static func begin_tour() -> void:
	if Game.flag("tour_started"):
		return
	Game.set_flag("tour_started")
	Quests.complete("market")
	Quests.start("tour", "The Elder’s Tree", STOPS[0].text, 0, false)


static func next_stop() -> Dictionary:
	for s in STOPS:
		if not Game.flag(s.flag):
			return s
	return {}


static func advance(flag: String) -> void:
	Game.set_flag(flag)
	var s := next_stop()
	if s.is_empty():
		Quests.complete("tour")
	else:
		Quests.set_text("tour", s.text)
		Audio.sfx("quest_new", -8.0)
	if Game.level:
		guide(Game.level)


## Synchronous: spawn the people, animals and foliage for this map.
static func populate(lvl: Level) -> void:
	if MOOD.has(lvl.level_id) and not Game.flag("abducted"):
		var m: Array = MOOD[lvl.level_id]
		if m[0] != "" and not Life.active():
			Audio.play_music(m[0])
		if not lvl.arrival_wind():
			Audio.play_ambience(m[1])
		if m[2] != "" and not Life.active():
			for k in str(m[2]).split(","):
				FX.ambient(k, lvl.camera)
	if lvl.level_id == "forest_farm" and tour_on():
		for ex in _exits_to(lvl, "home"):
			if ex.get("required_flag") == "met_elder":
				ex.set("required_flag", "tour_market")
				ex.set("locked_message", "Elara: Market first, then home. You haven't met half of Willowmere yet!")
	if NESTS.has(lvl.level_id) and not (Life.day() == 2 and Life.pending() and lvl.level_id == "forest_farm"):
		snake_nest(lvl)
	match lvl.level_id:
		"forest_bridge":
			_pop_bridge(lvl)
		"forest_farm":
			_pop_farm(lvl)
		"forest_lake":
			_pop_lake(lvl)
		"forest_south":
			_pop_south(lvl)
		"forest_bank":
			_pop_bank(lvl)
		"forest_crossroads":
			_pop_crossroads(lvl)
		"forest_east":
			_pop_east(lvl)
		"forest_bend":
			_pop_bend(lvl)
		"village":
			_pop_village(lvl)
		"home":
			_pop_home(lvl)
		"clearing":
			_pop_clearing(lvl)
		"falls":
			_pop_falls(lvl)
		"maze":
			_pop_maze(lvl)
	if not (lvl.arrival_wind() and lvl.level_id in ARRIVAL_ROUTE):
		Colony.populate(lvl)
	if not lvl.arrival_wind():
		ForestEvents.populate(lvl)


## Async story for maps without a script of their own (scenes 4–12).
static func start(lvl: Level) -> void:
	if Life.active() or Game.flag("abducted"):
		return
	if lvl.arrival_wind() and lvl.level_id in ["forest_bridge", "forest_bank", "forest_crossroads", "forest_east"]:
		begin_tour()
		if lvl.level_id == "forest_crossroads" and Game.flag("met_elder"):
			var shower := preload("res://src/levels/crossroads_farewell.gd").new()
			lvl.add_child(shower)
			shower.z_index = 500
			shower.begin_rain(0.0)
			shower.guide_run(lvl)
			return
		if lvl.level_id == "forest_east" and lvl.buddy and Game.flag("met_elder"):
			var storm := preload("res://src/levels/east_run.gd").new()
			lvl.add_child(storm)
			await storm.run_home(lvl)
			return
		guide(lvl)
		var flag := "storm_walk_" + lvl.level_id
		if lvl.buddy and not Game.flag(flag):
			await Director.say(STORM_LINES[lvl.level_id])
			Game.set_flag(flag)
		return
	if Quests.is_active("market") and not Game.flag("met_elder"):
		begin_tour()   # an Episode I save from before the tour existed
	if not tour_on():
		return
	var id := lvl.level_id
	if INTROS.has(id) and not Game.flag("intro_" + id) and lvl.buddy:
		Game.set_flag("intro_" + id)
		await Director.begin()
		await Director.say(INTROS[id])
		await Director.end()
	match id:
		"forest_lake":
			if not Quests.is_active("fruit") and not Quests.is_done("fruit"):
				Quests.start("fruit", "Fruit for Dinner", "Collect a mango, a banana and a coconut. Try the pond and lakeshore.", 3)
	guide(lvl)


# ======================================================================
# Guidance — point at the next thing to do, across maps
# ======================================================================
static func guide(lvl: Level) -> void:
	if not tour_on():
		return
	if lvl.arrival_wind() and lvl.level_id in ARRIVAL_ROUTE:
		if lvl.level_id == "forest_crossroads" and not Game.flag("met_elder"):
			var elder: Node2D = lvl.get_meta("poi_met_elder")
			Game.set_objective(elder.global_position, "Talk to Elder Willowbark")
			return
		var next := ARRIVAL_ROUTE.find(lvl.level_id) + 1
		if next < ARRIVAL_ROUTE.size():
			var dest: String = ARRIVAL_ROUTE[next]
			for exit in _exits_to(lvl, dest):
				exit.enabled = true
				Game.set_objective(exit.global_position, "Go to Elara’s home" if dest == "home" else "Head to " + Game.LEVEL_NAMES[dest])
		return
	var s := next_stop()
	if s.is_empty():
		return
	if s.level == lvl.level_id:
		var poi = lvl.get_meta("poi_" + str(s.flag), null)
		if poi is Node2D and is_instance_valid(poi):
			Game.set_objective((poi as Node2D).global_position)
		return
	var hop := _first_hop(lvl.level_id, s.level)
	for ex in _exits_to(lvl, hop):
		ex.set("enabled", true)
		Game.set_objective((ex as Node2D).global_position)
		return


static func _exits_to(lvl: Level, target: String) -> Array:
	var out := []
	var exits := lvl.get_node_or_null("Exits")
	if exits == null or target == "":
		return out
	for ex in exits.get_children():
		var t := str(ex.get("target_level"))
		var route: Array = Game.map_connections.route(lvl.level_id, ex.name, t, str(ex.get("target_spawn")))
		if route.size() == 2 and route[0] == target:
			out.append(ex)
	return out


static var _graph_cache := {}


## Neighbouring maps, read from each scene's exits without instancing it.
static func _neighbours(id: String) -> Array:
	if _graph_cache.has(id):
		return _graph_cache[id]
	var out := []
	var path: String = Game.LEVELS.get(id, "")
	if path != "" and ResourceLoader.exists(path):
		var st := (load(path) as PackedScene).get_state()
		for i in st.get_node_count():
			if str(st.get_node_path(i, true)).begins_with("./Exits") or str(st.get_node_path(i, true)).begins_with("Exits"):
				for p in st.get_node_property_count(i):
					if st.get_node_property_name(i, p) == "target_level":
						var t := str(st.get_node_property_value(i, p))
						var route: Array = Game.map_connections.route(id, str(st.get_node_name(i)), t, "")
						if route.size() == 2 and not route[0] in out:
							out.append(route[0])
	_graph_cache[id] = out
	return out


static func _first_hop(from: String, to: String) -> String:
	var prev := {from: ""}
	var todo := [from]
	while not todo.is_empty():
		var cur: String = todo.pop_front()
		if cur == to:
			break
		for n in _neighbours(cur):
			if not prev.has(n) and not n in ["prologue", "path"]:
				prev[n] = cur
				todo.append(n)
	if not prev.has(to):
		return ""
	var step := to
	while prev[step] != from and prev[step] != "":
		step = prev[step]
	return step


# ======================================================================
# Building blocks
# ======================================================================
## Nearest point a person can stand on (pushes spawns out of walls/water).
static func snap(lvl: Level, pos: Vector2, r := 30.0) -> Vector2:
	var space := lvl.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	q.shape = c
	q.collision_mask = Combat.LAYER_WORLD
	for ring in range(0, 14):
		var steps := maxi(1, ring * 8)
		for k in steps:
			var p := pos + Vector2.RIGHT.rotated(TAU * k / steps) * ring * 48.0
			if not lvl.bounds.grow(-60).has_point(p):
				continue
			q.transform = Transform2D(0.0, p)
			if space.intersect_shape(q, 1).is_empty():
				return p
	return pos


## A resident with their own animated art (assets/characters/folk/).
static func folk(lvl: Level, role: String, id: String, name_: String, pos: Vector2, lines: Array = [], barks: Array = [], opts := {}) -> Resident:
	var r := Resident.make(role, 0, name_, lines, barks).with_folk(id)
	for k in opts:
		r.set(k, opts[k])
	r.custom_talk = true
	r.talked.connect(func(n: NPC) -> void:
		if not n.has_meta("story"):
			Jobs.resident_talk(n))
	lvl.add_actor(r, pos if opts.get("in_water", false) else snap(lvl, pos))
	return r


static func child(lvl: Level, _girl: bool, name_: String, pos: Vector2, lines: Array = [], barks: Array = [], opts := {}) -> Resident:
	var kid := Colony.child(name_, str(opts.get("role", "play")), lines, barks)
	kid.radius = float(opts.get("radius", 360.0))
	lvl.add_actor(kid, snap(lvl, pos))
	return kid


static func critters(lvl: Level, kind: String, area: Rect2, count: int, ground := false) -> void:
	if lvl.arrival_wind() and (kind in ["bird", "duck", "chicken"] or kind in Critter.FLYERS):
		return
	for i in count:
		var c := Critter.new()
		c.kind = kind
		c.area = area
		var p := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		if ground:
			p = snap(lvl, p, 18.0)
		c.position = p
		if kind in ["fish", "duck"]:
			lvl.add_child(c)
		else:
			lvl.world.add_child(c)


static func _sheet(level_dir: String) -> Texture2D:
	return load(LEVELS_DIR + level_dir + "/props.png")


## A piece of a painted prop sheet, standing on `pos` (feet at pos).
static func decor(lvl: Level, name_: String, pos: Vector2, scale := 1.0, sway := false, flip := false) -> Sprite2D:
	var d: Array = DECOR[name_]
	var s := Sprite2D.new()
	s.texture = PLANTS if d[0] == "prayer" else _sheet(d[0])
	s.region_enabled = true
	s.region_rect = d[1]
	s.offset = Vector2(0, -(d[1] as Rect2).size.y * 0.5 + 4)
	s.scale = Vector2(scale * (-1.0 if flip else 1.0), scale)
	s.position = pos
	if sway:
		Foliage.sway(s)
	lvl.world.add_child(s)
	return s


## One of the new Heartwood props; `solid` adds a round collider at its feet.
static func art(lvl: Level, file: String, pos: Vector2, scale := 1.0, solid := 0.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ART + file + ".png")
	s.offset = Vector2(0, -s.texture.get_height() * 0.5 + 6)
	s.scale = Vector2(scale, scale)
	s.position = pos
	lvl.world.add_child(s)
	if solid > 0.0:
		var body := StaticBody2D.new()
		body.collision_layer = Combat.LAYER_WORLD
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = solid
		cs.shape = c
		cs.position = Vector2(0, -solid * 0.3)
		body.add_child(cs)
		s.add_child(body)
	return s


static func glow_item(lvl: Level, icon: String, pos: Vector2, quest := "", item := "", prompt := "Pick") -> Interactable:
	## A sparkling thing to pick up by pressing Interact (storyboard: "press E").
	var holder := Node2D.new()
	holder.position = snap(lvl, pos, 20.0)
	lvl.world.add_child(holder)
	var s := Sprite2D.new()
	s.texture = load(ART + icon + ".png")
	s.position = Vector2(0, -26)
	holder.add_child(s)
	var sp := CPUParticles2D.new()
	sp.texture = FX.spark_tex()
	sp.amount = 6
	sp.lifetime = 1.4
	sp.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 26.0
	sp.gravity = Vector2(0, -20)
	sp.scale_amount_min = 0.1
	sp.scale_amount_max = 0.25
	sp.color = Color(1, 0.95, 0.6, 0.9)
	sp.position = Vector2(0, -26)
	holder.add_child(sp)
	var t := s.create_tween().set_loops()
	t.tween_property(s, "position:y", -34.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(s, "position:y", -26.0, 0.9).set_trans(Tween.TRANS_SINE)
	var it := Interactable.new()
	it.prompt = prompt
	it.prompt_height = 90.0
	it.radius = 130.0
	it.one_shot = true
	holder.add_child(it)
	it.interacted.connect(func(_by: Node) -> void:
		Audio.sfx("pickup", -2.0)
		FX.hit_spark(holder.global_position + Vector2(0, -30), Color(1, 0.9, 0.6))
		if item != "":
			Game.add_item(item)
		if quest != "" and Quests.is_active(quest):
			Quests.progress(quest)
		var tw := holder.create_tween()
		tw.tween_property(holder, "scale", Vector2(1.4, 1.4), 0.1)
		tw.tween_property(holder, "scale", Vector2.ZERO, 0.15)
		tw.tween_callback(holder.queue_free))
	return it


static func candle(lvl: Level, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	n.z_index = 5
	lvl.world.add_child(n)
	n.draw.connect(func() -> void:
		n.draw_rect(Rect2(-4, -18, 8, 18), Color(0.16, 0.09, 0.13))
		n.draw_rect(Rect2(-2.5, -16.5, 5, 16), Color("f3ead2")))
	var flame := Sprite2D.new()
	flame.texture = FX.soft_tex()
	flame.modulate = Color(1.0, 0.7, 0.3, 0.9)
	flame.scale = Vector2(0.22, 0.32)
	flame.position = Vector2(0, -24)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flame.material = m
	n.add_child(flame)
	var t := flame.create_tween().set_loops()
	t.tween_property(flame, "scale", Vector2(0.18, 0.36), 0.18 + randf() * 0.1)
	t.tween_property(flame, "scale", Vector2(0.24, 0.3), 0.22 + randf() * 0.1)
	n.queue_redraw()
	return n


static func snake_nest(lvl: Level) -> SnakeNest:
	var d: Dictionary = NESTS[lvl.level_id]
	var n := SnakeNest.new()
	n.nest_id = lvl.level_id
	n.nest_name = d.name
	n.waves = d.waves
	n.position = snap(lvl, d.pos, 90.0)
	lvl.world.add_child(n)
	return n


static func say_as(npc_name: String, lines: Array) -> void:
	UI.dialogue.name_override["villager"] = npc_name
	await Director.say(Colony.story(npc_name, lines) if lines.size() == 1 else lines)
	UI.dialogue.name_override.erase("villager")


static func _sad() -> bool:
	return Game.flag("abducted")


static func _barks(day: Array, sad: Array) -> Array:
	return sad if _sad() else day


# ======================================================================
# 4 · River Bridge — flower garden
# ======================================================================
static func _pop_bridge(lvl: Level) -> void:
	if lvl.arrival_wind():
		arrange_flowers(lvl, false)
	else:
		_west_garden(lvl)
	critters(lvl, "butterfly", Rect2(80, 80, 3900, 1300), 12)
	critters(lvl, "bee", Rect2(1500, 60, 2500, 500), 6)
	critters(lvl, "bee", Rect2(60, 60, 900, 1300), 4)
	critters(lvl, "dragonfly", Rect2(300, 2650, 1300, 1200), 3)
	critters(lvl, "dragonfly", Rect2(2800, 2400, 1200, 900), 3)
	critters(lvl, "frog", Rect2(400, 2380, 1250, 120), 3, true)
	critters(lvl, "bird", Rect2(300, 1650, 3500, 550), 6, true)
	critters(lvl, "rabbit", Rect2(1800, 300, 1800, 600), 2, true)
	for p in [Vector2(1300, 1700), Vector2(2900, 1650), Vector2(600, 2250), Vector2(3600, 3850), Vector2(1550, 3500)]:
		decor(lvl, ["flower_pink", "flower_yellow", "lavender", "flower_blue"].pick_random(), snap(lvl, p, 20), 1.0, true)
	if lvl.arrival_wind():
		return
	child(lvl, false, "Nettle", Vector2(1800, 1800), ["villager: Race you to the bridge! …No? Boring."],
		_barks(["Ha! Can't catch me!", "Wheee!"], ["Mum says no running today."]))
	child(lvl, true, "Bluebell", Vector2(2500, 1000), ["villager: Elara's flower is the golden one. Mine's the blue one. It's better."],
		_barks(["One, two, three flowers…", "Don't step on the lavender!"], ["Even the flowers have gone quiet."]), {"radius": 260.0})
	child(lvl, false, "Bud", Vector2(2300, 2350), ["villager: I'm watching the fish. That one's called Gerald. That one's also called Gerald."],
		_barks(["Hi, Gerald!", "Fishies!"], ["The fish are hiding today."]), {"role": "sit"})
	if Game.flag("tour_started") and not Game.flag("tour_flowers") and not lvl.arrival_wind() and Life.free_time():
		if not Quests.is_active("flowers"):
			Quests.start("flowers", "Flowers for the Statues", "Pick one blue, one yellow and one green flower.", 3)
		if not Quests.quest_completed.is_connected(_on_flowers):
			Quests.quest_completed.connect(_on_flowers)


static func _poi(lvl: Level, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = snap(lvl, pos, 20.0)
	lvl.world.add_child(n)
	return n


static func _on_flowers(id: String) -> void:
	if id != "flowers":
		return
	Quests.quest_completed.disconnect(_on_flowers)
	await Director.say([
		"elara/bliss: That's three. Keep the roots wrapped in this damp cloth.",
		"elara/default: See that path to the east? It follows the riverbank to the Three Statues.",
	])
	Game.set_flag("tour_flowers")


# ======================================================================
# 5 · Forest Farm — farmers at work
# ======================================================================
static func _pop_farm(lvl: Level) -> void:
	# The original idle frames include water rings outside the boots.
	var dry_boots := ShaderMaterial.new()
	dry_boots.shader = Shader.new()
	dry_boots.shader.code = """
shader_type canvas_item;
varying vec2 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	if (local_pos.y > -32.0 && (abs(local_pos.x) > 22.0 || local_pos.y > -3.0)) {
		COLOR.a = 0.0;
	}
}
"""
	# The elders raise the seedlings and supply the village planting teams.
	var rice := _barks(["Keep the roots damp.", "Good hands make good rows."],
		["We've saved you a bundle.", "Quiet without Elara singing."])
	for f in [["farmer_hollis", "Farmer Hollis", Vector2(1850, 2560),
			["villager: I still raise every seedling. These knees leave the planting to our neighbours.",
			"villager: Come harvest, the first sacks go to the hands that helped."]],
			["farmer_wren", "Farmer Wren", Vector2(1850, 2850),
			["villager: We tie the seedlings in pairs. One bundle for each of you.",
			"villager: Hollis still counts them twice."]]]:
		var fr := folk(lvl, "idle", f[0], f[1], f[2], f[3], rice, {"radius": 0.0})
		fr.sprite.material = dry_boots
		fr.interact.radius = 300.0
		if Life.day() == 2 and Life.pending(): fr.interact.set_enabled(false)
	child(lvl, false, "Rowan", Vector2(2400, 3150), ["villager: I leave a gap every fourth row. Saves my back when the beans are ready."],
		_barks(["Mind the beans!", "A little more soil…"], ["…"]), {"radius": 260.0})
	critters(lvl, "bird", Rect2(1700, 2100, 900, 1500), 5, true)
	critters(lvl, "bird", Rect2(500, 400, 1200, 300), 3, true)
	critters(lvl, "chicken", Rect2(2700, 1650, 1200, 250), 5, true)
	critters(lvl, "butterfly", Rect2(200, 60, 2400, 500), 6)
	critters(lvl, "dragonfly", Rect2(450, 2400, 1250, 1200), 3)
	critters(lvl, "dragonfly", Rect2(2600, 500, 1400, 1000), 3)
	critters(lvl, "frog", Rect2(300, 1880, 3600, 60), 4, true)
	decor(lvl, "hay", snap(lvl, Vector2(2950, 1900), 30), 1.0)
	decor(lvl, "barrel", snap(lvl, Vector2(2200, 3500), 30), 0.8)
	decor(lvl, "hay_small", snap(lvl, Vector2(1700, 3550), 30), 1.0)


static func _west_garden(lvl: Level) -> void:
	# Gardeners, also a couple: they keep the dry beds, the paths and the seedlings.
	var beds := _barks(["Mind the marigolds…", "Weeds again. Always weeds.", "The lavender's full of bees."],
		["Keep the beds tidy for when she's back."])
	var basil := folk(lvl, "work", "gardener_basil", "Gardener Basil", Vector2(725, 610),
		["villager: Bramble's the brains, I'm the rake. Forty years married and that's never changed.",
		"villager: The little mounds along the flowers are for Bramble's seedlings. Gentle hands, sky-boy."], beds, {"radius": 60.0})
	var bramble := folk(lvl, "work", "gardener_bramble", "Gardener Bramble", Vector2(305, 905), [],
		_barks(["A little water for the seedlings…", "Basil! You missed a weed!"], []), {"radius": 55.0})
	bramble.set_meta("story", true)
	bramble.talked.connect(func(_n: NPC) -> void: _talk_bramble())

	if Jobs.active("fav_rake") and not Game.flag("rake_done"):
		_leaf_piles(lvl)
	else:
		var on_job := func(id: String) -> void:
			if id == "fav_rake":
				_leaf_piles(lvl)
		Quests.quest_started.connect(on_job)
		lvl.tree_exiting.connect(Quests.quest_started.disconnect.bind(on_job), CONNECT_ONE_SHOT)
	var garden := preload("res://src/world/flower_garden.gd").new()
	garden.setup(lvl, basil, bramble)
	# Older saves recorded only a count. New saves remember the exact spots.
	var planted := int(Quests.quests.get("farm_help", {}).get("progress", 0))
	var filled := int(Game.flag("west_seedlings", (1 << planted) - 1))
	var spots := _mound_spots()
	for i in spots.size():
		var spot := snap(lvl, spots[i], 20)
		garden.prepare(6 + i, spot)
		if (filled & (1 << i)) != 0 or Quests.is_done("farm_help"):
			garden.plant(6 + i, spot, Game.play_time, Jobs.day())
			continue
		var it := Interactable.new()
		it.prompt = "Plant seedling"
		it.prompt_height = 80.0
		it.radius = 120.0
		it.one_shot = true
		it.position = spot
		lvl.world.add_child(it)
		it.interacted.connect(func(_by: Node) -> void:
			if not Quests.is_active("farm_help"):
				Quests.start("farm_help", "Bramble's Seedlings", SEEDLING_HINT, 4)
			Game.set_flag("west_seedlings", int(Game.flag("west_seedlings", filled)) | (1 << i))
			garden.plant(6 + i, spot, Game.play_time, Jobs.day())
			Audio.sfx("rustle", -4.0)
			FX.dust(spot, Color(0.55, 0.4, 0.25, 0.7), 10)
			Quests.progress("farm_help"))
	if not Quests.quest_completed.is_connected(_on_farm):
		Quests.quest_completed.connect(_on_farm)


static func _leaf_piles(lvl: Level) -> void:
	var left := [0]
	for p in [Vector2(245, 660), Vector2(470, 710), Vector2(776, 880), Vector2(420, 1080)]:
		var spot := snap(lvl, p, 30)
		var pile := Node2D.new()
		pile.position = spot
		lvl.world.add_child(pile)
		for k in 7:
			var leaf := Sprite2D.new()
			leaf.texture = FX.soft_tex()
			leaf.modulate = [Color(0.85, 0.5, 0.2), Color(0.75, 0.6, 0.2), Color(0.6, 0.35, 0.15)][k % 3]
			leaf.scale = Vector2(0.35, 0.22)
			leaf.position = Vector2(randf_range(-40, 40), randf_range(-24, 4))
			pile.add_child(leaf)
		left[0] += 1
		var it := Interactable.new()
		it.prompt = "Rake the leaves"
		it.prompt_height = 70.0
		it.radius = 120.0
		it.one_shot = true
		pile.add_child(it)
		it.interacted.connect(func(_b: Node) -> void:
			Audio.sfx("rustle", -2.0)
			FX.dust(spot, Color(0.8, 0.5, 0.2, 0.8), 12)
			pile.queue_free()
			left[0] -= 1
			UI.toast("Leaves raked: %d of 4" % (4 - left[0]))
			if left[0] == 0:
				Jobs.mark("rake_done"))


static func _mound_spots() -> Array:
	return [Vector2(305, 510), Vector2(505, 510), Vector2(620, 1080), Vector2(820, 1080)]


static func _talk_bramble() -> void:
	if Quests.is_done("farm_help"):
		await say_as("Gardener Bramble", ["villager: Straightest rows I've seen all spring. You can plant for me any day, sky-boy."])
		return
	await say_as("Gardener Bramble", [
		"villager: Elara! And this must be the boy from the sky. Everyone's talking.",
		"villager: Don't suppose you've got hands free? Four seedlings need planting along the top and bottom flower beds.",
		"elara/happy: We'd love to! Right, Knate?",
		"knate/grin: How hard can it be?",
	])
	if not Quests.is_active("farm_help"):
		Quests.start("farm_help", "Bramble's Seedlings", SEEDLING_HINT, 4)


static func _on_farm(id: String) -> void:
	if id != "farm_help":
		return
	Quests.quest_completed.disconnect(_on_farm)
	await say_as("Gardener Bramble", [
		"villager: Well I never. Not a crooked one among them!",
		"villager: Take these to your kitchen, Elara. First carrots of spring.",
		"elara/bliss: Bramble! You're a treasure.",
	])
	Game.add_item("veg")


# ======================================================================
# 6 · Lakeside Dock — fruit grove
# ======================================================================
const LakeTree := preload("res://src/world/lake_tree.gd")
# Index within each species is its save ID. Append new trees at the end.
const GROVE := {
	"mango": [Vector2(900,2250), Vector2(760,910), Vector2(1360,690), Vector2(520,2720), Vector2(1810,1930), Vector2(2450,3720)],
	"banana": [Vector2(2000,3150), Vector2(1250,1070), Vector2(2700,680), Vector2(1430,2460), Vector2(670,3710), Vector2(3560,2820)],
	"coconut": [Vector2(3300,3200), Vector2(3200,1050), Vector2(2270,1280), Vector2(1010,2840), Vector2(2580,2670), Vector2(3020,3710)],
}


static func _pop_lake(lvl: Level) -> void:
	critters(lvl, "dragonfly", Rect2(2200, 1300, 1600, 1200), 4)
	critters(lvl, "frog", Rect2(2200, 2450, 1500, 80), 3, true)
	critters(lvl, "butterfly", Rect2(300, 2000, 3400, 1700), 10)
	critters(lvl, "bee", Rect2(600, 2000, 2400, 1500), 4)
	critters(lvl, "rabbit", Rect2(400, 2200, 3200, 1400), 4, true)
	critters(lvl, "bird", Rect2(500, 1000, 1500, 900), 4, true)
	child(lvl, true, "Little Moth", Vector2(1300, 2900), ["villager: I'm counting rabbits. I got to eleventy."],
		_barks(["Bunny!", "Come back, bunny!"], ["…"]), {"radius": 360.0})
	child(lvl, false, "Reed", Vector2(3000, 2600), ["villager: Best fishing spot in the Heartwood, this dock. Don't tell anyone. …Too late, you're here."],
		_barks(["Shh. Fish listening.", "Got one! …No. Weed."], ["Not a nibble all day."]), {"role": "sit"})
	child(lvl, true, "Minnow", Vector2(1700, 3300), ["villager: Picnic rules! Gather a mango, a banana and a coconut in one day and I'll bring the honey bread."],
		_barks(["Three kinds for a picnic!", "Who's been nibbling the mangoes? …Rabbits."], ["Saved a mango for Elara. Habit."]), {"radius": 300.0})
	# Older saves marked a species when shaken, even if its drop was lost.
	if not Game.flag("lake_harvest_v2"):
		var credit := int(Quests.quests.get("fruit", {}).get("progress", 0))
		for kind in GROVE:
			if Game.flag("fruit_" + kind):
				Game.set_flag("fruit_" + kind, credit > 0)
				credit -= 1
		Game.set_flag("lake_harvest_v2")
	for kind in GROVE:
		for i in GROVE[kind].size():
			LakeTree.new().setup(lvl, kind, i, GROVE[kind][i])
	if not Quests.is_done("fruit") and not Quests.quest_completed.is_connected(_on_fruit):
		Quests.quest_completed.connect(_on_fruit)


static func _on_fruit(id: String) -> void:
	if id != "fruit":
		return
	Quests.quest_completed.disconnect(_on_fruit)
	await Director.say([
		"elara/excited: A mango, a banana AND a coconut! Tonight's dessert just got serious.",
		"knate/grin: I'm carrying the coconut. It's the manliest fruit.",
		"elara/laugh: It's a nut, Knate.",
	])


# ======================================================================
# 7 · Sandy Approach — Thorn's home and the animals
# ======================================================================
static func _pop_south(lvl: Level) -> void:
	critters(lvl, "cow", Rect2(2550, 2850, 1350, 850), 3, true)
	critters(lvl, "sheep", Rect2(2550, 2850, 1350, 850), 4, true)
	critters(lvl, "chicken", Rect2(350, 3050, 1300, 450), 7, true)
	critters(lvl, "bird", Rect2(1200, 1100, 1300, 1600), 5, true)
	critters(lvl, "butterfly", Rect2(600, 300, 3000, 2000), 8)
	critters(lvl, "bee", Rect2(3000, 2300, 900, 400), 3)
	for p in [Vector2(1900, 3000), Vector2(1700, 3300)]:
		decor(lvl, "hay", snap(lvl, p, 30), 1.0)
	child(lvl, true, "Lark", Vector2(1200, 3200),
		["villager: Thorn says I'm in charge of the chickens. The chickens say otherwise."],
		_barks(["Here chick-chick-chick!", "Who left the gate open?!"], ["Thorn hasn't said a word all morning."]), {"radius": 350.0, "role": "wander"})
	child(lvl, false, "Burr", Vector2(3300, 2500),
		["villager: I help Thorn milk the cows. Well. I hold the bucket. Holding the bucket is very important."],
		_barks(["Easy, Clover. Easy.", "Moo yourself."], ["Even the cows are restless."]), {"radius": 200.0, "role": "wander"})
	if Game.flag("abducted"):
		return
	var thorn: NPC = load("res://scenes/actors/thorn_npc.tscn").instantiate()
	thorn.custom_talk = true
	lvl.add_actor(thorn, snap(lvl, Vector2(2340, 2080)))
	thorn.talked.connect(func(_n: NPC) -> void: _talk_thorn())
	lvl.set_meta("poi_met_thorn", thorn)


static func _talk_thorn() -> void:
	if Game.flag("met_thorn") and await Jobs.on_talk("thorn", "Thorn"):
		return
	if Game.flag("met_thorn"):
		await Director.say(Colony.story("Thorn", ["thorn: The goose is behind you. …Kidding. Probably."], "thorn"))
		return
	await Director.begin()
	await Director.say([
		"thorn: Elara! Who's the purple boy?",
		"elara/happy: Thorn! This is Knate. He fell out of the sky.",
		"thorn: Ha! Sure he did. — Wait, you're serious?",
		"knate/default: Apparently I'm very serious.",
		"thorn: Well, any friend of Elara's is a friend of mine. Come meet the family — that's Clover, that's Bun-Bun, and that's the goose. Don't look the goose in the eye.",
		"knate/worried: Noted.",
		"thorn: If anyone gives you trouble, I know every root in this forest. And every animal under it.",
		"elara/default: Come for dinner sometime!",
		"thorn: She never cooks for ME. Lucky sky-boy.",
	])
	await Director.end()
	Game.set_flag("met_thorn")


# ======================================================================
# 8 · East Riverbank — the colony gate and the Three Statues
# ======================================================================
static func _pop_bank(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(800, 700, 3000, 600), 10)
	critters(lvl, "bee", Rect2(900, 700, 2800, 500), 5)
	critters(lvl, "bird", Rect2(400, 1450, 3300, 500), 5, true)
	critters(lvl, "rabbit", Rect2(600, 1500, 2800, 500), 2, true)
	critters(lvl, "firefly", Rect2(300, 1300, 3600, 800), 4)
	var base := (lvl.world.get_node("statue_land") as Sprite2D).position
	arrange_flowers(lvl, true)
	var names := SHRINES
	var planted: Dictionary = Game.flag("prayer_planted", {})
	for i in 3:
		var p := (lvl.world.get_node(names[i]) as Sprite2D).position
		var foot := Vector2(p.x, 1068)
		var bed := Sprite2D.new()
		bed.texture = BEDS
		bed.material = preload("res://assets/levels/forest_bank/bed_outline.tres")
		bed.region_enabled = true
		bed.region_rect = Rect2(30 + i * 512, 645, 452, 270)
		bed.scale = Vector2.ONE * 0.27
		bed.position = foot + Vector2.UP * 22
		bed.z_index = 3
		lvl.world.add_child(bed)
		var guardian := Guardian.new()
		lvl.world.add_child(guardian)
		guardian.setup(names[i], p, Game.flag("tour_offering") or planted.has(names[i]))
		if guardian.awake:
			if planted.has(names[i]):
				planted[names[i]] = PRAYER_BLOOMS[i]
			guardian.enable_replay(foot)
			_shrine_flower(lvl, foot, PRAYER_BLOOMS[i])
			continue
		if lvl.arrival_wind():
			var prayer := Interactable.new()
			prayer.prompt = "Pray quietly"
			prayer.position = foot
			prayer.highlight = false
			prayer.radius = 123
			prayer.prompt_height = 100
			lvl.world.add_child(prayer)
			prayer.interacted.connect(lvl.get_node("SanctuaryLight").quiet_prayer.bind(foot, i))
			continue
		var it := Interactable.new()
		it.prompt = "Plant %s flower · %s" % [PRAYER_COLORS[i], guardian.title]
		it.highlight = false
		it.prompt_height = 100.0
		it.radius = 123.0
		it.position = foot
		lvl.world.add_child(it)
		it.add_to_group("prayer_plots")
		if not lvl.has_meta("poi_tour_offering"):
			lvl.set_meta("poi_tour_offering", it)
		it.interacted.connect(func(_by: Node) -> void: _offering(lvl, it, guardian, base))


static func _shrine_flower(lvl: Level, foot: Vector2, kind: String) -> Sprite2D:
	var stem := decor(lvl, kind, foot + Vector2.UP * 29, 0.47, true)
	stem.z_index = 4
	stem.add_to_group("prayer_flowers")
	return stem


static func _offering(lvl: Level, it: Interactable, guardian: Guardian, base: Vector2) -> void:
	var statue := guardian.key
	if not Game.flag("tour_flowers"):
		await Director.say(["elara/default: We need flowers first — the gardens by the River Bridge are full of them."])
		return
	var planted: Dictionary = Game.flag("prayer_planted", {})
	if planted.has(statue) or Game.item_count("flower") == 0:
		return
	var kind: String = PRAYER_BLOOMS[SHRINES.find(statue)]
	var bouquet := prayer_bouquet()
	if not bouquet.has(kind):
		UI.toast("Bring a %s flower." % PRAYER_COLORS[SHRINES.find(statue)])
		return
	it.set_enabled(false)
	await Director.begin()
	var sanctuary := lvl.get_node("SanctuaryLight")
	await sanctuary.kneel(it.position)
	bouquet.erase(kind)
	Game.set_flag("prayer_bouquet", bouquet)
	planted[statue] = kind
	Game.set_flag("prayer_planted", planted)
	Game.remove_item("flower", 1)
	var bloom := _shrine_flower(lvl, it.position, kind)
	bloom.scale = Vector2.ONE * 0.15
	bloom.create_tween().set_trans(Tween.TRANS_SINE).tween_property(bloom, "scale", Vector2.ONE * 0.47, 0.45)
	Audio.sfx("rustle", -4.0)
	await guardian.tell()
	guardian.enable_replay(it.position)
	if planted.size() < 3:
		await sanctuary.rise()
		await Director.end()
		UI.toast("Prayer flowers planted · %d/3" % planted.size())
		for plot in lvl.get_tree().get_nodes_in_group("prayer_plots"):
			if plot.enabled:
				lvl.set_meta("poi_tour_offering", plot)
				guide(lvl)
				break
		return
	var old_zoom: float = Game.camera.zoom.x
	await Director.pan(base + Vector2.UP * 72, 0.55)
	lvl.get_tree().call_group("river_guardians", "resonate")
	await sanctuary.unite()
	await Director.say([
		"knate/thinking: Did Linn ever come back here?",
		"elara/default: Every spring. She planted a flower for each of the three who brought her home.",
		"elara/happy: My mother used to let me carry them. All the way from the bridge.",
		"narrator: Elara folds her hands.",
		"elara/default: For those who walked here before us. May you hear the river and feel the sun.",
		"knate/thinking: Can I say a name, too?",
		"elara/default: Of course. I'll stay with you.",
		"narrator: For a little while, only the river speaks.",
	])
	Audio.sfx("chime", -6.0)
	await Director.wait(0.6)
	# The flowers bow together in still air at the sound of the name.
	for flower in lvl.get_tree().get_nodes_in_group("prayer_flowers"):
		var t := flower.create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(flower, "rotation", 0.44, 0.45)
		t.tween_property(flower, "rotation", 0.0, 0.85)
	Audio.sfx("whoosh", -10.0)
	await Director.say([
		"narrator: All three flowers bow toward Knate, against the wind.",
		"water: I remember those hands. His grandfather held them just so.",
		"knate/shock: …Did you see that?",
		"elara/thinking: …The river breathes sometimes. Come on. The Elder's park is just east.",
	])
	await sanctuary.rise()
	await Director.zoom(old_zoom, 0.4)
	await Director.end()
	Game.set_flag("tour_offering")


# ======================================================================
# 9 · Forest Crossroads — park, children, Elder Willowbark's tree
# ======================================================================
static func _pop_crossroads(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(400, 500, 4500, 1500), 12)
	critters(lvl, "bee", Rect2(1400, 2300, 8500, 500), 6)
	critters(lvl, "bird", Rect2(1200, 2200, 8500, 650), 10, true)
	critters(lvl, "bird", Rect2(5800, 1500, 3800, 600), 4, true)
	critters(lvl, "rabbit", Rect2(5800, 1400, 3800, 700), 2, true)
	if not lvl.arrival_wind():
		var kid_barks := _barks(["Tag! You're it!", "No fair!", "Higher! Push me higher!", "Hahaha!"], ["Mum says stay inside today…", "Where did Elara go?"])
		child(lvl, true, "Tilly", Vector2(1000, 1000), ["villager: Are you really from the sky? Can you fly? Can you fly ME?"], kid_barks, {"radius": 380.0})
		child(lvl, false, "Pippin", Vector2(1300, 1200), ["villager: I'm the fastest Tree-Folk alive. Probably. Nobody's checked."], kid_barks, {"radius": 380.0})
		child(lvl, true, "Moss-Bean", Vector2(800, 1300), ["villager: The seesaw is MINE today. It's in the rules. I made the rules."], kid_barks, {"radius": 380.0})
		child(lvl, false, "Thistle", Vector2(4200, 1100), ["villager: I chart the stars with my grandfather, Willowbark. The night you fell, we both saw a gap in the sky."],
			_barks(["One star missing…", "Where did I put that chart?"], ["Nobody's laughing in the park today."]), {"radius": 300.0})
	for p in [Vector2(2400, 3300), Vector2(4700, 3300), Vector2(7000, 3300), Vector2(9200, 3300)]:
		decor(lvl, ["flower_pink", "flower_yellow", "lavender"].pick_random(), snap(lvl, p, 20), 1.0, true)
	if Game.flag("abducted"):
		return
	var elder: NPC = load("res://scenes/actors/elder_npc.tscn").instantiate()
	elder.custom_talk = true
	elder.talk_prompt = "Talk to Elder Willowbark"
	lvl.add_actor(elder, snap(lvl, Vector2(8870, 1420)))
	elder.talked.connect(func(n: NPC) -> void: _talk_elder(lvl, n))
	lvl.set_meta("poi_met_elder", elder)


static func _talk_elder(lvl: Level, elder: NPC) -> void:
	if Director.busy:
		return
	if Game.flag("met_elder") and lvl.arrival_wind():
		await Director.say(["elder: I’ll keep watch, Knate. You two get in out of this rain."])
		return
	if Game.flag("met_elder") and await Jobs.on_talk("willowbark", "Elder Willowbark"):
		return
	if Game.flag("met_elder"):
		await Director.say(Colony.story("Elder Willowbark", ["elder: Still watching, Knate. Has anything changed in the book since we last spoke?"], "elder"))
		return
	if lvl.arrival_wind() and lvl.buddy:
		var scene := preload("res://src/levels/crossroads_farewell.gd").new()
		lvl.add_child(scene)
		await scene.play(lvl, elder)
		advance("met_elder")
		await scene.depart(lvl)
		return
	await Director.begin()
	await Director.say([
		"elder: Welcome, Knate. I’ve been waiting for you since the sky opened.",
		"knate/worried: You… knew I'd come?",
		"elder: The roots beneath the clearing felt you land. The wind brought me your name. Show me what you carry.",
		"narrator: Knate hands him the purple book. The Elder's fingers tremble on the cover.",
		"elder: The Grimoire of the Dead. In the old tongue — the Necronomicum Veridis.",
		"elder: Its pages are empty because they have not yet met the dead they belong to.",
		"elder: One day, the souls of fallen warriors will write themselves here — and answer to your call.",
		"knate/shock: My grandfather said the book chose its keeper.",
		"elder: Then it has chosen. Keep it close. Keep it secret. And Knate…",
		"elder: …whatever world you came from, the Tree-Folk welcome you. You are home, if you wish it.",
		"knate/cry: …Thank you.",
		"elder: Elara, take him home before the wind brings those branches down.",
		"elara/default: I will. Thank you, Elder.",
		"elara/bliss: Come on, Knate. The north path leads to the Eastern Road. Let’s get you home.",
	])
	await Director.end()
	advance("met_elder")


# ======================================================================
# 11 · Eastern Road — colony homes, optional runaway hens
# ======================================================================
static func _pop_east(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(1200, 1800, 4000, 500), 8)
	critters(lvl, "bee", Rect2(1300, 1900, 3800, 300), 4)
	critters(lvl, "bird", Rect2(500, 1550, 6000, 350), 7, true)
	if lvl.arrival_wind():
		return
	child(lvl, false, "Fennel", Vector2(3300, 1750), ["villager: See the grain in this offcut? That's the bend I need for a rake handle."],
		_barks(["Measure twice…", "That should fit."], ["…"]), {"radius": 420.0})
	child(lvl, true, "Sorrel", Vector2(5100, 1700), ["villager: I sweep this lane at sunrise. By noon the trees have had the last word."],
		_barks(["Swish, swish.", "Leaves, leaves, leaves."], ["Even the leaves won't settle."]), {"radius": 300.0, "role": "wander"})
	var moss := child(lvl, true, "Daisy", Vector2(3950, 1300), [], _barks(["Hens! HENS! Come back here!"], ["Keep the doors shut tonight."]), {"role": "idle"})
	moss.set_meta("story", true)
	moss.talked.connect(func(_n: NPC) -> void: _talk_moss(lvl))
	if Game.flag("abducted"):
		critters(lvl, "chicken", Rect2(3700, 1250, 500, 250), 3, true)
		return
	if not Quests.is_done("hens"):
		for i in 3 - (Quests.quests["hens"].progress if Quests.quests.has("hens") else 0):
			_runaway_hen(lvl, Vector2(randf_range(1200, 6500), randf_range(1620, 1800)))
	else:
		critters(lvl, "chicken", Rect2(3700, 1250, 500, 250), 3, true)


static func _runaway_hen(lvl: Level, pos: Vector2) -> void:
	var hen := Critter.new()
	hen.kind = "chicken"
	hen.area = Rect2(700, 1580, 6400, 280)
	hen.position = snap(lvl, pos, 18)
	lvl.world.add_child(hen)
	var it := Interactable.new()
	it.prompt = "Catch hen"
	it.prompt_height = 70.0
	it.radius = 95.0
	it.one_shot = true
	hen.add_child(it)
	it.interacted.connect(func(_by: Node) -> void:
		if not Quests.is_active("hens"):
			Quests.start("hens", "Runaway Hens", "Optional: catch Mother Moss's three runaway hens.", 3)
		Audio.sfx_at("chicken_cluck", hen.global_position, -2.0)
		FX.hit_spark(hen.global_position + Vector2(0, -30), Color(1, 1, 0.9))
		Quests.progress("hens")
		hen.queue_free())


static func _talk_moss(_lvl: Level) -> void:
	if Game.flag("hens_rewarded"):
		await say_as("Daisy", ["villager: All three home and laying again! Mum says come by for eggs whenever you like."])
		return
	if Quests.is_done("hens"):
		Game.set_flag("hens_rewarded")
		await say_as("Daisy", [
			"villager: You got them! Oh, you naughty, naughty girls.",
			"villager: Mum says a dozen eggs for Elara's kitchen, and one for the brave sky-boy.",
			"elara/happy: Thank you, Daisy! Tell Mother Moss thank you too.",
		])
		Game.add_item("egg")
		return
	await say_as("Daisy", [
		"villager: Elara! Mum's three hens slipped the fence again and they're running up and down the road!",
		"villager: If they're not home before Mum's back from the market I'm in SO much trouble. They're quick, but they're not clever. Just grab them!",
		"knate/grin: Chicken catching. Finally, a royal skill.",
	])
	if not Quests.is_active("hens"):
		Quests.start("hens", "Runaway Hens", "Optional: catch Mother Moss's three runaway hens on the Eastern Road.", 3)


# ======================================================================
# 12 · Market Approach — colony houses and stalls, optional lost ball
# ======================================================================
static func _pop_bend(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(200, 300, 2500, 3500), 10)
	critters(lvl, "bird", Rect2(1100, 200, 500, 3500), 6, true)
	critters(lvl, "bird", Rect2(400, 2600, 1100, 400), 3, true)
	critters(lvl, "chicken", Rect2(1700, 1650, 600, 300), 3, true)
	# Empty stalls on the approach: the merchants themselves work in the market.
	decor(lvl, "stall_fruit", Vector2(600, 1350), 0.55)
	decor(lvl, "stall_crafts", Vector2(620, 2000), 0.5)
	child(lvl, true, "Pebble", Vector2(1300, 900), ["villager: I'm the colony postman. Well, post-girl. Nobody sends letters, so mostly I just run."],
		_barks(["Post! Post for the market!", "Out of the way, important running!"], ["No letters from the castle road. Never are."]), {"radius": 600.0})
	child(lvl, false, "Twig", Vector2(1350, 3500), ["villager: Market's that way. Try Hazel's honey bread, it's the best thing in the whole world."],
		_barks(["Market's open!", "Honey bread! Honey bread!"], ["I'm keeping off the castle road."]), {"radius": 300.0})
	var tilly := child(lvl, false, "Burdock", Vector2(800, 2700), [], _barks(["My ball…", "It went over the fence…"], ["…"]), {"role": "idle"})
	tilly.set_meta("story", true)
	tilly.talked.connect(func(_n: NPC) -> void: _talk_burdock(lvl))
	if not Quests.is_done("ball") and not Game.flag("abducted"):
		var ball := glow_item(lvl, "ball", Vector2(2500, 2600), "", "", "Pick up ball")
		ball.interacted.connect(func(_by: Node) -> void:
			if not Quests.is_active("ball"):
				Quests.start("ball", "Burdock's Ball", "Bring the ball back to Burdock by the fountain.", 1)
			Quests.progress("ball"))


static func _talk_burdock(_lvl: Level) -> void:
	if Game.flag("ball_rewarded"):
		await say_as("Burdock", ["villager: Best. Sky-boy. EVER."])
		return
	if Quests.is_done("ball"):
		Game.set_flag("ball_rewarded")
		await say_as("Burdock", [
			"villager: MY BALL! You found it!",
			"villager: Here, you can have my lucky coin. It's not very lucky. But it's shiny.",
			"knate/happy: Thanks, Burdock.",
		])
		Game.add_item("coin")
		Game.add_coins(5)
		return
	await say_as("Burdock", [
		"villager: I kicked my ball really high and it went over the houses. Somewhere east.",
		"villager: Mum says I can't climb the fences. You're not my mum though.",
		"elara/laugh: The yards behind the houses, Knate. Go on, be a hero.",
	])
	if not Quests.is_active("ball"):
		Quests.start("ball", "Burdock's Ball", "Optional: find Burdock's ball behind the houses on the Market Approach.", 1)


# ======================================================================
# 13 · Willowmere Market
# ======================================================================
static func _market_neighbor(lvl: Level, row: int, who: String, pos: Vector2, day: String, worried: String, calls: Array) -> void:
	var neighbor := preload("res://src/actors/market_villager.gd").new()
	neighbor.custom_talk = true
	neighbor.talked.connect(Jobs.resident_talk)
	neighbor.look = row
	neighbor.display_name = who
	neighbor.role = "wander"
	neighbor.radius = [105.0, 80.0, 230.0][row]
	neighbor.move_speed = [82.0, 64.0, 124.0][row]
	neighbor.lines = PackedStringArray(["villager: " + (worried if _sad() else day)])
	neighbor.barks = PackedStringArray([calls[1] if _sad() else calls[0]])
	lvl.add_actor(neighbor, snap(lvl, pos, 48))


static func _pop_village(lvl: Level) -> void:
	Market.populate(lvl, _sad())
	_market_neighbor(lvl, 0, "Mabli", Vector2(1620, 2070),
		"See the little bite in that apple? A squirrel tries one from every basket. I reckon he's checking my prices.",
		"Elara always took the bruised apples for her pies. I've set a basket aside for her.",
		["Mind the squirrel!", "I'll keep these for her."])
	_market_neighbor(lvl, 1, "Ollo", Vector2(2530, 1840),
		"See a ripple by the bank? Cast there. Wait for the bite before you pull. I learned that after a whole summer of catching reeds.",
		"I've been down to the river twice today. If she crosses, someone on my boat will see her.",
		["Patience, little fish.", "Eyes on the river."])
	_market_neighbor(lvl, 2, "Perrin", Vector2(2050, 1690),
		"Someone sent a letter to ‘the house with the green roof’. Have you seen this village? I'll be out till supper.",
		"Every courier on the forest road has her description. I'll bring word the moment we hear anything.",
		["Letters! Parcels!", "Any word from the road?"])
	Jobs.notice_board(lvl, Vector2(2330, 2600))
	critters(lvl, "bird", Rect2(500, 1600, 3000, 1400), 8, true)
	critters(lvl, "butterfly", Rect2(200, 400, 3600, 3300), 8)
	critters(lvl, "chicken", Rect2(300, 2800, 900, 500), 3, true)
	child(lvl, false, "Little Wick", Vector2(1900, 3200), ["villager: I'm not lost. The market is lost. I'm right here."],
		_barks(["Hehe!", "Catch me!"], ["…"]), {"radius": 400.0})
	child(lvl, true, "Juniper", Vector2(2900, 2900), ["villager: I'm on the last bread run. Twig's been saving a warm loaf for us."],
		_barks(["Two buns!", "Mm, smells good."], ["Did you hear? The cook was taken."]), {"radius": 450.0})


static func npc_barks(npc: NPC, lines: Array) -> void:
	## Painted market NPCs are plain NPCs: give them barks by attaching a
	## small timer that floats a line over their head when the player is near.
	var t := Timer.new()
	t.wait_time = randf_range(6.0, 12.0)
	t.autostart = true
	npc.add_child(t)
	t.timeout.connect(func() -> void:
		t.wait_time = randf_range(6.0, 12.0)
		if Director.busy or Game.player == null or npc.global_position.distance_to((Game.player as Node2D).global_position) > 650.0:
			return
		_bubble(npc, lines.pick_random()))


static func _bubble(npc: Node2D, text: String) -> void:
	if Audio.nature_only:
		return
	var b := Label.new()
	b.text = text
	b.add_theme_font_override("font", FX.ui_font())
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color("fff6e2"))
	b.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.12))
	b.add_theme_constant_override("outline_size", 10)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size = Vector2(460, 40)
	b.position = Vector2(-230, -float(npc.get("body_height")) - 64)
	b.z_index = 90
	b.z_as_relative = false
	b.modulate.a = 0.0
	npc.add_child(b)
	var t := b.create_tween()
	t.tween_property(b, "modulate:a", 1.0, 0.25)
	t.tween_interval(2.6)
	t.tween_property(b, "modulate:a", 0.0, 0.4)
	t.tween_callback(b.queue_free)


## The market during the tour: the arrival beat and the road home.
static func market(lvl: Level) -> void:
	if not Game.flag("tour_market"):
		await Director.begin()
		await Director.pan(Vector2(1650, 1500), 2.2, 0.8)
		await Director.say([
			"knate/shock: People living inside the trees… with shops…",
			"elara/happy: Welcome to Willowmere Market! Fruit, fish, spice, cloaks — and the best honey bread in the realm.",
			"elara/default: Everyone in the Heartwood comes here. You've met half the colony already. Now the other half will meet YOU.",
			"knate/worried: They're all staring.",
			"elara/laugh: You're purple, Knate. Wave!",
			"elara/default: Here, this is our purse. Twenty coins: spend them on anything you like, as long as it's food.",
			"elara/thinking: Spend a little if you like. We should get home before dark." if Game.story_mode() else "elara/thinking: And the notice board by the empty stall always has paid work if we run short. Folk here pay well for a helping hand.",
			"knate/grin: A prince with a job. Grandfather would faint.",
			"elara/default: Home is down the south road whenever you're ready. Let's look around first!",
		])
		await Director.end()
		Game.add_coins(20)
		UI.toast("The purse: 20 coins. Press I (or LB) to open your Satchel.")
		Game.set_flag("tour_market")
	var south := lvl.get_node_or_null("Exits/South")
	if south:
		south.set("target_level", "home")
		south.set("target_spawn", "start")
		lvl.set_exit("South", true)


# ======================================================================
# Older maps: just life
# ======================================================================
static func _pop_home(lvl: Level) -> void:
	HomeLife.decorate(lvl)
	critters(lvl, "butterfly", Rect2(800, 900, 2700, 1600), 8)
	critters(lvl, "bee", Rect2(900, 950, 600, 1500), 4)
	critters(lvl, "bird", Rect2(900, 2200, 2400, 700), 4, true)
	critters(lvl, "frog", Rect2(300, 3380, 1300, 50), 2, true)


static func _pop_clearing(lvl: Level) -> void:
	if not Game.flag("prologue_done") or not Game.flag("clearing_intro"):
		return
	critters(lvl, "butterfly", Rect2(800, 800, 2400, 2000), 6)
	critters(lvl, "bird", Rect2(900, 1600, 2000, 800), 3, true)


static func _pop_falls(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(300, 300, 3500, 3500), 8)
	critters(lvl, "dragonfly", Rect2(600, 600, 2800, 2800), 5)
	critters(lvl, "bird", Rect2(400, 1800, 3000, 800), 3, true)


static func _pop_maze(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(200, 200, 3700, 3700), 8)
	critters(lvl, "bee", Rect2(200, 200, 3700, 3700), 6)
