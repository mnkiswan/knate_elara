class_name PressurePlate
extends Area2D
## Lights up when a push-block (or the player, if allowed) rests on it.

signal changed(pressed: bool)

@export var accepts_player := false
var pressed := false
var _glow: Sprite2D
var _base: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Combat.LAYER_BLOCK | (Combat.LAYER_PLAYER if accepts_player else 0)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 40)
	cs.shape = r
	add_child(cs)
	_base = Sprite2D.new()
	_base.texture = preload("res://assets/props/plate.png")
	_base.z_index = -8
	add_child(_base)
	_glow = Sprite2D.new()
	_glow.texture = FX.soft_tex()
	_glow.modulate = Color(0.6, 0.4, 1.0, 0.0)
	_glow.scale = Vector2(2.2, 1.4)
	_glow.z_index = -7
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	add_child(_glow)


func _physics_process(_d: float) -> void:
	_refresh()


func _refresh() -> void:
	var now := false
	for b in get_tree().get_nodes_in_group("push_blocks"):
		if (b as Node2D).global_position.distance_to(global_position) < 44.0:
			now = true
	if accepts_player and Game.player and (Game.player as Node2D).global_position.distance_to(global_position) < 44.0:
		now = true
	if now == pressed:
		return
	pressed = now
	Audio.sfx_at("plate_on" if pressed else "plate_off", global_position, -4.0)
	create_tween().tween_property(_glow, "modulate:a", 0.85 if pressed else 0.0, 0.25)
	changed.emit(pressed)
