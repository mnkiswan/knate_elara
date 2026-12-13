class_name ForestEvents
extends RefCounted
## Something different in the Heartwood forest every day:
##  · forage — firewood, herbs, mushrooms, berries and feathers to gather
##    (the notice-board gigs ask for them; merchants buy them);
##  · one event per map, rolled from the day: a restless snake nest (built on
##    SnakeNest: clearing it pays extra), a child lost in the woods, a storm
##    branch across the road, or a ring of mushrooms after the rain.
## Everything regrows when a new day starts (Jobs.new_day()).

const MAPS := ["forest_bridge", "forest_farm", "forest_lake", "forest_south", "forest_bank",
	"forest_crossroads", "forest_east", "forest_bend"]
## What tends to grow where.
const FORAGE := {
	"forest_bridge": ["herb", "feather", "berries", "firewood", "herb"],
	"forest_farm": ["firewood", "berries", "feather", "herb", "mushroom"],
	"forest_lake": ["mushroom", "mushroom", "feather", "herb", "firewood"],
	"forest_south": ["firewood", "feather", "berries", "mushroom", "firewood"],
	"forest_bank": ["mushroom", "herb", "firewood", "feather", "herb"],
	"forest_crossroads": ["berries", "herb", "feather", "firewood", "mushroom"],
	"forest_east": ["firewood", "firewood", "mushroom", "herb", "feather"],
	"forest_bend": ["berries", "firewood", "herb", "mushroom", "feather"],
}
const EVENTS := ["restless_nest", "lost_child", "fallen_branch", "mushroom_ring", ""]


static func on() -> bool:
	return Jobs.available() and not (Life.active() and Life.step() == "out")


static func populate(lvl: Level) -> void:
	if not on() or not lvl.level_id in MAPS:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [lvl.level_id, Jobs.day()])
	var anchors := _anchors(lvl)
	if anchors.is_empty():
		return
	var kinds: Array = FORAGE.get(lvl.level_id, [])
	for i in kinds.size():
		var key := "forage_%s_%d_%d" % [lvl.level_id, Jobs.day(), i]
		var pos := _spot(lvl, anchors, rng)
		if Game.flag(key):
			continue
		var item: String = kinds[i]
		var it := Heartwood.glow_item(lvl, item, pos, "", item, "Gather " + Items.name_of(item).to_lower())
		it.interacted.connect(func(_b: Node) -> void: Game.set_flag(key))
		it.add_to_group("forage")
	var ev: String = EVENTS[rng.randi() % EVENTS.size()]
	var ev_key := "event_%s_%d" % [lvl.level_id, Jobs.day()]
	if ev == "" or Game.flag(ev_key):
		return
	lvl.set_meta("forest_event", ev)
	match ev:
		"restless_nest":
			_restless_nest(lvl, ev_key)
		"lost_child":
			_lost_child(lvl, _spot(lvl, anchors, rng, 500.0), ev_key, rng)
		"fallen_branch":
			_fallen_branch(lvl, _spot(lvl, anchors, rng), ev_key)
		"mushroom_ring":
			var c := _spot(lvl, anchors, rng)
			for k in 5:
				var p := c + Vector2.RIGHT.rotated(TAU * k / 5.0) * 110.0
				Heartwood.glow_item(lvl, "mushroom", p, "", "mushroom", "Gather mushrooms").add_to_group("forage")
			Game.set_flag(ev_key)
			_tell("A fairy ring of mushrooms came up after last night's rain.")


## Points a person can certainly walk to: the map's markers and its
## residents' homes. Forage spawns a short way from one of them.
static func _anchors(lvl: Level) -> Array:
	var out := []
	var markers := lvl.get_node_or_null("Markers")
	if markers:
		for m in markers.get_children():
			if m is Node2D:
				out.append((m as Node2D).global_position)
	for r in lvl.get_tree().get_nodes_in_group("residents"):
		if r.role != "work" or r.radius > 0.0:
			out.append(r.home)
	return out


static func _spot(lvl: Level, anchors: Array, rng: RandomNumberGenerator, reach := 320.0) -> Vector2:
	var a: Vector2 = anchors[rng.randi() % anchors.size()]
	var p := a + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(120.0, reach)
	return Heartwood.snap(lvl, p, 24.0)


static func _tell(text: String) -> void:
	UI.toast(text, Color(0.75, 0.95, 0.6))


static func _restless_nest(lvl: Level, key: String) -> void:
	for n in lvl.world.get_children():
		if n is SnakeNest:
			var nest := n as SnakeNest
			nest.modulate = Color(1.0, 0.82, 0.78)
			var t := nest.create_tween().set_loops()
			t.tween_property(nest, "modulate", Color(1.0, 0.65, 0.6), 0.8)
			t.tween_property(nest, "modulate", Color(1.0, 0.85, 0.8), 0.8)
			nest.nest_name = "Restless " + nest.nest_name
			nest.cleared.connect(func() -> void:
				t.kill()
				nest.modulate = Color.WHITE
				Game.set_flag(key)
				Game.add_item("snake_fang")
				Game.add_coins(10)
				_tell("The restless nest is quiet. A fang and 10 coins from the grateful neighbours."))
			_tell("The snakes are restless today. The nest here is stirring: clear it for a bounty.")
			return


static func _lost_child(lvl: Level, pos: Vector2, key: String, rng: RandomNumberGenerator) -> void:
	var state := "colony_lost_" + lvl.level_id
	var who := str(Game.flag(state, ""))
	if not Game.flag(key + "_missing"):
		var names := preload("res://src/world/colony_stories.gd").CHILDREN.duplicate()
		for quest_kid in preload("res://src/world/colony.gd").QUEST_KIDS:
			names.erase(quest_kid)
		for n in lvl.world.get_children():
			if n is Resident:
				names.erase(n.display_name)
		names = names.filter(func(person): return not preload("res://src/world/colony.gd").missing(person))
		if names.is_empty():
			return
		who = names[rng.randi() % names.size()]
		Game.set_flag(state, who)
		Game.set_flag(key + "_missing")
		Game.set_flag("colony_away_" + who, [Jobs.day(), key])
	var kid := Heartwood.child(lvl, false, who, pos, [], ["Mum…?", "Which way is home?"], {"role": "idle"})
	kid.set_meta("story", true)
	kid.custom_talk = true
	Game.set_objective(null)
	_tell("Somebody small is crying somewhere on this road.")
	kid.talked.connect(func(_n: NPC) -> void:
		if Game.flag(key):
			return
		Game.set_flag(key)
		await Jobs._say(who, [
			"villager: I followed a butterfly and then there were more butterflies and then I didn't know where I was…",
			"elara/default: Hey, hey. It's all right. Your mum's at the market, isn't she? The road goes straight there.",
			"knate/grin: And if any butterflies try anything, I've got a sword.",
			"villager: …Okay. Thank you, sky-boy. Mum will bake you something. She always bakes when she's happy.",
		])
		Game.add_item("honey_cake")
		Game.set_flag("kids_helped", int(Game.flag("kids_helped", 0)) + 1)
		var tw := kid.create_tween()
		tw.tween_property(kid, "modulate:a", 0.0, 0.8)
		tw.tween_callback(kid.queue_free))


static func _fallen_branch(lvl: Level, pos: Vector2, key: String) -> void:
	var holder := Node2D.new()
	holder.position = pos
	lvl.world.add_child(holder)
	Heartwood.decor(lvl, "stump", pos, 0.9)
	for k in 3:
		var s := Sprite2D.new()
		s.texture = Items.icon("firewood")
		s.position = Vector2(-50 + k * 50, -20 - (k % 2) * 16)
		s.rotation = -0.4 + k * 0.35
		holder.add_child(s)
	var it := Interactable.new()
	it.prompt = "Break up the fallen branch"
	it.prompt_height = 120.0
	it.radius = 150.0
	it.one_shot = true
	holder.add_child(it)
	_tell("Last night's wind brought a branch down across the road.")
	it.interacted.connect(func(_b: Node) -> void:
		Game.set_flag(key)
		Audio.sfx("hoe_thunk", -4.0)
		Game.shake(0.2)
		FX.dust(holder.global_position, Color(0.55, 0.4, 0.25, 0.8), 14)
		Game.add_item("firewood", 3)
		_tell("Firewood ×3. The road is clear.")
		holder.queue_free())
