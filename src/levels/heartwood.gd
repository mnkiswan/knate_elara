class_name Heartwood
extends RefCounted
## The Heartwood after the Bramble Maze: storyboard scenes 4–13.
##
##   4  River Bridge      — the flower garden. Pick flowers for the statues.
##   5  Forest Farm       — farmers planting. Optional: help plant seedlings.
##   6  Lakeside Dock     — fruit grove. Optional: mango, banana, coconut.
##   7  Sandy Approach    — Thorn's home and the animals. Meet Thorn.
##   8  East Riverbank    — colony entrance, the Three Statues. Leave the flowers.
##   9  Forest Crossroads — the park and Elder Willowbark's tree. Meet the Elder.
##   11 Eastern Road      — Tree-Folk colony. Optional: catch Mother Moss's hens.
##   12 Market Approach   — colony and stalls. Optional: find Tilly's ball.
##   13 Willowmere Market — shopkeepers; then home for dinner.
##
## Every map is populated here in code (villagers, farmers, shopkeepers,
## Rootwardens, children, animals, insects, extra foliage), so the painted
## scenes stay exactly as the Map Flow board exports them.
## Level.gd calls populate() before the fade-in and start() for maps that have
## no story script of their own.

const ART := "res://assets/props/heartwood/"
## Maps this module populates.
const MAPS := ["forest_bridge", "forest_farm", "forest_lake", "forest_south", "forest_bank",
	"forest_crossroads", "forest_east", "forest_bend", "village", "home", "clearing", "falls", "maze"]
const LEVELS_DIR := "res://assets/levels/"

## The guided route, in order. A stop is done when its flag is set.
const STOPS := [
	{"flag": "tour_flowers", "level": "forest_bridge",
		"text": "Pick three flowers in the garden by the River Bridge."},
	{"flag": "met_thorn", "level": "forest_south",
		"text": "Visit Thorn and his animals, south of the River Bridge."},
	{"flag": "tour_offering", "level": "forest_bank",
		"text": "Leave the flowers at the Three Statues on the East Riverbank."},
	{"flag": "met_elder", "level": "forest_crossroads",
		"text": "Meet Elder Willowbark at his tree in the Crossroads park."},
	{"flag": "tour_market", "level": "village",
		"text": "Walk through the Market Approach to Willowmere Market."},
	{"flag": "tour_home", "level": "home",
		"text": "Go home with Elara for dinner (the south road out of the market)."},
]

## Elara introduces each place the first time you arrive (storyboard:
## "with every board a dialogue starts introducing the place").
const INTROS := {
	"forest_bridge": [
		"elara/happy: The River Bridge! Mind the planks, the third one squeaks.",
		"elara/default: Every Tree-Folk child gets a flower planted in these gardens the day they're born.",
		"knate/thinking: Which one is yours?",
		"elara/flustered: …The loud orange one. Don't laugh.",
		"elara/default: Pick three flowers for me? We'll leave them at the Three Statues on the way. It's tradition for a newcomer.",
	],
	"forest_farm": [
		"elara/happy: The farm! Rice in the wet fields, roots in the dry ones.",
		"elara/default: Bramble runs it. She'll never ask for help, but she'll never say no to it either.",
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
		"elara/thinking: And those are the Three Statues. Water, Land and Forest — the three things that keep us alive.",
	],
	"forest_crossroads": [
		"elara/happy: The Crossroads park. The children play here all day long.",
		"elara/default: Elder Willowbark's tree is the big one on the east side. He'll want to meet you.",
		"knate/worried: Is he scary?",
		"elara/bliss: He's a thousand years old. He's mostly sleepy.",
	],
	"forest_east": [
		"elara/default: The Eastern Road. Half the colony lives along here.",
		"elara/thinking: My glade is down the south road, past the market. We'll go home after the market.",
	],
	"forest_bend": [
		"elara/happy: Market Approach — smell that? Fresh bread and sap-candy.",
		"elara/default: The market's straight south. Stay close, it gets busy.",
	],
}

## Pieces of the painted prop sheets that can be reused as extra foliage/decor.
const DECOR := {
	"lavender": ["forest_bridge", Rect2(497, 0, 56, 91)],
	"flower_pink": ["forest_bridge", Rect2(729, 0, 69, 79)],
	"flower_yellow": ["forest_bridge", Rect2(1131, 0, 81, 70)],
	"flower_red": ["forest_bridge", Rect2(1442, 0, 55, 55)],
	"flower_blue": ["forest_bridge", Rect2(1300, 0, 90, 61)],
	"mushroom_red": ["forest_bridge", Rect2(1715, 0, 43, 39)],
	"pebbles": ["forest_bridge", Rect2(1762, 0, 35, 35)],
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

const FLOWER_ICONS := ["flower_pink", "flower_blue", "flower_gold"]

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
	Quests.start("tour", "A Tour of the Heartwood", STOPS[0].text)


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
		Audio.play_ambience(m[1])
		if m[2] != "" and not Life.active():
			for k in str(m[2]).split(","):
				FX.ambient(k, lvl.camera)
	if lvl.level_id in ["forest_farm", "home"] and Game.flag("tour_started"):
		for ex in _exits_to(lvl, "home") if lvl.level_id != "home" else []:
			if ex.get("required_flag") == "met_elder":
				ex.set("required_flag", "tour_market")
				ex.set("locked_message", "Elara: Market first, then home. You haven't met half of Willowmere yet!")
	if lvl.level_id == "forest_east" and Game.flag("tour_started"):
		for ex in _exits_to(lvl, "home"):
			ex.set("required_flag", "tour_market")
			ex.set("locked_message", "Elara: Market first, then home. You haven't met half of Willowmere yet!")
	if NESTS.has(lvl.level_id):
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


## Async story for maps without a script of their own (scenes 4–12).
static func start(lvl: Level) -> void:
	if Life.active() or Game.flag("abducted"):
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
		"forest_bridge":
			if not Quests.is_active("flowers") and not Game.flag("tour_flowers"):
				Quests.start("flowers", "Flowers for the Statues", "Pick three flowers in the bridge gardens.", 3)
		"forest_farm":
			if not Quests.is_active("farm_help") and not Quests.is_done("farm_help"):
				Quests.start("farm_help", "Bramble's Seedlings", "Optional: plant the four seedlings on the farm.", 4)
		"forest_lake":
			if not Quests.is_active("fruit") and not Quests.is_done("fruit"):
				Quests.start("fruit", "Fruit for Dinner", "Optional: shake a mango, a banana and a coconut loose in the grove.", 3)
	guide(lvl)


# ======================================================================
# Guidance — point at the next thing to do, across maps
# ======================================================================
static func guide(lvl: Level) -> void:
	if not tour_on():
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


static func resident(lvl: Level, role: String, look: int, name_: String, pos: Vector2, lines: Array = [], barks: Array = [], opts := {}) -> Resident:
	var r := Resident.make(role, look, name_, lines, barks)
	for k in opts:
		r.set(k, opts[k])
	lvl.add_actor(r, snap(lvl, pos))
	return r


static func critters(lvl: Level, kind: String, area: Rect2, count: int, ground := false) -> void:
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
	s.texture = _sheet(d[0])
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
	await Director.say(lines)
	UI.dialogue.name_override.erase("villager")


static func _sad() -> bool:
	return Game.flag("abducted")


static func _barks(day: Array, sad: Array) -> Array:
	return sad if _sad() else day


# ======================================================================
# 4 · River Bridge — flower garden
# ======================================================================
static func _pop_bridge(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(80, 80, 3900, 1300), 12)
	critters(lvl, "bee", Rect2(1500, 60, 2500, 500), 6)
	critters(lvl, "bee", Rect2(60, 60, 900, 1300), 4)
	critters(lvl, "dragonfly", Rect2(300, 2650, 1300, 1200), 3)
	critters(lvl, "dragonfly", Rect2(2800, 2400, 1200, 900), 3)
	critters(lvl, "fish", Rect2(350, 2700, 1200, 1100), 5)
	critters(lvl, "fish", Rect2(2900, 2400, 1000, 800), 4)
	critters(lvl, "duck", Rect2(3000, 2450, 900, 700), 3)
	critters(lvl, "frog", Rect2(400, 2380, 1250, 120), 3, true)
	critters(lvl, "bird", Rect2(300, 1650, 3500, 550), 6, true)
	critters(lvl, "rabbit", Rect2(1800, 300, 1800, 600), 2, true)
	for p in [Vector2(1300, 1700), Vector2(2900, 1650), Vector2(600, 2250), Vector2(3600, 3850), Vector2(1550, 3500)]:
		decor(lvl, ["flower_pink", "flower_yellow", "lavender", "flower_blue"].pick_random(), snap(lvl, p, 20), 1.0, true)
	resident(lvl, "work", 7, "Gardener Marigold", Vector2(2700, 700),
		["villager: Careful where you step, child. Every one of these flowers is somebody's birthday.",
		"villager: Elara's is the loud orange one. Ha! Suits her."],
		_barks(["Water the roots, not the petals…", "Lovely morning for blooming.", "Shoo, bees. Not that one."],
			["Even the flowers have gone quiet.", "Poor Elara…"]), {"tool": "broom", "radius": 160.0})
	resident(lvl, "sit", 2, "Old Brannoch", Vector2(2500, 2700),
		["villager: Fish aren't biting. They never bite when Elara's around — they know she'll cook them.",
		"villager: My brother Rook used to fish here with me. Before he took the castle road. Never came back."],
		_barks(["Bite, you little rascals…", "Hm. Nothing."], ["Rook… and now the girl too."]))
	resident(lvl, "wander", 3, "Tilly's cousin Nettle", Vector2(1800, 1800), ["villager: Race you to the bridge! …No? Boring."],
		["Ha! Can't catch me!", "Wheee!"], {"size": 0.78, "radius": 320.0, "role": "play"})
	if Game.flag("tour_started") and not Game.flag("tour_flowers"):
		var spots := [Vector2(2250, 430), Vector2(3350, 760), Vector2(620, 880)]
		for i in spots.size():
			glow_item(lvl, FLOWER_ICONS[i], spots[i], "flowers", "flower", "Pick flower")
		lvl.set_meta("poi_tour_flowers", _poi(lvl, spots[0]))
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
		"elara/bliss: Perfect. The Statues will love those.",
		"elara/default: Thorn lives just south of the bridge — let's say hello on the way. Then the riverbank.",
	])
	advance("tour_flowers")


# ======================================================================
# 5 · Forest Farm — farmers at work, optional seedlings
# ======================================================================
static func _pop_farm(lvl: Level) -> void:
	var barks := _barks(["Hup! …Hup!", "Rain tomorrow, my knees say.", "Rice won't plant itself."],
		["Keep working. It's what she'd want.", "Quiet without Elara singing."])
	resident(lvl, "work", 4, "Farmer Hollis", Vector2(1300, 2250), ["villager: The rice paddies need knee-deep water and a strong back. I've got one of those."], barks, {"tool": "hoe"})
	resident(lvl, "work", 1, "Farmer Wren", Vector2(2350, 2200), ["villager: Thorn's chickens got into the seed sacks again. Every. Single. Morning."], barks, {"tool": "hoe"})
	resident(lvl, "work", 5, "Old Mags", Vector2(700, 1050), ["villager: Seventy harvests in this field. The soil remembers every one of them."], barks, {"tool": "hoe", "radius": 120.0})
	resident(lvl, "work", 3, "Farmhand Rowan", Vector2(2400, 3100), ["villager: Bramble says if I plant straight rows I get honey cake. My rows are VERY straight."], barks, {"tool": "basket", "role": "wander", "radius": 260.0})
	var bramble := resident(lvl, "idle", 8, "Bramble", Vector2(1950, 3450), [], _barks(["Seedlings by the path, if you're offering…"], []))
	bramble.custom_talk = true
	bramble.talked.connect(func(_n: NPC) -> void: _talk_bramble())
	critters(lvl, "bird", Rect2(1700, 2100, 900, 1500), 5, true)
	critters(lvl, "bird", Rect2(500, 400, 1200, 300), 3, true)
	critters(lvl, "chicken", Rect2(2700, 1650, 1200, 250), 5, true)
	critters(lvl, "butterfly", Rect2(200, 60, 2400, 500), 6)
	critters(lvl, "dragonfly", Rect2(450, 2400, 1250, 1200), 3)
	critters(lvl, "dragonfly", Rect2(2600, 500, 1400, 1000), 3)
	critters(lvl, "frog", Rect2(300, 1880, 3600, 60), 4, true)
	critters(lvl, "fish", Rect2(250, 1830, 3700, 120), 4)
	decor(lvl, "hay", snap(lvl, Vector2(2950, 1900), 30), 1.0)
	decor(lvl, "barrel", snap(lvl, Vector2(2200, 3500), 30), 0.8)
	decor(lvl, "hay_small", snap(lvl, Vector2(1700, 3550), 30), 1.0)
	if Quests.is_done("farm_help"):
		for p in _mound_spots():
			art(lvl, "mound_planted", snap(lvl, p, 20), 1.0)
		return
	for p in _mound_spots():
		var spot := snap(lvl, p, 20)
		var m := art(lvl, "mound", spot, 1.0)
		var it := Interactable.new()
		it.prompt = "Plant seedling"
		it.prompt_height = 80.0
		it.radius = 120.0
		it.one_shot = true
		it.position = spot
		lvl.world.add_child(it)
		it.interacted.connect(func(_by: Node) -> void:
			if not Quests.is_active("farm_help"):
				Quests.start("farm_help", "Bramble's Seedlings", "Optional: plant the four seedlings on the farm.", 4)
			m.texture = load(ART + "mound_planted.png")
			Audio.sfx("rustle", -4.0)
			FX.dust(spot, Color(0.55, 0.4, 0.25, 0.7), 10)
			Quests.progress("farm_help"))
	if not Quests.quest_completed.is_connected(_on_farm):
		Quests.quest_completed.connect(_on_farm)


static func _mound_spots() -> Array:
	return [Vector2(1900, 2600), Vector2(2150, 2600), Vector2(1900, 2820), Vector2(2150, 2820)]


static func _talk_bramble() -> void:
	if Quests.is_done("farm_help"):
		await say_as("Bramble", ["villager: Straightest rows I've seen all spring. You can plant for me any day, sky-boy."])
		return
	await say_as("Bramble", [
		"villager: Elara! And this must be the boy from the sky. Everyone's talking.",
		"villager: Don't suppose you've got hands free? Four seedlings by the path, waiting for the ground.",
		"elara/happy: We'd love to! Right, Knate?",
		"knate/grin: How hard can it be?",
	])
	if not Quests.is_active("farm_help"):
		Quests.start("farm_help", "Bramble's Seedlings", "Optional: plant the four seedlings on the farm.", 4)


static func _on_farm(id: String) -> void:
	if id != "farm_help":
		return
	Quests.quest_completed.disconnect(_on_farm)
	await say_as("Bramble", [
		"villager: Well I never. Not a crooked one among them!",
		"villager: Take these to your kitchen, Elara. First carrots of spring.",
		"elara/bliss: Bramble! You're a treasure.",
	])
	Game.add_item("veg")


# ======================================================================
# 6 · Lakeside Dock — fruit grove
# ======================================================================
static func _pop_lake(lvl: Level) -> void:
	critters(lvl, "duck", Rect2(2300, 1450, 1300, 750), 4)
	critters(lvl, "fish", Rect2(2300, 1450, 1300, 850), 5)
	critters(lvl, "fish", Rect2(420, 2950, 700, 250), 2)
	critters(lvl, "dragonfly", Rect2(2200, 1300, 1600, 1200), 4)
	critters(lvl, "frog", Rect2(2200, 2450, 1500, 80), 3, true)
	critters(lvl, "butterfly", Rect2(300, 2000, 3400, 1700), 10)
	critters(lvl, "bee", Rect2(600, 2000, 2400, 1500), 4)
	critters(lvl, "rabbit", Rect2(400, 2200, 3200, 1400), 4, true)
	critters(lvl, "bird", Rect2(500, 1000, 1500, 900), 4, true)
	resident(lvl, "wander", 0, "Orchard-keeper Tamsin", Vector2(1600, 3300),
		["villager: Mangoes on the left, bananas in the middle, coconuts on the right. Mind your head under the palm!",
		"villager: Shake gently. Trees remember who's rude to them."],
		_barks(["Ripe today, gone tomorrow!", "Who's been nibbling my mangoes? …Rabbits."], ["Saved a mango for Elara. Habit."]),
		{"tool": "basket", "radius": 300.0})
	resident(lvl, "sit", 6, "Daydreamer Wade", Vector2(3000, 2600), ["villager: I come to the dock to think. Today I'm thinking about lunch."],
		_barks(["Mm. Peaceful.", "The ducks are plotting something."], ["The water's cold today."]))
	resident(lvl, "sit", 2, "Fisher Reed", Vector2(3150, 2350), ["villager: Best fishing spot in the Heartwood, this dock. Don't tell anyone. …Too late, you're here."],
		_barks(["Shh. Fish listening.", "Got one! …No. Weed."], ["Not a nibble all day."]))
	resident(lvl, "play", 3, "Little Moth", Vector2(1300, 2900), ["villager: I'm counting rabbits. I got to eleventy."],
		_barks(["Bunny!", "Come back, bunny!"], ["…"]), {"size": 0.72, "radius": 360.0})
	var trees := [["tree_mango", Vector2(900, 2250), "mango"], ["tree_banana", Vector2(2000, 3150), "banana"], ["tree_coconut", Vector2(3300, 3200), "coconut"]]
	for tr in trees:
		var pos := snap(lvl, tr[1], 50)
		art(lvl, tr[0], pos, 1.0, 34.0)
		if Quests.is_done("fruit") or Game.flag("fruit_" + str(tr[2])):
			continue
		var it := Interactable.new()
		it.prompt = "Shake tree"
		it.prompt_height = 240.0
		it.radius = 170.0
		it.one_shot = true
		it.position = pos + Vector2(0, 30)
		lvl.world.add_child(it)
		var fruit: String = tr[2]
		it.interacted.connect(func(_by: Node) -> void:
			Game.set_flag("fruit_" + fruit)
			Audio.sfx("rustle")
			Game.shake(0.15)
			glow_item(lvl, fruit, pos + Vector2(randf_range(-60, 60), 70), "fruit", fruit, "Pick up " + fruit))
	if not Quests.quest_completed.is_connected(_on_fruit):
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
	critters(lvl, "duck", Rect2(80, 150, 800, 700), 2)
	critters(lvl, "fish", Rect2(80, 150, 900, 800), 3)
	for p in [Vector2(1900, 3000), Vector2(1700, 3300)]:
		decor(lvl, "hay", snap(lvl, p, 30), 1.0)
	resident(lvl, "wander", 3, "Farmhand Lark", Vector2(1200, 3200),
		["villager: Thorn says I'm in charge of the chickens. The chickens say otherwise."],
		_barks(["Here chick-chick-chick!", "Who left the gate open?!"], ["Thorn hasn't said a word all morning."]),
		{"tool": "basket", "radius": 350.0})
	resident(lvl, "work", 5, "Old Hesk", Vector2(3300, 2500),
		["villager: Milking's done before the sun's up. Cows don't care about your sleep."],
		_barks(["Easy, Clover. Easy.", "Moo yourself."], ["Even the cows are restless."]), {"tool": "broom", "radius": 120.0})
	if Game.flag("abducted"):
		return
	var thorn: NPC = load("res://scenes/actors/thorn_npc.tscn").instantiate()
	thorn.custom_talk = true
	lvl.add_actor(thorn, snap(lvl, Vector2(2620, 2080)))
	thorn.talked.connect(func(_n: NPC) -> void: _talk_thorn())
	lvl.set_meta("poi_met_thorn", thorn)


static func _talk_thorn() -> void:
	if Game.flag("met_thorn"):
		await Director.say(["thorn: The goose is behind you. …Kidding. Probably."])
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
		"elara/default: We're off to the Statues, then the Elder. Come for dinner sometime!",
		"thorn: She never cooks for ME. Lucky sky-boy.",
	])
	await Director.end()
	advance("met_thorn")


# ======================================================================
# 8 · East Riverbank — the colony gate and the Three Statues
# ======================================================================
static func _pop_bank(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(800, 700, 3000, 600), 10)
	critters(lvl, "bee", Rect2(900, 700, 2800, 500), 5)
	critters(lvl, "bird", Rect2(400, 1450, 3300, 500), 5, true)
	critters(lvl, "rabbit", Rect2(600, 1500, 2800, 500), 2, true)
	critters(lvl, "firefly", Rect2(300, 1300, 3600, 800), 4)
	var guard_lines := ["villager: Rootwarden on watch. Nothing gets into the colony without us knowing.",
		"villager: …Except you, apparently. Elara vouches for you, so I do too."]
	resident(lvl, "patrol", 1, "Rootwarden Fenn", Vector2(3500, 1700), guard_lines,
		_barks(["All quiet on the river.", "Halt! …Oh, it's you two."], ["Double watch tonight. Nobody sleeps."]),
		{"tool": "spear", "patrol": [snap(lvl, Vector2(3300, 1650)), snap(lvl, Vector2(3800, 1800)), snap(lvl, Vector2(3300, 1950))]})
	resident(lvl, "idle", 6, "Rootwarden Ash", Vector2(3850, 1500), guard_lines,
		_barks(["Spear's sharp. Eyes sharper.", "Colony gate, east."], ["If those dead things come back…"]), {"tool": "spear"})
	resident(lvl, "sit", 7, "Sage Yarrow", Vector2(1500, 1650),
		["villager: The Statues are older than the Elder. Older than the colony. Some say they were here before the forest.",
		"villager: Leave something you love. They'll remember you for it."],
		_barks(["Water, Land, Forest…", "Breathe with the trees, little ones."], ["The candles won't stay lit."]))
	var base := Vector2(2150, 1500)
	var names := ["statue_water", "statue_land", "statue_forest"]
	var middle: Node2D
	for i in 3:
		var p := snap(lvl, base + Vector2((i - 1) * 260, -abs(i - 1) * -30.0), 40)
		var s := art(lvl, names[i], p, 0.85, 40.0)
		candle(lvl, p + Vector2(-50, 20))
		candle(lvl, p + Vector2(48, 24))
		if i == 1:
			middle = s
	if Game.flag("tour_offering"):
		for i in 3:
			art(lvl, FLOWER_ICONS[i], middle.position + Vector2((i - 1) * 22, -50), 0.7)
		return
	var it := Interactable.new()
	it.prompt = "Leave flowers"
	it.prompt_height = 260.0
	it.radius = 190.0
	it.position = middle.position + Vector2(0, 40)
	lvl.world.add_child(it)
	lvl.set_meta("poi_tour_offering", it)
	it.interacted.connect(func(_by: Node) -> void: _offering(lvl, it, middle))


static func _offering(lvl: Level, it: Interactable, statue: Node2D) -> void:
	if not Game.flag("tour_flowers"):
		await Director.say(["elara/default: We need flowers first — the gardens by the River Bridge are full of them."])
		return
	if not Game.flag("met_thorn"):
		await Director.say(["elara/thinking: Hmm… Thorn would never forgive me if we did the Statues without him meeting you. He's just south of the bridge."])
		return
	it.set_enabled(false)
	await Director.begin()
	await Director.say([
		"narrator: Elara takes the three flowers and lays one at the foot of each statue.",
		"elara/default: For the ones who came before. Every Tree-Folk leaves something. Flowers, a song… I usually leave a little of whatever I cooked.",
		"knate/thinking: Do they ever eat it?",
		"elara/laugh: Of course not, silly. The dead don't eat. They just like to be remembered.",
	])
	for i in 3:
		art(lvl, FLOWER_ICONS[i], statue.position + Vector2((i - 1) * 22, -50), 0.7)
	Game.remove_item("flower", Game.item_count("flower"))
	Audio.sfx("chime", -6.0)
	await Director.wait(0.6)
	# The candles gutter, though there is no wind: the first hint that the dead are listening.
	for c in lvl.world.get_children():
		if c is Node2D and c.get_child_count() > 0 and c.get_child(0) is Sprite2D and (c.get_child(0) as Sprite2D).material is CanvasItemMaterial and c.position.distance_to(statue.position) < 400:
			var f := c.get_child(0) as Sprite2D
			var t := f.create_tween()
			t.tween_property(f, "modulate:a", 0.15, 0.25)
			t.tween_property(f, "modulate:a", 0.9, 0.8)
	Audio.sfx("whoosh", -10.0)
	await Director.say([
		"narrator: Every candle gutters at once, though there is no wind.",
		"knate/shock: …Did you see that?",
		"elara/thinking: …The river breathes sometimes. Come on. The Elder's park is just east.",
	])
	await Director.end()
	advance("tour_offering")


# ======================================================================
# 9 · Forest Crossroads — park, children, Elder Willowbark's tree
# ======================================================================
static func _pop_crossroads(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(400, 500, 4500, 1500), 12)
	critters(lvl, "bee", Rect2(1400, 2300, 8500, 500), 6)
	critters(lvl, "bird", Rect2(1200, 2200, 8500, 650), 10, true)
	critters(lvl, "bird", Rect2(5800, 1500, 3800, 600), 4, true)
	critters(lvl, "rabbit", Rect2(5800, 1400, 3800, 700), 2, true)
	critters(lvl, "fish", Rect2(5350, 2380, 380, 180), 3)
	var kid_barks := _barks(["Tag! You're it!", "No fair!", "Higher! Push me higher!", "Hahaha!"], ["Mum says stay inside today…", "Where did Elara go?"])
	resident(lvl, "play", 3, "Tilly", Vector2(1000, 1000), ["villager: Are you really from the sky? Can you fly? Can you fly ME?"], kid_barks, {"size": 0.75, "radius": 380.0})
	resident(lvl, "play", 0, "Pippin", Vector2(1300, 1200), ["villager: I'm the fastest Tree-Folk alive. Probably. Nobody's checked."], kid_barks, {"size": 0.72, "radius": 380.0})
	resident(lvl, "play", 1, "Moss-Bean", Vector2(800, 1300), ["villager: The seesaw is MINE today. It's in the rules. I made the rules."], kid_barks, {"size": 0.7, "radius": 380.0})
	resident(lvl, "idle", 4, "Mother Ivy", Vector2(1700, 1450), ["villager: Three of them, and not one sits still. Bless the Elder for this park."],
		_barks(["Not so rough, you three!", "Tilly, shoes ON."], ["Inside before dark, all of you."]))
	resident(lvl, "sit", 5, "Granny Bryony", Vector2(3300, 1150), ["villager: I've sat on this bench for four hundred years. It's finally getting comfortable."],
		_barks(["Mm, sunshine.", "Young people walk so fast."], ["Bad winds from the east."]))
	resident(lvl, "sit", 2, "Grandpa Thistle", Vector2(4200, 900), ["villager: Elder Willowbark? He saw the stars fall the night you came. Said a wound opened in the sky."],
		_barks(["Hm? Oh, just resting my eyes.", "Back in my day the trees were taller."], ["Nobody's laughing in the park today."]))
	resident(lvl, "patrol", 6, "Rootwarden Kael", Vector2(6000, 2700), ["villager: The Elder's tree is guarded day and night. Mostly from the children."],
		_barks(["Mind the fountain, it's deep.", "Keep moving, friends."], ["Rootwardens on every path tonight."]),
		{"tool": "spear", "patrol": [snap(lvl, Vector2(4800, 2700)), snap(lvl, Vector2(7600, 2700)), snap(lvl, Vector2(9400, 2650))]})
	for p in [Vector2(2400, 3300), Vector2(4700, 3300), Vector2(7000, 3300), Vector2(9200, 3300)]:
		decor(lvl, ["flower_pink", "flower_yellow", "lavender"].pick_random(), snap(lvl, p, 20), 1.0, true)
	if Game.flag("abducted"):
		return
	var elder: NPC = load("res://scenes/actors/elder_npc.tscn").instantiate()
	elder.custom_talk = true
	lvl.add_actor(elder, snap(lvl, Vector2(8870, 1420)))
	elder.talked.connect(func(_n: NPC) -> void: _talk_elder())
	lvl.set_meta("poi_met_elder", elder)


static func _talk_elder() -> void:
	if Game.flag("met_elder"):
		await Director.say(["elder: The book will speak when it is ready, child. Until then — eat, rest, live."])
		return
	if tour_on() and not Game.flag("tour_offering"):
		await Director.say(["elder: Hm? Ah — the Statues first, little one. Manners, even for the old."])
		return
	await Director.begin()
	await Director.say([
		"elder: So. The stars did not lie. A child fell from a wound in the sky.",
		"knate/worried: You… knew I'd come?",
		"elder: I knew [i]something[/i] would. Show me what you carry.",
		"narrator: Knate hands him the purple book. The Elder's fingers tremble on the cover.",
		"elder: The Grimoire of the Dead. In the old tongue — the Necronomicum Veridis.",
		"elder: Its pages are empty because they have not yet met the dead they belong to.",
		"elder: One day, the souls of fallen warriors will write themselves here — and answer to your call.",
		"knate/shock: My grandfather said the book chose its keeper.",
		"elder: Then it has chosen. Keep it close. Keep it secret. And Knate…",
		"elder: …whatever world you came from, the Tree-Folk welcome you. You are home, if you wish it.",
		"knate/cry: …Thank you.",
		"elder: The candles at the Statues flickered just now. I felt it in my roots. Be gentle with your offerings, Elara.",
		"elara/thinking: …Yes, Elder.",
		"elara/bliss: See? I told you nobody here bites. Well. Except the snakes. Now — the market!",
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
	critters(lvl, "fish", Rect2(5650, 1990, 460, 160), 2)
	resident(lvl, "work", 2, "Woodcutter Oak", Vector2(2600, 1450), ["villager: Fallen branches only. Cut a living tree in Willowmere and the whole colony stops talking to you."],
		_barks(["Thwack!", "Good dry wood, this."], ["Splitting wood keeps the mind quiet."]), {"tool": "hoe", "radius": 80.0})
	resident(lvl, "wander", 8, "Dyer Saffi", Vector2(5100, 1700), ["villager: I dye thread with moonlit vines. Purple suits you, by the way."],
		_barks(["Stir, dip, wring…", "Lovely colour today."], ["I'll dye her something bright for when she's home."]), {"radius": 420.0})
	resident(lvl, "work", 7, "Old Sorrel", Vector2(6300, 1450), ["villager: Sweeping leaves off the path is a job that never ends. That's what I like about it."],
		_barks(["Swish, swish.", "Leaves, leaves, leaves."], ["Even the leaves won't settle."]), {"tool": "broom", "radius": 140.0})
	resident(lvl, "play", 3, "Fennel", Vector2(3300, 1750), ["villager: Do you have a sword? Can I hold it? Can I hold the book? Can I—"],
		_barks(["Bet you can't catch me!", "Ha!"], ["…"]), {"size": 0.72, "radius": 420.0})
	var moss := resident(lvl, "idle", 4, "Mother Moss", Vector2(3950, 1250), [], _barks(["Hens! HENS! Come back here!"], ["Keep the doors shut tonight, dears."]))
	moss.custom_talk = true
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
		await say_as("Mother Moss", ["villager: All three home and laying again. Come by for eggs whenever you like, dears."])
		return
	if Quests.is_done("hens"):
		Game.set_flag("hens_rewarded")
		await say_as("Mother Moss", [
			"villager: My girls! Oh, you naughty, naughty girls.",
			"villager: Here — a dozen eggs for Elara's kitchen, and one for the brave sky-boy.",
			"elara/happy: Thank you, Mother Moss!",
		])
		Game.add_item("egg")
		return
	await say_as("Mother Moss", [
		"villager: Elara, dear! My three hens slipped the fence again and they're running up and down the road.",
		"villager: They're quick, but they're not clever. Walk right up and grab them.",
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
	critters(lvl, "fish", Rect2(620, 2990, 260, 160), 2)
	critters(lvl, "chicken", Rect2(1700, 1650, 600, 300), 3, true)
	decor(lvl, "stall_fruit", Vector2(600, 1350), 0.55)
	decor(lvl, "stall_crafts", Vector2(620, 2000), 0.5)
	resident(lvl, "shop", 0, "Fruit-seller Plum", Vector2(600, 1480), ["villager: Sap-candied plums! Two for one, if you tell me a story from the sky."],
		_barks(["Plums! Sweet plums!", "Fresh off the branch!", "Sap-candy, a coin a stick!"], ["Half price today. Nobody's buying."]))
	resident(lvl, "shop", 5, "Tinker Wil", Vector2(620, 2130), ["villager: I mend pots, kettles, hearts and fences. Hearts cost extra."],
		_barks(["Pots mended!", "Knives sharpened!"], ["Spear-heads sharpened. Free, today."]))
	resident(lvl, "wander", 2, "Postman Burr", Vector2(1300, 900), ["villager: Letters for the market, letters for the colony… no letters for you, sky-boy. Nobody knows you're here yet!"],
		_barks(["Post! Post for the market!", "Out of the way, important mail!"], ["No letters from the castle road. Never are."]), {"radius": 600.0})
	resident(lvl, "patrol", 1, "Rootwarden Juniper", Vector2(1350, 3700), ["villager: Market's that way. Try the honey bread, it's the only reason I took this post."],
		_barks(["Market gate, all clear.", "Mind your purses, folks."], ["Nobody goes to the castle road. Elder's orders."]),
		{"tool": "spear", "patrol": [snap(lvl, Vector2(1100, 3500)), snap(lvl, Vector2(1500, 3800))]})
	var tilly := resident(lvl, "idle", 3, "Tilly's brother Burdock", Vector2(800, 2700), [], _barks(["My ball…", "It went over the fence…"], ["…"]), {"size": 0.75})
	tilly.custom_talk = true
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
const MARKET := {
	"Villager1": ["shop", ["Mangoes! Fresh mangoes!", "Fruit for the lady?", "Sweetest in the Heartwood!"], ["Fruit stays fresh. Hope doesn't."]],
	"Villager2": ["wander", ["Elara's cooking? Best in the land.", "Where did I put my hat… oh."], ["They'll get her back. They must."]],
	"Villager3": ["shop", ["Spices from the far side!", "A pinch for luck!"], ["Nobody's buying spice for a feast."]],
	"Villager4": ["play", ["Market day, market day!", "Can't catch me!"], ["…Is Elara coming back?"]],
	"Villager5": ["shop", ["Bread! Honey bread!", "Still warm!"], ["I baked her favourite. Habit."]],
	"Villager6": ["sit", ["Mind the cobbles, young ones.", "In my day the market was twice this size."], ["Bad winds from the Dead Lands."]],
	"Villager7": ["shop", ["Fish! River fish!", "Caught at dawn!"], ["The river's gone grey."]],
	"Villager8": ["idle", ["Seasons bend around Willowmere.", "Stay a while, little one."], ["The Statues are cold today."]],
	"Villager9": ["shop", ["Cloaks and capes!", "Moonlit vines, finest thread!"], ["I'll keep her cloak until she's back."]],
}


static func _pop_village(lvl: Level) -> void:
	for n in MARKET:
		var npc := lvl.get_node_or_null("World/" + n) as NPC
		if npc == null:
			continue
		if npc.lines.is_empty():
			var scene: PackedScene = load("res://scenes/actors/villager_%s.tscn" % n.substr(8))
			var st := scene.get_state()
			for p in st.get_node_property_count(0):
				if st.get_node_property_name(0, p) == "lines":
					npc.lines = st.get_node_property_value(0, p)
		_market_barks(lvl, npc, MARKET[n])
	critters(lvl, "bird", Rect2(500, 1600, 3000, 1400), 8, true)
	critters(lvl, "butterfly", Rect2(200, 400, 3600, 3300), 8)
	critters(lvl, "chicken", Rect2(300, 2800, 900, 500), 3, true)
	resident(lvl, "wander", 7, "Shopper Linden", Vector2(1500, 2300), ["villager: I came for one turnip. I have eleven bags. This happens every week."],
		_barks(["Ooh, plums.", "Just looking, just looking!"], ["Quiet market today."]), {"radius": 500.0, "tool": "basket"})
	resident(lvl, "wander", 1, "Shopper Rue", Vector2(2600, 2900), ["villager: Have you tried the honey bread? You haven't LIVED."],
		_barks(["Two coins? For THAT?", "Mm, smells good."], ["Did you hear? The cook was taken."]), {"radius": 500.0})
	resident(lvl, "play", 3, "Little Wick", Vector2(1900, 3200), ["villager: I'm not lost. The market is lost. I'm right here."],
		_barks(["Hehe!", "Catch me!"], ["…"]), {"size": 0.72, "radius": 400.0})
	resident(lvl, "patrol", 6, "Rootwarden Bryn", Vector2(700, 3700), ["villager: South road leads to the glades and the old castle road. North road to the colony. Nobody goes as far as the castle."],
		_barks(["Market's open. Behave.", "All quiet."], ["Eyes on the castle road."]),
		{"tool": "spear", "patrol": [snap(lvl, Vector2(500, 3600)), snap(lvl, Vector2(1100, 3750)), snap(lvl, Vector2(700, 3300))]})


static func _market_barks(lvl: Level, npc: NPC, data: Array) -> void:
	## Painted market NPCs are plain NPCs: give them barks by attaching a
	## small timer that floats a line over their head when the player is near.
	var day: Array = data[1]
	var sad: Array = data[2]
	var lines := sad if _sad() else day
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
			"elara/default: Home is down the south road. Let's go cook!",
		])
		await Director.end()
		advance("tour_market")
	var south := lvl.get_node_or_null("Exits/South")
	if south:
		south.set("target_level", "home")
		south.set("target_spawn", "start")
		lvl.set_exit("South", true)


# ======================================================================
# Older maps: just life
# ======================================================================
static func _pop_home(lvl: Level) -> void:
	critters(lvl, "butterfly", Rect2(800, 900, 2700, 1600), 8)
	critters(lvl, "bee", Rect2(900, 950, 600, 1500), 4)
	critters(lvl, "bird", Rect2(900, 2200, 2400, 700), 4, true)
	critters(lvl, "duck", Rect2(250, 3450, 1300, 150), 2)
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
