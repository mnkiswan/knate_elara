class_name Barrier
extends StaticBody2D
## Gate / bars / door that blocks the way until opened (slides, fades or shatters).

signal opened

@export var size := Vector2(200, 60)
@export var texture: Texture2D
@export var region := Rect2()
@export var tex_offset := Vector2.ZERO
@export var tex_scale := Vector2.ONE
@export var open_style := "fade"   # fade | shatter | slide
@export var is_open := false

var _sprite: Sprite2D
var _cs: CollisionShape2D


func _ready() -> void:
	collision_layer = Combat.LAYER_WORLD
	_cs = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_cs.shape = r
	add_child(_cs)
	if texture:
		_sprite = Sprite2D.new()
		_sprite.texture = texture
		if region.size != Vector2.ZERO:
			_sprite.region_enabled = true
			_sprite.region_rect = region
		_sprite.offset = tex_offset
		_sprite.scale = tex_scale
		add_child(_sprite)
	if is_open:
		_cs.disabled = true
		visible = false


func open() -> void:
	if is_open:
		return
	is_open = true
	_cs.set_deferred("disabled", true)
	match open_style:
		"shatter":
			Audio.sfx_at("metal_break", global_position)
			Game.shake(0.5)
			FX.hit_spark(global_position + Vector2(0, -60), Color(0.9, 0.9, 1.0), true)
			FX.dust(global_position, Color(0.5, 0.5, 0.55, 0.8), 18)
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.25)
		"slide":
			Audio.sfx_at("gate_open", global_position)
			var t2 := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			t2.tween_property(self, "position:y", position.y - size.y - 40.0, 1.0).set_trans(Tween.TRANS_QUAD)
			t2.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
		_:
			Audio.sfx_at("gate_open", global_position)
			create_tween().tween_property(self, "modulate:a", 0.0, 0.6)
	opened.emit()
