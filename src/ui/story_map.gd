extends Control
## The painted world map. Each region is stitched from the levels' own
## paintings (tools/story/world_map.py): places you have been show in full
## colour, places still to explore show as an ink sketch on parchment.
## Knate's (or Elara's) head marks exactly where you stand, and a "!" marks
## places where a quest or job is waiting.

const T = preload("res://src/ui/theme_builder.gd")
const Data = preload("res://src/ui/world_map_data.gd")
const Campaign = preload("res://src/levels/snow_campaign_layout.gd")
const MAP_DIR := "res://assets/ui/map/"
## Dark ink and parchment, from the game's own UI frame (assets/ui/dialogue_box.png).
const INK := Color("#5c2c30")
const INK_SOFT := Color(0.36, 0.17, 0.19, 0.8)
const TABS := [["heartwood", "Heartwood"], ["thornhold", "Thornhold"], ["frostveil", "Frostveil"], ["ice_castle", "Ice Castle"]]
const TITLES := {"heartwood": "The Heartwood", "thornhold": "Castle Thornhold",
	"frostveil": "Frostveil Peaks", "ice_castle": "The Ice Queen's Castle"}
## Who you bring a job to -> where they live.
const PLACES := {"hazel": "village", "fern": "village", "poppy": "village", "wynne": "village",
	"yarrow": "village", "gill": "village", "fenwick": "village", "tansy": "village", "pip": "village",
	"hollis": "forest_farm", "wren": "forest_farm", "basil": "forest_bridge", "bramble": "forest_bridge",
	"thorn": "forest_south", "willowbark": "forest_crossroads", "elara": "home"}
## Shorter names so labels fit their picture.
const SHORT := {"forest_crossroads": "Crossroads", "village": "Willowmere", "home": "Elara's Glade",
	"clearing": "The Clearing", "falls": "The Falls", "forest_bank": "Riverbank", "forest_bend": "Market Road",
	"forest_east": "Eastern Road", "forest_south": "Sandy Approach", "forest_lake": "Lakeside", "forest_bridge": "River Bridge"}

signal closed

var _current := ""
var _display := ""
var _points := {}        # level id -> Rect2 in picture pixels (for tests and pins)
var _roads: Array = []   # pairs of level ids joined by a drawn trail
var _canvas: Control
var _title: Label
var _where: Label
var _painted: Texture2D
var _sketch: Texture2D
var _plank: Texture2D
var _pin: Texture2D
var _head: Texture2D
var _t := 0.0
var _tab_buttons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = T.get_theme()
	_current = "home" if Game.current_level_id in ["living_room", "kitchen"] else Game.current_level_id
	if _current == "thorn_home":
		_current = "forest_south"
	_plank = load(MAP_DIR + "plank.png")
	_pin = load("res://assets/ui/btn_pause.png")
	if is_instance_valid(Game.player):
		_head = Game.player.get("portrait_head")
	if _head == null:
		_head = load("res://assets/ui/head_knate.png")
	var scrim := ColorRect.new()
	scrim.color = Color(0.06, 0.03, 0.08, 0.82)
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scrim)
	var page := NinePatchRect.new()
	page.texture = load(MAP_DIR + "parchment.png")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		page.set_patch_margin(side, 34)
	page.set_anchors_preset(PRESET_FULL_RECT)
	page.offset_left = 70
	page.offset_top = 36
	page.offset_right = -70
	page.offset_bottom = -36
	add_child(page)
	var layout := VBoxContainer.new()
	layout.set_anchors_preset(PRESET_FULL_RECT)
	layout.offset_left = 46
	layout.offset_top = 30
	layout.offset_right = -46
	layout.offset_bottom = -28
	layout.add_theme_constant_override("separation", 8)
	page.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	layout.add_child(header)
	_title = T.label("", 44, INK, T.serif)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(_title)
	for tab in TABS:
		if Game.forest_demo() and tab[0] in ["frostveil","ice_castle"]:
			continue
		var b := Menus.button(tab[1], _show_map.bind(tab[0]))
		b.custom_minimum_size.x = 150
		_tab_buttons[tab[0]] = b
		header.add_child(b)
	var exit := Menus.button("Close", func() -> void: closed.emit())
	exit.custom_minimum_size.x = 128
	header.add_child(exit)
	_where = T.label("", 24, INK, T.sans_bold)
	layout.add_child(_where)
	_canvas = Control.new()
	_canvas.size_flags_vertical = SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_map)
	_canvas.resized.connect(_canvas.queue_redraw)
	layout.add_child(_canvas)
	layout.add_child(_legend())
	_show_map(region_of(_current))
	exit.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()


## Which painted region holds a level (the Heartwood for anything else).
static func region_of(id: String) -> String:
	for r in Data.REGIONS:
		if Data.REGIONS[r].tiles.has(id):
			return r
	if id.begins_with("snow_") or id == "snow_ending":
		return "frostveil"
	return "heartwood"


func _show_map(region: String) -> void:
	_display = region
	_painted = load(MAP_DIR + region + ".webp")
	_sketch = load(MAP_DIR + region + "_sketch.webp")
	_points.clear()
	var tiles: Dictionary = Data.REGIONS[region].tiles
	for id in tiles:
		var t: Array = tiles[id]
		_points[id] = Rect2(t[0], t[1], t[2], t[3])
	_roads.clear()
	if region == "frostveil" or region == "ice_castle":
		var route := Campaign.SITES.keys()
		for i in range(1, route.size()):
			if _points.has(route[i - 1]) and _points.has(route[i]):
				_roads.append([route[i - 1], route[i]])
	_title.text = TITLES[region]
	for r in _tab_buttons:
		(_tab_buttons[r] as Button).modulate = Color.WHITE if r == region else Color(1, 1, 1, 0.7)
	var location: String = SHORT.get(_current, Game.LEVEL_NAMES.get(_current, _current.capitalize()))
	var text := "You are here: " + location
	if Life.ongoing() and not _current.begins_with("snow_"):
		text += "   ·   " + ("Day %d" % Life.day())
	if not _points.has(_current):
		text += "   ·   (this place is not on this page)" if region_of(_current) != region or _current in ["prologue", "ending"] else ""
	_where.text = text
	_canvas.queue_redraw()


func _visited(id: String) -> bool:
	return id == _current or bool(Game.flag("map_seen_" + id)) or bool(Game.flag("seen_" + id))


## Places with something waiting: the next tour stop and whoever a job is for.
func _quest_places() -> Dictionary:
	var out := {}
	if Quests.is_active("tour"):
		var stop: Dictionary = Heartwood.next_stop()
		if not stop.is_empty():
			out[stop.level] = true
	for id in Quests.active():
		if Jobs.DB.has(id):
			var j: Dictionary = Jobs.DB[id]
			var who := str(j.get("to", ""))
			if who == "":
				who = str(j.get("from", ""))
			if PLACES.has(who):
				out[PLACES[who]] = true
	return out


# ------------------------------------------------------------------ drawing
func _fit() -> Array:
	var size: Array = Data.REGIONS[_display].size
	var pic := Vector2(size[0], size[1])
	var k := minf(_canvas.size.x / pic.x, _canvas.size.y / pic.y)
	var off := (_canvas.size - pic * k) / 2.0
	return [k, off]


func _draw_map() -> void:
	if _sketch == null:
		return
	var f := _fit()
	var k: float = f[0]
	var off: Vector2 = f[1]
	var size: Array = Data.REGIONS[_display].size
	var pic := Rect2(off, Vector2(size[0], size[1]) * k)
	_canvas.draw_texture_rect(_sketch, pic, false)
	# Trails between places that aren't drawn side by side.
	for road in _roads:
		var a: Rect2 = _points[road[0]]
		var b: Rect2 = _points[road[1]]
		var pa := _edge(a, b.get_center())
		var pb := _edge(b, a.get_center())
		var col := INK if _visited(road[0]) and _visited(road[1]) else INK_SOFT
		_canvas.draw_dashed_line(off + pa * k, off + pb * k, col, 4.0, 12.0, true, true)
	# Places you have been, in full colour.
	for id in _points:
		if _visited(id):
			var r: Rect2 = (_points[id] as Rect2).grow(3)
			_canvas.draw_texture_rect_region(_painted, Rect2(off + r.position * k, r.size * k), r)
	var pins := _quest_places()
	var font := T.serif
	for id in _points:
		var r: Rect2 = _points[id]
		var c := off + r.get_center() * k
		var label: String = SHORT.get(id, Game.LEVEL_NAMES.get(id, id.capitalize()))
		var seen := _visited(id)
		# Largest size (up to 24) that fits the picture's width.
		var fs := 24
		var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		while fs > 14 and ts.x + 36 > r.size.x * k * 1.1:
			fs -= 1
			ts = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var at := Vector2(c.x - ts.x / 2.0, off.y + r.end.y * k - 14)
		if seen:
			var plank := Rect2(at - Vector2(16, ts.y * 0.95), Vector2(ts.x + 32, ts.y * 1.3))
			_canvas.draw_texture_rect(_plank, plank, false)
			_canvas.draw_string(font, at - Vector2(0, ts.y * 0.18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		else:
			_canvas.draw_string_outline(font, at - Vector2(0, ts.y * 0.18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.95, 0.85, 0.7, 0.95))
			_canvas.draw_string(font, at - Vector2(0, ts.y * 0.18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK_SOFT)
		if pins.has(id):
			var bob := sin(_t * 3.0 + r.position.x) * 4.0
			var p := Rect2(off + Vector2(r.end.x, r.position.y) * k + Vector2(-30, -16 + bob), Vector2(44, 44))
			_canvas.draw_texture_rect(_pin, p, false)
	_draw_you(k, off)


## Where you stand: your portrait, pinned at your spot in the level.
func _draw_you(k: float, off: Vector2) -> void:
	if not _points.has(_current):
		return
	var r: Rect2 = _points[_current]
	var rel := Vector2(0.5, 0.5)
	if is_instance_valid(Game.player) and is_instance_valid(Game.level) and Game.level.get("bounds") is Rect2:
		var b: Rect2 = Game.level.bounds
		if b.has_area():
			rel = ((Game.player.global_position - b.position) / b.size).clamp(Vector2.ZERO, Vector2.ONE)
	var c := off + (r.position + r.size * rel) * k
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	_canvas.draw_circle(c, 30.0 + pulse * 10.0, Color(T.GOLD.r, T.GOLD.g, T.GOLD.b, 0.35 * (1.0 - pulse)))
	_canvas.draw_circle(c, 30.0, Color(0.12, 0.06, 0.18, 0.92))
	_canvas.draw_arc(c, 30.0, 0, TAU, 40, T.GOLD, 4.0, true)
	_canvas.draw_texture_rect(_head, Rect2(c - Vector2(25, 27), Vector2(50, 50)), false)


## Where the line from a place's centre towards `to` leaves its picture.
static func _edge(r: Rect2, to: Vector2) -> Vector2:
	var c := r.get_center()
	var d := to - c
	if d.length() < 0.01:
		return c
	var s := minf(r.size.x / 2.0 / maxf(absf(d.x), 0.001), r.size.y / 2.0 / maxf(absf(d.y), 0.001))
	return c + d * minf(s, 1.0)


func _legend() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var items := [[_swatch(Color("#5f9b4c")), "Places you've been"], [_swatch(Color("#e8c99a"), true), "Still to explore"],
		[_icon(_pin), "A quest or job waits here"], [_icon(_head), "You are here"]]
	for it in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(it[0])
		row.add_child(T.label(it[1], 21, INK, T.sans_bold))
		h.add_child(row)
	return h


func _swatch(color: Color, outline := false) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(34, 24)
	p.size_flags_vertical = SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", T.panel(color, INK if outline else Color(INK, 0.6), 4, 2, 0))
	return p


func _icon(tex: Texture2D) -> Control:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(32, 32)
	return t
