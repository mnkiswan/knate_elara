class_name BerryBush
extends Node2D
## Harvestable bush (uses the cherry-bush art: left half bare, right half laden).

signal harvested

@export var berries := 2
@export var quest_id := "berries"

var _sprite: Sprite2D
var _inter: Interactable
var _tex: Texture2D = preload("res://assets/props/cherry_bush.png")


func _ready() -> void:
	add_to_group("bushes")
	_sprite = Sprite2D.new()
	_sprite.texture = _tex
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(256, 0, 256, 256)
	_sprite.offset = Vector2(0, -110)
	_sprite.scale = Vector2(0.62, 0.62)
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.collision_layer = Combat.LAYER_WORLD
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 55.0
	cs.shape = c
	cs.position = Vector2(0, -20)
	body.add_child(cs)
	add_child(body)
	_inter = Interactable.new()
	_inter.prompt = "Pick berries"
	_inter.prompt_height = 150.0
	_inter.radius = 150.0
	add_child(_inter)
	_inter.interacted.connect(_pick)


func _pick(_by: Node) -> void:
	if berries <= 0:
		return
	_inter.set_enabled(false)
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(0.68, 0.56), 0.08)
	t.tween_property(_sprite, "scale", Vector2(0.62, 0.62), 0.18).set_trans(Tween.TRANS_BACK)
	Audio.sfx("rustle")
	for i in berries:
		var p: Pickup = load("res://scenes/world/berry_pickup.tscn").instantiate()
		p.quest_id = quest_id
		Game.level.add_actor(p, global_position + Vector2(randf_range(-70, 70), randf_range(30, 70)))
	berries = 0
	_sprite.region_rect = Rect2(0, 0, 256, 256)
	harvested.emit()
