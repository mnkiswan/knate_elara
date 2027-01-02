extends "res://tests/heartwood_test.gd"

func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	await _frames(2)
	Game.room_preview = true
	Audio.play_music("heartwood")
	Audio.sfx("ui_confirm")
	Game.set_flag("linear_forest")

	Game.set_flag("clearing_intro")

	# Simulate an older checkpoint with unfinished dinner chores.
	for id in ["fish", "berries", "first_night"]:
		Quests.start(id, id, "", 3, false)
	for room in Heartwood.ARRIVAL_ROUTE:
		await _goto(room)
		if room == "clearing":
			_check(not Game.level.world.get_node("Snake0").visible, "snakes wait until the introduction ends")
			for prop in [Game.level.book, Game.level.sword]:
				await _interact(prop)
			await _interact(Game.level.knate)
			_check(Game.flag("knate_joined") and not Game.level.world.get_node("Snake0").visible, "distant vipers stay under cover after the conversation")
		await _frames(24)
		var elder: Node = Game.level.get_meta("poi_met_elder") if room == "forest_crossroads" else null
		for actor in Game.level.world.get_children():
			if actor is NPC or actor is Resident:
				_check(actor == elder, room + " only Willowbark can be present")
		_check(not get_tree().has_group("residents"), room + " has no bystanders")
		var birds := get_tree().get_nodes_in_group("critters").filter(func(c): return c.kind in ["bird", "duck", "chicken"])
		_check(birds.is_empty(), room + " has no birds")
		_check(not get_tree().get_nodes_in_group("critters").any(func(c): return c.kind in Critter.FLYERS), room + " has no insects")
		Audio.sfx("ui_confirm")
		Audio.sfx_at("dash", Vector2.ZERO)
		Audio.play_music("heartwood")
		UI.toggle_satchel()
		UI.toggle_story_map()
		_check(not Audio._music_a.playing and not Audio._music_b.playing and Audio._current_amb == "arrival_gale", room + " storm without music")
		_check(UI._hud_layer.visible and not UI.hud._corner.visible and not UI.hud._quest_panel.visible and not UI.menu_open(), room + " minimal HUD")
		_check(Game.objective != null and Game.objective_text != "", room + " directions")
		if room == "falls":
			var snakes := get_tree().get_nodes_in_group("enemies")
			_check(snakes.size() == 4 and snakes.all(func(s): return s.display_name == "Thicket Viper" and s.max_hp == 3), "only basic snakes before the maze")
			_check(snakes.all(func(s): return not s.visible and not s.hurtbox.monitorable), "distant bushes hide vipers and their hitboxes")
			var start: Vector2 = Game.player.position
			var observer: Snake = Game.level.world.get_node("Snake3")
			var companion: Actor = Game.level.buddy
			var initial_buddy := companion.global_position
			companion.scripted = true
			Game.player.position = observer.home - Vector2(130,0)
			companion.global_position = observer.home + Vector2(260,0)
			await _frames(85)
			_check(observer._watching == Game.player and observer._spine._look.x < -0.8, "head follows the closer leader")
			Game.player.position = observer.home - Vector2(245,0)
			companion.global_position = observer.home + Vector2(85,0)
			await _frames(52)
			_check(observer._watching == companion and observer._spine._look.x > 0.8, "head turns after the passing companion")
			_check(observer.peaceful and observer.target == null and observer.global_position.distance_to(observer.home) < 2.0, "watching both heroes does not provoke or move the viper")
			companion.global_position = initial_buddy
			companion.scripted = false
			Game.player.position = start
			await _frames(55)
			for snake: Snake in snakes:
				var den := snake.global_position
				Game.player.position = snake.home + Vector2.LEFT * 100
				await _frames(20)
				_check(snake.global_position.distance_to(den) > 15 and snake.sprite.animation.begins_with("run") and snake.modulate.a == 1.0, "%s slithers out fully opaque" % snake.name)
				await _frames(28)
				_check(snake.global_position.distance_to(snake.home) < 2, "%s reaches the path" % snake.name)
				_check(snake.visible and snake.peaceful and snake.hurtbox.monitorable and snake.modulate.a == 1.0, "%s emerges beside the path without attacking" % snake.name)
				var spine := snake._spine
				var before := spine._strokes[0].points
				var tip := before[-1] + snake.global_position
				Game.player.position = start
				await _frames(3)
				var turned := spine._strokes[0].points
				_check(spine.visible and (turned[-1]+snake.global_position).distance_to(tip) < 40.0 and turned.size() > 10, "%s tail follows without mirroring on reversal" % snake.name)
				await _frames(20)
				_check(snake.visible and snake.sprite.animation.begins_with("run") and snake.global_position.distance_to(den) < den.distance_to(snake.home) * 0.8 and snake.modulate.a == 1.0, "%s crawls back under leaves" % snake.name)
				var halfway := snake.global_position
				Game.player.position = snake.home + Vector2.LEFT * 100
				await _frames(4)
				_check(snake.global_position.distance_to(halfway) < 25 and snake.global_position.distance_to(den) > halfway.distance_to(den), "%s turns around mid-retreat" % snake.name)
				Game.player.position = start
				await _frames(54)
				_check(not snake.visible and snake.global_position.distance_to(den) < 2, "%s disappears only at the bush" % snake.name)
			_check(snakes.all(func(s): return not s.visible and not s.hurtbox.monitorable), "passed vipers return to cover")
			var water := Game.level.get_node("LivingWater")
			_check(water.get_node("Cascade").playing and water.get_node("Cascade").stream.loop, "waterfall runs at the cascade")
			_check(not water._banks.is_empty() and water.has_node("BankFrog") and water.has_node("LowerStream") and water.has_node("BridgeWest") and water.has_node("BridgeEast") and water.has_node("PlungePool"), "bank sounds available")
			var wind := Game.level.get_node("ArrivalWind")
			Audio._next_gust = 0.0
			await _frames(155)
			_check(Audio.gust_strength > 0.8 and not wind.surfaces.is_empty() and wind.surfaces.all(func(m): return m.get_shader_parameter("surge") > 0.8), "gust reaches the forest shaders")
			for hero: Actor in [Game.level.player, Game.level.buddy]:
				var pose: Vector4 = hero.mat.get_shader_parameter("wind_pose")
				_check(pose.x == -1.0 and hero.sprite.animation.contains("_gust_"), hero.display_name + " reacts to the gust")
				_check(hero.stride_scale(Vector2.LEFT) < hero.stride_scale(Vector2.RIGHT) and hero.stride_scale(Vector2.ZERO) == 1.0, hero.display_name + " braces against headwind only when walking")
				for direction in ["up", "right", "down", "left"]:
					hero.dir_name = direction
					_check(hero.play_anim("run") == "run_gust_"+direction and hero.sprite.sprite_frames.get_frame_count(hero.sprite.animation) == 4, hero.display_name + " gust walk " + direction)
					_check(hero.play_anim("idle") == "idle_gust_"+direction and hero.sprite.sprite_frames.get_frame_count(hero.sprite.animation) == 4 and hero.sprite.sprite_frames.get_animation_loop(hero.sprite.animation), hero.display_name + " gust idle " + direction)
				hero.update_wind_guard(0.0, 0.24)
				_check(hero.play_anim("idle") == "idle_raise_left" and hero.sprite.frame == 2, hero.display_name + " lowers hand gradually")
				hero.dir_name = "right"
				_check(hero.play_anim("run") == "run_raise_right" and hero.sprite.frame == 2, hero.display_name + " turns and steps without restarting gesture")
				hero.update_wind_guard(1.0, 0.1)
				_check(hero.play_anim("run") == "run_raise_right" and hero.sprite.frame == 3, hero.display_name + " reverses gesture during another gust")
				hero.update_wind_guard(0.0, 0.8)
				hero.dir_name = "left"
				hero.wind_load = 0.0
				_check(hero.play_anim("idle") == "idle_left", hero.display_name + " relaxes in a lull")
			for cue in ["blip", "step_grass_0", "swing"]:
				Audio.sfx(cue)
				_check(Audio._pool.any(func(p): return p.playing and p.stream.resource_path.contains(cue) and p.volume_db < 0), cue + " audible and softened")
			_check(not Quests.is_active("fish") and not Quests.is_active("berries"), "no chores")
		if room == "maze":
			var sightings: Array = []
			var route: Dictionary = Game.level._next_lane
			var cell := Vector2i(0, 14)
			for hop in route.size():
				if Game.level.SIGHTINGS.has(cell):
					sightings.append(Game.level.SIGHTINGS[cell][0])
				if not route.has(cell) or route[cell] == cell:
					break
				cell = route[cell]
			_check(sightings == ["basic", "speed", "ambush", "tank", "spitter"], "all five snakes are on the guided walk")
			_check(cell == Vector2i(14, 0), "maze guide connects entrance to northeast exit")
			Audio._next_gust = 0.0
			await _frames(155)
			var leaves := Game.level.get_node("CherryLeaves") as AudioStreamPlayer
			_check(leaves.playing and leaves.stream.loop and leaves.bus == "Ambience", "hedge breeze loops on ambience bus")
			var gust_db := leaves.volume_db
			var loose := get_tree().get_nodes_in_group("windblown_leaves")
			_check(not get_tree().has_group("enemies") and loose.size() in [1,2,3], "gust sheds leaves without snakes")
			_check(not loose.is_empty() and loose.all(func(b): return b.get_parent().material.get_shader_parameter("hedge") and b.count in [2,3]), "small bursts from bending cherry crowns")
			await _frames(115)
			_check(gust_db > leaves.volume_db + 3.0 and gust_db <= -7.9 and gust_db > -35, "hedge rustle swells and settles with wind")
			_check(not get_tree().has_group("windblown_leaves"), "gust settles without continuous shedding")
			# Keep the cinematic active while testing all five distant lanes at once.
			await Director.begin(false)
			for lane in Game.level.SIGHTINGS:
				var key := "maze_sighting_" + str(Game.level.SIGHTINGS[lane][0])
				Game.set_flag(key)
				Game.level._check_sighting(lane)
				Game.set_flag(key, false)
			_check(Audio._pool_2d.any(func(p): return p.playing and p.stream.resource_path.contains("rustle")), "Day 1 hedge rustle plays during storm")
			var vipers := get_tree().get_nodes_in_group("enemies")
			_check(vipers.size() == 5 and vipers.all(func(s): return s._cover.is_in_group("orchard_hedges")), "all five Day 1 sightings use existing cherry hedges")
			await _frames(24)
			var bursts := get_tree().get_nodes_in_group("hedge_leaves").filter(func(b): return not b.is_in_group("windblown_leaves"))
			_check(bursts.size() == 5 and bursts.all(func(b): return b.position.x > b.origin.x + 15), "storm carries all five bursts downwind")
			await _frames(100)
			_check(bursts.all(func(b): return not is_instance_valid(b)), "spent leaves are removed")
			await Director.end()
		if room == "forest_bank":
			_check(not Game.flag("tour_flowers") and not Game.flag("tour_offering"), "no flowers or offerings required")
		if room == "forest_crossroads":
			_check(not Life.allow_passage(room,"",["forest_east",""]), "must meet Willowbark")
			await _interact(Game.level.get_meta("poi_met_elder"))
		var next := Heartwood.ARRIVAL_ROUTE.find(room)+1
		if next < Heartwood.ARRIVAL_ROUTE.size():
			var dest: String=Heartwood.ARRIVAL_ROUTE[next]
			var doors := Heartwood._exits_to(Game.level,dest)
			_check(not doors.is_empty() and doors[0].enabled and Life.allow_passage(room,"",[dest,""]) and (doors[0].required_flag=="" or Game.flag(doors[0].required_flag)),room+" to "+dest)
	_check(Game.flag("tour_home") and not Game.flag("tour_market"),"home without market")
	Life.start_calendar()
	await _goto("falls")
	_check(not Audio.nature_only and Audio.gust_strength == 0.0 and not Audio._wind_surge.playing and not Audio._roll.playing and UI._hud_layer.visible and Audio._current_amb=="brook_amb","morning resets weather and HUD")
	_check(Game.level.player.stride_scale(Vector2.LEFT) == 1.0, "normal stride after the storm")
	_check(not Quests.is_active("fish"), "no stale first dinner task after sleep")
	await _goto("maze")
	_check(not Quests.is_active("berries") and Game.level.get_node("Exits/East").enabled, "maze remains open on later visits")
	var patrol := get_tree().get_nodes_in_group("enemies")
	_check(patrol.size() == 5, "all five maze snakes have cover")
	var entrance: Vector2 = Game.player.position
	for snake: Snake in patrol:
		_check(snake._cover.is_in_group("orchard_hedges") and snake._cover.global_position.distance_to(snake.home) == 200.0, snake.display_name + " uses an adjacent cherry hedge")
		var hedge_transform := snake._cover.global_transform
		var bush := snake.global_position
		Game.player.position = snake.home
		await _frames(5)
		_check(not snake.visible and absf(snake._cover.offset.x) > 0.1, "cherries shake before emergence")
		await _frames(24)
		_check(snake.visible and snake.sprite.visible and snake.sprite.animation.begins_with("run") and snake.global_position.distance_to(bush) > 10, snake.display_name + " emerges from a maze bush")
		await _frames(32)
		_check(snake.global_position.distance_to(snake.home) < 2, snake.display_name + " reaches the lane")
		var idle_spine := snake._spine
		var tip := idle_spine._strokes[0].points[-1]
		var flicked := false
		var breathed := false
		for frame in 90:
			await _frames(1)
			flicked = flicked or idle_spine._tongue.is_visible_in_tree()
			breathed = breathed or tip.distance_to(idle_spine._strokes[0].points[-1]) > 1.0
		_check(flicked and not idle_spine._tongue.visible, snake.display_name + " flicks and retracts its tongue")
		_check(breathed and snake.peaceful and snake.global_position.distance_to(snake.home) < 2.0, snake.display_name + " moves its tail in place without attacking")
		Game.player.position = entrance
		await _frames(32)
		_check(snake.visible and absf(snake._cover.offset.x) > 0.1, "cherries shake on retreat")
		_check(get_tree().get_nodes_in_group("hedge_leaves").any(func(b): return b.get_parent() == snake._cover), "retreat scatters fresh leaves")
		await _frames(23)
		_check(is_zero_approx(snake._cover.offset.x) and snake._cover.global_transform == hedge_transform, "cherry hedge stays anchored")
		_check(not snake.visible and snake.global_position.distance_to(bush) < 2, snake.display_name + " returns to the same bush")
	await _goto("forest_bridge")
	_check(get_tree().has_group("residents"), "residents return after sleep")
	_check(get_tree().get_nodes_in_group("critters").any(func(c): return c.kind == "bird"), "birds return after sleep")
	print("STORM TEST failures ", fails)
	get_tree().quit(int(fails>0))
