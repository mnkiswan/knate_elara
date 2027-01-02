extends Node2D
## The three memories share a name so they can be discovered in any order.
const MEMORIES := {
	"statue_water": [
		"water: The night I swept away the bridge, a mother stood knee-deep in me, calling, ‘Linn! Linn!’",
		"water: I couldn't give her back the bridge. But I carried her voice all the way up the gorge.",
	],
	"statue_land": [
		"mountain: A child crouched on my last dry ledge. Above the roar of the flood, I heard her mother calling.",
		"mountain: ‘Linn!’ I called back, once from each peak. On the third echo, a little voice answered, ‘Here!’",
	],
	"statue_forest": [
		"forest: I bent a willow across the flood. Linn crawled along it, hand over hand, straight into her mother's arms.",
		"forest: For a hundred springs, I kept the prints of her fingers in my bark.",
	],
}
const HEIGHTS := {"statue_water": 212, "statue_land": 208, "statue_forest": 211}
const SOUNDS := {"statue_water": "splash", "statue_land": "stone_drag", "statue_forest": "rustle"}

var key: String
var title: String
var tint: Color
var awake: bool
var pulse := 0.0


func setup(id: String, roots: Vector2, planted: bool) -> void:
	key = id
	var voice: String = MEMORIES[key][0].get_slice(":", 0)
	var speaker: Dictionary = preload("res://src/ui/dialogue_box.gd").SPEAKERS[voice]
	title = speaker.name
	tint = speaker.color
	awake = planted
	position = roots
	z_index = 6
	add_to_group("river_guardians")


func enable_replay(foot: Vector2) -> void:
	var it := Interactable.new()
	it.prompt = "Pray to the " + title
	it.highlight = false
	it.radius = 123.0
	it.prompt_height = 100.0
	it.position = foot - position
	add_child(it)
	it.add_to_group("guardian_memories")
	it.interacted.connect(_recall)


func _recall(_by: Node) -> void:
	if Director.busy:
		return
	await Director.begin()
	var sanctuary := Game.level.get_node("SanctuaryLight")
	await sanctuary.kneel(global_position + Vector2.DOWN * 60)
	await tell()
	await sanctuary.rise()
	await Director.end()


func tell() -> void:
	var previous: float = Game.camera.zoom.x
	await Director.pan(global_position + Vector2.UP * 12, 0.78, 1.30)
	resonate()
	var blessing := _bless()
	Audio.sfx(SOUNDS[key], -10.0)
	await Director.wait(1.1)
	await Director.say(MEMORIES[key])
	if not blessing.is_empty():
		await Director.say(["narrator: " + blessing])
	await Director.zoom(previous, 0.4)


func resonate() -> void:
	awake = true
	pulse = 1.0


func _process(delta: float) -> void:
	if pulse <= 0:
		return
	pulse = maxf(0.0, pulse - delta / 3.6)
	queue_redraw()


func _bless() -> String:
	var today := Life.day()
	var stamp := key + "_blessing_day"
	if Game.flag(stamp, -1) == today:
		return ""
	Game.set_flag(stamp, today)
	match key:
		"statue_water":
			for hero in [Game.level.player, Game.level.buddy]:
				if is_instance_valid(hero) and not hero.dead and hero.hp < hero.max_hp:
					hero.heal(hero.max_hp - hero.hp)
			return "The spring restores your party to full health."
		"statue_land":
			Game.set_flag("land_ward_day", today)
			return "Stone protects you from the next hit before sleep."
		"statue_forest":
			Game.add_item("herb", 2)
			return "Two wild herbs unfurl at your feet. You gather them."
	return ""


const BANK_ART := preload("res://assets/levels/forest_bend/props.png")
const FLOWERS := preload("res://assets/props/heartwood/prayer_plants.png")


func _draw() -> void:
	# Keep the base below the figure and clear of the planted flower.
	draw_set_transform(Vector2(0, -37), 0, Vector2.ONE)
	var power := sin(PI * pulse)
	var time := (1.0 - pulse) * TAU
	var alpha := 0.85 if awake else 0.54
	match key:
		"statue_water":
			draw_set_transform(Vector2(0,-38), 0, Vector2(1,0.21))
			draw_circle(Vector2.ZERO, 59, Color("236b93", alpha))
			for n in 3:
				var r := fposmod(n / 3.0 + time / PI, 1.0)
				draw_arc(Vector2.ZERO, 18 + r * (45 + 50 * power), 0, TAU, 48, Color(tint, alpha * (1-r)), 4, true)
		"statue_land":
			for n in 5:
				var x := (n - 2) * 23
				var lift := power * (12 + 7 * absi(n-2))
				var size := Vector2(36, 19) * (1.0 + 0.3 * power)
				var pos := Vector2(x, 10 - lift) - Vector2(size.x * 0.5, size.y)
				draw_texture_rect_region(BANK_ART, Rect2(pos, size), Rect2(3321,1386,112,61), Color(1.25,1.08,0.89, power))
			draw_texture_rect_region(BANK_ART, Rect2(-43,-4,86,15), Rect2(2215,1386,216,118))
		"statue_forest":
			for n in 5:
				var x := (n - 2) * 23
				var h := 14.0 + (6 if awake else 0) + power * (15 + 8 * sin(n*4))
				var flowers := Rect2(1594,333,62,57) if n%2 == 0 else Rect2(1925,316,78,72)
				draw_texture_rect_region(FLOWERS, Rect2(x-16, 8-h, 32, h), flowers)
			draw_texture_rect_region(FLOWERS, Rect2(-34,-7,68,23), Rect2(1211,506,95,53))
	if pulse > 0:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_draw_blessing(HEIGHTS[key])


func _draw_blessing(height: float) -> void:
	var fade := sin(pulse * PI)
	draw_texture_rect(FX.soft_tex(), Rect2(-140,-height,280,height), false, Color(tint, 0.45 * fade))
	if key == "statue_water":
		for n in 9:
			var phase := fposmod(n*0.37 + 1.0-pulse,1.0)
			var pos := Vector2(sin(n*4.1+phase)*88, -45-160*phase)
			draw_circle(pos,4.0,Color(tint,fade*sin(PI*phase)))
			draw_circle(pos-Vector2(1,1),1.6,Color(1,1,1,fade))
		draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.25))
		for ring in 3:
			var r := fmod((1 - pulse) * 2 + ring / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 16 + r * 105, 0, TAU, 72, Color(tint, fade * (1-r)), 3, true)
		return
	if key == "statue_land":
		for k in 6:
			var tip := Vector2.from_angle(k*TAU/6) * Vector2(124,37)
			draw_polyline(PackedVector2Array([Vector2.ZERO,tip*0.5+Vector2(5,-7),tip*fade]),Color(tint,fade),2,true)
	for i in 12:
		var t := fmod(i * 0.37 + 1 - pulse, 1.0)
		var x := (55 + 40 * sin(i * 3.7 + t * 4)) * (-1 if i % 2 else 1)
		var leaf := key == "statue_forest"
		var y := -height * (1 - t) if leaf else -t * 125
		draw_set_transform(Vector2(x,y), t * 5 + i, Vector2(1, 1.7 if leaf else 1))
		draw_colored_polygon(PackedVector2Array([Vector2(-4,0), Vector2(0,-6), Vector2(4,0), Vector2(0,5)]), Color(tint, fade * sin(t * PI)))
