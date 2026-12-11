class_name Pickup
extends Area2D
## Collectible that bobs, gets magnetised toward the player and pops on collect.

signal collected(item: String)

@export var item := "heart"
@export var amount := 1
@export var texture: Texture2D
@export var tex_scale := 1.0
@export var heal := 0
@export var quest_id := ""
@export var magnet := true

var _sprite: Sprite2D
var _t := 0.0
var _taken := false


func _ready() -> void:
	collision_layer = Combat.LAYER_TRIGGER
	collision_mask = Combat.LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 46.0
	cs.shape = c
	add_child(cs)
	var sh := Sprite2D.new()
	sh.texture = FX.soft_tex()
	sh.modulate = Color(0, 0, 0, 0.3)
	sh.scale = Vector2(0.8, 0.3)
	add_child(sh)
	_sprite = Sprite2D.new()
	_sprite.texture = texture if texture else _heart_tex()
	_sprite.scale = Vector2.ONE * tex_scale
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = FX.soft_tex()
	glow.modulate = Color(1, 0.85, 0.6, 0.35)
	glow.scale = Vector2(1.4, 1.4)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	_sprite.add_child(glow)
	body_entered.connect(_on_body)
	_t = randf() * TAU
	scale = Vector2(0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _heart_tex() -> Texture2D:
	return load("res://assets/ui/heart.png")


func _physics_process(delta: float) -> void:
	_t += delta
	if _sprite:
		_sprite.position.y = -40.0 + sin(_t * 3.0) * 8.0
	if magnet and Game.player and not _taken:
		var d := (Game.player as Node2D).global_position.distance_to(global_position)
		if d < 170.0:
			global_position = global_position.move_toward((Game.player as Node2D).global_position, (900.0 - d * 3.0) * delta)


func _on_body(b: Node) -> void:
	if _taken or b != Game.player:
		return
	_taken = true
	if heal > 0 and b.has_method("heal"):
		b.heal(heal)
		Audio.sfx("heal", -2.0)
	else:
		Game.add_item(item, amount)
		Audio.sfx("pickup", -2.0)
	if quest_id != "":
		Quests.progress(quest_id, amount)
	collected.emit(item)
	FX.hit_spark(global_position + Vector2(0, -40), Color(1, 0.9, 0.6))
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
	t.tween_property(self, "scale", Vector2.ZERO, 0.15)
	t.tween_callback(queue_free)
