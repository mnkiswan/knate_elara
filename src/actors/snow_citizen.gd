extends NPC
## A local, collision-aware routine for villagers, friendly guards and wildlife.

const Motion = preload("res://src/actors/snow_motion.gd")

enum Routine { PATROL, WORKER, GUIDE, WEARY, HOUND, HARE, SPIRIT }
enum State { IDLE, WALK, WORK, TALK, REST, APPROACH, FLEE, FOLLOW, RETURN_HOME }

@export var sheet: Texture2D
@export var routine: Routine = Routine.WORKER
@export var workspace_style := 0
@export var roam_distance := 170.0
@export var action_position := Vector2.INF
@export var angry := false

var state := State.IDLE
var home := Vector2.ZERO
var destination := Vector2.ZERO
var _speaker: Node2D
var _timer := 0.18
var _stuck := 0.0
var _route_index := 0


func _ready() -> void:
	add_child(Motion.make_sprite(sheet, body_height))
	super._ready()
	var animal := routine in [Routine.HOUND, Routine.HARE]
	Motion.new().install(self, workspace_style, animal)
	interact.highlight = custom_talk
	if not custom_talk and interact._marker:
		interact._marker.hide()
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_PLAYER
	home = global_position
	_route_index = int(home.x + home.y) % 6
	_timer += float(_route_index) * 0.1


func _on_interacted(by: Node) -> void:
	_speaker = by as Node2D
	_enter(State.TALK, 0.42)
	move_input = Vector2.ZERO
	velocity = Vector2.ZERO
	super._on_interacted(by)


func _enter(next: State, duration: float) -> void:
	state = next
	_timer = duration
	_stuck = 0.0


func _tick(delta: float) -> void:
	_timer -= delta
	var hero := Game.player as Node2D
	var distance := global_position.distance_to(hero.global_position) if is_instance_valid(hero) else INF
	if state == State.TALK:
		if is_instance_valid(_speaker):
			set_facing(_speaker.global_position - global_position)
		_hold(delta, "talk")
		if not Director.busy and _timer <= 0.0:
			_speaker = null
			_enter(State.IDLE, 0.75)
		return
	if Director.busy:
		_hold(delta, "rest" if routine == Routine.WEARY else "idle")
		return
	if routine == Routine.HARE and distance < 205.0 and state != State.FLEE:
		_flee_from(hero)
	if routine in [Routine.GUIDE, Routine.HOUND] and state not in [State.APPROACH, State.FOLLOW, State.RETURN_HOME]:
		if distance > 148.0 and distance < 342.0 and global_position.distance_to(home) < roam_distance * 1.5:
			_enter(State.APPROACH if routine == Routine.GUIDE else State.FOLLOW, 1.2)
	match state:
		State.APPROACH, State.FOLLOW:
			if distance <= 140.0 or _timer <= 0.0 or not is_instance_valid(hero):
				_enter(State.IDLE, 0.45)
			else:
				destination = hero.global_position
				_walk(delta, move_speed, "walk")
		State.WALK, State.RETURN_HOME, State.FLEE:
			if global_position.distance_to(destination) <= 17.0 or _timer <= 0.0 or _stuck > 0.22:
				_enter(_activity_state(), 0.75 + float(_route_index % 4) * 0.31)
			else:
				_walk(delta, move_speed * (1.65 if state == State.FLEE else 1.0), "run" if state == State.FLEE else "walk")
		State.WORK:
			var clip := "sniff" if routine == Routine.HOUND else ("talk" if angry else "work")
			_hold(delta, clip)
			if _timer <= 0.0:
				_choose_route()
		State.REST:
			_hold(delta, "rest")
			if _timer <= 0.0:
				_choose_route()
		_:
			_hold(delta, "talk" if angry else "idle")
			if _timer <= 0.0:
				_choose_route()


func _activity_state() -> State:
	if routine == Routine.WEARY and not angry:
		return State.REST
	if routine in [Routine.WORKER, Routine.WEARY, Routine.HOUND, Routine.SPIRIT]:
		return State.WORK
	return State.IDLE


func _hold(delta: float, clip: String) -> void:
	move_input = Vector2.ZERO
	_apply_movement(delta, move_speed)
	play_anim(clip)


func _walk(delta: float, speed: float, clip: String) -> void:
	var previous := global_position
	move_input = (destination - global_position).normalized()
	set_facing(move_input)
	_apply_movement(delta, speed)
	play_anim(clip)
	_stuck = _stuck + delta if previous.distance_to(global_position) < delta * 12.0 else 0.0


func _choose_route() -> void:
	if routine == Routine.SPIRIT or roam_distance <= 0:
		_enter(_activity_state(), 1.25)
		return
	if global_position.distance_to(home) > roam_distance * 1.32 and _can_walk_to(home):
		destination = home
		_enter(State.RETURN_HOME, 2.0)
		return
	if action_position.is_finite() and global_position.distance_to(action_position) > 30.0 and _can_walk_to(action_position):
		destination = action_position
		_enter(State.WALK, 2.5)
		return
	for attempt in range(8):
		_route_index += 1
		var angle := float(_route_index % 8) * TAU / 8.0
		var length := roam_distance * (0.58 if attempt >= 4 else 1.0)
		var point := home + Vector2.from_angle(angle) * length
		if global_position.distance_to(point) > 45.0 and _can_walk_to(point):
			destination = point
			_enter(State.WALK, 2.7)
			return
	_enter(_activity_state(), 0.65)


func _flee_from(hero: Node2D) -> void:
	var away := hero.global_position.direction_to(global_position)
	for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var escape := global_position + away.rotated(angle) * minf(roam_distance, 185.0)
		if escape.distance_to(home) < roam_distance * 2.0 and _can_walk_to(escape):
			destination = escape
			_enter(State.FLEE, 0.86)
			return


func _can_walk_to(point: Vector2) -> bool:
	return not test_move(global_transform, point - global_position)
