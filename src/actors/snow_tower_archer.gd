extends Node2D
## A rebel archer on a watchtower during the night raid. Stationary: shoots the
## nearest raider in range every few seconds. Not an Actor, so raiders ignore it.

const Motion = preload("res://src/actors/snow_motion.gd")
const ARROW := preload("res://assets/fx/arrow.png")

@export var sheet: Texture2D
@export var reach := 950.0
@export var cooldown := 1.7
@export var damage := 3

var _cd := 0.8
var _sprite: AnimatedSprite2D


func _ready() -> void:
	_sprite = Motion.make_sprite(sheet, 150.0)
	add_child(_sprite)
	var platform := Polygon2D.new()
	platform.color = Color("#5b3a24")
	platform.polygon = PackedVector2Array([Vector2(-70, -4), Vector2(70, -4), Vector2(60, 22), Vector2(-60, 22)])
	platform.show_behind_parent = true
	add_child(platform)
	move_child(platform, 0)


func _physics_process(delta: float) -> void:
	if Director.busy or Game.level == null:
		return
	_cd -= delta
	if _cd > 0.0:
		return
	var best: Node2D = null
	var best_d := reach
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.get("dead"):
			var d := global_position.distance_to((e as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = e
	if best == null:
		return
	_cd = cooldown
	var from := global_position + Vector2(0, -90)
	var aim := (best.global_position + Vector2(0, -60)) - from
	var arrow := Projectile.new()
	arrow.team = 0
	arrow.speed = 980.0
	arrow.damage = damage
	arrow.source = self
	Game.level.add_fx(arrow)
	arrow.setup(from + aim.normalized() * 30.0, aim, ARROW, Color("#f0d9aa"), 0.56)
	Audio.sfx_at("swing", global_position, -10.0)
