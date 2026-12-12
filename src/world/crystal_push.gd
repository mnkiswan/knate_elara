extends Node2D
## Runs after Player moves, so only physical contact starts a push.
const BRACE := 0.32
const SLIDE := 0.42

var plates: Array[PressurePlate]
@onready var actor := get_parent() as Player
var block: PushBlock
var direction := Vector2.ZERO
var pressure := 0.0
var stopped := false
var started := false
var rest_pose: Transform2D


func _ready() -> void:
	process_physics_priority = actor.process_physics_priority + 1
	visible = false


func _physics_process(delta: float) -> void:
	if actor.state != Player.State.MOVE or actor.scripted or Director.busy or not actor.controls_enabled or actor.stun > 0:
		_release()
		return
	var input := actor.move_input
	if input.length() < 0.5 or (block and input.normalized().dot(direction) < 0.85):
		_release()
		return
	var contact: PushBlock
	var axis := Vector2.ZERO
	for i in actor.get_slide_collision_count():
		var hit := actor.get_slide_collision(i)
		var candidate := hit.get_collider() as PushBlock
		if not candidate or candidate.locked:
			continue
		var normal := -hit.get_normal()
		axis = Vector2(signf(normal.x), 0) if absf(normal.x) > absf(normal.y) else Vector2(0, signf(normal.y))
		if normal.dot(axis) > 0.94 and input.normalized().dot(axis) > 0.85:
			contact = candidate
			break
	# The tween runs after physics. A fractional gap can appear between steps.
	if not contact and block and not block.locked:
		var gap := block.global_position - actor.global_position
		var reach := 66.0 if direction.x else 54.0
		if absf(gap.dot(direction) - reach) < 7.0 and absf(gap.cross(direction)) < 42.0:
			contact = block
			axis = direction
	if not contact:
		_release()
		return
	if contact != block or axis != direction:
		_release()
		block = contact
		direction = axis
		rest_pose = actor.sprite.transform
		visible = true
		queue_redraw()
	actor.set_facing(direction)
	# Keep enough speed to follow the stone, without drifting on release.
	actor.velocity = direction * (block.step / SLIDE if block.is_sliding() else 0.0)
	pressure += delta
	if pressure >= BRACE and not stopped and not block.is_sliding():
		if started:
			for plate in plates:
				if block.global_position.distance_to(plate.global_position) < 1.0:
					stopped = true
		if not stopped:
			started = true
			block.slide(direction, SLIDE)
			stopped = not block.is_sliding()
	var effort := smoothstep(0.0, BRACE, pressure)
	var stride := sin((pressure - BRACE) * TAU / SLIDE) if block.is_sliding() else 0.0
	var body := actor.sprite
	body.speed_scale = 0.72 if block.is_sliding() else 0.0
	body.skew = direction.x * (0.06 + 0.12 * effort + 0.02 * stride)
	body.scale.y = rest_pose.get_scale().y * (1.0 - 0.14 * effort + 0.025 * stride)
	body.position = rest_pose.origin + Vector2(-direction.x * 19.0, direction.y * 5.0) * effort + Vector2(0, 2.0 * stride)


func _release() -> void:
	if not visible:
		return
	visible = false
	actor.sprite.skew = 0.0
	actor.sprite.transform = rest_pose
	actor.sprite.speed_scale = 1.0
	if actor.state == Player.State.MOVE and not actor.scripted:
		actor.velocity = Vector2.ZERO
	block = null
	pressure = 0.0
	stopped = false
	started = false


func _draw() -> void:
	if actor.character_id != "knate":
		return
	# The rear view already shows the shoulders and the sword across his back.
	if direction.x != 0:
		_arm(Vector2(-13, -39), Vector2(16, -31), Vector2(49, -49), direction.x)
	elif direction == Vector2.DOWN:
		for side in [-1, 1]:
			_arm(Vector2(42, -43), Vector2(47, -25), Vector2(32, -16), side)


func _arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, side: float) -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	var sleeve := PackedVector2Array([shoulder, elbow, hand.lerp(elbow, 0.3)])
	for i in 3:
		var shade: Color = [Color("110b1a"), Color("552281"), Color("ac60c9")][i]
		var width := 24.0 - i * 5.0
		draw_polyline(sleeve, shade, width, true)
		for point in sleeve:
			draw_circle(point, width * 0.5, shade, true, -1, true)
	draw_circle(hand, 10, Color("100b18"), true, -1, true)
	draw_circle(hand, 7, Color("42364e"), true, -1, true)
