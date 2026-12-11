class_name PushBlock
extends StaticBody2D
## Sokoban-style stone block. Lean into it for a moment to slide it one step.

signal moved

@export var step := 96.0
@export var texture: Texture2D
@export var region := Rect2()

var _push_t := 0.0
var _moving := false
var _sprite: Sprite2D
var origin := Vector2.ZERO
var locked := false


func _ready() -> void:
	add_to_group("push_blocks")
	collision_layer = Combat.LAYER_BLOCK | Combat.LAYER_WORLD
	collision_mask = Combat.LAYER_WORLD
	origin = global_position
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	if region.size != Vector2.ZERO:
		_sprite.region_enabled = true
		_sprite.region_rect = region
	_sprite.offset = Vector2(0, -36)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 60)
	cs.shape = r
	cs.position = Vector2(0, -6)
	add_child(cs)


func _physics_process(delta: float) -> void:
	var p := Game.player as CharacterBody2D
	if p == null or _moving or locked:
		return
	var to := global_position - p.global_position
	var inp: Vector2 = p.get("move_input")
	var dir := Vector2.ZERO
	if absf(to.x) > absf(to.y):
		dir = Vector2(signf(to.x), 0)
	else:
		dir = Vector2(0, signf(to.y))
	if to.length() < 110.0 and inp.length() > 0.5 and inp.normalized().dot(dir) > 0.8:
		_push_t += delta
		if _push_t > 0.35:
			_push_t = 0.0
			_try_move(dir)
	else:
		_push_t = 0.0


func _try_move(dir: Vector2) -> void:
	var motion := dir * step
	if test_move(global_transform, motion):
		Audio.sfx_at("thud", global_position, -6.0)
		return
	_moving = true
	Audio.sfx_at("stone_drag", global_position)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(self, "global_position", global_position + motion, 0.28).set_trans(Tween.TRANS_QUAD)
	await t.finished
	FX.dust(global_position + Vector2(0, 20), Color(0.6, 0.55, 0.5, 0.6), 6)
	_moving = false
	moved.emit()


func reset_to_origin() -> void:
	global_position = origin
