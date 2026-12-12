extends Node2D

const ARROW := preload("res://assets/levels/castle_bow1/arrow.png")
const SPEED := 650.0
const RANGE_Y := 1424.0
const WARNING := 0.55
const PERIOD := 3.4

@export var delay := 0.0
var elapsed := 0.0
var spent := false

func _ready() -> void:
	elapsed = -delay

func _physics_process(delta: float) -> void:
	var player := Game.player as Player
	if Game.transitioning or Director.busy or not is_instance_valid(player) or player.dead:
		return
	elapsed += delta
	if elapsed >= PERIOD:
		elapsed -= PERIOD
		spent = false
	queue_redraw()
	if elapsed < WARNING or spent:
		return
	if elapsed - delta < WARNING:
		Audio.sfx_at("whoosh", global_position, -9.0)
	var tip := (elapsed - WARNING) * SPEED
	var target := to_local(player.global_position) - Vector2(0, 40)
	if absf(target.x) <= 18.0 and target.y >= 0 and target.y <= RANGE_Y \
			and target.y >= tip - SPEED * delta - 14 and target.y <= tip + 14:
		spent = true
		var hit := Combat.Hit.new()
		hit.damage = 1
		hit.direction = Vector2.DOWN
		hit.knockback = 0.0
		hit.stun = 0.1
		player.take_hit(hit)

func _draw() -> void:
	if elapsed < 0 or spent:
		return
	if elapsed < WARNING:
		var pulse := elapsed / WARNING
		draw_circle(Vector2.ZERO, 12, Color(1, 0.28, 0.06, pulse * 0.45))
		draw_circle(Vector2.ZERO, 2 + pulse * 4, Color(1, 0.78, 0.36, pulse))
		return
	# Reveal the arrow from the socket and clip its tail at the pit.
	var tip := (elapsed - WARNING) * SPEED
	var top := maxf(0, tip - 114)
	var height := minf(tip, RANGE_Y) - top
	if height > 0:
		draw_texture_rect_region(ARROW, Rect2(-18, top, 36, height),
				Rect2(28, 141 - tip + top, 36, height))
