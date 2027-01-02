extends Control
## A stroke lives on the work surface. Re-grabbing the handle resumes it.
const GOLD := Color("ffda84")
const INK := Color("301e2a")
const MINT := Color("a2f2c1")
var pad_style := preload("res://src/ui/theme_builder.gd").panel(Color("271825b8"),Color("e4be8099"),26,2,5)
var mode := ""
var path := PackedVector2Array()
var index := 0
var dragging := false
var finger := -1
var distance := 0.0
var progress := 0.0
var cursor := Vector2.ZERO
var movement := 0.0
var icon: Texture2D
var cut_food: Texture2D
var cuts := 0
var cut_count := 4
var close := false
var hint := ""
var heat := 0.0
var target := 0.0
var origin := Vector2.ZERO
var released := false
var feedback := ""
var ingredients: Array[Texture2D] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func _dock() -> Vector2:
	return (size - Vector2(263,298)).round()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_RESIZED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		dragging = false
		finger = -1
		released = false
	if what == NOTIFICATION_RESIZED and not path.is_empty():
		# Hit targets follow the guide if the window changes during a stroke.
		var shift := _dock() - origin
		for i in path.size(): path[i] += shift
		cursor += shift
		origin += shift
		queue_redraw()


func stop() -> void:
	mode = ""
	dragging = false
	finger = -1
	hide()


func begin(kind: String, order := 0, food: Texture2D = null, closeup := false, count := 4) -> void:
	stop()
	mode = kind
	close = closeup
	cuts = order
	cut_count = count
	cut_food = food if kind=="cut" else null
	icon = null if kind=="cut" else food
	progress = 0
	index = 0
	movement = 0
	distance = 0
	target = 0
	heat = 0
	feedback = ""
	released = false
	origin = _dock()
	var a := Vector2(-124,0)
	var b := Vector2(124,0)
	var mid := Vector2.ZERO
	var bend := 0.0
	match mode:
		"mix":
			hint = "Stir clockwise around the bowl"
		"knead":
			hint = "Push away, then fold back"
		"cut":
			mid.x = ((order+1.0)/(count+1)-0.5)*210
			a = Vector2(0,-98)
			b = Vector2(0,98)
			hint = "Draw the blade down"
		"roll","brush","salt":
			if order % 2:
				a.x *= -1
				b.x *= -1
			mid.y = (order % 4 - 1.5)*26
			hint = {"roll":"Roll across the dough","brush":"Brush across the crust","salt":"Scatter the salt"}[mode]
		"lift","push":
			a = Vector2(0,92)
			b = -a
			hint = "Lift up" if mode == "lift" else "Slide the trays in"
		"press","pull":
			a = Vector2(0,-90)
			b = -a
			hint = "Press down" if mode == "press" else "Pull the trays out"
		"fold","turn":
			bend = 104
			hint = "Lift and fold over" if mode == "fold" else "Flip over in an arc"
		"pour","heat","dial":
			a.x = -170
			b.x = 170
			target = 0.72 if mode != "heat" else 0.52
			hint = {"pour":"Pour to gold, then release","heat":"Keep the heat in gold","dial":"Set the dial to gold"}[mode]
		"place":
			bend = 36
			hint = "Move to the marked spot"
		"serve":
			bend = 44
			a = Vector2(0,-70)
			b = Vector2(-117 if order == 0 else 117,72)
			hint = "Set down the portion"
		"crimp":
			bend = -72
			hint = "Seal along the edge"
		"timer": hint = "Slide the timer to start"
	path.clear()
	for i in 33:
		var t := float(i)/32
		var p := a.lerp(b,t) + Vector2.UP*bend*sin(PI*t)
		if mode == "mix": p = Vector2(119,83)*Vector2.from_angle(TAU*t-PI/2)
		if mode == "knead": p = Vector2(-42*sin(TAU*t),92*cos(TAU*t))
		path.append(origin + mid + p)
	cursor = path[0]
	show()
	queue_redraw()


func handle(event: InputEvent) -> bool:
	if not visible: return false
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		var touch := event is InputEventScreenTouch
		if not touch and event.button_index != MOUSE_BUTTON_LEFT: return false
		var id: int = event.index if touch else -1
		if touch and event.canceled:
			if finger == id:
				dragging = false
				finger = -1
			return true
		if event.is_pressed():
			if not dragging and event.position.distance_to(cursor) < (84 if touch else 52):
				dragging = true
				released = false
				finger = id
				feedback = ""
			elif not dragging: feedback = "Start on the cream handle"
		elif dragging and finger == id:
			_drag(event.position)
			dragging = false
			released = true
		return true
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if dragging and (event.index if event is InputEventScreenDrag else -1) == finger:
			_drag(event.position)
			return true
	return false


func _drag(point: Vector2) -> void:
	if progress >= 1: return
	if mode in ["heat","dial","pour"]:
		heat = clampf((point.x-path[0].x)/340,0,1)
		cursor = path[0].lerp(path[32],heat)
	else:
		# Sweep the segment so fast cuts still cross every intermediate point.
		var start := cursor
		while index < 32:
			var mark := path[index+1]
			var closest := Geometry2D.get_closest_point_to_segment(mark,start,point)
			if mark.distance_to(closest) > (35 if finger >= 0 else 6) or (point-start).dot(mark-cursor) <= 0: break
			if (point-cursor).dot(cursor.direction_to(mark)) < cursor.distance_to(mark)*0.55: break
			index += 1
			cursor = mark
		progress = float(index)/32
	movement = 0.13
	queue_redraw()


func tick(dt: float) -> void:
	movement = maxf(0,movement-dt)
	var axis := Input.get_vector("move_left","move_right","move_up","move_down")
	if not dragging:
		if axis.length()>0.15: feedback=""
		if mode in ["heat","dial","pour"]:
			if absf(axis.x)>0.15:
				_drag(cursor + Vector2(axis.x*245*dt,0))
				released = true
			elif released: _settle()
		elif index < 32 and axis.length()>0.15:
			var direction := cursor.direction_to(path[index+1])
			if axis.dot(direction) > 0.48:
				distance += dt*330
				while index<32 and distance>=cursor.distance_to(path[index+1]) and axis.dot(cursor.direction_to(path[index+1]))>0.48:
					distance -= cursor.distance_to(path[index+1])
					index += 1
					cursor = path[index]
				distance = minf(distance,32)
				progress = float(index)/32
				movement = 0.13
				feedback = ""
	if mode in ["heat","dial"]:
		if absf(heat-target)<=0.105:
			progress = minf(1,progress + dt/(2.6 if mode=="heat" else 1.45))
			movement = 0.13
		if mode == "heat" and progress > 0:
			target = 0.52 + 0.21*sin(progress*TAU)
	if mode == "pour" and progress < 1: progress = heat*0.94
	queue_redraw()


func _settle() -> void:
	released = false
	if mode != "pour": return
	if absf(heat-target)<=0.105: progress = 1
	else: feedback = "A little more" if heat < target else "Ease back to gold"


func _draw() -> void:
	if path.is_empty(): return
	var half := Vector2(174,133)
	match mode:
		"dial","heat","pour": half = Vector2(212,52)
		"press","lift","pull","push","knead": half.x = 103
		"cut": half = Vector2(186,161)
		"brush","timer","place","salt": half.y = 92
		"mix": half.y = 152
	draw_style_box(pad_style,Rect2(origin-half,half*2))
	if mode == "mix":
		# Keep the ingredients on the spoon's path. The player drives the swirl.
		draw_set_transform(origin,0,Vector2(1,0.70))
		draw_circle(Vector2.ZERO,147,INK,true,-1,true)
		draw_circle(Vector2.ZERO,142,Color("ffe3af"),true,-1,true)
		draw_circle(Vector2.ZERO,132,Color("88563c"),true,-1,true)
		draw_circle(Vector2.ZERO,125,Color("d99b55"),true,-1,true)
		for i in 12:
			var angle := i*2.4 + progress*TAU*(1.1+0.15*(i%3))
			var at := Vector2.from_angle(angle)*(37+23*(i%4))
			if ingredients.is_empty():
				draw_arc(at,10,angle,angle+1.8,10,Color("ffe1a0"),4,true)
			else:
				draw_texture_rect(ingredients[i%ingredients.size()],Rect2(at-Vector2(17,17),Vector2(34,34)),false)
		draw_set_transform(Vector2.ZERO)
	if mode in ["heat","dial","pour"]:
		var amount := heat if mode=="pour" else progress
		draw_rect(Rect2(origin+Vector2(-170,28),Vector2(340,8)),INK)
		draw_rect(Rect2(origin+Vector2(-170,28),Vector2(340*amount,8)),GOLD if mode=="pour" else MINT)
	if cut_food:
		# Use the actual grocery, including substitutions. Each slice
		# parts once the knife passes it and stays apart for the next cut.
		var span := 210.0/(cut_count+1)
		var tex_size := cut_food.get_size()
		var split := smoothstep(0.37,0.81,progress)
		for i in cut_count+1:
			var offset := (minf(i,cuts)+split*int(i>cuts))*7
			var source := Rect2(i*tex_size.x/(cut_count+1),0,tex_size.x/(cut_count+1),tex_size.y)
			var dest := Rect2(origin+Vector2(-105+i*span+offset,-82+offset*0.23),Vector2(span,164))
			draw_texture_rect_region(cut_food,dest,source)
	if not close and mode in ["roll","knead"]:
		var stretch := sin(progress*PI) if mode=="knead" else progress
		var wide := 74+50*stretch if mode=="roll" else 82-14*stretch
		var high := 54-9*stretch if mode=="roll" else 53+38*stretch
		draw_set_transform(origin,0,Vector2(wide/80.0,high/80.0))
		draw_circle(Vector2(0,7),80,Color("46253288"),true,-1,true)
		draw_circle(Vector2.ZERO,80,INK,true,-1,true)
		draw_circle(Vector2.ZERO,77,Color("d5945e"),true,-1,true)
		draw_circle(Vector2(0,-5),72,Color("ffdf9f"),true,-1,true)
		draw_arc(Vector2.ZERO,62,3.7,4.7,20,Color("fff0c4"),5,true)
		draw_set_transform(Vector2.ZERO)
	if mode=="salt" and progress>0:
		for i in int(32*progress):
			draw_circle(path[i]+Vector2(sin(i*9)*6,22+cos(i*5)*10),3,Color("fff9ec"))

	draw_polyline(path,INK,10,true)
	draw_polyline(path,Color("faf0d5b0"),4,true)
	if mode in ["heat","dial","pour"]:
		draw_line(path[0].lerp(path[32],target-0.105),path[0].lerp(path[32],target+0.105),GOLD,14,true)
	else:
		if index>0: draw_polyline(path.slice(0,index+1),MINT,5,true)
		var tip := mini(index+6,32)
		var d := path[tip].direction_to(path[tip-1])
		for signum in [-1,1]:
			draw_line(path[tip],path[tip]+d.rotated(signum*0.59)*17,INK,9,true)
			draw_line(path[tip],path[tip]+d.rotated(signum*0.59)*17,GOLD,5,true)
		draw_arc(path[32],14,0,TAU,32,INK,8,true)
		draw_arc(path[32],14,0,TAU,32,GOLD,4,true)
	draw_circle(cursor,22,INK,true,-1,true)
	draw_circle(cursor,18,MINT if dragging else Color("fff4d1"),true,-1,true)
	if icon:
		draw_texture_rect(icon,Rect2(cursor-Vector2(18,18),Vector2(36,36)),false)
	elif mode=="mix":
		draw_line(cursor,cursor+Vector2(34,-54),INK,13,true)
		draw_line(cursor,cursor+Vector2(34,-54),Color("e0aa73"),8,true)
	elif mode=="cut":
		draw_colored_polygon(PackedVector2Array([cursor+Vector2(-6,-9),cursor+Vector2(58,-40),cursor+Vector2(64,-23),cursor+Vector2(8,8)]),Color("e6eeff"))
		draw_line(cursor+Vector2(58,-32),cursor+Vector2(91,-50),INK,13,true)
	elif mode=="roll":
		draw_line(cursor+Vector2.UP*60,cursor+Vector2.DOWN*60,INK,13,true)
		draw_line(cursor+Vector2.UP*41,cursor+Vector2.DOWN*41,Color("daa367"),24,true)
