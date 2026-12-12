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
	var art := preload("res://assets/props/crate.png") if breakable else preload("res://assets/props/rubble.png")
	var height := 132.0 if breakable else 110.0
	draw_texture_rect(FX.soft_tex(), Rect2(-width * 0.75, -depth * 0.6, width * 1.5, depth * 1.4), false, Color(0,0,0,0.5))
	draw_texture_rect(art, Rect2(-width * 0.5, 18.0 - height, width, height), false)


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
