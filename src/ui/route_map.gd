## The older route diagram, still used for the first Snow Realm (old saves),
## whose rooms have no painted world map. See story_map.gd for the painted map.
extends Control

const T = preload("res://src/ui/theme_builder.gd")
const Snow = preload("res://src/levels/snow_layouts.gd")
const Campaign = preload("res://src/levels/snow_campaign_layout.gd")
const HEARTWOOD := {
	"prologue": Vector2(.10,.22), "clearing": Vector2(.29,.22), "falls": Vector2(.50,.22),
	"maze": Vector2(.71,.22), "village": Vector2(.90,.22), "home": Vector2(.90,.50),
	"path": Vector2(.71,.50), "grounds": Vector2(.50,.50), "castle_front": Vector2(.31,.50), "prison": Vector2(.10,.50),
	"vault": Vector2(.29,.80), "throne": Vector2(.50,.80), "ending": Vector2(.71,.80), "snow_pass": Vector2(.91,.80),
}
const FROSTVEIL := {
	"snow_pass": Vector2(.12,.70), "snow_cabin": Vector2(.32,.63), "snow_workers": Vector2(.50,.73),
	"snow_hamlet": Vector2(.71,.62), "snow_mill": Vector2(.88,.44), "snow_gate": Vector2(.70,.26),
	"snow_entry": Vector2(.49,.18), "snow_ending": Vector2(.39,.43),
	"ending": Vector2(.12,.44),
}
const THORNHOLD := {
	"prison_hall": Vector2(.67,.14), "prison_entrance": Vector2(.48,.33),
	"path": Vector2(.11,.67), "grounds": Vector2(.29,.67), "castle_front": Vector2(.29,.33), "prison": Vector2(.49,.67),
	"vault": Vector2(.67,.39), "throne": Vector2(.86,.22), "ending": Vector2(.86,.67),
}
const SNOW_CASTLE := {
	"snow_gate": Vector2(.53,.88), "snow_entry": Vector2(.53,.68), "snow_barracks": Vector2(.86,.68),
	"snow_chapel": Vector2(.19,.68), "snow_first": Vector2(.53,.47), "snow_kitchen": Vector2(.85,.47),
	"snow_dining": Vector2(.19,.47), "snow_main": Vector2(.53,.24), "snow_library": Vector2(.32,.24),
	"snow_lab": Vector2(.12,.24), "snow_storage": Vector2(.78,.24), "snow_boss": Vector2(.53,.08),
}
const FROSTVEIL_CAMPAIGN := {
	"snow_valley": Vector2(.11,.75), "snow_mountain": Vector2(.29,.75), "snow_colony": Vector2(.47,.75),
	"snow_longhouse": Vector2(.66,.75), "snow_ruins": Vector2(.88,.75), "snow_flats": Vector2(.88,.52),
	"snow_rebel_gate": Vector2(.69,.52), "snow_rebel_town": Vector2(.53,.52), "snow_assembly": Vector2(.36,.52),
	"snow_memorial": Vector2(.12,.52), "snow_crypt": Vector2(.12,.31), "snow_last_post": Vector2(.31,.31),
	"snow_defences": Vector2(.53,.31), "snow_castle_front": Vector2(.78,.30),
	"snow_ending": Vector2(.34,.09), "ending": Vector2(.11,.09),
}
const CAMPAIGN_CASTLE := {
	"snow_defences": Vector2(.12,.57), "snow_castle_front": Vector2(.31,.57), "snow_service": Vector2(.50,.57),
	"snow_basement": Vector2(.69,.35), "snow_supply_vault": Vector2(.89,.35), "snow_throne_room": Vector2(.89,.12), "snow_assembly": Vector2(.89,.70),
}
const HEARTWOOD_ROAD := ["prologue", "clearing", "falls", "maze", "village", "home", "path",
	"grounds", "castle_front", "prison", "vault", "throne", "ending"]
const LABELS := {"prologue": "Aldermere Keep",
	"ending": "Beyond Thornhold", "snow_entry": "Entry Hall", "snow_first": "First Hall",
	"snow_main": "Main Hall", "snow_library": "Library", "snow_lab": "Laboratory",
	"snow_storage": "Storage", "snow_boss": "Throne Room", "snow_barracks": "Barracks",
	"snow_chapel": "Chapel", "snow_dining": "Dining Hall", "snow_kitchen": "Kitchen",
	"snow_ending": "Shattered Sea", "snow_last_post": "Archer’s Last Post"}

signal closed

var _current := ""
var _display := ""
var _diagram: Control
var _where: Label
var _title: Label
var _points := {}
var _roads: Array = []
var _castle_snow := false
var _campaign := false
var _outlines := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = T.get_theme()
	_current = "home" if Game.current_level_id in ["living_room", "kitchen"] else Game.current_level_id
	if _current == "thorn_home":
		_current = "forest_south"
	_castle_snow = _current.begins_with("snow_")
	_campaign = Campaign.SITES.has(_current) or bool(Game.flag("snow_redesign")) or not _castle_snow
	var scrim := ColorRect.new()
	scrim.color = Color("#100d1ce6")
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scrim)
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(PRESET_FULL_RECT)
	panel.offset_left = 120
	panel.offset_top = 65
	panel.offset_right = -120
	panel.offset_bottom = -65
	var border := T.panel(Color("#201b30"), Color("#74678b"), 24, 2, 10)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		border.set_content_margin(side, 30)
	panel.add_theme_stylebox_override("panel", border)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	layout.add_child(header)
	_title = T.label("", 40, T.GOLD, T.serif)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(_title)
	header.add_child(_tab("Heartwood", "heartwood"))
	header.add_child(_tab("Frostveil", "frostveil"))
	header.add_child(_tab("Castle", "castle"))
	var exit := Menus.button("Close", func() -> void: closed.emit())
	exit.custom_minimum_size.x = 132
	header.add_child(exit)
	_where = T.label("", 25, T.INK)
	layout.add_child(_where)
	_diagram = Control.new()
	_diagram.size_flags_vertical = SIZE_EXPAND_FILL
	_diagram.clip_contents = true
	_diagram.draw.connect(_draw_diagram)
	_diagram.resized.connect(_diagram.queue_redraw)
	layout.add_child(_diagram)
	layout.add_child(T.label("◆ Current location     ● Visited     ◇ Unvisited", 22, T.MUTED))
	var inside := (_current in SNOW_CASTLE and _current != "snow_gate") or (_current in THORNHOLD and _current not in ["path", "ending"])
	inside = inside or (_current in Campaign.CASTLE_ROOMS and _current != "snow_castle_front")
	_show_map("castle" if inside else ("frostveil" if _current.begins_with("snow_") else "heartwood"))
	exit.grab_focus()


func _tab(title: String, view: String) -> Button:
	var tab := Menus.button(title, _show_map.bind(view))
	tab.custom_minimum_size.x = 156
	return tab


func _show_map(view: String) -> void:
	_display = view
	var snow := _current.begins_with("snow_")
	_roads.clear()
	match view:
		"heartwood":
			_castle_snow = false
			_points = HEARTWOOD.duplicate()
			if _campaign:
				_points["snow_valley"] = _points["snow_pass"]
				_points.erase("snow_pass")
			_title.text = "Heartwood & Thornhold"
			_heartwood_roads()
			_roads.append(["ending", "snow_valley" if _campaign else "snow_pass"])
			if Life.active():
				var outing: String = Life.info().level
				_roads.append(["home", outing])
		"frostveil":
			_castle_snow = true
			_points = FROSTVEIL_CAMPAIGN if _campaign else FROSTVEIL
			_title.text = "Frostveil Peaks"
			_snow_roads()
			_roads.append(["ending", "snow_valley" if _campaign else "snow_pass"])
			_roads.append(["snow_assembly" if _campaign else "snow_hamlet", "snow_ending"])
		"castle":
			_points = (CAMPAIGN_CASTLE if _campaign else SNOW_CASTLE) if _castle_snow else THORNHOLD
			_title.text = "Snow Castle" if _castle_snow else "Castle Thornhold"
			if _castle_snow:
				_snow_roads()
			else:
				_heartwood_roads()
	var location: String = Snow.ROOMS[_current][1] if Snow.ROOMS.has(_current) else Game.LEVEL_NAMES.get(_current, _name(_current))
	var season_text := "    ·    " + str(Life.info().season) if Life.active() and not snow else ""
	_where.text = "You are here: " + location + season_text
	if view == "frostveil" and snow and (_current in SNOW_CASTLE or _current in Campaign.CASTLE_ROOMS):
		_where.text += "    ·    See Castle for rooms"
	_diagram.queue_redraw()


func _heartwood_roads() -> void:
	if _points.has("prison_hall"):
		_roads.append_array([["castle_front","prison_entrance"], ["prison_entrance","vault"], ["vault","prison_hall"]])
	for i in range(1, HEARTWOOD_ROAD.size()):
		_roads.append([HEARTWOOD_ROAD[i - 1], HEARTWOOD_ROAD[i]])


func _snow_roads() -> void:
	if _campaign:
		var ids := Campaign.SITES.keys()
		for i in range(1, ids.size() - 1):
			_roads.append([ids[i - 1], ids[i]])
		_roads.append(["snow_throne_room", "snow_assembly"])
		return
	for room in Snow.BACK:
		_roads.append([room, Snow.BACK[room][0]])


func _name(id: String) -> String:
	if id == "snow_entry" and _display == "frostveil":
		return "Snow Castle"
	return LABELS.get(id, Game.LEVEL_NAMES.get(id, id.capitalize()))


func _coordinate(id: String) -> Vector2:
	return Vector2(_points[id]) * _diagram.size


func _draw_diagram() -> void:
	_diagram.draw_rect(Rect2(Vector2.ZERO, _diagram.size), Color("#171625"))
	for y in range(52, int(_diagram.size.y), 52):
		_diagram.draw_line(Vector2(0, y), Vector2(_diagram.size.x, y), Color("#242335"), 1.0)
	for road in _roads:
		if not _points.has(road[0]) or not _points.has(road[1]):
			continue
		var complete := _visited(road[0]) and _visited(road[1])
		var a := _coordinate(road[0])
		var b := _coordinate(road[1])
		if complete:
			_diagram.draw_line(a, b, Color("#ab9ab4"), 4.0, true)
		else:
			_diagram.draw_dashed_line(a, b, Color("#625c77"), 3.0, 11.0)
	for id in _points:
		var center := _coordinate(id)
		var here: bool = id == _current or (id == "snow_assembly" and _current == "snow_assault")
		here = here or (_display == "frostveil" and id == "snow_entry" and _current in SNOW_CASTLE and _current != "snow_gate")
		here = here or (_display == "frostveil" and id == "snow_castle_front" and _current in Campaign.CASTLE_ROOMS)
		var color := Color("#ffdc93") if here else (Color("#d9cedf") if _visited(id) else Color("#aaa0b6"))
		if _display == "castle" and (Snow.ROOMS.has(id) or id in Campaign.CASTLE_ROOMS) and id != "snow_gate":
			_draw_room(id, center, color, here)
		else:
			_diagram.draw_circle(center, 15.0, Color("#211a30"), true, -1.0, true)
			if here:
				_diagram.draw_colored_polygon(PackedVector2Array([center + Vector2.UP * 12, center + Vector2.RIGHT * 12,
					center + Vector2.DOWN * 12, center + Vector2.LEFT * 12]), color)
				_diagram.draw_arc(center, 20.0, 0.0, TAU, 24, color, 2.0, true)
			elif _visited(id):
				_diagram.draw_circle(center, 10.0, color, true, -1.0, true)
			else:
				_diagram.draw_arc(center, 10.0, 0.0, TAU, 24, color, 2.0, true)
		var label := _name(id)
		var label_size := T.sans_bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
		var label_at := center + Vector2(-label_size.x / 2.0, 48)
		_diagram.draw_string_outline(T.sans_bold, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 5, Color("#201b30"))
		_diagram.draw_string(T.sans_bold, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, color)


func _draw_room(id: String, center: Vector2, color: Color, here: bool) -> void:
	var polygon := PackedVector2Array()
	if not _outlines.has(id):
		var outline := PackedVector2Array()
		if Campaign.SITES.has(id):
			var packed: PackedScene = load(Game.LEVELS[id])
			var room := packed.instantiate() as Level
			var boundary := room.get_node("Walls/WalkableBoundary") as CollisionPolygon2D
			for vertex in boundary.polygon:
				outline.append((boundary.transform * vertex - room.bounds.position) / room.bounds.size)
			room.free()
		else:
			for vertex in Snow.ROOMS[id][3]:
				outline.append(Vector2(vertex[0], vertex[1]))
		_outlines[id] = outline
	for corner: Vector2 in _outlines[id]:
		polygon.append(center + (corner - Vector2(0.5, 0.5)) * Vector2(86, 50))
	_diagram.draw_colored_polygon(polygon, Color("#957052") if here else Color("#332840"))
	polygon.append(polygon[0])
	_diagram.draw_polyline(polygon, color, 2.0, true)
	if here and is_instance_valid(Game.player) and is_instance_valid(Game.level):
		var bounds: Rect2 = Game.level.bounds
		var relative: Vector2 = (Game.player.position - bounds.position) / bounds.size
		_diagram.draw_circle(center + (relative - Vector2(0.5, 0.5)) * Vector2(86, 50), 5, color)


func _visited(id: String) -> bool:
	return id == _current or bool(Game.flag("map_seen_" + id)) or bool(Game.flag("seen_" + id))
