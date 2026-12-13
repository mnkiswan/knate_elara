class_name BerryBush
extends Node2D
## A fruit layer on the actual hedge. The parent supplies foliage and collision.

signal harvested
# Loose clusters across the crown, in the hedge sprite's local space.
const PAIRS := [Vector2(-4, -188), Vector2(-24, -157), Vector2(42, -135),
	Vector2(-67, -123), Vector2(8, -109)]
var berries := 1
var _inter: Interactable


func _ready() -> void:
	add_to_group("bushes")
	_inter = Interactable.new()
	_inter.prompt = "Pick cherries"
	_inter.prompt_height = 244
	_inter.position.y = -56
	_inter.radius = 204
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
		var branch := center + Vector2(rng.randf_range(-3, 5), -12)
		for side in [-1, 1]:
			var cherry := center + Vector2(side * 6.4, rng.randf_range(-2, 2))
			draw_line(branch, cherry, Color("#958437"), 1.35, true)
			draw_circle(cherry, 4.9, Color("#eb332b"), true, -1, true)
			draw_circle(cherry + Vector2(-1.6, -1.8), 1.2, Color("#ff9980"), true, -1, true)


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
