@tool
extends RefCounted
## Read native room exits without loading every full-resolution level texture into the editor.
const GameState = preload("res://src/autoload/game.gd")
const Legacy = preload("res://src/levels/snow_layouts.gd")
const Campaign = preload("res://src/levels/snow_campaign_layout.gd")
const Snow = preload("res://src/levels/snow_realm.gd")

var exit_points := {}
var arrivals := {}
var rooms := {}
var starts := {}
var exits := {}
var story := {}

func scan() -> void:
	exit_points.clear()
	arrivals.clear()
	rooms.clear()
	starts.clear()
	exits.clear()
	story.clear()
	for id: String in GameState.LEVELS:
		var path: String = GameState.LEVELS[id]
		if not FileAccess.file_exists(path):
			continue
		rooms[id] = path
		exit_points[id] = {}
		arrivals[id] = {}
		starts[id] = ["start"]
		exits[id] = {}
		story[id] = {}
		if Legacy.ROOMS.has(id):
			_legacy(id)
		else:
			_scene_ports(id, path)
	story.village["South after abduction"] = ["path","start"]
	var ids := Campaign.SITES.keys()
	for i in ids.size():
		var id: String = ids[i]
		if i > 0 and id != "snow_assault":
			exits[id]["back"] = [ids[i-1], "return"]
		if i < ids.size()-1:
			exits[id]["forward"] = [ids[i+1], "start"]
	exits.snow_castle_front.service_way = ["snow_service", "start"]
	exits.snow_assault.departure = ["snow_ending", "start"]
	for pair in [["prologue","clearing"], ["castle_front","prison"], ["throne","ending"], ["ending","snow_valley"]]:
		story[pair[0]]["Chapter transition"] = [pair[1], "start"]
	for date in preload("res://src/levels/life.gd").OUTINGS:
		var day: Dictionary = preload("res://src/levels/life.gd").OUTINGS[date]
		story.home["Day %d outing" % date] = [day.level,"start"]
		story[day.level]["Return home"] = ["home","start"]

func _scene_ports(id: String, path: String) -> void:
	var entrance := RegEx.new()
	entrance.compile('^\\[node name="([^"]+)"[^\\n]*parent="(Markers|Exits|LayoutPoints)"')
	var scene_text := FileAccess.get_file_as_string(path)
	var bounds = str_to_var(_property(scene_text,"bounds","Rect2(0,0,4096,4096)"))
	for section in scene_text.split("\n["):
		var block := "[" + section.trim_prefix("[")
		var hit := entrance.search(block)
		if not hit:
			continue
		var key := hit.get_string(1)
		var pos = str_to_var(_property(block,"position","Vector2(0,0)"))
		if hit.get_string(2) == "LayoutPoints":
			var travel_keys := {"BackExit":"back","ForwardExit":"forward","ServiceWay":"service_way"}
			if Campaign.SITES.has(id) and travel_keys.has(key) and bounds is Rect2 and bounds.has_area() and pos is Vector2:
				var door_key: String = travel_keys[key]
				if id == "snow_assault" and key == "ForwardExit":
					door_key = "departure"
				exit_points[id][door_key] = (pos-bounds.position)/bounds.size
			continue
		if bounds is Rect2 and bounds.has_area() and pos is Vector2:
			var points: Dictionary = arrivals[id] if hit.get_string(2) == "Markers" else exit_points[id]
			points[key] = ((pos-bounds.position)/bounds.size).clamp(Vector2.ZERO,Vector2.ONE)
		if hit.get_string(2) == "Markers":
			if key not in starts[id]:
				starts[id].append(key)
		else:
			var target := _property(block, "target_level", "")
			if target != "":
				exits[id][key] = [target, _property(block,"target_spawn","start")]

func _property(block: String, key: String, fallback: String) -> String:
	for line in block.split("\n"):
		if line.begins_with(key + " = "):
			return line.get_slice(" = ", 1).strip_edges().trim_prefix('"').trim_suffix('"')
	return fallback

func _legacy(id: String) -> void:
	if Snow.ROUTE.has(id):
		exits[id]["forward"] = [Snow.ROUTE[id][0], "start"]
		starts[id].append("east")
	if Legacy.BACK.has(id):
		var back: Array = Legacy.BACK[id]
		exits[id]["back"] = [back[0],back[2]]
	var side: Dictionary = {
		"snow_entry":["barracks","chapel"], "snow_first":["dining","kitchen"],
		"snow_main":["library","storage","boss"], "snow_library":["lab"]
	}
	for door in side.get(id, []):
		exits[id][door] = ["snow_"+door, "start"]
		starts[id].append(door)
	if id == "snow_hamlet":
		starts[id].append("return")
		exits[id]["departure"] = ["snow_ending","start"]
	if id == "snow_boss":
		exits[id]["return"] = ["snow_hamlet","return"]
