extends Node2D
## Local time starts at dawn. Skyfall time zero is the end of the meadow shot.
const LENGTH := 18.8
const ART := preload("res://assets/levels/clearing/heartwood_morning.png")
const ELARA := preload("res://assets/levels/clearing/elara_flowers.png")
const POSES := preload("res://assets/levels/clearing/elara_breeze.png")
const PROPS := preload("res://assets/levels/clearing/morning_props.png")
const FLOWER := Rect2(680,670,490,540)
var age := -0.01
var bed: AudioStreamPlayer
var brook: AudioStreamPlayer
var flutter: AudioStreamPlayer
var storm_time := -1.0
var basket_time := -1.0


func _sound(clip: AudioStream, db: float, pitch := 1.0, bus := "Ambience") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = clip
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	return p


func _ready() -> void:
	bed = _sound(preload("res://assets/audio/sfx/clear_canopy.ogg"), -2, 0.93)
	brook = _sound(preload("res://assets/audio/music/brook_amb.ogg"), -26)
	flutter = AudioStreamPlayer.new()
	flutter.stream = preload("res://assets/audio/sfx/meadow_brush.wav")
	flutter.bus = "Ambience"
	flutter.volume_db = -16
	flutter.pitch_scale = 1.35
	add_child(flutter)


func advance(t: float) -> void:
	if age < 2.94 and t >= 2.94:
		_sound(preload("res://assets/audio/sfx/splash.wav"), -26, 1.6)
	if age < 4.65 and t >= 4.65:
		_sound(preload("res://assets/audio/sfx/meadow_brush.wav"), -16)
	if age < 8.46 and t >= 8.46:
		bed.pitch_scale = 1.03
		bed.play(0.15)
	if age < 8.9 and t >= 8.9:
		_sound(preload("res://assets/audio/sfx/meadow_brush.wav"), -18, 1.16)
	if age < 17.0 and t >= 17.0:
		flutter.play()
		_sound(preload("res://assets/audio/sfx/meadow_brush.wav"),-18,0.77)
	age = t
	bed.volume_db = -2.0 + linear_to_db(maxf(0.001, 1.0 - smoothstep(15.3,16.0,t)))
	brook.volume_db = -26.0 - 40.0*smoothstep(10,18,t)
	if t >= LENGTH:
		brook.stop()
		bed.stop()
	queue_redraw()


func _plate(tex: Texture2D, center: Vector2, zoom: float, tint := Color.WHITE) -> Vector2:
	var s := get_viewport_rect().size
	var edge := maxf(s.x,s.y)*zoom
	var origin := (s*0.5 - center*edge).clamp(s-Vector2.ONE*edge,Vector2.ZERO)
	draw_texture_rect(tex,Rect2(origin,Vector2.ONE*edge),false,tint)
	return origin


func _butterfly(point: Vector2, size: float, rest: bool, clock: float) -> void:
	var span := 0.6 + 0.37*sin(clock*(6.0 if rest else 28.0))
	draw_set_transform(point,-0.2,Vector2.ONE*size)
	for d in [-1,1]:
		draw_set_transform(point,-0.2,Vector2(d*span,1.0)*size)
		for c in [Vector2(9,-17),Vector2(6,-7)]:
			var r := 6.0 if c.x < 8 else 9.0
			draw_circle(c,r,Color("482938"),true,-1,true)
			draw_circle(c,r*0.79,Color("ffaf38"),true,-1,true)
			draw_circle(c+Vector2(2,-2),r*0.34,Color("fff0a3"))
	draw_set_transform(point,-0.2,Vector2.ONE*size)
	draw_line(Vector2.ZERO,Vector2(0,-17),Color("432232"),3,true)
	draw_set_transform(Vector2.ZERO)


func _rabbit(s: Vector2) -> void:
	var u := clampf((age-4.65)/0.72,0,1)
	var v := clampf((age-7.06)/0.56,0,1)
	var hop := sin(PI*u)+sin(PI*v)
	var center := s*Vector2(-0.12+0.43*u+0.86*v,0.73)
	var h := s.y*0.28
	var air := hop > 0.1
	var region := Rect2(660,116,563,368) if air else Rect2(135,62,415,483)
	var size := Vector2(h*region.size.x/region.size.y,h)*(0.78 if air else 1.0)
	draw_set_transform(center,0,Vector2(1,0.19))
	draw_circle(Vector2.ZERO,h*0.48,Color(0.09,0.18,0.09,0.36))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(PROPS,Rect2(center-Vector2(size.x*0.5,size.y+h*0.56*hop),size),region)


func _portrait(s: Vector2, index: int, tide: float) -> Vector2:
	var h := minf(s.x*0.94,s.y*1.14)
	var x := 0.0 if index >= 2 else maxf(0,(s.x-h)*0.32)
	var pos := Vector2(x,s.y-h*0.91+sin(tide*2.9)*h*0.006)
	var cell := Vector2(index%2,index/2)*627.0
	draw_texture_rect_region(POSES,Rect2(pos,Vector2.ONE*h),Rect2(cell+Vector2(4,4),Vector2(619,618)),
		Color("bbc7e2") if index>=2 else Color.WHITE)
	return pos + Vector2(0.943,0.575)*h

func _draw() -> void:
	var s := get_viewport_rect().size
	var k := s.y/1080.0
	var t := age
	if basket_time >= 0:
		_drop(s,basket_time)
		return
	if storm_time >= 0:
		_wind(s,storm_time)
		return
	if t >= LENGTH:
		return
	if t < 3.65:
		var z := lerpf(2.18,1.85,smoothstep(0,3.65,t))
		var origin := _plate(ART,Vector2(0.55,0.89),z)
		var u := smoothstep(2.16,3.13,t)
		var dew := origin+Vector2(0.57,0.801)*maxf(s.x,s.y)*z + Vector2(0,s.y*u*u*0.85)
		draw_circle(dew,12*k,Color(0.53,0.92,1,0.75),true,-1,true)
		draw_circle(dew+Vector2(-3,-4)*k,4*k,Color.WHITE)
	elif t < 7.8:
		_plate(ART,Vector2(0.5,0.55),1.05+0.09*smoothstep(3.65,7.8,t))
		_rabbit(s)
	elif t < 11.8:
		_plate(ELARA,Vector2(0.46,0.65-0.043*smoothstep(7.8,11.8,t)),1.02+0.1*smoothstep(7.8,11.8,t))
		if t>9.8:
			var v := (t-9.8)/2
			_butterfly(s*Vector2(1.08-0.21*v,0.46+0.09*sin(v*TAU)),k*1.5,false,t)
	elif t < 16.8:
		_plate(ART,Vector2(0.52,0.56),1.26+0.02*(t-11.8))
		var smile := t>14.04 and t<14.92
		var finger := _portrait(s,1 if smile else 0,t)
		var approach := 1.0-smoothstep(11.8,13.43,t)
		var rise := smoothstep(15.25,17.5,t)
		var pos := finger + s*Vector2(0.15*approach-0.14*rise, -0.49*rise+approach*(-0.16+0.07*sin((t-11.8)*6)))
		_butterfly(pos,2.25*k,approach+rise<0.01,t)
	else:
		var u := (t-16.8)*0.5
		_butterfly(s*Vector2(0.62-0.28*u,0.24-0.32*u+0.045*sin(7*u)),k*(2.15-1.5*u),false,t)
	for i in 58:
		var p := Vector2(fposmod(0.618*i+t*0.012,1),fposmod(i*0.377-t*0.025,1))
		draw_circle(p*s,k*(1.7+sin(i)),Color(1,0.96,0.68,0.35+0.31*sin(i+t*2)))
	if t<2.4:
		draw_rect(Rect2(Vector2.ZERO,s),Color(0.024,0.018,0.046,1-smoothstep(0.25,1.72,t)))


func _wind(s: Vector2, t: float) -> void:
	if t < 1.15:
		_butterfly(s*Vector2(0.45+0.13*t-1.2*pow(t,4),0.38+0.16*t),s.y/730,false,t)
		for i in 9:
			var u := t*1.65-i*0.074
			var p := Vector2(1.07-u,0.52-0.42*u+0.11*sin(i*2.1))
			var flap := sin(t*22+i)*0.018
			draw_polyline(PackedVector2Array([s*(p+Vector2(-0.017,flap)),s*p,s*(p+Vector2(0.017,flap))]),Color("223448"),s.y*0.003,true)
	elif t<5:
		draw_rect(Rect2(Vector2.ZERO,s),Color(0.09,0.07,0.22,0.12+0.22*smoothstep(1.15,5,t)))
		_portrait(s,2 if t<3.94 else 3,t)
		for i in 25:
			var p := Vector2(fposmod(0.617*i-t*(0.73+0.19*sin(i)),1),0.5+0.47*sin(i*13+t))
			draw_line(p*s,p*s+Vector2(0.024,0.004*sin(t*8+i))*s,Color(0.8,0.91,1,0.4),2,true)


func _drop(s: Vector2,t: float) -> void:
	_plate(ART,Vector2(0.5,0.83),1.52,Color("7883a1"))
	var u := clampf(t/0.9,0,1)
	var bounce := maxf(0,1.0-absf(t-1.03)/0.13)
	var k := s.y/1080
	var point := Vector2(0.55-0.19*u,-0.28+0.96*u*u-0.055*bounce)*s
	draw_set_transform(point,-1.26*u+0.14*bounce,Vector2.ONE*k)
	draw_texture_rect_region(PROPS,Rect2(-187,-209,374,418),Rect2(90,680,472,534))
	draw_set_transform(Vector2.ZERO)


func rustle_basket() -> void:
	_sound(preload("res://assets/audio/sfx/meadow_brush.wav"), -8)
