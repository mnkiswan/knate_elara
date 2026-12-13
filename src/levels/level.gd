class_name Level
extends Node2D
## Base for every playable map. Generated scenes provide:
##   Ground (painted backgrounds) · World (y-sorted props + actors)
##   Walls (collision) · Markers (named Marker2D points) · Exits · FX
## Story scripts extend this and override `_start()`.

@export var level_id := ""
@export var music := ""
@export var ambience := ""
@export var bounds := Rect2(0, 0, 4096, 4096)
@export var tint := Color(1, 1, 1)
@export var ambient_fx := ""
@export var player_character := "knate"     ## knate | elara | none
@export var companion := ""                 ## knate | ""
@export var checkpoint := true
@export var camera_zoom := 1.0
@export var show_banner := true

var world: Node2D
var fx_layer: Node2D
var markers: Node2D
var camera: CameraRig
var player: Player
var buddy: Companion
var modulate_node: CanvasModulate


func _ready() -> void:
	world = get_node_or_null("World")
	if world == null:
		world = Node2D.new()
		world.name = "World"
		world.y_sort_enabled = true
		add_child(world)
	markers = get_node_or_null("Markers")
	fx_layer = Node2D.new()
	fx_layer.name = "FXLayer"
	fx_layer.z_index = 50
	add_child(fx_layer)
	modulate_node = CanvasModulate.new()
	modulate_node.color = tint
	add_child(modulate_node)
	camera = CameraRig.new()
	camera.zoom = Vector2.ONE * camera_zoom
	add_child(camera)
	camera.set_bounds(bounds)
	_add_map_doors()
	Game.register_level(self)
	_spawn_party()
	if ambient_fx != "":
		for k in ambient_fx.split(","):
			FX.ambient(k.strip_edges(), camera)
	if Life.active() and level_id in ["home", "clearing", "falls", "maze", "village"]:
		_apply_heartwood_season()
	UI.vignette(true)
	if music != "":
		Audio.play_music(music)
	Audio.play_ambience(ambience)
	_setup()
	if level_id in Heartwood.MAPS:
		Heartwood.populate(self)
	if level_id in Heartwood.MAPS or level_id in ["grounds", "path", "snow_valley", "snow_cabin", "snow_mill"]:
		Foliage.wake_level(self)
		preload("res://src/world/living_water.gd").new().install(self)
	elif level_id == "castle_front":
		for tile in $Ground.get_children():
			if tile is Sprite2D and tile.texture:
				Foliage.bind_painted_crowns(tile)
	Game.restore_party(self)
	UI.hud_visible(player != null)
	if player:
		UI.bind_player(player)
	await get_tree().process_frame
	camera.snap_to_target()
	UI.fade_in(0.8)
	if show_banner and Game.LEVEL_NAMES.has(level_id) and not Game.flag("seen_" + level_id):
		Game.set_flag("seen_" + level_id)
		UI.banner(Game.LEVEL_NAMES[level_id], "Episode I")
	_start()


func _add_map_doors() -> void:
	var doors: Dictionary = Game.map_connections.doors.get(level_id, {})
	for door: String in doors:
		var point: Vector2 = bounds.position + (doors[door] as Vector2) * bounds.size
		var arrival := Marker2D.new()
		arrival.name = "door_" + door
		arrival.position = point
		markers.add_child(arrival)
		var route: Array = Game.map_connections.route(level_id, door, "", "")
		if route.size() != 2 or not Game.LEVELS.has(route[0]):
			continue
		var portal := Interactable.new()
		portal.name = door
		portal.position = point
		portal.prompt = Game.door_prompt(level_id, door, "", "")
		portal.interacted.connect(func(_actor: Node) -> void: Game.use_door(level_id, door, "", ""))
		world.add_child(portal)


func _apply_heartwood_season() -> void:
	var season := Life.day()
	for layer_name in ["Ground", "GroundDecor", "World"]:
		# Keep seasonal tint independent across layers.
		var seasonal := ShaderMaterial.new()
		seasonal.shader = preload("res://shaders/heartwood_seasons.gdshader")
		seasonal.set_shader_parameter("season", season)
		var layer := get_node_or_null(layer_name)
		if layer:
			for item in layer.get_children():
				if item is Sprite2D and item.material == null:
					item.material = seasonal
	var weather := FX.ambient(Life.info().fx, camera)
	if season == 3:
		var maple := weather.color_ramp
		maple.colors = PackedColorArray([Color("#db784400"), Color("#e19a4b"), Color("#bb632e"), Color("#b8653600")])


## Override to decide the party dynamically (e.g. after a story event).
func _party() -> Array:
	if Game.flag("abducted") and player_character == "elara":
		return ["knate", ""]
	if Life.active():
		return Life.party()
	return [player_character, companion]


func _spawn_party() -> void:
	var spawn := marker(Game.next_spawn, marker("start", Vector2(bounds.get_center())))
	var party := _party()
	player_character = party[0]
	companion = party[1]
	if player_character != "none":
		player = load("res://scenes/actors/%s_player.tscn" % player_character).instantiate()
		player.position = spawn
		world.add_child(player)
		Game.player = player
		camera.target = player
		if player_character == "knate":
			player.can_summon = Game.flag("grimoire_awakened") and not player.available_souls().is_empty()
		apply_bonuses(player)
	if companion != "" and player:
		buddy = load("res://scenes/actors/%s_follower.tscn" % companion).instantiate()
		buddy.position = spawn + Vector2(-80, 30)
		world.add_child(buddy)
		buddy.leader = player
	if player == null:
		camera.global_position = spawn


## Override: synchronous scene setup before fade-in (spawn NPCs, wire signals).
func _setup() -> void:
	pass


## Override: async story logic once the level is visible. Maps without a
## script of their own (the Heartwood scenes 4–12) get their story here.
func _start() -> void:
	if level_id in Heartwood.MAPS:
		await Heartwood.start(self)


# ------------------------------------------------------------------- API
func fx_parent() -> Node:
	return fx_layer


func marker(n: String, fallback := Vector2.ZERO) -> Vector2:
	if markers and markers.has_node(n):
		return (markers.get_node(n) as Node2D).global_position
	return fallback


func has_marker(n: String) -> bool:
	return markers != null and markers.has_node(n)


func add_actor(node: Node2D, pos: Vector2) -> Node2D:
	node.position = pos
	world.add_child(node)
	return node


func add_fx(node: Node) -> void:
	fx_layer.add_child(node)


func spawn(kind: String, pos: Vector2, props := {}) -> Node2D:
	var n: Node2D = load("res://scenes/actors/%s.tscn" % kind).instantiate()
	for k in props:
		n.set(k, props[k])
	return add_actor(n, pos)


func enemies_alive() -> int:
	var c := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead:
			c += 1
	return c


func await_clear(poll := 0.25) -> void:
	while enemies_alive() > 0:
		await get_tree().create_timer(poll, false).timeout


func set_exit(name_: String, enabled: bool, guide := true) -> void:
	var ex := get_node_or_null("Exits/" + name_)
	if ex:
		ex.set("enabled", enabled)
		if enabled and guide:
			Game.set_objective((ex as Node2D).global_position)


func set_tint(c: Color, time := 1.5) -> void:
	create_tween().tween_property(modulate_node, "color", c, time)


## Swap who the player controls (e.g. Elara → Knate) keeping the camera sane.
func switch_player(new_char: String, pos: Vector2) -> Player:
	if player:
		player.queue_free()
	player = load("res://scenes/actors/%s_player.tscn" % new_char).instantiate()
	player.position = pos
	world.add_child(player)
	Game.player = player
	camera.target = player
	if new_char == "knate":
		player.can_summon = Game.flag("grimoire_awakened") and not player.available_souls().is_empty()
	apply_bonuses(player)
	UI.bind_player(player)
	return player


## Permanent upgrades found while exploring (Heartwood Seeds: +1 heart each).
func apply_bonuses(p: Player) -> void:
	if p == null or p.character_id != "knate":
		return
	var seeds := Game.item_count("heart_seed")
	if seeds > 0:
		p.max_hp += seeds * 2
		p.hp = p.max_hp
