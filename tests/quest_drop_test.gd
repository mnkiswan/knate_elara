extends Node
## Run with --headless --fixed-fps 60 res://tests/quest_drop_test.tscn
var failed := false

func check(ok:bool,label:String):
	print(("PASS " if ok else "FAIL ")+label)
	failed = failed or not ok

func _physics_process(_d:float):
	if Director.busy and Engine.get_physics_frames()%6==0:
		if UI.dialogue.get("_choice_mode"):
			UI.dialogue.choice_made.emit(1)
		else:
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = true
			Input.parse_input_event(e)

func frames(n:int):
	for i in n: await get_tree().process_frame
func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "QuestDropTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)


	Game.set_flag("knate_joined")
	Game.goto_level("maze","start",0.01)
	await frames(80)
	var l = Game.level
	var panel = UI.hud._quest_panel
	await frames(5)
	var edge = UI.hud.size.x - 34
	print("OPEN ",panel.get_global_rect()," edge ",edge)
	check(abs(panel.get_global_rect().end.x-edge)<1,"right edge")
	var at := Vector2(panel._close.get_global_rect().get_center())
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=down
		mouse.position=at
		get_viewport().push_input(mouse,true)
		await frames(2)
	Quests.progress("berries")
	UI.hud._refresh_corner()
	await frames(6)
	print("CLOSED ",panel.get_global_rect())
	check(panel._reopen.visible and panel.size.x<240 and abs(panel.get_global_rect().end.x-edge)<1,"collapsed stays right after update")
	panel.handle_touch(panel._reopen.get_global_rect().get_center())
	await frames(6)
	check(panel._content.visible and abs(panel.get_global_rect().end.x-edge)<1,"touch reopen on right")
	Quests.complete("berries")
	await frames(5)
	check(panel._notice.visible and abs(panel.get_global_rect().end.x-edge)<1,"completion stays on right")
	Quests.start("rescue", "Rescue Elara", "Follow the road.", 0, false)
	Quests.start("hens", "Runaway Hens", "Catch three hens.", 3, false)
	Quests.start("gig_firewood", "Firewood", "Bring three bundles.", 0, false)
	await frames(5)
	check(panel._rows.keys()==["rescue"], "mission tab excludes side quests and tasks")
	panel.handle_touch(panel._tabs[Quests.QUEST].get_global_rect().get_center())
	Quests.progress("hens")
	await frames(5)
	check(panel._rows.keys()==["hens"] and Quests.category("fav_animals")==Quests.QUEST,"quests include favours")
	panel.handle_touch(panel._tabs[Quests.TASK].get_global_rect().get_center())
	panel._close.pressed.emit()
	Game.add_item("firewood")
	panel._reopen.pressed.emit()
	await frames(5)
	check(panel._rows.keys()==["gig_firewood"] and panel._selected==Quests.TASK,"task stays selected after inventory update and reopen")
	for job in ["home_cook","gig_herbs","home_plant"]:
		Quests.start(job,Jobs.DB[job].title,Jobs.DB[job].text,0,false)
	await frames(4)
	panel._next.pressed.emit()
	await frames(4)
	check(panel._rows.has("gig_firewood") and abs(panel.get_global_rect().end.x-edge)<1,"additional tasks on next page stay right")
	var snapshot := Quests.serialize().duplicate(true)
	Quests.reset()
	Quests.deserialize(snapshot)
	check(Quests.grouped_active()[Quests.TASK].size()==4 and Quests.quests.hens.progress==1,"categories and progress survive save round trip")
	var enemy = l.spawn("snake_speedy",Game.player.position+Vector2(310,0))
	enemy.drop_heart_chance=1.0
	var shot := Projectile.new()
	shot.team=0
	shot.damage=999
	shot.source=Game.player
	shot.setup(enemy.position-Vector2(90,48),Vector2.RIGHT,load("res://assets/fx/stick.png"))
	l.fx_layer.add_child(shot)
	await frames(20)
	var hearts = l.world.get_children().filter(func(n):return n is Pickup and n.heal==2)
	check(hearts.size()==1,"projectile kill drops one heart")
	if hearts.size():
		Game.player.hp=Game.player.max_hp-3
		Game.player.position=hearts[0].position
		await frames(30)
		check(Game.player.hp==Game.player.max_hp-1,"heart restores two health")
	get_tree().quit(1 if failed else 0)
