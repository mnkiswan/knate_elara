class_name BerryBush
extends Node2D
## A fruit layer on the actual hedge. The parent supplies foliage and collision.

signal harvested
# Loose clusters across the crown, in the hedge sprite's local space.
const PAIRS := [Vector2(-5, -172), Vector2(55, -123), Vector2(-57, -116), Vector2(5, -78)]
var berries := 1
var _inter: Interactable


func _ready() -> void:
	add_to_group("bushes")
	_inter = Interactable.new()
	_inter.prompt = "Pick cherries"
	_inter.prompt_height = 244
	_inter.position.y = -56
	_inter.radius = 238
	_inter.highlight = false
	add_child(_inter)
	_inter.interacted.connect(_pick)


func _draw() -> void:
	if berries == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(get_parent().name) + int(Game.flag("orchard_seed", 0))
	var mirror := -1 if rng.randf() < 0.5 else 1
	for anchor: Vector2 in PAIRS:
		var center := Vector2(anchor.x * mirror + rng.randf_range(-8, 8), anchor.y + rng.randf_range(-6, 6))
		var branch := center + Vector2(rng.randf_range(-4, 4), -25)
		for side in [-1, 1]:
			var cherry := center + Vector2(side*11, rng.randf_range(-3,3))
			draw_line(branch, cherry, Color("231826"), 5, true)
			draw_line(branch, cherry, Color("bd8e47"), 2, true)
			draw_circle(cherry, 13, Color("211724"), true, -1, true)
			draw_circle(cherry, 10.8, Color("932039"), true, -1, true)
			draw_circle(cherry-Vector2(1,2), 8.4, Color("db3b3d"), true, -1, true)
			draw_circle(cherry-Vector2(3,5), 3, Color("ffcf94"), true, -1, true)


func _pick(by: Node) -> void:
	if berries == 0 or Director.busy or by != Game.player:
		return
	berries = 0
	_inter.set_enabled(false)
	Audio.sfx("rustle")
	var hedge := get_parent() as Sprite2D
	var shake := hedge.create_tween()
	shake.tween_property(hedge, "rotation", 0.055, 0.08)
	shake.tween_property(hedge, "rotation", 0.0, 0.30).set_trans(Tween.TRANS_ELASTIC)
	queue_redraw()
	Game.add_item("berries", 1)
	harvested.emit()
