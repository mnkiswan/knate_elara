extends "res://src/fx/arrival_rain.gd"

func run_home(lvl: Level) -> void:
	name = "EasternDownpour"
	z_index = 500
	fountain = Vector2(5895, 2070)
	ground = [Rect2(180, 1600, 6570, 190), Rect2(1090, 1760, 210, 750),
		Rect2(6340, 1770, 200, 740), Rect2(3900, 1285, 120, 300),
		Rect2(5080, 1300, 130, 290), Rect2(6300, 1290, 130, 300)]
	rain = 1.0
	Audio.start_downpour()
	Game.set_flag("storm_walk_forest_east")
	Heartwood.guide(lvl)
	if lvl.player.global_position.y > 1840:
		Game.set_objective(Vector2(1178, 1680), "Follow the path north")
		while is_inside_tree() and lvl.player.global_position.y > 1760:
			await get_tree().physics_frame
		if is_inside_tree():
			Heartwood.guide(lvl)
