extends Node2D
## Origin is the first painted socket. Each row sorts separately with the player.
const SPEAR := preload("res://assets/levels/castle_spear1/Spear.png")
const WARNING := 0.65
const RISE := 0.13
const HOLD := 0.62
const FALL := 0.24
const REST := 1.85
const CYCLE := WARNING + RISE + HOLD + FALL + REST

@export_range(1, 20) var columns := 1
@export_range(1, 10) var rows := 1
@export var spacing := Vector2(29.25, 21)
@export_range(0.0, 4.0) var delay := 0.0
@export_range(1, 6) var damage := 1

var elapsed := 0.0
var extension := 0.0
var glow := 0.0
var struck := false

func _ready() -> void:
	elapsed = -delay
	for i in rows:
		var line := Node2D.new()
		line.position.y = i * spacing.y
		add_child(line)
		line.draw.connect(_draw_row.bind(line))

func _physics_process(delta: float) -> void:
	var player := Game.player as Player
	if Game.transitioning or Director.busy or not is_instance_valid(player) or player.dead:
		return
	var before := elapsed
	elapsed += delta
	if elapsed >= CYCLE:
		elapsed -= CYCLE
		struck = false
	if before < WARNING and elapsed >= WARNING:
		var center := to_global(spacing * Vector2(columns-1, rows-1) * 0.5)
		if center.distance_to(player.global_position) < 460.0:
			Audio.sfx_at("hit_armor", center, -9.0)
	_pose(elapsed)
	if struck or extension < 0.3:
		return
	var feet := to_local(player.global_position)
	var area := Rect2(-15, -11, spacing.x*(columns-1)+30, spacing.y*(rows-1)+22)
	if area.has_point(feet):
		var hit := Combat.Hit.new()
		hit.damage = damage
		hit.knockback = 0.0
		hit.stun = 0.1
		struck = player.take_hit(hit)

func _pose(t: float) -> void:
	var height := smoothstep(WARNING, WARNING+RISE, t) * (1.0-smoothstep(WARNING+RISE+HOLD, WARNING+RISE+HOLD+FALL, t))
	var light := 0.0
	if t >= 0.0 and t < WARNING:
		light = 0.35 + 0.45*t/WARNING + 0.2*sin(t*24.0)
	if extension == height and glow == light:
		return
	extension = height
	glow = light
	for line in get_children():
		line.queue_redraw()

func _draw_row(line: Node2D) -> void:
	for i in columns:
		var x := i * spacing.x
		if glow > 0.0:
			line.draw_set_transform(Vector2(x,0), 0, Vector2(1,0.52))
			line.draw_circle(Vector2.ZERO, 12, Color(1,0.2,0.04,glow*0.35))
			line.draw_circle(Vector2.ZERO, 7, Color(1,0.55,0.1,glow))
			line.draw_set_transform(Vector2.ZERO)
		elif extension > 0.0:
			# Reveal only the portion above the floor, keeping the sprite at fixed scale.
			var h := 151.0 * extension
			line.draw_texture_rect_region(SPEAR, Rect2(x-9, 1-h*0.6, 18, h*0.6), Rect2(21, 12, 30, h))
