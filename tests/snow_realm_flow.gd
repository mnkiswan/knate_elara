extends Node
## godot --headless --fixed-fps 120 --path . res://tests/snow_realm_flow.tscn

const Layouts = preload("res://src/levels/snow_layouts.gd")
const Roster = preload("res://src/actors/snow_roster.gd")
const Campaign = preload("res://src/levels/snow_campaign_layout.gd")
const STEP := 57.0
const FOOT_RADIUS := 31.0
var _failures: Array[String] = []
var _test_root := ""
var _capture_dir := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Keep test writes away from both real episode save slots.
	_test_root = "KnateElaraEpisode2Test" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", _test_root)
	if not OS.get_user_data_dir().ends_with(_test_root):
		push_error("Cannot isolate the test save directory.")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	_capture_dir = OS.get_environment("KNATE_SNOW_CAPTURE_DIR")
	get_tree().current_scene = null
	Game.set_flag("snow_intro")
	Game.set_flag("snow_archer_bound")
	Game.set_flag("grimoire_awakened")
	Game.set_flag("snow_phase", 3)
	_check_roster()
	for id in Layouts.ROOMS:
		Game.goto_level(id, "start", 0.01)
		if not await _wait_for_level(id):
			_failures.append("Unable to load " + id)
			break
		_audit_layout(Game.level)
		if id == "snow_pass" or id == "snow_main":
			await _check_map_view("castle" if id == "snow_main" else "frostveil")
		if id == "snow_cabin":
			await _check_vitality()
		await _preview(Game.level)
		print("MAP ", id)
	await _check_story()
	await _check_redesigned_campaign()
	for frame in range(650):
		await get_tree().process_frame
	Director.reset()
	var level := get_tree().current_scene
	if level:
		level.queue_free()
	for node in Audio.get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer2D:
			node.stop()
			node.stream = null
	await get_tree().process_frame
	# Fixed-FPS simulation can outrun the real audio thread during shutdown.
	OS.delay_msec(75)
	await get_tree().process_frame
	for reason in _failures:
		printerr("FAIL: ", reason)
	print("Episode II: ", "PASS" if _failures.is_empty() else "FAIL")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _wait_for_level(id: String) -> bool:
	for frame in range(300):
		if Game.current_level_id == id and is_instance_valid(Game.level) and is_instance_valid(Game.player) and not Game.transitioning:
			await get_tree().physics_frame
			return true
		await get_tree().process_frame
	return false


func _check_redesigned_campaign() -> void:
	var previous_save := FileAccess.get_file_as_string(Game.SNOW_SAVE_PATH)
	Game.start_snow_realm()
	if not await _wait_for_level("snow_valley"):
		_expect(false, "New Episode II starts at Arrival Valley")
		return
	var locations := Campaign.SITES.keys()
	_expect(locations.size() == 19, "The redesigned route has nineteen playable scenes")
	_expect(Game.has_campaign_save() and Game.has_save(true, true), "The new route preserves the earlier Episode II checkpoint")
	for index in locations.size():
		var id: String = locations[index]
		if Game.current_level_id != id or not is_instance_valid(Game.level):
			_expect(false, "Campaign failed to reach " + id)
			return
		_audit_layout(Game.level)
		match id:
			"snow_valley":
				await _press("ribbon")
			"snow_mountain":
				await _check_watch_archer()
				_clear_encounter()
			"snow_colony", "snow_flats", "snow_defences":
				if id == "snow_flats":
					_expect(is_instance_valid(Game.level.get("_warmth")), "The Frozen Flats crossing is a blizzard with a warmth meter")
				_clear_encounter()
			"snow_longhouse":
				await _press_actor("Nessa")
				await _press_actor("Nessa’s Son")
				_expect(Game.flag("colonists_spared"), "Helping Nessa's son spares the colony")
			"snow_ruins":
				await _press("writ")
			"snow_rebel_gate":
				await _press_actor("Rebel Gatekeeper")
			"snow_rebel_town":
				await _press_actor("Icetusk")
				for attempt in range(40):
					if Game.flag("campaign_night_raid"):
						break
					_clear_encounter()
					await _advance_dialogue(60)
				_expect(Game.flag("campaign_night_raid"), "The night raid on the granary can be won")
			"snow_assembly":
				await _press_actor("Frostia")
			"snow_memorial":
				await _press("inscription")
			"snow_crypt":
				await _press("lantern")
				_expect(Game.level.get("_ritual_step") == 0, "Wrong seal cannot bypass the crypt")
				for seal in Campaign.PRISON_PUZZLE:
					await _press(seal)
				_expect(Game.flag("campaign_crypt_open"), "Following the memorial clue opens the crypt")
			"snow_last_post":
				await _press_actor("Captain Elsin")
				_expect(not Game.flag("snow_archer_bound"), "Elsin's soul must be earned in a duel, not given")
				_clear_encounter()
				await _advance_dialogue(400)
				_expect(Game.flag("snow_archer_bound"), "Defeating Elsin's spirit binds the Dead Archer")
				Game.player.try_summon()
				var archer: Actor = Game.player.get("_summon")
				_expect(is_instance_valid(archer) and archer.display_name == "Captain Elsin",
					"The released female captain can be summoned in combat")
				Game.player.set_facing(Vector2.RIGHT)
				await _press("elsin_post")
			"snow_castle_front":
				await _press("service_way")
				_expect(await _wait_for_level("snow_service"), "The covered stairs bypass the front patrol")
				print("CAMPAIGN ", id)
				continue
			"snow_service":
				var enemy_count: int = Game.level.enemies_alive()
				_expect(enemy_count == 1, "The covered approach avoids the second service guard")
				_clear_encounter()
				await _press("free_scout")
				await _press("runa")
				_expect(not Game.flag("snow_shield_bound"), "Runa's soul must be earned in a duel")
				_clear_encounter()
				await _advance_dialogue(400)
				_expect(Game.flag("snow_shield_bound"), "Defeating Runa binds the Dead Shieldmaiden")
				Game.player.try_summon()
				var guard: Actor = Game.player.get("_summon")
				_expect(is_instance_valid(guard) and guard.display_name == "Captain Runa",
					"The Dead Shieldmaiden can be summoned")
				_expect(guard.call("guards", Game.player) == (guard.global_position.distance_to(Game.player.global_position) < 230.0),
					"The shield guards Knate only when he stands close")
			"snow_basement":
				Game.player.set_facing(Vector2.RIGHT)
				await _press("pin")
				await _press("winch")
			"snow_supply_vault":
				_expect(not Game.level.get("_guides")["load_cart"].enabled, "The vault guard must be defeated to load supplies")
				_clear_encounter()
				await _press("load_cart")
				_expect(not is_instance_valid(get_tree().get_first_node_in_group("sled_run")),
					"The sled escape now starts in the throne room, not the vault")
				_expect(Game.item_count("frostveil_supplies") == 1, "The carts leave with supplies")
				_expect(Game.load_game(true) and await _wait_for_level(id), "A redesigned campaign checkpoint reloads")
				_expect(Game.level.get("_guides")["forward"].enabled,
					"The vault stair to the throne room opens after continuing")
			"snow_throne_room":
				await _check_throne_room()
			"snow_assault":
				await _check_assembly_battle()
		print("CAMPAIGN ", id)
		if index < locations.size() - 1:
			if Game.level.get("_guides")["forward"].enabled:
				_audit_layout(Game.level)
			await _travel("forward", locations[index + 1])
	_expect(Game.flag("campaign_queen_defeated") and Game.flag("episode2_complete"), "The square attack concludes the chapter")
	var departure: Interactable = Game.level.get("_guides").get("departure")
	if is_instance_valid(departure):
		departure.interact(Game.player)
		for frame in range(250):
			await get_tree().process_frame
			if Game.current_level_id == "snow_ending" and not Game.transitioning:
				break
	_expect(Game.current_level_id == "snow_ending", "The redesigned campaign reaches the Shattered Sea ending")
	_expect(FileAccess.get_file_as_string(Game.SNOW_SAVE_PATH) == previous_save,
		"The redesigned run does not overwrite the earlier Episode II checkpoint")


func _check_throne_room() -> void:
	_expect(not Game.level.get("_guides")["forward"].enabled, "The throne room exit waits for the confrontation")
	_expect(get_tree().get_nodes_in_group("enemies").is_empty(), "Isolde is a confrontation here, not a fight")
	Game.player.invulnerable = true
	await _press("approach")
	_expect(is_instance_valid(Game.level.get("_actors").get("Isolde")), "Isolde appears on the dais")
	_expect(not Game.level.get("_guides")["back"].enabled, "The frozen hall seals the way back")
	_expect(str(Game.flag("snow_summon")) == "dead_shieldmaiden", "The Grimoire opens at Runa's page")
	var bolts := 0
	for frame in range(700):
		await get_tree().process_frame
		for effect in Game.level.fx_layer.get_children():
			if effect is Projectile and effect.team == 1:
				bolts += 1
		if bolts > 0:
			break
	_expect(bolts > 0, "Isolde pins Knate down with frost volleys")
	_expect(not Game.flag("campaign_throne_isolde_fled"), "Isolde does not break until Runa's shield is out")
	Game.player.try_summon()
	var guard: Actor = Game.player.get("_summon")
	_expect(is_instance_valid(guard) and guard.display_name == "Captain Runa", "Runa answers the summon in the throne room")
	for frame in range(1500):
		await get_tree().process_frame
		if UI.dialogue.get("_waiting"):
			UI.dialogue.advanced.emit()
		if Game.flag("campaign_throne_isolde_fled") and not Director.busy:
			break
	_expect(Game.flag("campaign_throne_isolde_fled"), "Seeing Runa's shield breaks Isolde's nerve")
	_expect(not is_instance_valid(Game.level.get("_actors").get("Isolde")), "Isolde leaves the hall")
	Game.player.invulnerable = false
	Game.level.get("_guides")["chute"].interact(Game.player)
	var sled: Node
	for frame in range(60):
		await get_tree().process_frame
		sled = get_tree().get_first_node_in_group("sled_run")
		if is_instance_valid(sled):
			break
	_expect(is_instance_valid(sled), "The ice chute starts the avalanche sled escape")
	if is_instance_valid(sled):
		sled.call("win")
	for frame in range(420):
		await get_tree().process_frame
	_expect(Game.flag("campaign_sled_escape"), "Finishing the sled run returns to the throne room")
	_expect(Game.load_game(true) and await _wait_for_level("snow_throne_room"), "The throne-room checkpoint reloads")
	_expect(Game.level.get("_guides")["forward"].enabled, "The road to Assembly Square opens after the escape")


func _check_watch_archer() -> void:
	var archer: Enemy
	for unit in get_tree().get_nodes_in_group("enemies"):
		if unit.display_name == "Snow Watch Archer":
			archer = unit
			break
	if not is_instance_valid(archer):
		_expect(false, "Mountain ambush includes marching and ranged enemies")
		return
	Game.player.position = archer.position + Vector2(-200, 0)
	Game.player.invulnerable = true
	var shot := false
	for frame in range(330):
		await get_tree().process_frame
		for effect in Game.level.fx_layer.get_children():
			if effect is Projectile and effect.source == archer:
				shot = true
				break
		if shot:
			break
	_expect(shot, "The Snow Watch Archer fires a real projectile")


func _check_assembly_battle() -> void:
	await _press_actor("Frostia")
	_expect(Game.level.enemies_alive() == 3, "Isolde’s three soldiers attack Assembly Square first")
	_clear_encounter()
	var queen: Enemy
	for unit in get_tree().get_nodes_in_group("enemies"):
		if unit.display_name.begins_with("Isolde") and not unit.dead:
			queen = unit
	if not is_instance_valid(queen):
		_expect(false, "Isolde joins the fight in town after her soldiers")
		return
	Game.player.invulnerable = true
	var hit := Combat.Hit.new()
	hit.source = Game.player
	hit.damage = queen.hp / 2
	queen.take_hit(hit)
	for frame in range(3):
		await get_tree().process_frame
	_expect(queen.invulnerable and Game.level.enemies_alive() == 3, "The Queen’s ward calls two frost sentinels")
	_expect(is_instance_valid(Game.level.get("_warmth")), "Isolde’s second phase calls a blizzard")
	_clear_encounter(queen)
	_expect(not queen.invulnerable, "The Queen becomes vulnerable when her sentinels fall")
	hit.damage = queen.hp
	queen.take_hit(hit)
	await _advance_dialogue(650)
	_expect(Game.level.get("_guides").has("departure"), "Defeating the Queen lets Knate continue to the far quay")


func _check_map_view(view: String) -> void:
	if view == "castle":
		UI.touch.show()
		var touch_event := InputEventScreenTouch.new()
		touch_event.position = UI.hud.get("_map_button").get_global_rect().get_center()
		touch_event.pressed = true
		get_viewport().push_input(touch_event, true)
	else:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_M
		key_event.pressed = true
		get_viewport().push_input(key_event, true)
	await get_tree().process_frame
	var atlas: Control = UI.get("_story_map")
	_expect(is_instance_valid(atlas) and get_tree().paused, "Map opens and pauses play")
	if not is_instance_valid(atlas):
		return
	_expect(atlas.get("_display") == view and atlas.get("_points").has(Game.current_level_id),
		"Map opens to the appropriate view and includes the current room")
	if view == "castle":
		var links: Array = atlas.get("_roads")
		_expect(["snow_lab", "snow_library"] in links and ["snow_barracks", "snow_entry"] in links,
			"Castle diagram uses the same room connections as the game")
	atlas.closed.emit()
	UI.refresh_touch()
	_expect(not get_tree().paused, "Closing the map resumes play")


func _check_vitality() -> void:
	var actor: Player = Game.player
	var hud: Control = UI.hud.get("_health_display")
	var hit := Combat.Hit.new()
	hit.damage = actor.max_hp - 2
	hit.direction = Vector2.RIGHT
	_expect(actor.take_hit(hit), "A real attack is accepted by the player")
	var trail: ProgressBar = hud.get("_trail")
	var edge: ShaderMaterial = hud.get("_edge")
	_expect(trail.value > actor.hp and hud.get("_status").text.ends_with("Critical"),
		"Health loss shows a trail and a critical condition")
	_expect(edge.get_shader_parameter("source_direction") == Vector2.LEFT and edge.get_shader_parameter("impact") > 0.0,
		"Hurt feedback shows the side the attack came from")
	actor.heal(actor.max_hp)
	for frame in range(150):
		await get_tree().process_frame
	_expect(hud.get("_status").text.ends_with("Stable") and trail.value == actor.max_hp,
		"Healing restores the Stable display")


func _check_roster() -> void:
	for table in [Roster.CITIZENS, Roster.FOES]:
		for file: String in table.values():
			var packed := load(Roster.DIRECTORY + file + ".tscn") as PackedScene
			_expect(packed != null and packed.can_instantiate(), "Reusable character scene " + file)


func _check_village_routines() -> void:
	var actors: Dictionary = Game.level.get("_actors")
	var blacksmith: NPC = actors["Rebel Blacksmith"]
	for name_: String in ["Displaced Farmhand", "Hamlet Elder", "Barefoot Forager"]:
		_expect(not actors.has(name_), name_ + " stays out of the main hamlet")
	var distance := blacksmith.position
	var walked := false
	var worked := false
	var phase_changes := false
	var last_phase := -1.0
	for frame in range(560):
		await get_tree().process_frame
		if blacksmith.sprite.animation.begins_with("walk"):
			walked = walked or blacksmith.position.distance_to(distance) > 25.0
			var phase: float = float(blacksmith.mat.get_shader_parameter("phase"))
			phase_changes = phase_changes or (last_phase >= 0.0 and not is_equal_approx(last_phase, phase))
			last_phase = phase
		worked = worked or blacksmith.sprite.animation.begins_with("work")
		if not _capture_dir.is_empty() and frame in [125, 405]:
			await _capture_village_motion(blacksmith, frame)
	_expect(walked, "Blacksmith walks under its routine and changes world position")
	_expect(phase_changes, "Walking clip advances the character deformation")
	_expect(worked, "Blacksmith reaches its work animation")


func _check_workers_encounter() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var forward: Interactable = Game.level.get("_guides")["forward"]
	_expect(enemies.size() == 3 and not forward.enabled, "Three workers defend the housing on the first visit")
	if enemies.size() != 3:
		return
	var farmhand := enemies[0] as Enemy
	var health: int = Game.player.hp
	var start := farmhand.position
	var wound_up := false
	var swung := false
	for frame in range(420):
		await get_tree().process_frame
		wound_up = wound_up or farmhand.sprite.animation.begins_with("windup")
		swung = swung or farmhand.sprite.animation.begins_with("attack")
		if not _capture_dir.is_empty() and farmhand.sprite.animation.begins_with("windup") and not FileAccess.file_exists(_capture_dir.path_join("snow_workers.png")):
			await RenderingServer.frame_post_draw
			_expect(get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("snow_workers.png")) == OK,
				"Rendered the worker ambush")
		if Game.player.hp < health:
			break
	_expect(farmhand.position.distance_to(start) > 30.0 and wound_up and swung and Game.player.hp < health,
		"The farmhand chases Knate from the entrance and lands an animated attack")
	_knock_down_worker(farmhand)
	_expect(farmhand.sprite.animation.begins_with("rest") and not forward.enabled,
		"The farmhand yields while the route stays gated")
	_expect(Game.load_game(true), "Worker encounter progress can be reloaded")
	if not await _wait_for_level("snow_workers"):
		_expect(false, "Reload returns to the housing")
		return
	enemies = get_tree().get_nodes_in_group("enemies")
	_expect(enemies.size() == 2 and Game.level.get("_actors").has("Displaced Farmhand"),
		"A worker who yielded returns as a peaceful resident")
	for node in enemies:
		var worker := node as Enemy
		Game.player.invulnerable = true
		Game.player.position = worker.position + Vector2(20, 185)
		var swung_at_knate := false
		for frame in range(275):
			await get_tree().process_frame
			swung_at_knate = swung_at_knate or worker.sprite.animation.begins_with("attack")
			if swung_at_knate:
				break
		_expect(swung_at_knate, worker.display_name + " attacks Knate")
		_knock_down_worker(worker)
	forward = Game.level.get("_guides")["forward"]
	_expect(forward.enabled, "The route opens after all three workers yield")


func _knock_down_worker(worker: Enemy) -> void:
	var hit := Combat.Hit.new()
	hit.source = Game.player
	hit.damage = worker.hp
	worker.take_hit(hit)


func _capture_village_motion(blacksmith: NPC, frame: int) -> void:
	Game.player.position = blacksmith.position + Vector2(430, 110)
	Game.level.camera.snap_to_target()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_expect(image != null and image.save_png(_capture_dir.path_join("hamlet_motion_%d.png" % frame)) == OK,
		"Capture animated village at frame %d" % frame)


func _audit_layout(level: Level) -> void:
	var walls: StaticBody2D = level.get("_walls")
	var polygon := (walls.get_child(0) as CollisionPolygon2D).polygon
	var blocked: Array[Rect2] = []
	for node in walls.get_children():
		if node is CollisionShape2D and node.shape is RectangleShape2D:
			blocked.append(Rect2(node.position - node.shape.size * 0.5, node.shape.size).grow(FOOT_RADIUS))
	var start: Vector2 = level.player.position
	_expect(_free(start, polygon, blocked), "%s start is outside walkable ground" % level.level_id)
	var path_cells := _reachable(start, polygon, blocked)
	var points: Dictionary = level.get("_guides")
	for id in points:
		var interaction: Interactable = points[id]
		if interaction.enabled:
			_expect(_near_cells(start, interaction.position, interaction.radius * 0.91, path_cells),
				"%s interaction %s is unreachable" % [level.level_id, id])
	for point: Marker2D in level.markers.get_children():
		_expect(_free(point.position, polygon, blocked), "%s spawn %s is blocked" % [level.level_id,point.name])


func _free(point: Vector2, polygon: PackedVector2Array, blocked: Array[Rect2]) -> bool:
	for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not Geometry2D.is_point_in_polygon(point + offset * FOOT_RADIUS, polygon):
			return false
	for rect in blocked:
		if rect.has_point(point):
			return false
	return true


func _reachable(start: Vector2, polygon: PackedVector2Array, blocked: Array[Rect2]) -> Dictionary:
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	var reached := {Vector2i.ZERO: true}
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for move in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + move
			if seen.has(next):
				continue
			seen[next] = true
			if _free(start + Vector2(next) * STEP, polygon, blocked):
				reached[next] = true
				queue.append(next)
	return reached


func _near_cells(start: Vector2, target: Vector2, radius: float, cells: Dictionary) -> bool:
	for cell: Vector2i in cells:
		if (start + Vector2(cell) * STEP).distance_to(target) <= radius:
			return true
	return false


func _preview(level: Level) -> void:
	if _capture_dir.is_empty() or not level.level_id in ["snow_hamlet","snow_cabin","snow_main","snow_lab","snow_storage","snow_boss"]:
		return
	level.player.position = level.bounds.size * (Vector2(.63,.54) if level.level_id == "snow_cabin" else Vector2(.50,.58))
	level.camera.snap_to_target()
	UI.set_black(false)
	for frame in range(26):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_expect(image != null and image.save_png(_capture_dir.path_join(level.level_id + ".png")) == OK,
		"Rendered " + level.level_id)


func _check_story() -> void:
	Game.flags.clear()
	Game.inventory.clear()
	Quests.reset()
	Game.set_flag("grimoire_awakened")
	Game.set_flag("snow_trail_story")
	Game.goto_level("snow_pass", "start", 0.01)
	if not await _wait_for_level("snow_pass"):
		_failures.append("Cannot start chapter flow")
		return
	await _advance_dialogue(580)
	_expect(Game.flag("snow_intro") and not Director.busy and Game.level.camera.follow,
		"Opening cinematic plays and restores player camera")
	await _check_touch_movement()
	_expect(not Game.level.get("_guides")["forward"].enabled, "The player follows Elara’s actual trail before leaving")
	await _walk_touch_to("elara_ribbon", 1100)
	await _press("elara_ribbon")
	_expect(Game.flag("snow_elara_ribbon"), "Knate reads Elara’s ribbon to find the crossing")
	await _check_pass_navigation()
	await _walk_touch_to("forward", 4300)
	await _travel("forward", "snow_cabin")
	await _press_actor("Dead Archer")
	_expect(bool(Game.flag("snow_archer_bound")), "Dead Archer unlock")
	Game.player.try_summon()
	var summon: Node = Game.player.get("_summon")
	_expect(is_instance_valid(summon) and summon.get("display_name") == "Dead Archer", "Dead Archer summons through the player controller")
	_expect(not Game.level.get("_guides")["forward"].enabled, "Binding the archer does not bypass the bridge")
	await _walk_touch_to("bridge_post", 2300)
	Game.player.set_facing(Vector2.LEFT)
	var before_shot: float = Game.necro
	await _press("bridge_post")
	_expect(not Game.flag("snow_bridge_lowered"), "Aiming away from the rope does not open the bridge")
	Game.player.set_facing(Vector2.RIGHT)
	await _press("bridge_post")
	_expect(Game.flag("snow_bridge_lowered") and Game.level.get("_bridge_barrier").disabled,
		"Signaling an arrow physically opens the bridge")
	_expect(is_equal_approx(Game.necro, before_shot), "A field shot works without spending combat energy")
	await _travel("forward", "snow_workers")
	await _check_workers_encounter()
	await _press("beam")
	_expect(Game.flag("snow_elder_helped") and Quests.is_done("snow_eaves"), "Helping the elder earns the workers’ support")
	await _travel("forward", "snow_hamlet")
	_expect(not Game.flag("snow_village_admitted") and Game.level.get("_village_barrier") != null,
		"The village gate physically blocks new arrivals")
	await _press_actor("Hamlet Gatekeeper")
	_expect(Game.flag("snow_village_admitted") and Game.level.get("_village_barrier").disabled,
		"The gatekeeper opens the lane after hearing the worker’s account")
	await _check_village_routines()
	await _travel("back", "snow_workers")
	var residents: Dictionary = Game.level.get("_actors")
	_expect(residents.size() == 3 and Game.level.enemies_alive() == 0,
		"All three workers stay peaceful on return to their housing")
	var elder: NPC = residents.get("Hamlet Elder")
	var rested := false
	for frame in range(310):
		await get_tree().process_frame
		rested = rested or (elder != null and elder.sprite.animation.begins_with("rest"))
	_expect(rested, "The elder rests in the workers’ housing after the fight")
	await _travel("forward", "snow_hamlet")
	await _press_actor("Icetusk")
	_expect(Game.flag("snow_phase") == 1, "Icetusk starts Frostveil quest")
	await _press_actor("Rebel Medic")
	_expect(Quests.is_active("snow_medicine"), "The medic starts the confiscated medicine mission")
	await _travel("forward", "snow_mill")
	_expect(not Game.level.get("_guides")["forward"].enabled and Game.level.enemies_alive() == 2,
		"Mill combat blocks the route")
	await _check_player_sword()
	_clear_encounter()
	_audit_layout(Game.level)
	await _press_actor("Hamlet Miller")
	await _press("sluice")
	_expect(Game.level.get("_sequence_step") == 0, "The water gate cannot be opened before the brake")
	await _press("brake")
	Game.player.set_facing(Vector2.LEFT)
	await _press("sluice")
	_expect(Game.level.get("_sequence_step") == 1, "Facing away leaves the mill pin in place")
	Game.player.set_facing(Vector2.RIGHT)
	await _press("sluice")
	_expect(Game.level.get("_sequence_step") == 2, "The same aimed call opens the mill water gate")
	_expect(not Game.level.get("_guides")["clutch"].enabled and not Game.flag("snow_mill_restored"),
		"The clutch only offers interaction once the counterweight is in place")
	await _push_mill_weight()
	var plate: PressurePlate = Game.level.get("_mill_plate")
	var crate: PushBlock = Game.level.get("_mill_weight")
	_expect(plate.pressed and crate.locked, "The plate catches the crate so holding movement cannot overshoot")
	await _press("clutch")
	_expect(Game.flag("snow_mill_restored"), "Correct wheel sequence restores the crossing")
	_expect(not Game.level.get("_guides")["forward"].enabled, "The evidence is needed before leaving the mill")
	await _press("seizure_order")
	_expect(Game.flag("snow_seizure_order"), "Knate recovers the queen’s signed order")
	await _travel("forward", "snow_gate")
	await _press_actor("Castle Guard")
	_expect(Game.flag("snow_guard_admitted"), "Gate cinematic admits Knate")
	await _travel("forward", "snow_entry")
	await _press_actor("Castle Steward")
	_expect(Quests.is_active("snow_prisoners"), "The steward starts the rescue mission")
	await _travel("barracks", "snow_barracks")
	_expect(not Game.level.get("_guides")["cell"].enabled and Game.level.enemies_alive() == 2,
		"Royal soldiers guard the cell")
	_clear_encounter()
	await _press("cell")
	_expect(Quests.is_done("snow_prisoners"), "The detained carriers are freed")
	await _press("record_watch")
	await _travel("back", "snow_entry")
	await _travel("forward", "snow_first")
	_expect(not Game.level.get("_guides")["forward"].enabled,
		"The royal checkpoint denies entry before Knate has the service records")
	await _travel("dining", "snow_dining")
	await _press_actor("Banquet Cook")
	_expect(Quests.is_active("snow_courier"), "Cook starts an optional courier quest")
	await _travel("back", "snow_first")
	await _travel("kitchen", "snow_kitchen")
	await _press("record_hearth")
	await _travel("back", "snow_first")
	await _travel("back", "snow_entry")
	await _travel("chapel", "snow_chapel")
	_audit_layout(Game.level)
	await _press("record_bell")
	await _press("medicine")
	_expect(Game.flag("snow_medicine_recovered"), "The chapel hides the confiscated dressings")
	await _press("satchel")
	await _travel("back", "snow_entry")
	await _travel("forward", "snow_first")
	await _travel("dining", "snow_dining")
	await _press_actor("Banquet Cook")
	_expect(Quests.is_done("snow_courier"), "The courier’s letter can be returned independently")
	await _travel("back", "snow_first")
	await _travel("forward", "snow_main")
	_expect(not Game.level.get("_guides")["boss"].enabled, "Boss door is initially gated")
	await _travel("library", "snow_library")
	await _travel("lab", "snow_lab")
	_audit_layout(Game.level)
	_expect(not Game.level.get("_guides")["ledger"].enabled, "Collecting records leaves the manifest puzzle to solve")
	await _press("hearth")
	await _press("bell")
	_expect(Game.level.get("_sequence_step") == 1, "A wrong seal preserves the accepted input")
	await _press("inspect_lock")
	_expect(Game.level.get("_guide_target") == Game.level.get("_guides")["watch"],
		"The notes identify and point to the next seal")
	await _press("hearth")
	await _press("watch")
	await _press("bell")
	await _press("ledger")
	_expect(Game.flag("snow_phase") == 2, "Laboratory ledger advances the quest")
	await _travel("back", "snow_library")
	await _travel("back", "snow_main")
	_expect(not Game.level.get("_guides")["storage"].enabled, "Captain and sentry guard the store key")
	_clear_encounter()
	await _travel("storage", "snow_storage")
	_expect(not Game.level.get("_guides")["supplies"].enabled and Game.level.enemies_alive() == 2,
		"Store fight must be completed before taking supplies")
	_clear_encounter()
	await _press("supplies")
	_expect(Game.item_count("snow_grain") == 1 and Game.item_count("snow_seeds") == 1, "Both supplies collected")
	_expect(Game.load_game(true), "Episode II checkpoint loads")
	_expect(await _wait_for_level("snow_storage"), "Resume in the Storage Room")
	_expect(not Game.level.get("_guides")["supplies"].enabled, "Supplies cannot be taken twice after reload")
	await _travel("back", "snow_main")
	await _travel("boss", "snow_boss")
	await _press_actor("Isolde")
	var boss: Actor
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.display_name.begins_with("Isolde"):
			boss = enemy
	_expect(is_instance_valid(boss), "Isolde duel spawns")
	if not is_instance_valid(boss):
		return
	Game.player.invulnerable = true
	Game.player.position = boss.position + Vector2(0, 470)
	var fired := false
	for frame in range(440):
		await get_tree().process_frame
		for fx_node in Game.level.fx_layer.get_children():
			if fx_node is Projectile and fx_node.source == boss:
				fired = true
		if fired:
			break
	_expect(fired, "Isolde casts a frost volley")
	var showed_hazard := false
	for frame in range(485):
		await get_tree().process_frame
		for fx_node in Game.level.fx_layer.get_children():
			if fx_node is ColorRect and (fx_node.material as ShaderMaterial).shader.resource_path.ends_with("circular_pattern.gdshader"):
				showed_hazard = true
		if showed_hazard:
			if not _capture_dir.is_empty():
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				_expect(image.save_png(_capture_dir.path_join("isolde_frost_warning.png")) == OK,
					"Capture the rendered frost warning")
			break
	_expect(showed_hazard, "Isolde telegraphs a targeted frost strike with the downloaded pattern shader")
	_expect(boss.sprite.sprite_frames.get_frame_count("attack_down") > 1,
		"Isolde uses a timed attack clip rather than an immediate static strike")
	var health := boss.hp
	var hit := Combat.Hit.new()
	hit.source = Game.player
	hit.damage = 7
	boss.take_hit(hit)
	_expect(boss.hp == health - 7, "Isolde takes normal combat damage")
	hit.damage = boss.hp - 32
	boss.take_hit(hit)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(boss.invulnerable and Game.level.enemies_alive() == 3, "Isolde raises a ward and summons two sentinels")
	_clear_encounter(boss)
	_expect(not boss.invulnerable, "Defeating the sentinels breaks the ward")
	hit.damage = boss.hp
	boss.take_hit(hit)
	await _advance_dialogue(580)
	_expect(Game.flag("snow_phase") == 4, "Isolde defeat opens return route")
	await _travel("return", "snow_hamlet")
	await _press_actor("Rebel Medic")
	_expect(Game.flag("snow_grain_distributed") and Game.item_count("snow_grain") == 0
		and Game.item_count("snow_seeds") == 1, "The medic gets the grain first")
	_expect(Quests.is_done("snow_medicine"), "The medicine mission can be turned in along with the grain")
	await _press_actor("Rebel Blacksmith")
	_expect(Quests.is_active("snow_last_patrol"), "The blacksmith reports the patrol threatening the workers")
	await _travel("back", "snow_workers")
	_expect(Game.level.enemies_alive() == 2, "The patrol returns to the workers’ road")
	_clear_encounter()
	await _travel("forward", "snow_hamlet")
	await _press_actor("Rebel Blacksmith")
	_expect(Quests.is_done("snow_last_patrol"), "Defending the workers resolves the final patrol mission")
	await _press_actor("Frostia")
	_expect(Game.flag("episode2_complete") and Quests.is_done("snow_realm"), "Frostia completes the quest")
	_expect(Game.item_count("snow_grain") == 0 and Game.item_count("snow_seeds") == 0, "Frostia receives both supplies")
	_expect(Game.has_save(true) and not Game.has_save(), "Episode II uses an independent save")
	var departure: Interactable = Game.level.get("_guides").get("departure")
	_expect(is_instance_valid(departure), "Boat departure unlocks")
	if is_instance_valid(departure):
		departure.interact(Game.player)
		for frame in range(250):
			await get_tree().process_frame
			if Game.current_level_id == "snow_ending" and not Game.transitioning:
				break
		_expect(Game.current_level_id == "snow_ending", "Reached Episode II ending")


func _press_actor(id: String) -> void:
	var node: NPC = Game.level.get("_actors").get(id)
	if node:
		node.interact.interact(Game.player)
		await _advance_dialogue(650)
	else:
		_failures.append("Missing actor " + id)


func _press(id: String) -> void:
	var node: Interactable = Game.level.get("_guides").get(id)
	if node and node.enabled:
		node.interact(Game.player)
		await _advance_dialogue(650 if id in ["ledger", "beam", "cell", "elara_ribbon", "load_cart", "free_scout", "runa", "approach"] else 175)
	else:
		_failures.append("Missing or disabled interaction " + id)


func _travel(id: String, target: String) -> void:
	var node: Interactable = Game.level.get("_guides").get(id)
	if node:
		node.interact(Game.player)
	_expect(await _wait_for_level(target), "Travel to " + target)


func _advance_dialogue(frames := 175) -> void:
	for frame in range(frames):
		if UI.dialogue.get("_waiting"):
			UI.dialogue.advanced.emit()
		await get_tree().process_frame


func _check_player_sword() -> void:
	var target := get_tree().get_nodes_in_group("enemies")[0] as Enemy
	var hp_before := target.hp
	Game.player.invulnerable = true
	Game.player.position = target.position + Vector2(0, 115)
	Game.player.set_facing(Vector2.UP)
	Game.player._start_attack(0)
	for frame in range(75):
		await get_tree().process_frame
		if target.hp < hp_before:
			break
	_expect(target.hp < hp_before, "Knate’s sword animation lands combat damage at the mill")


func _check_touch_movement() -> void:
	var controls := UI.touch
	controls.show()
	var center := Vector2(285, 550)
	var contact := InputEventScreenTouch.new()
	contact.index = 12
	contact.pressed = true
	contact.position = center
	controls.get_viewport().push_input(contact, true)
	var initial: Vector2 = Game.player.position
	var drag := InputEventScreenDrag.new()
	drag.index = 12
	drag.position = center + Vector2(24, 0)
	controls.get_viewport().push_input(drag, true)
	for frame in range(45):
		await get_tree().process_frame
	_expect(Game.player.position.x > initial.x + 10.0 and controls.movement_vector().x < 0.5,
		"Small touch drag moves the hero at analog speed")
	drag.position = center + Vector2(205, 0)
	controls.get_viewport().push_input(drag, true)
	await get_tree().physics_frame
	_expect(is_equal_approx(controls.movement_vector().length(), 1.0), "Long drag reaches full speed")
	drag.position = center + Vector2(-60, 0)
	controls.get_viewport().push_input(drag, true)
	await get_tree().physics_frame
	_expect(controls.movement_vector().x < -0.4, "Direction reverses around the original touch point")
	contact.pressed = false
	contact.canceled = true
	controls.get_viewport().push_input(contact, true)
	for frame in range(15):
		await get_tree().process_frame
	_expect(controls.movement_vector() == Vector2.ZERO and Game.player.velocity.length() < 1.0,
		"Canceling the touch releases the stick and stops the hero")
	UI.refresh_touch()


func _walk_touch_to(id: String, frames: int) -> void:
	var controls := UI.touch
	controls.show()
	var spot: Interactable = Game.level.get("_guides")[id]
	var center := Vector2(290, 625)
	var contact := InputEventScreenTouch.new()
	contact.index = 13
	contact.pressed = true
	contact.position = center
	controls.get_viewport().push_input(contact, true)
	for frame in range(frames):
		await get_tree().process_frame
		if Game.player.position.distance_to(spot.position) <= spot.radius * 0.92:
			break
		var goal: Vector2 = Game.objective
		var position_: Vector2 = Game.player.position
		var drag := InputEventScreenDrag.new()
		drag.index = contact.index
		drag.position = center + position_.direction_to(goal) * 135.0
		controls.get_viewport().push_input(drag, true)
	contact.pressed = false
	controls.get_viewport().push_input(contact, true)
	_expect(Game.player.position.distance_to(spot.position) <= spot.radius,
		"Touch movement reaches %s (player %s, arrow %s, destination %s, HP %s)" % [
			id, Game.player.position, Game.objective, spot.position, Game.player.hp])
	UI.refresh_touch()


func _check_pass_navigation() -> void:
	var finish: Interactable = Game.level.get("_guides")["forward"]
	for frame in range(30):
		await get_tree().process_frame
	var objective: Vector2 = Game.objective
	_expect(objective.distance_to(finish.position) > 130.0,
		"At the bottom of the pass, guidance points around the switchback instead of at the far exit")


func _push_mill_weight() -> void:
	var weight: PushBlock = Game.level.get("_mill_weight")
	var plate: PressurePlate = Game.level.get("_mill_plate")
	Game.player.position = weight.position - Vector2(105, 0)
	Input.action_press("move_right")
	for frame in range(350):
		await get_tree().process_frame
		if plate.pressed:
			break
	Input.action_release("move_right")
	for frame in range(47):
		await get_tree().process_frame
	_expect(plate.pressed and weight.position.distance_to(plate.position) < 2.0,
		"Movement input slides the counterweight onto the plate")


func _clear_encounter(except: Actor = null) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy != except and not enemy.dead:
			_knock_down_worker(enemy)


func _expect(success: bool, description: String) -> void:
	if not success:
		_failures.append(description)
