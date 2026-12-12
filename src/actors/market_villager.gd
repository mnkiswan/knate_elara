extends Resident
## Four painted directions per row, aligned to the soles of the boots.
const ATLAS := preload("res://assets/characters/villagers/market_folk.png")
const TOP := [59, 474, 864]
const SOLE := [405, 790, 1189]
const HEIGHT := [168.0, 158.0, 162.0]


func _ready() -> void:
	var body := Sprite2D.new()
	body.name = "Body"
	_setup_art(body)
	add_child(body)
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22
	feet.shape = circle
	feet.position.y = -6
	add_child(feet)
	super._ready()
	_turn(Vector2.DOWN)


func _setup_art(body: Sprite2D) -> void:
	body.texture = ATLAS
	body.region_enabled = true
	body_height = HEIGHT[look]
	body.scale = Vector2.ONE * body_height / (SOLE[look] - TOP[look])
	body.offset.y = -(SOLE[look] - TOP[look]) * 0.5 + 4


func _turn(direction: Vector2) -> void:
	var column := 0 if direction.y >= 0 else 2
	if absf(direction.x) > absf(direction.y):
		column = 1 if direction.x < 0 else 3
	_body.flip_h = false
	_body.region_rect = Rect2(column * 314 + 14, TOP[look], 286, SOLE[look] - TOP[look] + 8)


func _animate(delta: float) -> void:
	super._animate(delta)
	if move_input.length_squared() > 0.01:
		_turn(move_input)
	elif is_instance_valid(Game.player) and global_position.distance_to(Game.player.global_position) < 225:
		_turn(Game.player.global_position - global_position)
	else:
		_turn(Vector2.DOWN)
