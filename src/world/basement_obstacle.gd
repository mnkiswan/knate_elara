extends StaticBody2D
## A basement tutorial prop: cover to steer around, or a crate to smash.

signal broken(point: Vector2)

const SHEET := preload("res://assets/props/basement/palace_obstacles.png")
enum Piece { CRACKED, ROPE, BRACED, LEFT_HEAP, RIGHT_HEAP }
const REGIONS := {
	Piece.CRACKED: Rect2(68, 97, 434, 374),
	Piece.ROPE: Rect2(556, 106, 423, 357),
	Piece.BRACED: Rect2(1032, 106, 433, 365),
	Piece.LEFT_HEAP: Rect2(51, 520, 664, 448),
	Piece.RIGHT_HEAP: Rect2(784, 525, 708, 449),
}

var width := 150.0
var piece := Piece.LEFT_HEAP
var breakable: bool:
	get: return piece in [Piece.CRACKED, Piece.ROPE, Piece.BRACED]
var depth: float:
	get: return 166.0 if breakable else 196.0
var _bounds: Rect2
var _broken := false


func _ready() -> void:
	# Leave a narrow seam between crates and anchor each sprite at its footprint.
	var region: Rect2 = REGIONS[piece]
	var art_width := width * (0.91 if breakable else 1.04)
	var size := region.size * (art_width / region.size.x)
	_bounds = Rect2(Vector2(-size.x * 0.5, depth * 0.54 - size.y if breakable else -size.y * 0.58), size)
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
	var edge := Vector2(clampf(local.x, -width * 0.5, width * 0.5), clampf(local.y, -depth * 0.5, depth * 0.5))
	return local.distance_squared_to(edge) <= radius * radius


func cursor_over(point: Vector2) -> bool:
	return _bounds.grow(8.0).has_point(to_local(point))


func _draw() -> void:
	var region: Rect2 = REGIONS[piece]
	# Follow the irregular stone edges so the gaps between chips still show the floor.
	var cast := _bounds
	cast.position += Vector2(5, 10)
	draw_texture_rect_region(SHEET, cast, region, Color(0.055, 0.025, 0.10, 0.52))
	var tint := Color(0.91, 0.88, 0.91) if breakable else Color(0.78, 0.82, 0.94)
	draw_texture_rect_region(SHEET, _bounds, region, tint)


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
		wood.color = Color("#ad7375") if i % 2 == 0 else Color("#593039")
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
