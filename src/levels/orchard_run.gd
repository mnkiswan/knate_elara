extends Node2D
## Read paths from the same hedge positions shown in the editor.
const ORIGIN := Vector2(775,750)
const STEP := 200
const DIRS := [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
# Use the same actors as the Heartwood nests. Give the speedy viper a long lane.
const SPAWNS := {
	"basic": Vector2i(4,10),
	"speed": Vector2i(10,14),
	"tank": Vector2i(8,4),
	"ambush": Vector2i(10,8),
	"spitter": Vector2i(2,6),
}
const GOLD := Color("ffda72")
var lanes := {}
var _hedges := {}
var flowers := {}
var streak := 0
var playing := false
var level: Level
var quest: String

func point(cell: Vector2i) -> Vector2:
	return ORIGIN + Vector2(cell) * STEP

func nearest(pos: Vector2) -> Vector2i:
	var cell := Vector2i(((pos-ORIGIN)/STEP).round())
	if lanes.has(cell):
		return cell
	var best := INF
	for c in lanes:
		var d := point(c).distance_squared_to(pos)
		if d < best:
			best = d
			cell = c
	return cell

# Keep the story triggers in place even at intersections with no adjacent hedge.
func spawn_viper(kind: String, trigger: Vector2i, options := {}) -> Snake:
	var cells := [trigger]
	cells.append_array(lanes[trigger])
	for cell: Vector2i in cells:
		for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var hedge := _hedges.get(cell + side) as Sprite2D
			if hedge:
				var snake := level.spawn(SnakeNest.SCENES[kind], point(cell), options) as Snake
				Heartwood.wild_snake(snake, "maze", kind, hedge)
				return snake
	push_error("No accessible cherry hedge for " + kind)
	return null


func setup(room: Level, task: String, hedges: Array) -> void:
	level = room
	quest = task
	for y in 15:
		for x in 15:
			if x < 3 and y < 2 or x == 0 and y < 4 or Vector2i(x,y) == Vector2i(6,7):
				continue
			lanes[Vector2i(x,y)] = []
	for hedge in hedges:
		var cell := Vector2i((hedge.position-ORIGIN)/STEP)
		_hedges[cell] = hedge
		lanes.erase(cell)
	for c in lanes:
		for d in DIRS:
			if lanes.has(c+d):
				lanes[c].append(c+d)
	if task == "berries" and not room.arrival_wind():
		for kind in SPAWNS:
			if not Game.flag("viper_maze_" + kind):
				spawn_viper(kind, SPAWNS[kind])
	if Quests.is_done(quest):
		set_physics_process(false)
		queue_redraw()
		return
	# Life.outing keeps the Day 20 visit peaceful.
	if room.arrival_wind():
		set_physics_process(false)
		return
	level.player.damaged.connect(_on_damage)
	for c in [Vector2i(3,10),Vector2i(7,4),Vector2i(12,8)]:
		var bloom := Sprite2D.new()
		bloom.texture = preload("res://assets/levels/maze/props.png")
		bloom.region_enabled = true
		bloom.region_rect = Rect2(769,0,35,53)
		bloom.scale = Vector2.ONE*1.55
		bloom.offset.y = -16
		level.add_actor(bloom,point(c))
		var light := Sprite2D.new()
		light.texture = FX.soft_tex()
		light.modulate = Color(1,0.84,0.27,0.55)
		light.position.y = -22
		light.show_behind_parent = true
		bloom.add_child(light)
		var tween := light.create_tween().set_loops()
		tween.tween_property(light,"scale",Vector2.ONE*2.1,0.75).from(Vector2.ONE*1.4)
		tween.tween_property(light,"scale",Vector2.ONE*1.4,0.75)
		flowers[c] = bloom
	queue_redraw()

func _draw() -> void:
	# Low contrast, worn grass along the orchard paths.
	for c in lanes:
		for n in lanes[c]:
			if n.x > c.x or n.y > c.y:
				for t in [0.25,0.75]:
					var center := point(c).lerp(point(n),t)
					draw_texture_rect(FX.soft_tex(), Rect2(center-Vector2(120,120),Vector2(240,240)), false, Color(0.97,0.87,0.4,0.075))
		if lanes[c].size() > 2:
			for i in 3:
				draw_circle(point(c)+Vector2(-24+i*25,8*sin(i*4.0)),4,Color(1,0.95,0.74,0.55))

func _on_damage(amount: int) -> void:
	if amount > 0:
		streak = 0

func harvest() -> void:
	streak += 1
	if streak == 3 and not Game.flag("clean_run_"+quest):
		Game.set_flag("clean_run_"+quest)
		Game.add_item("honey_bread")
		Audio.sfx("pickup")
		UI.toast("Three clean picks!  +1 Honey Bread", GOLD)
	elif streak < 3 and not Game.flag("clean_run_"+quest):
		UI.toast("Clean picks  %d / 3" % streak, GOLD)

func _physics_process(_delta: float) -> void:
	if Director.busy or Game.transitioning or not is_instance_valid(level.player):
		return
	if not Quests.is_active(quest):
		if Quests.is_done(quest):
			for flower in flowers.values():
				flower.queue_free()
			flowers.clear()
			set_physics_process(false)
		return
	var p := level.player
	if not playing and p.position.x >= 625:
		playing = true
		if quest == "berries":
			UI.toast("Pick three handfuls without taking damage to earn honey bread.", GOLD)
	for cell in flowers:
		if p.position.distance_to(point(cell)) >= 97:
			continue
		flowers[cell].queue_free()
		flowers.erase(cell)
		for member in [p, level.buddy]:
			if is_instance_valid(member):
				member.iframes = maxf(member.iframes, 7.0)
				FX.ring(member.position,225,GOLD)
		Audio.sfx("pickup")
		UI.toast("Protected for seven seconds!", GOLD)
		break
