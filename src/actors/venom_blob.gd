class_name VenomBlob
extends Projectile
## The Venom Spitter's glob. Flies to where the player stood; if it misses,
## it splashes into a poison puddle that stings anyone standing in it.

const PUDDLE_TIME := 3.0
const PUDDLE_RADIUS := 62.0


func _physics_process(delta: float) -> void:
	if not _spent and _life + delta > lifetime:
		_splash()
	super._physics_process(delta)


func _on_body(b: Node) -> void:
	if not _spent and (wall_grace <= 0.0 or _life > wall_grace):
		# Splash just in front of the wall, not inside it.
		global_position -= velocity.normalized() * 30.0
		_splash()
	super._on_body(b)


func _splash() -> void:
	_spent = true
	if Game.level == null or not is_instance_valid(Game.level):
		queue_free()
		return
	var puddle := VenomPuddle.new()
	puddle.source = source
	puddle.radius = PUDDLE_RADIUS
	puddle.life = PUDDLE_TIME
	Game.level.add_actor(puddle, global_position + Vector2(0, 26))
	Audio.sfx_at("sizzle", global_position, -8.0)
	queue_free()
