class_name BerryBush
extends Node2D
## A fruit layer on the actual hedge. The parent supplies foliage and collision.

signal harvested
# Loose clusters across the crown, in the hedge sprite's local space.
const PAIRS := [Vector2(-5, -172), Vector2(55, -123), Vector2(-57, -116), Vector2(5, -78)]
var berries := 1
var _inter: Interactable


# One short-lived world-space burst. Follow the storm's accumulated travel
# so a gust can pick up leaves that are already in flight.
class LeafBurst extends Node2D:
	var wind: Node
	var origin := Vector2.ZERO
	var start_travel := 0.0
	var age := 0.0
	var phase := 0.0
	var count := 4

	func _ready() -> void:
		add_to_group("hedge_leaves")
		z_index = 3
		wind = Game.level.get_node_or_null("ArrivalWind")
		if wind:
			start_travel = wind.travel
		var rng := RandomNumberGenerator.new()
		phase = rng.randf_range(0.0, TAU)
		count = rng.randi_range(3, 5)

	func _process(delta: float) -> void:
		age += delta
		if age >= 1.6:
			queue_free()
			return
		if is_instance_valid(wind):
			var distance: float = (wind.travel - start_travel) * 1500.0
			position = origin + Vector2(distance, distance * 0.09)
		queue_redraw()

	func _draw() -> void:
		for i in count:
			var t := age - i * 0.028
			if t <= 0:
				continue
			var angle := phase + i * 2.4
			var spread := 1.0 - exp(-4.0 * t)
			var pos := Vector2(cos(angle) * (18 + 80 * spread), -(90 + 34 * sin(angle)) * spread)
			pos += Vector2(12 * t, 96 * t * t + 13 * sin(t * 8 + angle))
			var spin := angle + t * (4.0 + sin(angle) * 2.0)
			var tip := Vector2.from_angle(spin) * (11 + i)
			var side := tip.orthogonal() * (0.12 + 0.32 * absf(cos(spin * 1.6)))
			var ink := Color("b6d965") if i % 2 else Color("639b47")
			ink.a = 1.0 - smoothstep(0.86, 1.46, t)
			draw_colored_polygon(PackedVector2Array([pos-tip, pos+side-tip*0.25, pos+tip, pos-side*0.65]), ink)
			draw_line(pos-tip, pos+tip*0.6, Color(0.12, 0.28, 0.14, ink.a), 1.3, true)


static func scatter_leaves(hedge: Sprite2D, lane: Vector2, from_wind := false) -> void:
	var burst := LeafBurst.new()
	hedge.add_child(burst)
	if from_wind:
		burst.add_to_group("windblown_leaves")
		burst.count = 2 + int(burst.phase > PI)
		burst.position = Vector2(42 * sin(burst.phase), -164)
	else:
		burst.position = Vector2.UP * 90 + hedge.global_position.direction_to(lane) * 53
	burst.origin = burst.position


# Move only the artwork. The pick prompt and solid hedge stay fixed.
static func rustle(hedge: Sprite2D) -> void:
	var shake := hedge.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var sway := func(x: float):
		hedge.offset.x = x
		for child in hedge.get_children():
			if child is BerryBush:
				child.queue_redraw()
	shake.tween_method(sway, hedge.offset.x, -4.0, 0.065)
	shake.tween_method(sway, -4.0, 3.0, 0.085)
	shake.tween_method(sway, 3.0, -1.5, 0.075)
	shake.tween_method(sway, -1.5, 0.0, 0.095)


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
	draw_set_transform(Vector2((get_parent() as Sprite2D).offset.x, 0))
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
