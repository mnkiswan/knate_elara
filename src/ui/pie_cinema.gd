extends CanvasLayer
## The kitchen owns input and timing. Each sheet has two four-drawing cuts.
## Only load these on the first supper, never on the regular stove menu.
const SHOTS := {
	"book": ["flour",0], "measure": ["flour",4],
	"knead": ["dough",0], "roll": ["dough",4],
	"slice": ["trout",0], "season": ["trout",4],
	"fill": ["pastry",0], "fold": ["pastry",4],
	"egg": ["egg",0], "wash": ["egg",4],
	"load": ["oven",0], "bake": ["oven",4],
	"simmer": ["berry",0], "mash": ["berry",4],
	"plate": ["feast",0], "break": ["feast",4],
	"honey": ["smile",4]
}
const ROOT := "res://assets/characters/pie_cinema/"
var canvas := Control.new()
var sheet: Texture2D
var shot := ""
var drawing := -1
var age := 0.0
var life := 0.0
var clock := 0.0
var opacity := 0.0


func _ready() -> void:
	layer = 83
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_paint)
	canvas.hide()


func show_frame(cut: String, index: int, linger := 0.72) -> void:
	if cut != shot or not canvas.visible:
		age = 0
		shot = cut
		sheet = load(ROOT + SHOTS[shot][0] + ".png")
		canvas.show()
	drawing = clampi(index,0,3)
	life = linger


func _process(delta: float) -> void:
	if not canvas.visible: return
	clock += delta
	age += delta
	life -= delta
	opacity = move_toward(opacity, 1.0 if life > 0 else 0.0, delta * (6.5 if life > 0 else 3.8))
	canvas.modulate.a = smoothstep(0.0,1.0,opacity)
	if opacity == 0 and life <= 0:
		canvas.hide()
		sheet = null
	else:
		canvas.queue_redraw()


func _paint() -> void:
	if not sheet: return
	var viewport := canvas.size
	var cell := sheet.get_size() / Vector2(2,4)
	var n: int = SHOTS[shot][1] + drawing
	var center := cell * (Vector2(n%2, floori(n/2.0)) + Vector2(0.5,0.5))
	var area := cell - Vector2(10,10)
	# Share the lower corners with the gesture guide. No screen-wide matte.
	var width := minf(viewport.x*0.245,viewport.y*0.44)
	var size := Vector2(width,width*area.y/area.x)
	var dest := Rect2(Vector2(46,viewport.y-145-size.y),size)
	canvas.draw_rect(dest.grow(6),Color("301e2a"))
	canvas.draw_rect(dest.grow(3),Color("e4be80"),false,2.0)
	var push := 1.0 + 0.037*(1.0-exp(-age*0.95))
	var crop := size / (maxf(size.x/area.x,size.y/area.y)*push)
	canvas.draw_texture_rect_region(sheet,dest,Rect2(center-crop*0.5,crop))
	# Dim warm spill from the hearth; safe margins keep the atlas seams out.
	var glow := FX.soft_tex()
	var flicker := 0.09 + 0.018*sin(clock*5.1) + 0.009*sin(clock*11.8)
	canvas.draw_texture_rect(glow,Rect2(dest.position,Vector2(size.y,size.y)),false,Color(1,0.55,0.2,flicker))
	if shot in ["bake","simmer","mash","honey","plate","break"]:
		if shot not in ["break","plate","simmer"] or drawing >= 2:
			_steam(dest)
	if shot == "season" or (shot == "measure" and drawing == 0) or (shot == "break" and drawing >= 1):
		_specks(dest)


func _steam(rect: Rect2) -> void:
	for j in 4:
		var phase := fposmod(clock*0.58+j*0.25,1.0)
		var base := rect.position + rect.size*Vector2(0.45+j*0.043,0.49)
		var last := base
		for k in range(1,23):
			var t := k/22.0
			var point := base + Vector2(sin(t*6+clock*2+j)*rect.size.x*0.015*t,-rect.size.y*(0.32+phase*0.15)*t)
			var alpha := sin(t*PI)*sin(phase*PI)*0.055
			canvas.draw_line(last,point,Color(1,0.92,0.82,alpha),1.4+4*t,true)
			last = point


func _specks(rect: Rect2) -> void:
	var crumbs := shot == "break"
	var flour := shot == "measure"
	for j in 30:
		var t := (age - float(j%10)*0.031 - (0.34 if crumbs else 0.0)) * 1.8
		if t < 0 or t > 1: continue
		var x := (0.29 if flour else 0.50) + sin(j*37.0)*(0.015+0.13*t)
		var y := 0.37+0.4*t*t
		if crumbs: y = 0.58 - 0.27*t + 0.62*t*t
		if flour: y = 0.70 - 0.60*t + 0.34*t*t
		var tint := Color("ffcb72") if crumbs else Color("fff5de")
		tint.a = sin(t*PI)*0.85
		canvas.draw_circle(rect.position + rect.size*Vector2(x,y),1.5+j%4,tint,true,-1,true)


func open_book() -> void:
	for i in 4:
		show_frame("book", i, 0.85)
		if i == 1: Audio.sfx("book",-6)
		await get_tree().create_timer([0.46,0.18,0.16,0.83][i]).timeout
	life = 0
	await get_tree().create_timer(0.3).timeout


func first_bite() -> void:
	show_frame("plate",3,1.0)
	await get_tree().create_timer(0.95).timeout
	for i in 4:
		show_frame("break",i,1.65)
		if i == 1:
			var snap := AudioStreamPlayer.new()
			add_child(snap)
			snap.stream = preload("res://assets/audio/sfx/bite.wav")
			snap.bus = "SFX"
			snap.volume_db = -10
			snap.pitch_scale = 1.18
			snap.play()
		await get_tree().create_timer([0.43,0.17,0.23,1.5][i]).timeout
	life = 0
	await get_tree().create_timer(0.3).timeout
	queue_free()
