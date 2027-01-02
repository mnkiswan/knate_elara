extends Sprite2D
## Follow the combat animation clock so telegraphs and the hit frame stay in sync.
const NORTH := preload("res://assets/levels/prologue/cast/vanguard_north.png")
const MELEE := preload("res://assets/levels/prologue/cast/vanguard_melee.png")
const FEET := [Vector2(256,438), Vector2(250,430), Vector2(256,436),
	Vector2(260,444),Vector2(266,441),Vector2(232,441)]
const SIDE := [Vector2(255,475), Vector2(218,449), Vector2(164,444),
	Vector2(252,462),Vector2(218,448),Vector2(164,444)]
var guard: Enemy
var row := 0
var stride := 0.0
var fall := 0.0


func _ready() -> void:
	guard = get_parent()
	guard.sprite.self_modulate.a = 0.0
	material = guard.sprite.material
	row = 3 if guard.guard_role == "executioner" else 0
	texture = NORTH
	hframes = 3
	vframes = 2
	_process(0.0)


func _process(delta: float) -> void:
	var moving := guard.state == Enemy.S.CHASE and guard.velocity.length() > 60
	var north := guard.dir_name == "up"
	var side := guard.dir_name in ["left","right"]
	var readying := guard.state == Enemy.S.WINDUP or guard._guard_brace > 0.0
	var striking := guard.state == Enemy.S.ATTACK
	if moving:
		stride += delta * 9.0
	if guard.dead:
		fall = minf(1.0,fall+delta*2.2)
	var col := 0
	if north:
		col = (int(stride)%2 if moving else 0)
		if readying and not moving:
			col = 2
	elif side:
		col = 2 if striking and guard.sprite.frame >= 1 else 1
	texture = NORTH if north else MELEE
	frame = row + col
	flip_h = guard.dir_name == "left"
	var pivot: Vector2 = FEET[frame] if north else SIDE[frame]
	offset = Vector2(256,256)-pivot
	if flip_h:
		offset.x *= -1
	var bob := absf(sin(stride*PI)) if moving else 0.0
	position.y = -bob*7.0
	scale = Vector2.ONE * (0.42 if north or side else 0.38)
	var sign_x := -1.0 if flip_h else 1.0
	rotation = sign_x * (0.05*sin(stride*PI) if moving else 0.0)
	if readying and not moving:
		rotation -= sign_x*0.13
	if striking:
		rotation += sign_x*0.19
	if guard.stun > 0:
		rotation = -sign_x*0.27
	if guard.dead:
		rotation = (1.48 if guard._guard_fall_right else -1.48)*smoothstep(0.0,1.0,fall)
		position.y = -28.0*sin(fall*PI)
