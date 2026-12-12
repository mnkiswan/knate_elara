extends Node
## Dev tool: screenshots of the HUD (with quests) and the map.
##   xvfb-run godot --path . res://tests/tools/hud_shot.tscn -- level=village out=/tmp/shots

var out := "/tmp"
var level := "village"
var spawn := "start"


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("level="):
			level = a.substr(6)
		if a.begins_with("spawn="):
			spawn = a.substr(6)
	var profile := "KnateHudShot" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro", "tour_started", "tour_flowers",
			"met_thorn", "tour_offering", "met_elder", "tour_market", "grimoire_awakened"]:
		Game.set_flag(f)
	for f in ["clearing", "falls", "maze", "forest_bridge", "forest_farm", "forest_lake", "forest_crossroads", "village", "home"]:
		Game.set_flag("map_seen_" + f)
	Game.current_level_id = ""
	Game.goto_level(level, spawn, 0.01)
	await _frames(30)
	while Game.transitioning or Game.level == null:
		await get_tree().process_frame
	await _frames(30)
	Director.busy = false
	Quests.start("find_elder", "Find the Elder", "Elder Willowbark waits under his tree at the Crossroads.", 0, false)
	Jobs.take("gig_firewood")
	Game.add_item("firewood", 1)
	Jobs.take("fav_rice_seed")
	Quests.start("snake_nests", "Clear the snake nests", "Restless nests near the farm.", 3, false)
	Quests.progress("snake_nests")
	await _frames(40)
	await _shot("hud")
	UI.toggle_story_map()
	await _frames(20)
	await _shot("map")
	for f in ["path", "castle_front", "grounds", "prison", "snow_valley", "snow_mountain", "snow_colony", "snow_castle_front", "snow_service"]:
		Game.set_flag("map_seen_" + f)
	for region in ["thornhold", "frostveil", "ice_castle"]:
		UI._story_map._show_map(region)
		await _frames(5)
		await _shot("map_" + region)
	UI.toggle_story_map()
	UI.touch.show()
	Settings.show_touch_controls = true
	UI.hud.refresh_hints()
	await _frames(10)
	await _shot("hud_touch")
	get_tree().quit()
