extends Node
## One instance per planter, only attached on Forest Farm.
const SHEET := preload("res://assets/characters/paddy_plant.png")
const ART := preload("res://assets/levels/forest_farm/props.png")
const EDGES := [0,375,694,1030,1390,1774]
const FEET := [[216,553,900,1256,1598],[209,549,891,1249,1593]]
const BASE := [415,855]
const SCALE := 0.411
var single: Sprite2D
var picking := false
var actor: Actor
var pose: Sprite2D
var wake: Sprite2D
var depth := ShaderMaterial.new()
var surface := ShaderMaterial.new()
var who: int
var wet := false
var foot := 1
var stepping := false
signal footfall(at: Vector2)
var landed := 0
var distance := 0.0
var handful: Node2D
var remaining := 0
var capacity := 0

# Sheet-space hand landmarks, measured from the same foot pivot as the pose.
const GRIP := [
	[Vector2(212,300),Vector2(532,307),Vector2(903,314),Vector2(1264,325),Vector2(1593,322)],
	[Vector2(205,721),Vector2(532,735),Vector2(902,749),Vector2(1246,763),Vector2(1598,766)],
]
const PINCH := [
	[Vector2(502,285),Vector2(781,310),Vector2(1124,402)],
	[Vector2(486,724),Vector2(768,747),Vector2(1116,840)],
]

func _anchor(pixel: Vector2, n: int, direction: int) -> Vector2:
	return (pixel-Vector2(FEET[who][n],BASE[who]))*Vector2(-direction,1)*SCALE

func take_one() -> void:
	picking = remaining > 0

func press_into(pos: Vector2) -> void:
	var settle := single.create_tween().set_parallel()
	settle.tween_property(single,"global_position",pos,0.09).set_trans(Tween.TRANS_SINE)
	settle.tween_property(single,"rotation",0.0,0.09)
	settle.tween_property(single,"scale",Vector2(0.85,0.72),0.09)

func receive(bunch: Node2D, amount: int) -> void:
	handful = bunch
	set_process(true)
	capacity = amount
	remaining = amount
	if remaining == 0: _empty_hands()

func planted() -> void:
	picking = false
	single.hide()
	remaining -= 1
	if remaining == 0: _empty_hands()

func _empty_hands() -> void:
	handful.hide()
	handful.queue_free()
	handful = null
	set_process(wet)

func _hold(n: int, direction: int) -> void:
	if not handful: return
	var carried := remaining - int(picking)
	# Respect the other planter's depth when our rows overlap.
	handful.z_index = 0
	if handful.get_index() < pose.get_index(): actor.move_child(handful,-1)
	handful.visible = carried > 0
	if carried <= 0: return
	var fraction := float(carried)/capacity
	handful.position = _anchor(GRIP[who][n],n,direction) if n >= 0 else Vector2(30*direction,-44)
	handful.scale = Vector2(0.35+fraction*0.65,0.62+fraction*0.38)
	for index in 3:
		var stalk := handful.get_child(index) as Sprite2D
		stalk.rotation = (index-1)*0.42*fraction
		stalk.visible = index == 1 or carried > 1
	handful.get_child(3).visible = carried > 1

func setup(body: Actor, index: int) -> void:
	actor = body
	who = index
	depth.shader = preload("res://shaders/paddy_depth.gdshader")
	depth.set_shader_parameter("submerged",false)
	foot = 1 if who==0 else -1
	surface.shader = preload("res://shaders/paddy_wake.gdshader")
	surface.set_shader_parameter("phase",who*0.63)
	wake = Sprite2D.new()
	wake.texture = FX.soft_tex()
	wake.scale = Vector2(188,64)/wake.texture.get_size()
	wake.position.y = -31
	wake.material = surface
	wake.hide()
	if who < 2:
		pose = Sprite2D.new()
		pose.centered = false
		pose.texture = SHEET
		pose.region_enabled = true
		pose.region_filter_clip_enabled = true
		pose.scale = Vector2.ONE*SCALE
		pose.material = depth
		pose.hide()
		actor.add_child(pose)
		_setup_head()
		single = Sprite2D.new()
		single.texture = ART
		single.region_enabled = true
		single.region_filter_clip_enabled = true
		single.region_rect = Rect2(1218,0,41,39)
		single.offset.y = -17
		single.z_index = 0
		single.hide()
		actor.add_child(single)
	actor.add_child(wake)
	set_process(false)

func immerse(on: bool) -> void:
	if wet == on: return
	wet = on
	wake.visible = wet
	depth.set_shader_parameter("submerged",wet)
	actor.shadow.visible = not wet
	actor.sprite.material = depth if wet else actor.mat
	set_process(wet or handful != null)

func _process(_delta: float) -> void:
	_reaction(_delta)
	var speed := clampf(actor.velocity.length()/220.0,0.0,1.0)
	if handful and not pose.visible:
		# Keep the grip at waist height when a short step turns across a row.
		var grip := Vector2(30 if actor.facing.x > 0 else -30,-44)
		if actor.dir_name == "up" or actor.dir_name == "down":
			grip.x = 33 if actor.dir_name == "up" else -23
		handful.z_index = 0 if actor.dir_name == "up" else 3
		if actor.dir_name == "up" and handful.get_index() > actor.sprite.get_index():
			actor.move_child(handful,actor.sprite.get_index())
		handful.position = handful.position.move_toward(grip,420.0*_delta)
	if not stepping: surface.set_shader_parameter("motion",speed)

# One short weight transfer per step. Both actors run on the same physics
# clock, but each takes only as many steps as their own planting site needs.
func wade(trip: Tween, target: Vector2, direction: int) -> void:
	frame(1,direction)
	var start := actor.position
	var length := start.distance_to(target)
	var steps := maxi(1,roundi(length/36.0))
	var duration := clampf(length/steps/138.0,0.16,0.34)
	stepping = true
	landed = 0
	trip.tween_method(_step.bind(start,target,steps,direction),0.0,float(steps),duration*steps)
	trip.tween_callback(_settle.bind(steps,direction)).set_delay(duration*steps)

func _step(t: float, start: Vector2, target: Vector2, steps: int, direction: int) -> void:
	var progress := (t-0.55*sin(TAU*t)/TAU)/steps
	actor.position = start.lerp(target,progress)
	var sway := sin(PI*t)*foot
	var lift := sway*sway
	var offset := Vector2(1.8*sway,-2.7*lift)
	pose.position = offset
	pose.rotation = 0.013*sway
	if handful:
		handful.position = offset+_anchor(GRIP[who][1],1,direction).rotated(pose.rotation)
	depth.set_shader_parameter("step_phase",sway)
	surface.set_shader_parameter("motion",0.2+0.56*lift)
	wake.position.x = sway*8.0
	if t >= landed+0.85:
		if wet:
			var lead := foot if landed%2==0 else -foot
			footfall.emit(actor.position+Vector2(lead*11,-30))
		landed += 1

func _settle(steps: int, direction: int) -> void:
	stepping = false
	if steps%2: foot = -foot
	wake.position.x = 0.0
	pose.rotation = 0.0
	pose.position = Vector2.ZERO
	depth.set_shader_parameter("step_phase",0.0)
	surface.set_shader_parameter("motion",0.0)
	frame(1,direction)

func frame(n: int, direction: int) -> void:
	stance = n
	facing = direction
	_reaction(0.0)
	_hold(n,direction)
	if handful: handful.reset_physics_interpolation()
	actor.sprite.visible = n < 0
	pose.visible = n >= 0
	pose.position.y = 0.0
	depth.set_shader_parameter("side",float(direction))
	depth.set_shader_parameter("reaching",n==3 or n==4)
	surface.set_shader_parameter("pulse",1.0 if n==3 else 0.0)
	if n < 0: return
	var left: int = EDGES[n]
	var width: int = EDGES[n+1]-left
	var top := who*444
	pose.region_rect = Rect2(left,top,width,440)
	var pivot: int = FEET[who][n]-left
	pose.flip_h = direction > 0
	pose.offset = Vector2(pivot-width if pose.flip_h else -pivot,top-BASE[who])
	if picking and n in [1,2,3]:
		single.position = _anchor(PINCH[who][n-1],n,direction)
		single.scale = Vector2(0.52,0.71)
		single.rotation = direction*(0.26 if n==2 else 0.1)
		# The hand changes with the atlas frame, not over the next physics tick.
		single.reset_physics_interpolation()
		single.show()

# Replacement head pivots in the planting atlas. Keep the hand and leg timing
# independent of the conversation, even during a reaching frame.
const HEADS := preload("res://assets/characters/paddy_reactions.png")
const NECK := [
	[Vector2(209,200),Vector2(512,215),Vector2(857,245),Vector2(1199,281),Vector2(1561,253)],
	[Vector2(191,648),Vector2(506,665),Vector2(838,688),Vector2(1164,725),Vector2(1530,702)]
]
const BEND := [0.0,-0.07,-0.23,-0.38,-0.28]
const CENTERS := [[228,663,1104,1549],[229,670,1114,1556]]
var head: Sprite2D
var stance := -1
var facing := -1
var cue := ""
var elapsed := 0.0
var length_sec := 0.0
var variation := 0

func _setup_head() -> void:
	head = Sprite2D.new()
	head.texture = HEADS
	head.region_enabled = true
	head.region_filter_clip_enabled = true
	head.hide()
	pose.add_child(head)

func react(code: String, seconds: float, beat: int) -> void:
	cue = code
	elapsed = 0.0
	length_sec = seconds
	variation = beat

func _reaction(delta: float) -> void:
	if cue.is_empty() or not head: return
	elapsed += delta
	var hers := cue == "E" or cue == "e"
	var talking := hers == (who == 1)
	var delay := 0.0 if talking else 0.38
	var time := elapsed-delay
	var left := length_sec-elapsed
	if left <= 0.0 or stance < 0:
		head.hide()
		depth.set_shader_parameter("head_cut",Vector3.ZERO)
		cue = ""
		return
	if time < 0.0: return
	var blend := smoothstep(0.0,0.23,minf(time,left))
	var laughing := cue == "e" or cue == "k"
	var pulse := sin(time*17.0)*0.5+0.5
	var syllable := sin(time*20.0+0.7*sin(time*9.0)) > -0.1
	var bob := 0.0
	var angle := 0.0
	var cell := 0
	if who == 1:
		# Look up to the next row, then lower her eyes to the next shoot.
		var glance := smoothstep(0.06,0.42,time)*(1.0-smoothstep(0.63,0.93,time/length_sec))
		if talking and variation%3 == 0 and not laughing: glance *= 0.28
		cell = 1
		angle = lerpf(-0.23,0.36,glance)
		if talking and syllable: cell = 2 if glance > 0.45 else 0
		if laughing and time > 0.24 and time < 1.46 and left > 0.32:
			cell = 3
			bob = pulse*7.0
			angle = 0.24+0.09*pulse
		elif talking:
			angle += 0.035*sin(time*11.0)
	else:
		# Knate turns just a little, then looks down to hide the grin.
		var turn := smoothstep(0.15,0.43,time)*(1.0-smoothstep(0.56,0.83,time/length_sec))
		cell = 1 if turn > 0.42 else 0
		angle = -0.12*turn
		if cue == "k" and time > 0.25 and time < 1.18:
			cell = 3
			bob = pulse*5.0
			angle = 0.03+pulse*0.07
		elif (cue in ["e","G","k"] or (hers and variation%3 == 1)) and time > 0.62 and time < 1.79 and left > 0.32:
			cell = 2
			angle = -0.10
		elif talking:
			angle += 0.04*sin(time*9.0)
	var neck: Vector2 = NECK[who][stance]
	var sign_x := -facing
	var center: int = CENTERS[who][cell]
	head.region_rect = Rect2(center-211,who*444,422,440)
	head.offset = Vector2(-17,-134) if who == 0 else Vector2(29,-83)
	head.scale = Vector2(sign_x,1)*(0.55 if who == 0 else 0.66)
	head.position = _anchor(neck,stance,facing)/SCALE
	head.position.y -= bob*blend
	head.rotation = sign_x*(BEND[stance]+angle*blend)
	depth.set_shader_parameter("head_cut",Vector3(neck.x,neck.y,who*5+stance+1))
	head.show()
