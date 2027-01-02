extends CanvasLayer
## Elara navigates to the current task independently of Knate's trail.
## All segment checks sweep her actual collision shape, including at corners.
const WAVE := preload("res://assets/characters/heroes/elara_wave.png")
const CHECK_DELAY := 8.0
const WAVE_TIME := 1.36
var waving := 0.0
var check_after := -1.0
var returning := false
var beside := false
var check_origin := Vector2.ZERO
var path_goal := Vector2.ZERO
var visits := 0
const CheckIns := preload("res://src/actors/check_in_lines.gd")
const Poses := preload("res://src/actors/check_in_poses.gd")
var beats := PackedStringArray()
var exchange := []
var turn := 0
var speaker: CharacterBody2D
var listener: CharacterBody2D
var duration := 3.8

const CELL := 48.0
const EXPANSIONS := 22
const LIMIT := 2800
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT,
	Vector2i(1,1), Vector2i(-1,1), Vector2i(1,-1), Vector2i(-1,-1)]
var actor: CharacterBody2D
var destination: Variant
var goal_text := ""
var route: Array[Vector2] = []
var frontier: Array = []
var costs := {}
var previous := {}
var origin := Vector2.ZERO
var best := Vector2i.ZERO
var best_distance := INF
var retry := 0.0
var waiting := false
var corner := false
var wait_time := 0.0
var cooldown := 0.0
var calls := 0
var heading := Vector2.ZERO
var idle := 0.0
var stalled := 0.0
var last_pos := Vector2.ZERO
var speech: Label
var reading := 0.0
var active_frame := 0
var previous_line := ""
const ERRANDS := {
	"breakfast bowls": "Knate, help me get the bowls down.",
	"breakfast table": "Knate! Let's set the table together.",
	"pack three": "Knate, give me a hand with these baskets.",
	"neighbours": "Knate, let's take the baskets to our neighbours.",
	"hens": "Knate! The hens are hungry.",
	"stock the market": "Knate, help me fill our stall.",
	"thank-you": "Come see what they left us, Knate!",
	"kindling": "Knate, can you split this wood with me?",
	"tender herbs": "Knate, let's pick a few tender leaves.",
	"clean the fish": "Knate, help me clean the fish.",
	"cook both": "Knate, come turn the fish.",
	"peel an apple": "Knate, will you peel the apple?",
	"grimoire": "Knate, let's look at your book together.",
	"fallen flowers": "Knate! Help me gather the fallen flowers.",
	"honey cakes": "Knate, let's lay out the cakes.",
	"garland": "Knate, can you hold the other end?",
	"waiting tree": "Knate, come play The Waiting Tree!",
	"bench site": "Where should we put our bench, Knate?",
	"offcuts": "Knate, let's pick up Thorn's offcuts.",
	"bench supports": "Hold this steady for me, Knate?",
	"rice fields": "Knate! Let's get down to the fields.",
	"garden gate": "Through the gate, Knate!",
	"head home": "Knate, let's get home before dark.",
	"sit down": "Knate, come eat with me."
}


# The new art uses the same import scale as Elara's idle atlas.
# Register the boot centers individually so her weight stays planted.
func install_gestures(sprite: AnimatedSprite2D) -> void:
	var frames := sprite.sprite_frames.duplicate(false) as SpriteFrames
	var feet := [[133,445,755,1067], [189,499,812,1129],
		[157,472,784,1098], [158,474,786,1099]]
	var bottoms := [[301,300,301,301],[611,610,610,611],
		[924,924,924,924],[1237,1237,1238,1238]]
	for row in 4:
		var suffix: String = ["left","right","down","up"][row]
		var poses := []
		for col in 4:
			var tex := AtlasTexture.new()
			tex.atlas = WAVE
			tex.filter_clip = true
			var box := Rect2(188*col+5,188*row+4,178,181)
			tex.region = box
			var boot := Vector2(feet[row][col],bottoms[row][col]) * WAVE.get_width()/1254.0
			tex.margin = Rect2((Vector2(91,209) + box.position - boot).round(),Vector2(182,308)-box.size)
			poses.append(tex)
		var wave := "wave_" + suffix
		frames.add_animation(wave)
		frames.set_animation_loop(wave,false)
		frames.set_animation_speed(wave,6.5)
		for frame in [1,2,3,2,3,2,3,2,1]:
			frames.add_frame(wave, poses[frame])
		var concern := "concern_" + suffix
		frames.add_animation(concern)
		frames.add_frame(concern,poses[0])
	sprite.sprite_frames = frames


func stance() -> String:
	if waving > 0: return "wave"
	if beside and reading > 0 and not exchange.is_empty(): return _reaction(actor)
	return "idle"


func _ready() -> void:
	actor = get_parent() as CharacterBody2D
	layer = 6
	speech = ThemeBuilder.label("", 23, Color("fff4d1"), null, 6)
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.hide()
	add_child(speech)


func reset() -> void:
	waving = 0
	returning = false
	beside = false
	check_after = -1
	destination = null
	route.clear()
	frontier.clear()
	costs.clear()
	previous.clear()
	waiting = false
	corner = false
	wait_time = 0
	_end_speech()
	stalled = 0
	retry = 0
	heading = Vector2.ZERO


func _reaction(who: CharacterBody2D) -> String:
	return Poses.pose(beats[turn],who == speaker,duration - reading,reading)


func _end_speech() -> void:
	if is_instance_valid(listener) and listener is Player:
		listener.check_in_pose = ""
	reading = 0
	exchange = []
	speaker = null
	listener = null
	if speech: speech.hide()


func _say_turn() -> void:
	var reply := turn % 2 == 1
	speaker = listener if reply else actor
	var line: String = exchange[turn]
	duration = clampf(1.55 + line.length() * 0.058, 2.35, 5.1)
	reading = duration
	if line.length() > 39:
		var middle := line.length() >> 1
		var left := line.rfind(" ", middle)
		var right := line.find(" ", middle)
		var split := left if middle - left < right - middle else right
		line = line.substr(0, split) + "\n" + line.substr(split + 1)
	speech.text = line
	speech.add_theme_color_override("font_color", Color("ddd3ff") if reply else Color("fff4d1"))
	speech.reset_size()
	speech.modulate.a = 0
	speech.show()


func _process(delta: float) -> void:
	cooldown = maxf(0, cooldown - delta)
	if reading <= 0: return
	if Director.busy or Game.transitioning or UI.menu_open() or Engine.get_physics_frames() > active_frame + 2 or not is_instance_valid(speaker):
		_end_speech()
		return
	reading = maxf(0, reading - delta)
	if reading <= 0:
		turn += 1
		if turn >= exchange.size() or not is_instance_valid(listener):
			_end_speech()
			return
		_say_turn()
	if not exchange.is_empty() and listener is Player:
		if listener.state != Player.State.MOVE or listener.stun > 0 or listener.dead:
			_end_speech()
			return
		listener.check_in_pose = _reaction(listener)
	var view := get_viewport().get_visible_rect().size
	var anchor := speaker.get_global_transform_with_canvas() * Vector2(0, -175)
	var corner := anchor - Vector2(speech.size.x * 0.5, speech.size.y)
	speech.position = corner.clamp(Vector2(18,60), (view - speech.size - Vector2(18,90)).max(Vector2(18,60))).round()
	speech.modulate.a = smoothstep(0,0.28,minf(duration-reading,reading))
	if reading <= 0: speech.hide()


func _line() -> String:
	if corner:
		return "Around the desk, Knate. This way!" if Game.current_level_id == "kitchen" else "This way, Knate! Just around the bend."
	var text := goal_text.to_lower()
	for cue in ERRANDS:
		if cue in text: return ERRANDS[cue]
	if "gather " in text and "willowmere" in text:
		return "Let's head to Willowmere for supper supplies."
	if "flour" in text: return "Knate, over here! The flour's on this side."
	if "berries" in text: return "The berries are over here, Knate."
	if "trout" in text: return "Knate, come help me with the trout."
	if "egg" in text: return "Knate, could you bring me an egg?"
	if "honey" in text: return "This jar here, Knate. For the glaze."
	if "hollis" in text: return "Knate! Hollis is waiting for us."
	if "plant" in text: return "Knate, our next row starts here!"
	if "bank" in text or "dry path" in text: return "Knate, this way! Stick to the dry bank."
	if "willowbark" in text: return "Knate, come meet Elder Willowbark."
	if text.begins_with("gather "):
		var food := text.trim_prefix("gather ").split(" free")[0].split(" or ")[0]
		if food.length() < 24: return "Knate! Let's pick up the " + food + "."
	if text.begins_with("buy "): return "Over here, Knate! Let's try this stall."
	if destination is Vector2:
		match Game.current_level_id:
			"home":
				if destination.distance_to(Game.level.marker("door")) < 150: return "Knate! Come inside, you'll get soaked." if Game.level.arrival_wind() else "This way, Knate. Let's go inside."
				if "willowmere" in text: return "Ready, Knate? Let's head to market."
			"living_room":
				return "Up here, Knate! The kitchen's upstairs." if destination.y < 950 else "Come on, Knate. Let's head out."
			"kitchen":
				if "cook" in text and destination.x > 1500: return "Knate, help me at the stove."
				if destination.x < 450: return "Knate, the stairs are this way."
				if destination.x < 900: return "Knate, come sit with me. Dinner's ready."
				if destination.x > 1580: return "Knate, come help me at the stove."
				return "Knate, let's take everything to the desk."
	return ["Knate! This way!", "Over here, Knate. Can you see me?", "Come on, Knate. I'll wait here."][calls % 3]


func _call_out() -> void:
	_end_speech()
	speaker = actor
	duration = 3.8
	speech.add_theme_color_override("font_color", Color("fff4d1"))
	waving = WAVE_TIME
	check_after = CHECK_DELAY
	speech.text = _line() if calls == 0 else ["I'm right here, Knate.", "Knate, over here!", "Take your time. I'll wait here."][(calls-1)%3]
	if previous_line == speech.text: speech.text = "This way, Knate. Stay close!"
	previous_line = speech.text
	speech.reset_size()
	speech.show()
	speech.modulate.a = 0
	reading = 3.8
	calls += 1
	cooldown = 15.0 if calls == 1 else 28.0


func _clear(a: Vector2, b: Vector2) -> bool:
	var pose := actor.global_transform
	pose.origin = a
	if actor.test_move(pose,b-a): return false
	# A long sweep can miss thin, segment-only room outlines.
	if a.distance_squared_to(b) > CELL * CELL:
		var ray := PhysicsRayQueryParameters2D.create(a,b,Combat.LAYER_WORLD)
		return actor.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
	return true


func _point(cell: Vector2i) -> Vector2:
	return origin + Vector2(cell) * CELL


func _begin_search(at: Vector2) -> void:
	origin = at
	best = Vector2i.ZERO
	best_distance = at.distance_to(path_goal)
	frontier = [[0.0, best, 0.0]]
	costs = {Vector2i.ZERO: 0.0}
	previous.clear()


func _higher(a: Array, b: Array) -> bool:
	return a[0] > b[0]


# Budget the search over physics ticks. A marker may lie inside a wall,
# on a shopkeeper or beyond an exit, so stop at an accessible approach.
func _expand() -> void:
	for iteration in EXPANSIONS:
		if frontier.is_empty() or costs.size() >= LIMIT: break
		var entry: Array = frontier.pop_back()
		var cell: Vector2i = entry[1]
		if entry[2] > costs[cell]: continue
		var here := _point(cell)
		var gap := here.distance_to(path_goal)
		if gap < best_distance:
			best_distance = gap
			best = cell
		if (gap <= 100 and not returning) or (gap < 600 and _clear(here,path_goal)):
			best = cell
			break
		for dir in DIRECTIONS:
			var next: Vector2i = cell + dir
			var cost: float = entry[2] + Vector2(dir).length() * CELL
			if costs.get(next, INF) <= cost: continue
			var p := _point(next)
			if not _clear(here,p): continue
			costs[next] = cost
			previous[next] = cell
			var candidate := [cost + 1.12 * p.distance_to(path_goal), next, cost]
			frontier.insert(frontier.bsearch_custom(candidate, _higher), candidate)
		if iteration == EXPANSIONS-1 and not frontier.is_empty(): return
	frontier.clear()
	var end := best
	while end != Vector2i.ZERO:
		route.push_front(_point(end))
		end = previous[end]
	if _clear(_point(best),path_goal):
		route.append(path_goal)
	retry = 1.5 if route.is_empty() else 0.0
	costs.clear()
	previous.clear()


func _toward_goal(at: Vector2) -> Vector2:
	if at.distance_to(path_goal) <= 96 and not returning: return Vector2.ZERO
	if route.is_empty() and frontier.is_empty() and retry <= 0:
		if _clear(at, path_goal):
			route.append(path_goal)
		else:
			_begin_search(at)
	if not frontier.is_empty(): _expand()
	while not route.is_empty() and at.distance_to(route.front()) < 16:
		route.pop_front()
	if route.is_empty(): return Vector2.ZERO
	for i in range(mini(5,route.size()-1),0,-1):
		if _clear(at,route[i]):
			for skipped in i: route.pop_front()
			break
	var toward: Vector2 = route.front() - at
	var remaining := toward.length() if returning else maxf(0, at.distance_to(path_goal)-84)
	return toward.normalized() * minf(1, minf(toward.length(), remaining)/48.0)


func _retarget(point: Vector2) -> void:
	path_goal = point
	route.clear()
	frontier.clear()
	retry = 0
	stalled = 0
	waiting = false
	corner = false
	wait_time = 0


func _visit(knate: CharacterBody2D, delta: float) -> Vector2:
	var here := actor.global_position
	if beside: return Vector2.ZERO
	if here.distance_to(knate.global_position) <= 112 and _clear(here,knate.global_position):
		returning = false
		beside = true
		visits += 1
		_end_speech()
		exchange = CheckIns.take()
		if not exchange.is_empty():
			listener = knate
			beats = Poses.BEATS[CheckIns.LINES.find_key(exchange)].split(" ")
			Poses.install(actor.sprite,true)
			Poses.install(knate.sprite,false)
			if knate.velocity.length() < 1: knate.face(actor)
			turn = 0
			_say_turn()
		return Vector2.ZERO
	var step := _toward_goal(here)
	if here.distance_to(last_pos) < 0.4 and step.length() > 0.1:
		stalled += delta
		if stalled > 0.35: _retarget(knate.global_position)
	else: stalled = 0
	last_pos = here
	return step * 0.64


func drive(knate: CharacterBody2D, delta: float) -> Vector2:
	# A scripted walk or fight may have ended at a different position.
	if active_frame and Engine.get_physics_frames() > active_frame + 2:
		reset()
	active_frame = Engine.get_physics_frames()
	var at := actor.global_position
	var separation := at - knate.global_position
	var gap := separation.length()
	var goal = Game.objective
	if goal != destination:
		reset()
		destination = goal
		if goal is Vector2: _retarget(goal)
		calls = 0
		cooldown = minf(cooldown, 4.0)
	goal_text = Game.objective_text
	retry = maxf(0,retry-delta)
	if knate.velocity.length() > 28:
		heading = knate.velocity.normalized()
		idle = 0
	else: idle += delta
	waving = maxf(0,waving-delta)
	if returning or beside:
		if knate.global_position.distance_to(check_origin) < 32:
			return _visit(knate,delta)
		returning = false
		beside = false
		_end_speech()
		_retarget(destination if destination is Vector2 else Vector2.ZERO)
		cooldown = 10.0
		calls = 0
	if check_after >= 0:
		if idle < 0.1 or gap < 85:
			check_after = -1
			wait_time = 0
			waving = 0
			reading = minf(reading,0.3)
		else:
			check_after -= delta
			if check_after <= 0:
				check_origin = knate.global_position
				returning = true
				_retarget(check_origin)
				return _visit(knate,delta)
	var limit := clampf(get_viewport().get_visible_rect().size.y * 0.36 / maxf(actor.get_canvas_transform().get_scale().y,0.1), 180, 315)
	var ahead := true
	if destination is Vector2:
		ahead = at.distance_to(destination) <= knate.global_position.distance_to(destination) + 24
	elif heading != Vector2.ZERO:
		ahead = separation.dot(heading) > 0
	if corner and gap < 86:
		corner = false
		waiting = false
	elif waiting and not corner and (gap < limit * 0.52 or (not ahead and idle < 0.35)):
		waiting = false
	if gap >= limit - 18 and (ahead or (idle > 0.35 and separation.dot(actor.velocity) > 0)):
		waiting = true
	var arrived := destination is Vector2 and at.distance_to(destination) <= 96
	if waiting or arrived or (idle > 1.0 and not destination is Vector2):
		if gap > (92 if corner else 135) and idle > 0.45:
			wait_time += delta
			if wait_time >= 1.35 and cooldown <= 0 and calls < 3: _call_out()
		else: wait_time = 0
		return Vector2.ZERO
	wait_time = 0
	if reading > 0 and gap < 142: reading = minf(reading,0.3)
	if destination is Vector2:
		var motion := _toward_goal(at)
		# Brake before turning out of sight. Knate needs to reach the
		# same corner before he can walk directly toward the next one.
		if gap > 102 and motion.length_squared() > 0.04 and _clear(knate.global_position,at):
			var look := at + motion.normalized() * 40
			if not _clear(knate.global_position,look) and _clear(at,look):
				corner = true
				waiting = true
				return Vector2.ZERO
		if motion.length() > 0.2 and at.distance_to(last_pos) < 0.45:
			stalled += delta
			if stalled > 0.4:
				route.clear()
				stalled = 0
		else: stalled = 0
		last_pos = at
		if ahead:
			var pace := clampf(knate.velocity.length()/455.0,0.0,0.9)
			motion *= clampf(pace + (limit * 0.72 - gap) / 120.0,0.36,1.0) if idle < 0.15 else clampf((limit-gap)/70.0,0.38,1.0)
		return motion
	# Free exploration has no destination. Scout along the player's
	# chosen bearing and yield at obstructions instead of pushing into them.
	if heading == Vector2.ZERO: return Vector2.ZERO
	for angle in [0.0,0.55,-0.55]:
		var point := knate.global_position + heading.rotated(angle) * 174
		if _clear(knate.global_position, point) and _clear(at, point):
			var move := point-at
			return move.limit_length(56)/56.0 if move.length() > 12 else Vector2.ZERO
	return Vector2.ZERO
