extends RefCounted
## One instance per player. Cache only the current room's surface grid.
const Grid := preload("res://data/footstep_cells.gd")
const SURFACES := ["grass", "dirt", "stone"]
const WOOD := ["thorn_home", "living_room", "kitchen", "prison", "prison_hall",
	"prison_entrance", "castle_prison_east", "snow_longhouse", "snow_workers"]
const SNOW := ["snow_valley", "snow_mountain", "snow_colony", "snow_ruins", "snow_flats",
	"snow_rebel_gate", "snow_rebel_town", "snow_memorial", "snow_last_post", "snow_defences",
	"snow_castle_front", "snow_assault", "snow_pass", "snow_cabin", "snow_hamlet", "snow_mill", "snow_gate"]
var _tread := PackedVector2Array([Vector2(-7,-9), Vector2(-4,-13), Vector2(4,-13),
	Vector2(7,-9), Vector2(6,0), Vector2(4,4), Vector2(5,11), Vector2(-5,11),
	Vector2(-4,4), Vector2(-6,0)])
var _room := ""
var _cells: PackedByteArray
var _width := 0
var _last := Vector2.INF
var _side := 1


func surface(room: String, at: Vector2) -> String:
	if room in WOOD:
		return "wood"
	if room == "forest_bridge" and Rect2(1670, 2270, 1030, 1030).has_point(at):
		return "wood"
	if room == "forest_south" and Rect2(2240, 1070, 760, 250).has_point(at):
		return "wood"
	if room == "snow_valley" and at.y > 870 and at.y < 1200:
		return "wood"
	if room in SNOW:
		return "snow"
	if not Grid.MAPS.has(room):
		return "stone"
	if _room != room:
		_room = room
		var spec: Array = Grid.MAPS[room]
		_width = spec[0]
		_cells = Marshalls.base64_to_raw(spec[2]).decompress(_width * spec[1], FileAccess.COMPRESSION_DEFLATE)
	var cell := Vector2i((at / Grid.CELL).floor())
	var index := cell.y * _width + cell.x
	if cell.x < 0 or cell.x >= _width or index < 0 or index >= _cells.size():
		return "grass"
	var kind: String = SURFACES[_cells[index]]
	if kind != "stone" and room in ["home", "clearing", "falls", "maze", "village"] and Life.active() and Life.day() == 4:
		return "snow"
	return kind


func land(actor: CharacterBody2D) -> void:
	var motion := actor.get_real_velocity()
	var feet := actor.global_position
	if motion.length_squared() < 25.0 or feet.distance_squared_to(_last) < 32.0 * 32.0:
		return
	_last = feet
	_side *= -1
	var kind := surface(Game.current_level_id, feet)
	if kind == "wood":
		Audio.sfx("step", -19.0, 0.08)
		return
	Audio.sfx("step_%s_%d" % [kind, randi() % 2], -18.0, 0.09)
	if kind == "stone":
		return
	# World-space marks stay planted as the actor moves. Hard floors stay clean.
	var mark := Polygon2D.new()
	mark.name = "Footprint"
	mark.top_level = true
	mark.z_index = -1
	mark.polygon = _tread
	mark.rotation = motion.angle() + PI * 0.5
	mark.position = feet + Vector2.UP * 6 + motion.normalized().orthogonal() * _side * 10
	var life := 0.65
	match kind:
		"grass":
			mark.color = Color(0.04, 0.17, 0.08, 0.17)
			life = 0.44
		"snow":
			mark.color = Color(0.20, 0.34, 0.54, 0.24)
			life = 1.1
		_:
			mark.color = Color(0.25, 0.13, 0.07, 0.19)
	actor.add_child(mark)
	var fade := mark.create_tween()
	fade.tween_property(mark, "modulate:a", 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(mark.queue_free)
