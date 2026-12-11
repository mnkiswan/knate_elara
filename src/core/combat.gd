class_name Combat
extends RefCounted
## Stateless combat helpers. Hits are resolved with instant shape queries on the
## exact animation frame where the blade connects — reliable and frame-accurate.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_ALLY := 8
const LAYER_PLAYER_HURT := 16
const LAYER_ENEMY_HURT := 32
const LAYER_INTERACT := 64
const LAYER_TRIGGER := 128
const LAYER_BLOCK := 256


class Hit:
	var damage := 1
	var knockback := 380.0
	var direction := Vector2.ZERO
	var source: Node = null
	var stun := 0.22
	var heavy := false
	var element := "physical"


## Damage every opposing hurtbox inside a circle. Returns the actors hit.
static func strike(attacker: Node2D, center: Vector2, radius: float, damage: int,
		knockback := 380.0, heavy := false, exclude: Array = [], check_world := false) -> Array:
	var space := attacker.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = radius
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, center)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var team: int = attacker.get("team") if attacker.get("team") != null else 1
	q.collision_mask = LAYER_ENEMY_HURT if team == 0 else LAYER_PLAYER_HURT
	var hits: Array = []
	for r in space.intersect_shape(q, 24):
		var area: Object = r.collider
		if area == null or not area.has_meta("actor"):
			continue
		var target: Node = area.get_meta("actor")
		if target == attacker or target in hits or target in exclude:
			continue
		if not is_instance_valid(target) or target.get("dead"):
			continue
		if check_world and not clear_world_path(attacker, attacker.global_position, (target as Node2D).global_position):
			continue
		var h := Hit.new()
		h.damage = damage
		h.knockback = knockback
		h.source = attacker
		h.heavy = heavy
		h.direction = ((target as Node2D).global_position - attacker.global_position).normalized()
		if h.direction == Vector2.ZERO:
			h.direction = Vector2.DOWN
		if target.take_hit(h):
			hits.append(target)
	return hits


## Ground-plane visibility, ignoring actors themselves.
static func clear_world_path(actor: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, LAYER_WORLD | LAYER_BLOCK)
	return actor.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Closest living actor of the opposing team within range.
static func nearest_enemy_of(actor: Node2D, max_range := 99999.0) -> Node2D:
	var team: int = actor.get("team")
	var group := "enemies" if team == 0 else "player_team"
	var best: Node2D = null
	var best_d := max_range
	for n in actor.get_tree().get_nodes_in_group(group):
		if n == actor or not is_instance_valid(n) or n.get("dead") or n.get("hidden_ambush"):
			continue
		var d := actor.global_position.distance_to((n as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


static func dir_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y) * 1.05:
		return "right" if v.x > 0 else "left"
	return "down" if v.y >= 0 else "up"


static func dir_vec(name: String) -> Vector2:
	match name:
		"up": return Vector2.UP
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
	return Vector2.DOWN
