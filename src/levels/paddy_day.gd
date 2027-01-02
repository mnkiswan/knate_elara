extends Node
const Wader := preload("res://src/levels/paddy_wader.gd")
const ART := preload("res://assets/levels/forest_farm/props.png")
# Bank x, direction faced while retreating, first y, pitch, passes, name.
const FIELDS := [
	[1820,-1,3550,-244,5,"Hearth field"],
	[2370,1,2560,180,5,"East field"],
	[2430,1,1370,-164,6,"High field"],
	[2010,-1,625,131,2,"Upper terrace"],
	[1050,-1,655,128,2,"Little spring"],
	[1040,-1,1275,181,2,"Brook field"],
	[1040,1,1280,151,3,"Bridge field"],
]
const REACH := 55.0
const STRIP_WIDTH := 21.0
const ROWS := 25
const BEDS := preload("res://data/paddy_fields.gd").BEDS
var bundles: Array[Node2D] = []
const WALK_ART := preload("res://assets/characters/paddy_elders.png")
const FRONT_BACK := preload("res://assets/characters/paddy_north.png")
const EXCHANGE := preload("res://assets/characters/paddy_give.png")
const BASKET := preload("res://assets/characters/paddy_empty.png")
var receivers: Array[Sprite2D] = []
var baskets: Array[Sprite2D] = []
var staged := -2
var walkers: Array[Sprite2D] = []
var strides := [0.0,63.0]
var escorts: Array[Tween] = []
var lvl: Level
const PaddyBanter = preload("res://src/levels/paddy_banter.gd")
var banter: PaddyBanter
var rows: int
var point: Interactable
var working := false
var plots: Array[Dictionary] = []
var friends: Array[Resident] = []
var pair: Array = []
var direction := 0
var water: Node
var path: Array = []

func install(room: Level) -> void:
	lvl = room
	var today := Life.day() == 2 and Life.pending()
	if lvl.level_id != "forest_farm":
		if today:
			if lvl.level_id == "home":
				_mark(lvl.marker("gate"),"Walk to the rice fields with Elara",_travel)
			else: _travel()
		return
	rows = clampi(int(Game.flag("paddy_rows",0)),0,ROWS) if today else ROWS
	for field in FIELDS:
		for i in field[4]:
			var y: float = field[2]+i*field[3]
			plots.append({"bank":Vector2(field[0],y),"facing":field[1],
				"sites":[],"clumps":[],"title":field[5]})
	assert(plots.size()==ROWS)
	for obj in lvl.world.get_children():
		if obj is Sprite2D and obj.name.begins_with("Prop") and obj.region_rect == Rect2(1218,0,41,48):
			obj.hide()
		if obj is Resident and obj.folk in ["farmer_hollis","farmer_wren"]:
			friends.append(obj)
	friends.sort_custom(func(a,b): return a.folk < b.folk)
	water = lvl.get_node("LivingWater")
	_lay_out_beds()
	for row in rows:
		for pos in plots[row].sites: _shoot(pos,false)
	if not today: return
	banter = PaddyBanter.new()
	add_child(banter)
	for j in friends.size():
		var worker := friends[j]
		worker.collision_layer = 0
		var recipient := Sprite2D.new()
		recipient.hide()
		recipient.region_enabled = true
		recipient.region_filter_clip_enabled = true
		[lvl.player,lvl.buddy][j].add_child(recipient)
		receivers.append(recipient)
		var walker := Sprite2D.new()
		walker.texture = WALK_ART
		walker.region_enabled = true
		walker.region_filter_clip_enabled = true
		walker.scale = Vector2.ONE*(0.328 if j == 0 else 0.316)
		walker.hide()
		worker.add_child(walker)
		walkers.append(walker)
		worker.role = "idle"
		worker.barks = []
		worker.scripted = true
		worker.sprite.play("idle_down")
	for actor in [lvl.player,lvl.buddy]:
		var w := Wader.new()
		add_child(w)
		w.setup(actor,pair.size())
		w.footfall.connect(_ripple)
		pair.append(w)
		banter.spoken.connect(w.react)
	_sun(0.05)
	_guide()

func _travel() -> void:
	Game.goto_level("forest_farm","start",0.6)

func _mark(pos: Vector2, title: String, action: Callable) -> void:
	point = HomeLife._spot(lvl,pos,title,action)
	point.add_to_group("day_activity")
	point.one_shot = true
	Quests.set_text("roam",title)
	Game.set_objective(point.position,title)

func _sun(seconds: float) -> void:
	var f := float(rows)/ROWS
	Game.set_flag("farm_minutes",420+roundi(f*600))
	var light := Life.MORNING_TINT.lerp(Color.WHITE,minf(f*3,1.0))
	lvl.set_tint(light.lerp(Life.DUSK_TINT,smoothstep(0.54,1.0,f)),seconds)

func _guide() -> void:
	if not Game.flag("paddy_lesson"):
		_mark(Vector2(1780,2690),"Meet Hollis and Wren at the flooded field",_lesson)
		_station(-1,true)
		return
	var percent := floori(rows*100.0/ROWS)
	if rows < ROWS:
		var plot := plots[rows]
		_mark(plot.bank,"Plant together • %s • %d%%" % [plot.title,percent],_plant)
	else:
		_mark(Vector2(1780,2690),"All fields planted • 100% • Talk to Hollis",_finish)
	# Guide the player over the bridge and around the deep pools.
	path = []
	var pos := lvl.player.position
	if point.position.y < 1800 and pos.y > 2080:
		path = [Vector2(2330,2300),Vector2(2340,1710)]
		if point.position.x < 1250:
			path.append_array([Vector2(2120,1030),Vector2(1050,1030)])
	elif point.position.x < 1250 and pos.x > 1850:
		path = [Vector2(2000,1030),Vector2(1050,1030)]
	elif rows == ROWS and pos.y<1940:
		path = [Vector2(1050,1030),Vector2(2120,1030),Vector2(2330,1680),Vector2(2340,2280)]
	if not path.is_empty(): Game.set_objective(path[0],"Walk together along the bank")
	Quests.set_text("roam",point.prompt)
	_station(rows,escorts.is_empty())

func _lesson() -> void:
	await Director.begin()
	await Director.pan(Vector2(1300,2670),1.15,0.9)
	await Life._say_as("Hollis",["villager: Rain filled all seven paddies last night. We used to plant them ourselves. These days our knees won't let us."])
	await Life._say_as("Wren",["villager: Every year, folks come down from the village to plant for us. Today it's you two.",
		"villager: We'll bring fresh seedlings for each row. Thank you for coming."])
	_station(0,false)
	await Director.say(["elara/happy: Start at the far edge with me. Press the roots in gently, then step back so we don't tread on them.",
		"knate/grin: I'll follow your hands. Try to keep your elbow out of my ribs."])
	Game.set_flag("paddy_lesson")
	await Director.end()
	_guide()
	Game.save_game()

# Fit a staggered lattice to each wet span, including both lobes of the
# east field. Bind every clump to one hand press for planting and reload.
func _lay_out_beds() -> void:
	for bed in BEDS:
		var bounds: Rect2i = bed[0]
		for y in range(bounds.position.y,bounds.end.y,41):
			var row := _pass_for_line(y,bed[1],bed[2])
			var left := -1
			for x in range(bounds.position.x,bounds.end.x+10,10):
				if x < bounds.end.x and water._wet(Vector2(x,y)) > 0:
					if left < 0: left = x
					continue
				if left < 0: continue
				var width := mini(x,bounds.end.x)-left
				if width >= 30:
					var count := maxi(1,roundi(width/49.0))
					for k in count:
						var px := left+width*(k+0.5)/count+sin(y*0.08)*6.0
						var pos := Vector2(px,y+sin(px*0.13)*3.0)
						if water._wet(pos) <= 0: pos.y = y
						plots[row].sites.append(pos)
				left = -1
	for plot in plots: _plan_retreat(plot)

# Keep each whole water line in a single pass. This leaves an unplanted
# corridor from the bank to the far end, even on the split east shore.
func _pass_for_line(y: int, first: int, limit: int) -> int:
	var best := first
	for row in range(first+1,limit):
		if absf(y-plots[row].bank.y-40) < absf(y-plots[best].bank.y-40):
			best = row
	return best

func _plan_retreat(plot: Dictionary) -> void:
	var facing: int = plot.facing
	var far_first := func(a: Vector2,b: Vector2): return a.x*facing > b.x*facing
	plot.sites.sort_custom(far_first)
	var start := 0
	while start < plot.sites.size():
		var end := start+1
		var edge: Vector2 = plot.sites[start]
		while end < plot.sites.size() and absf(plot.sites[end].x-edge.x) <= STRIP_WIDTH:
			end += 1
		# Both sets of feet stay at least REACH - STRIP_WIDTH behind
		# this strip. Alternate the spare spot when the count is odd.
		var strip: Array = plot.sites.slice(start,end)
		strip.sort_custom(func(a,b): return a.y < b.y)
		var split := floori((strip.size()+plot.clumps.size()%2)*0.5)
		var lanes := [strip.slice(0,split),strip.slice(split)]
		for lane in lanes: lane.sort_custom(far_first)
		plot.clumps.append(lanes)
		start = end

func _shoot(pos: Vector2, animate: bool) -> void:
	var sprout := Sprite2D.new()
	sprout.texture = ART
	sprout.region_enabled = true
	sprout.region_filter_clip_enabled = true
	sprout.region_rect = Rect2(1218,0,41,48)
	sprout.offset.y = -21
	sprout.position = pos
	sprout.flip_h = sin(pos.x+pos.y)>0
	sprout.scale = Vector2.ONE*(0.96+sin(pos.x*7+pos.y)*0.1)
	sprout.add_to_group("paddy_shoots")
	lvl.world.add_child(sprout)
	if animate:
		var height := sprout.scale.y
		sprout.scale.y = 0.72
		sprout.create_tween().tween_property(sprout,"scale:y",height,0.24).set_trans(Tween.TRANS_SINE)

func _ripple(at: Vector2) -> void:
	var ring := Line2D.new()
	ring.width = 2.5
	ring.default_color = Color(0.87,1,1,0.9)
	for k in 33: ring.add_point(Vector2.from_angle(k*TAU/32)*Vector2(44,14))
	ring.position = at
	ring.scale = Vector2.ONE*0.22
	lvl.world.add_child(ring)
	var spread := ring.create_tween().set_parallel()
	spread.tween_property(ring,"scale",Vector2.ONE,0.6)
	spread.tween_property(ring,"modulate:a",0.0,0.6)
	spread.chain().tween_callback(ring.queue_free)

func _process(_delta: float) -> void:
	if not path.is_empty() and not working and lvl.player.position.distance_to(path[0]) < 100:
		path.pop_front()
		if path.is_empty(): Game.set_objective(point.position,point.prompt)
		else: Game.set_objective(path[0],"Follow the dry path")
	if direction == 0: return
	for w in pair:
		var inside: bool = water._wet(w.actor.position) > 0.0
		if inside and w.wet and w.actor.velocity.length() > 60:
			w.distance += w.actor.velocity.length()*_delta
			if w.distance >= 94.0:
				w.distance -= 94.0
				_ripple(w.actor.position-Vector2(0,28))
				if w.who == 0: Audio.sfx("splash",-27)
		if inside != w.wet:
			w.immerse(inside)
			_ripple(w.actor.position-Vector2(0,30))

# Stock back to front. The last visible sheaf is the next one picked up.
func _stock(basket: Sprite2D) -> void:
	var remaining := ROWS-rows
	for line in 5:
		var count: int = [3,6,7,6,3][line]
		for col in count:
			if remaining == 0: return
			var bunch := _bundle(basket)
			var x := (col-(count-1)*0.5)*127.0
			bunch.position = Vector2(x,-605+line*98-absf(x)*0.10)
			bunch.rotation = x*0.00048
			bunch.scale = Vector2(3.9,6.8)
			remaining -= 1

func _take_bundle(j: int, side: int) -> void:
	var bunch := baskets[j].get_child(-1) as Node2D
	bunch.reparent(friends[j])
	bundles.append(bunch)
	bunch.z_index = 3
	var lift := bunch.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	lift.tween_property(bunch,"position",Vector2(side*34,-23),0.24)
	lift.tween_property(bunch,"scale",Vector2.ONE,0.24)
	lift.tween_property(bunch,"rotation",0.0,0.24)

func _bundle(parent: Node2D) -> Node2D:
	var bunch := Node2D.new()
	parent.add_child(bunch)
	for i in range(-1,2):
		var stalk := Sprite2D.new()
		stalk.texture = ART
		stalk.region_enabled = true
		stalk.region_rect = Rect2(1218,0,41,39)
		stalk.scale = Vector2.ONE*0.84
		stalk.offset.y = -15
		stalk.rotation = i*0.42
		bunch.add_child(stalk)
	var tie := Polygon2D.new()
	tie.polygon = PackedVector2Array([Vector2(-9,-6),Vector2(9,-6),Vector2(7,-1),Vector2(-7,0)])
	tie.color = Color("dfaa61")
	bunch.add_child(tie)
	return bunch

# Advance by ground distance so the boots stop when the farmer stops.
func _stride(pos: Vector2, j: int) -> void:
	var worker := friends[j]
	var delta := pos-worker.position
	if delta.is_zero_approx(): return
	var walker := walkers[j]
	strides[j] += delta.length()
	var phase: int = int(strides[j]/30.0)%4
	var frame: int = [0,1,2,1][phase]
	var bob := absf(sin(strides[j]*PI/60.0))*2.0
	if absf(delta.y) > absf(delta.x):
		var line := j*2+int(delta.y<0)
		var x: int = [195,541,886][frame]
		var feet: int = [364,708,1063,1418][line]-(9 if frame==1 else 0)
		walker.texture = FRONT_BACK
		walker.scale = Vector2.ONE*(0.45 if j==0 else 0.437)
		walker.region_rect = Rect2(x-141,feet-330,282,337)
		walker.offset = Vector2(0,-161.5-bob)
		walker.flip_h = phase == 2
	else:
		var center: int = [275,767,1267][frame]
		var feet: int = [[476,476,481],[981,985,986]][j][frame]
		walker.texture = WALK_ART
		walker.scale = Vector2.ONE*(0.328 if j==0 else 0.316)
		walker.region_rect = Rect2(center-192,feet-456,384,462)
		walker.offset = Vector2(0,-225-bob)
		walker.flip_h = delta.x > 0
	# Carry at hip height. On the way north the near shoulder hides the rim.
	var basket := baskets[j]
	var vertical := absf(delta.y) > absf(delta.x)
	var behind := vertical and delta.y < 0
	var grip := Vector2(signf(delta.x)*34,-27)
	if vertical: grip.x = (28 if j==0 else -28) if behind else 0
	grip.y -= bob
	basket.position = basket.position.move_toward(grip,delta.length()*1.8)
	if behind != (basket.get_index() < walker.get_index()):
		worker.move_child(basket,walker.get_index() if behind else -1)
	basket.rotation = 0.035*sin(strides[j]*PI/60.0)
	worker.position = pos
	worker.sprite.hide()
	walker.show()

func _rest(j: int) -> void:
	walkers[j].hide()
	friends[j].sprite.show()

const BASKET_FLOOR := Vector2(35,17)
const BASKET_HELD := Vector2(27,-27)

func _grip(j: int, facing: int, frame: int) -> void:
	var worker := friends[j]
	worker.sprite.flip_h = facing > 0
	worker.sprite.hide()
	_pose(walkers[j],j,frame,facing>0)

func _lower(j: int, facing: int) -> void:
	var worker := friends[j]
	worker.move_child(baskets[j],-1)
	_grip(j,facing,1)

func _station(index: int, initial: bool) -> void:
	if staged == index: return
	staged = index
	var planting := index >= 0 and index < ROWS
	var bank: Vector2 = plots[index].bank if planting else Vector2(1780,2690)
	var side := -int(plots[index].facing) if planting else 1
	var route := []
	if index == 10: route = [Vector2(2330,2300),Vector2(2340,1710)]
	if index == 18: route = [Vector2(2000,1030),Vector2(1050,1030)]
	if index == ROWS: route = [Vector2(1050,1030),Vector2(2120,1030),Vector2(2330,1680),Vector2(2340,2280)]
	escorts.clear()
	for j in friends.size():
		var worker := friends[j]
		var goal := bank+Vector2(side*88,-65 if j==0 else 110)
		worker.home = goal
		var trip := worker.create_tween()
		escorts.append(trip)
		if initial:
			worker.position = goal
			worker.sprite.flip_h = side < 0
			var new_basket := Sprite2D.new()
			new_basket.texture = BASKET
			new_basket.scale = Vector2(0.066,0.048)
			new_basket.position = BASKET_FLOOR*Vector2(-side,1)
			new_basket.offset.y = -460
			worker.add_child(new_basket)
			_stock(new_basket)
			baskets.append(new_basket)
			trip.tween_interval(0.01)
			continue
		var basket := baskets[j]
		var from := signi(roundi(basket.position.x))
		trip.tween_interval(0.24+j*0.15)
		trip.tween_callback(_grip.bind(j,from,1))
		trip.tween_interval(0.15)
		trip.tween_callback(_grip.bind(j,from,0))
		trip.tween_interval(0.21)
		trip.tween_property(basket,"position",BASKET_HELD*Vector2(from,1),0.38).set_trans(Tween.TRANS_SINE)
		trip.parallel().tween_callback(_grip.bind(j,from,1)).set_delay(0.19)
		trip.tween_interval(0.12)
		var prev := worker.position
		for waypoint in route+[goal]:
			var dest: Vector2 = waypoint
			if dest != goal: dest.x += (j*2-1)*32
			trip.tween_method(_stride.bind(j),prev,dest,prev.distance_to(dest)/184.0)
			prev = dest
		trip.tween_callback(_lower.bind(j,-side))
		trip.tween_property(basket,"position",BASKET_HELD*Vector2(-side,1),0.22).set_trans(Tween.TRANS_SINE)
		trip.parallel().tween_property(basket,"rotation",0.0,0.18)
		trip.tween_property(basket,"position",BASKET_FLOOR*Vector2(-side,1),0.4).set_trans(Tween.TRANS_SINE)
		trip.parallel().tween_callback(_grip.bind(j,-side,0)).set_delay(0.16)
		trip.tween_interval(0.18)
		trip.tween_callback(_rest.bind(j))

const THANKS := [
	"Thank you, both of you!", "Such gentle hands!", "Fine straight rows!",
	"Look at you two go!", "Beautiful work!", "Our neighbours will be proud.",
	"Thank you for staying.", "Those roots will take nicely!", "What a team!",
	"You've saved us weeks of work.", "A fresh pair for you!", "Lovely spacing!",
	"Your hands are in time now.", "You've earned a rest.", "Just look at that field!",
	"You're a natural, Knate.", "Thank you, Elara.", "Even the corners! Lovely.",
	"Steady as a heartbeat.", "That's a fine day's work.", "We're lucky to have you.",
	"Such care in every row.", "Almost there. Thank you!", "Two more bundles each!",
	"Our last bundles. Bless you both!",
]

# Register each frame at the soles, keeping palms aligned across the exchange.
func _pose(sprite: Sprite2D, line: int, frame: int, right: bool) -> void:
	var pivot: int = [[247,555,887],[246,550,893],[199,536,880],[194,535,882]][line][frame]
	var base: int = [338,689,1045,1408][line]
	var x := frame*358
	sprite.texture = EXCHANGE
	sprite.region_rect = Rect2(x,base-325,358,333)
	sprite.flip_h = right
	sprite.scale = Vector2.ONE*[0.48,0.47,0.51,0.51][line]
	sprite.offset = Vector2((pivot-x-179) if right else (x+179-pivot),-158.5)
	sprite.show()

func _handoff() -> void:
	if friends.size()!=2: return
	for trip in escorts:
		if trip.is_running(): await trip.finished
	var side := 1 if friends[0].sprite.flip_h else -1
	var moves := []
	for j in 2:
		moves.append([pair[j].actor,friends[j].position+Vector2(side*86,9)])
	await Director.walk_all(moves,220)
	for j in 2:
		friends[j].sprite.hide()
		pair[j].actor.sprite.hide()
		_pose(receivers[j],j+2,0,side<0)
		_pose(walkers[j],j,1,side>0)
	await Director.wait(0.18)
	for j in 2: _pose(walkers[j],j,0,side>0)
	await Director.wait(0.23)
	for j in 2: _take_bundle(j,side)
	await Director.wait(0.26)
	for j in 2:
		_pose(walkers[j],j,1,side>0)
		_pose(receivers[j],j+2,1,side<0)
		bundles[j].position = Vector2(side*20,-48)
	await Director.wait(0.24)
	for j in 2:
		_pose(walkers[j],j,2,side>0)
		_pose(receivers[j],j+2,2,side<0)
		bundles[j].position = Vector2(side*41,-63)
	await Director.wait(0.36)
	for j in 2:
		var hero: Actor = pair[j].actor
		bundles[j].reparent(hero)
		bundles[j].position = Vector2(-side*22,-54)
		_pose(receivers[j],j+2,1,side<0)
		_pose(walkers[j],j,1,side>0)
	await Director.wait(0.35)
	for j in 2:
		_rest(j)
		receivers[j].hide()
		pair[j].actor.sprite.show()
		var amount := 0
		for section in plots[rows].clumps:
			amount += section[j].size()
		pair[j].receive(bundles[j],amount)
	bundles.clear()
	friends[rows%2].say_bubble(THANKS[rows],2.2)

# Open fingers only after the root reaches the target. The return poses
# have empty fingertips, so rising cannot take a second shoot.
const PLANT_POSES := [1,1,2,3,4,1]
const PLANT_BEATS := [0.045,0.11,0.095,0.12,0.1]

func _press(targets: Array) -> void:
	for beat in PLANT_POSES.size():
		for j in 2:
			if targets[j] == null: continue
			var w: Wader = pair[j]
			if beat == 1: w.take_one()
			if beat == 4:
				w.planted()
				_shoot(targets[j],true)
				_ripple(targets[j])
			w.frame(PLANT_POSES[beat],direction)
			if beat == 3: w.press_into(targets[j])
		if beat == 4: Audio.sfx("splash",-21)
		if beat < PLANT_BEATS.size(): await Director.wait(PLANT_BEATS[beat])

func _enter_pass(plot: Dictionary, reach: Vector2) -> void:
	var moves := []
	for j in 2:
		for strip in plot.clumps:
			if strip[j].is_empty(): continue
			# Scripted walking stops within 8 px. Approach just beyond the
			# first stance so even the alignment step goes back toward shore.
			var far: Vector2 = strip[j][0]-reach+Vector2(9*direction,0)
			# Give the approach a margin inside this pass, away from the
			# previous pass even when the bank waypoint is reached early.
			var entry_y := move_toward(far.y,plot.bank.y+40.0,15.0)
			moves.append([pair[j].actor,[Vector2(plot.bank.x,entry_y),far]])
			break
	await Director.walk_all(moves,188)
	for w in pair: w.frame(1,direction)
	await Life.timing(lvl,["Press the roots gently" if rows%2 == 0 else "One seedling at a time"])

func _plant_section(section: Array, reach: Vector2) -> void:
	for index in maxi(section[0].size(),section[1].size()):
		var targets := [null,null]
		for j in 2:
			if index < section[j].size(): targets[j] = section[j][index]
		await _wade_to(targets,reach)
		await _press(targets)

func _wade_to(targets: Array, reach: Vector2) -> void:
	var trip := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for j in 2:
		if targets[j] != null: pair[j].wade(trip,targets[j]-reach,direction)
	await trip.finished

func _plant() -> void:
	if working or rows >= ROWS: return
	working = true
	path.clear()
	Game.set_objective(null)
	await Director.begin(false)
	var plot := plots[rows]
	var bank: Vector2 = point.position
	var beside := Heartwood.snap(lvl,bank+Vector2(0,79),27)
	var masks := [lvl.player.collision_mask,lvl.buddy.collision_mask]
	lvl.buddy.scripted = true
	for w in pair: w.actor.collision_mask = 0
	await _handoff()
	_station(rows+1,false)
	direction = plot.facing
	var reach := Vector2(REACH*direction,0)
	for w in pair: w.frame(-1,direction)
	await _enter_pass(plot,reach)
	banter.start_pass(rows,lvl.player,lvl.buddy)
	for section in plot.clumps:
		await _plant_section(section,reach)
	for w in pair: w.frame(0,direction)
	await Director.wait(0.15)
	for w in pair: w.frame(-1,direction)
	# Leave straight out along the clear side before joining the bank path.
	await Director.walk_all([[lvl.player,[Vector2(bank.x,lvl.player.position.y),bank]],
		[lvl.buddy,[Vector2(bank.x,lvl.buddy.position.y),beside]]],204)
	banter.finish_pass()
	direction = 0
	for j in 2:
		pair[j].immerse(false)
		pair[j].actor.collision_mask = masks[j]
	lvl.buddy.scripted = false
	Life._reset_trail(lvl)
	rows += 1
	Game.set_flag("paddy_rows",rows)
	_sun(1.5)
	if rows == 5:
		await Director.pan(Vector2(1160,2720),1.0,1.05)
		await Director.say(["elara/happy: Wren hums while she ties the bundles. Hollis keeps time with his foot.",
			"knate/grin: We were doing that too. You didn't notice?"])
	elif rows == 12:
		await Director.say(["knate/thinking: At home I signed for grain by the cartload. Never thought about how many times someone bent down.",
			"elara/default: Sit with me a minute. The other half will wait."])
	elif rows == ROWS:
		await Director.pan(Vector2(1430,1460),1.1,0.82)
		await Director.say(["knate/happy: My back aches and I can't stop smiling.",
			"elara/happy: I like planting with you too. Come on. Let's take the empty baskets back."])
	await Director.end()
	working = false
	_guide()
	Game.save_game()

func _finish() -> void:
	if rows != ROWS or working: return
	working = true
	await Director.begin()
	await Director.pan(Vector2(1530,2620),0.95,1.1)
	await Life._say_as("Wren",["villager: Seven fields. Every last row. Thank you both. Hollis, you can let go of my hand now.",
		"villager: ...Or we could walk home like this."])
	await Life._say_as("Hollis",["villager: Here's rice from last year's harvest. Enough for two. You earned it."])
	await Director.say(["elara/happy: Woodland pilaf, then. We'll pick up mushrooms and a carrot in Willowmere.",
		"knate/grin: I'll carry the basket. You can tell me how to get the mud out of my sleeves."])
	await Director.end()
	Game.set_flag("supper_basket",{"rice":1})
	Game.set_flag("story_day_2")
	Game.set_flag("farm_minutes",1020)
	Life._roam_goal()
	Game.goto_level("village","start",0.7)
