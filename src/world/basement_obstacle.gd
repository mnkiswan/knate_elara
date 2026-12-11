extends StaticBody2D
## A basement tutorial prop: cover to steer around, or a crate to smash.

signal broken(point: Vector2)

var width := 150.0
var depth := 92.0
var breakable := false
var _broken := false


func _ready() -> void:
	collision_layer = Combat.LAYER_BLOCK
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(width, depth)
	collision.shape = rectangle
	add_child(collision)
	if breakable:
		add_to_group("breakable")
	queue_redraw()


func in_swing(center: Vector2, radius: float) -> bool:
	var local := to_local(center)
	var edge := Vector2(clampf(local.x, -width * 0.5, width * 0.5), clampf(local.y, -68.0, 10.0))
	return local.distance_squared_to(edge) <= radius * radius


func cursor_over(point: Vector2) -> bool:
	return Rect2(-width * 0.5 - 10.0, -125.0, width + 20.0, 170.0).has_point(to_local(point))


func _draw() -> void:
	var h := width * 0.5
	draw_rect(Rect2(-h - 11.0, -depth * 0.25, width + 22.0, depth * 0.84), Color("#0d101c88"))
	if breakable:
		var cap := PackedVector2Array([Vector2(-h, -87), Vector2(-h + 18, -111), Vector2(h - 17, -111), Vector2(h, -87)])
		draw_colored_polygon(cap, Color("#9b734f"))
		draw_rect(Rect2(-h, -87, width, 104), Color("#583c31"))
		draw_rect(Rect2(-h + 6, -81, width - 12, 91), Color("#785338"))
		for y in [-61.0, -34.0, -7.0]:
			draw_line(Vector2(-h + 7.0, y), Vector2(h - 7.0, y), Color("#4b312a"), 4.0)
		draw_line(Vector2(-h + 11, 8), Vector2(h - 11, -76), Color("#b18859"), 15.0, true)
		draw_line(Vector2(-h, -84), Vector2(h, -84), Color("#d7a96d"), 4.0, true)
		draw_rect(Rect2(-h, -88, width, 105), Color("#2a2130"), false, 5.0)
	else:
		var slabs := maxi(2, roundi(width / 116.0))
		for i in range(slabs):
			var left := -h + width * i / slabs
			var right := -h + width * (i + 1) / slabs
			var top := -71.0 - (i * 17 % 38)
			var stone := PackedVector2Array([Vector2(left, 14), Vector2(left + 8, top + 31),
				Vector2(left + 29, top), Vector2(right - 17, top + 9), Vector2(right, 17)])
			draw_colored_polygon(stone, Color("#4c495e") if i % 2 == 0 else Color("#3e414f"))
			draw_polyline(stone, Color("#292838"), 5.0, true)
			draw_line(stone[1], stone[2], Color("#7e7588"), 4.0, true)
			draw_line(stone[2], stone[3], Color("#7e7588"), 4.0, true)


func hit(_source: Node) -> void:
	if not breakable or _broken:
		return
	_broken = true
	collision_layer = 0
	hide()
	remove_from_group("breakable")
	Audio.sfx_at("hit_heavy", global_position, -6.0)
	FX.dust(global_position, Color(0.73, 0.53, 0.34, 0.78), 14)
	FX.hit_spark(global_position + Vector2(0, -34), Color(0.93, 0.67, 0.34))
	for i in range(8):
		var wood := Polygon2D.new()
		wood.polygon = PackedVector2Array([Vector2(-9, -6), Vector2(10, -8), Vector2(14, 4), Vector2(-6, 7)])
		wood.color = Color("#a4794e") if i % 2 == 0 else Color("#614330")
		Game.level.add_fx(wood)
		wood.global_position = global_position + Vector2(randf_range(-width * 0.33, width * 0.33), randf_range(-68, -16))
		var end := wood.global_position + Vector2(randf_range(-120, 120), randf_range(-75, 32))
		var t := wood.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
		t.tween_property(wood, "global_position", end, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(wood, "rotation", randf_range(-3, 3), 0.40)
		t.tween_property(wood, "modulate:a", 0.0, 0.30).set_delay(0.14)
		t.chain().tween_callback(wood.queue_free)
	broken.emit(global_position)
	queue_free()

