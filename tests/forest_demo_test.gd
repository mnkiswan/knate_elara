extends "res://tests/heartwood_test.gd"

var room := ""
var count := 0
var fought := false

func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateStoryTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name",profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	ProjectSettings.set_setting("application/forest_demo_test",true)
	Game._reset_progress()
	for key in ["tour_home","tour_started","tour_market","met_elder","knate_joined","has_sword","falls_intro","maze_intro","clearing_intro"]:
		Game.set_flag(key)
	Game.set_flag("first_bed","the bench")
	Life.start_calendar()
	Game.goto_level("home","start",0.05)
	for tick in 4200:
		await _frames(10)
		if Game.transitioning: continue
		var here := "%s/%d/%s" % [Game.current_level_id, Life.day(), Life.step()]
		if room != here:
			room = here
			printerr("Entered ", room)
			count = 0
		count += 1
		if count > 700: break
		if Game.current_level_id == "ending":
			await _frames(400)
			_check(get_tree().current_scene.has_method("_roll") and str(Game.flag("festival_fruit","")) != "","epilogue and festival choice loaded")
			_check(Game.flag("episode1_complete") and Game.latest_save().level == "ending","demo checkpoint lands on epilogue")
			break
		if not Game.level or Director.busy: continue
		var lvl: Level = Game.level
		Game.player.iframes = 3
		if Life.day()==52 and Life.pending() and lvl.level_id!="kitchen":
			Game.goto_level("living_room" if lvl.level_id=="home" else "kitchen","start",0.05)
			continue
		if Life.free_time() and Life.day() < 52:
			_check(lvl.buddy != null and Jobs.available(),"Shared day %d" % Life.day())
			if lvl.level_id == "living_room":
				await lvl.sleep()
			else:
				Game.goto_level("living_room","start",0.05)
			continue
		for group in ["day_activity","outing_departure","final_dinner","rescue_departure"]:
			var it = get_tree().get_first_node_in_group(group)
			if it and it.enabled:
				Game.player.global_position = it.global_position + Vector2(0,40)
				it.interact(Game.player)
				break
		if Director.busy or Game.transitioning: continue
		match Game.current_level_id:
			"village":
				if Game.flag("abducted"):
					lvl.get_node("Exits/South")._on_body(Game.player)
				elif Quests.is_active("life_errands"):
					for id in Life.ERRANDS:
						if not Game.flag("errand_"+Life.ERRANDS[id]):
							lvl.world.get_node(id).interact.interact(Game.player)
							break
			"forest_lake":
				for it in get_tree().get_nodes_in_group("interactables"):
					if it.enabled and it.prompt.begins_with("Pick up "):
						it.interact(Game.player)
						break
				if not Game.transitioning:
					for it in get_tree().get_nodes_in_group("interactables"):
						if it.enabled and it.prompt == "Shake tree":
							it.interact(Game.player)
							break
			"falls":
				if Quests.is_active("life_fish"): Quests.progress("life_fish")
			"maze":
				if Quests.is_active("life_berries"):
					for bush in lvl.fruit:
						if bush.berries > 0 and bush._inter.enabled:
							bush._inter.interact(Game.player)
							break
			"clearing": Game.player.global_position = lvl.marker("knate_fall")
			"path": lvl.get_node("Exits/East")._on_body(Game.player)
			"grounds": Game.use_door("grounds","Courtyard","","")
			"castle_front": Game.player.global_position = lvl.marker("capture")
			"prison":
				if Game.flag("prison_escaped"):
					lvl.get_node("Exits/East")._on_body(Game.player)
				elif Game.flag("bars_broken") and not Game.flag("sword_recovered"):
					_check(Game.player.can_summon and Game.player.available_souls().has("dead_swordsman"),"swordsman joins Knate")
					Game.player.try_summon()
					_check(is_instance_valid(Game.player._summon),"summon appears in the dungeon")
					lvl._take_sword(Game.player)
			"vault":
				if Game.flag("vault_open"):
					lvl.get_node("Exits/North")._on_body(Game.player)
				elif Quests.is_active("pylons"):
					lvl._debug_solve()
			"throne":
				if lvl.boss and lvl.boss.active and not fought:
					fought = true
					lvl.boss.die()
		if Game.current_level_id in ["castle_front","prison","vault"]:
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not enemy.dead: enemy.die()
	for date in Life.EVENTS:
		_check(Game.flag("story_day_%d" % date), "completed %d" % date)
	_check(Game.current_level_id == "ending" and fought, "Draegon to demo ending")
	printerr("Forest demo failures ",fails)
	get_tree().quit(int(fails>0))

func _physics_process(delta: float) -> void:
	if UI.dialogue._choice_mode and (Game.current_level_id == "living_room" and Life.free_time() or Life.day() in [7,20,52]):
		if Engine.get_physics_frames()%8 == 0:
			UI.dialogue.choice_made.emit(1 if Life.day()==52 else 0)
		return
	super._physics_process(delta)
