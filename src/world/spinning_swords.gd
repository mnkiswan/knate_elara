extends Sprite2D
## Position is the first point of the rail. Travel is the relative end point.
@export var travel := Vector2.ZERO
@export_range(1, 600) var speed := 180.0
@export_range(0, 1) var phase := 0.0
@export_range(0.5, 6.0) var spins_per_second := 2.6
@export_range(1, 6) var damage := 1

# Red-hub animation. Each frame stores the crop, hub offset and blade tips.
const POSES := [
	[Rect2(0, 0, 608, 674), Vector2(-254, -371), Vector2(0, -230), Vector2(0, 165)],
	[Rect2(608, 0, 562, 674), Vector2(-260, -371), Vector2(-78, -217), Vector2(56, 151)],
	[Rect2(1170, 0, 580, 674), Vector2(-310, -371), Vector2(-151, -179), Vector2(103, 121)],
	[Rect2(1750, 0, 635, 674), Vector2(-367, -371), Vector2(-200, -119), Vector2(139, 87)],
	[Rect2(2385, 0, 715, 674), Vector2(-361, -371), Vector2(-151, 25), Vector2(224, -48)],
	[Rect2(3100, 0, 740, 674), Vector2(-357, -371), Vector2(-137, 77), Vector2(199, -121)],
	[Rect2(3840, 0, 663, 674), Vector2(-317, -371), Vector2(-57, 148), Vector2(77, -215)],
]

var origin: Vector2
var elapsed := 0.0
var pose := -1
var touching := false

func _ready() -> void:
	origin = position
	_sample(0.0)
	reset_physics_interpolation()

func _sample(time: float) -> void:
	var distance := phase * 2.0 + time * speed / maxf(travel.length(), 1.0)
	position = origin + travel * pingpong(distance, 1.0)
	var next := floori(fposmod(time * spins_per_second + phase, 1.0) * POSES.size())
	if pose != next:
		pose = next
		region_rect = POSES[pose][0]
		offset = POSES[pose][1]

func _contacts(feet: Vector2) -> bool:
	var tips: Array = POSES[pose]
	var local := to_local(feet)
	var nearest := Geometry2D.get_closest_point_to_segment(local, tips[2], tips[3])
	return ((nearest - local) * scale).length_squared() <= 22.0 * 22.0

func _physics_process(delta: float) -> void:
	var player := Game.player as Player
	if Game.transitioning or Director.busy or not is_instance_valid(player) or player.dead:
		return
	elapsed += delta
	_sample(elapsed)
	var feet := player.global_position
	if not _contacts(feet):
		touching = false
	elif not touching:
		touching = true
		var hit := Combat.Hit.new()
		hit.damage = damage
		hit.direction = global_position.direction_to(feet)
		hit.knockback = 0.0
		hit.stun = 0.1
		player.take_hit(hit)
