class_name VenomPuddle
extends Node2D
## A short-lived pool of spitter venom on the ground. Stings the player team
## (1 damage, little knockback) while they stand in it; the player's own hurt
## i-frames keep it from stacking.

var source: Node = null
var radius := 62.0
var life := 3.0
var team := 1   ## Combat.strike reads the attacker's team

var _t := 0.0
var _tick_t := 0.35


func _ready() -> void:
	z_index = -1
	scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	FX.dust(global_position, Color(0.75, 0.35, 0.95, 0.8), 8)


func _draw() -> void:
	var fade := clampf((life - _t) / 0.6, 0.0, 1.0)
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var wob := 1.0 + 0.12 * sin(a * 3.0 + _t * 2.0)
		pts.append(Vector2(cos(a) * radius * wob, sin(a) * radius * 0.42 * wob))
	draw_colored_polygon(pts, Color(0.55, 0.18, 0.75, 0.55 * fade))
	draw_circle(Vector2(-radius * 0.3, -3), radius * 0.16, Color(0.95, 0.55, 1.0, 0.6 * fade))
	draw_circle(Vector2(radius * 0.25, 4), radius * 0.1, Color(0.5, 0.85, 1.0, 0.5 * fade))


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= life:
		queue_free()
		return
	_tick_t -= delta
	if _tick_t <= 0.0 and _t < life - 0.4:
		_tick_t = 0.45
		Combat.strike(self, global_position, radius * 0.85, 1, 90.0)
