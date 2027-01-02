extends Level

func _ready() -> void:
	# Only F6 without a running campaign. Real arrivals keep the saved rows.
	if OS.has_feature("editor") and Game.current_level_id.is_empty() and Game.flags.is_empty():
		Game.room_preview = true
		Game.current_level_id = "forest_farm"
		for key in ["knate_joined","met_elder","tour_started","tour_home","clearing_intro","has_sword","linear_forest"]:
			Game.set_flag(key)
		Life.start_calendar()
		Game.set_flag("morning_2")
		Life._roam_goal()
	await super._ready()
