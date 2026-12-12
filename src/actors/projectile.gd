class_name Projectile
extends Area2D
## Simple straight-flying projectile that damages the opposing team's hurtboxes.

@export var speed := 900.0
@export var damage := 1
@export var lifetime := 2.4
@export var team := 1   # 0 player, 1 enemy

var art_rotation := PI * 0.5
var art_spin := 0.0
var glow_opacity := 0.45
var wall_grace := 0.15
## Height the art flies above the ground. When set, walls are tested along the
## ground line below the projectile instead of with its body, matching how
## actors collide with the world in this top-down view.
var ground_lift := 0.0
var impact_color := Color(0.8, 0.5, 1.0)

var velocity := Vector2.ZERO
var source: Node = null
var _life := 0.0
var _visual: Sprite2D
var _spent := false


func setup(from: Vector2, dir: Vector2, tex: Texture2D, tint := Color.WHITE, scale_f := 1.0) -> void:
	global_position = from
	velocity = dir.normalized() * speed
	rotation = dir.angle()
	var s := Sprite2D.new()
	s.texture = tex
	s.modulate = tint
	s.scale = Vector2.ONE * scale_f
	s.rotation = art_rotation   # art points down → rotate so it faces +X
	add_child(s)
	_visual = s
	var glow := Sprite2D.new()
	glow.texture = FX.soft_tex()
	glow.modulate = Color(tint.r, tint.g * 0.6, 1.0, glow_opacity)
	glow.scale = Vector2(1.6, 0.8)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	add_child(glow)
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	cs.shape = c
	add_child(cs)


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = Combat.LAYER_PLAYER_HURT if team == 1 else Combat.LAYER_ENEMY_HURT
	if ground_lift <= 0.0:
		collision_mask |= Combat.LAYER_WORLD
	area_entered.connect(_on_area)
	body_entered.connect(_on_body)
	z_index = 20


func _physics_process(delta: float) -> void:
	_life += delta
	if _spent:
		return
	if wall_grace <= 0.0:
		# Sweep the flight path so a fast stick cannot cross a thin wall between ticks.
		var ground := Vector2(0, ground_lift)
		var query := PhysicsRayQueryParameters2D.create(global_position + ground, global_position + ground + velocity * delta, Combat.LAYER_WORLD | Combat.LAYER_BLOCK)
		query.hit_from_inside = true
		var obstacle := get_world_2d().direct_space_state.intersect_ray(query)
		if not obstacle.is_empty():
			global_position = obstacle.position - ground
			_on_body(obstacle.collider)
			return
	position += velocity * delta
	if art_spin != 0.0 and is_instance_valid(_visual):
		_visual.rotation += art_spin * delta
	if _life > lifetime:
		queue_free()


func _on_area(a: Area2D) -> void:
	if _spent or not a.has_meta("actor"):
		return
	var target: Node = a.get_meta("actor")
	if not is_instance_valid(target) or target == source:
		return
	var h := Combat.Hit.new()
	h.damage = damage
	h.knockback = 300.0
	h.direction = velocity.normalized()
	h.source = source
	if target.take_hit(h):
		_spent = true
		FX.hit_spark(global_position, impact_color)
		queue_free()


func _on_body(_b: Node) -> void:
	if not _spent and (wall_grace <= 0.0 or _life > wall_grace):
		_spent = true
		FX.dust(global_position, Color(0.6, 0.5, 0.7, 0.6), 4)
		queue_free()
