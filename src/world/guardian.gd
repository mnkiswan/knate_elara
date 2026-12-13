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
const HEIGHTS := {"statue_water": 305, "statue_land": 177, "statue_forest": 277}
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
	it.prompt = "Listen to " + title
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
	await tell()
	await Director.end()


func tell() -> void:
	var previous: float = Game.camera.zoom.x
	await Director.pan(global_position + Vector2.UP * 96, 0.6, 1.45)
	resonate()
	Audio.sfx(SOUNDS[key], -10.0)
	await Director.wait(0.5)
	await Director.say(MEMORIES[key])
	await Director.zoom(previous, 0.4)


func resonate() -> void:
	awake = true
	pulse = 1.0


func _process(delta: float) -> void:
	if pulse <= 0:
		return
	pulse = maxf(0.0, pulse - delta / 3.6)
	queue_redraw()


func _draw() -> void:
	var height: float = HEIGHTS[key]
	if pulse > 0:
		_draw_blessing(height)


func _draw_blessing(height: float) -> void:
	var fade := sin(pulse * PI)
	draw_texture_rect(FX.soft_tex(), Rect2(-140,-height,280,height), false, Color(tint, 0.45 * fade))
	if key == "statue_water":
		draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.25))
		for ring in 3:
			var r := fmod((1 - pulse) * 2 + ring / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 16 + r * 105, 0, TAU, 72, Color(tint, fade * (1-r)), 3, true)
		return
	for i in 12:
		var t := fmod(i * 0.37 + 1 - pulse, 1.0)
		var x := (55 + 40 * sin(i * 3.7 + t * 4)) * (-1 if i % 2 else 1)
		var leaf := key == "statue_forest"
		var y := -height * (1 - t) if leaf else -t * 125
		draw_set_transform(Vector2(x,y), t * 5 + i, Vector2(1, 1.7 if leaf else 1))
		draw_colored_polygon(PackedVector2Array([Vector2(-4,0), Vector2(0,-6), Vector2(4,0), Vector2(0,5)]), Color(tint, fade * sin(t * PI)))
