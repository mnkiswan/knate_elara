extends Node2D
## Floor-space spell and fracture front. The same radius drives guard impacts.
const GLYPHS := preload("res://src/levels/ritual_circles.gd").CENTERS
const SPEED := 2300.0
var age := 0.0
var gathering := false
var reach := 0.0
var fissures: Array[PackedVector2Array] = []


func setup(source: Vector2, radius: float, walls: PackedVector2Array) -> void:
	position = source
	z_index = -2
	gathering = radius <= 0
	reach = radius
	if gathering:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(source.x + source.y)
	for i in 13:
		var axis := Vector2.from_angle(TAU * (i + rng.randf_range(-0.22,0.22)) / 13)
		var path := PackedVector2Array([Vector2.ZERO])
		for j in range(1,18):
			var point := axis * (reach * j / 17) + axis.orthogonal() * rng.randf_range(-34,34)
			# Leave room for the stone chips to travel before reaching a wall.
			var edge := source + point + axis * 115.0
			if Geometry2D.is_point_in_polygon(edge, walls):
				break
			path.append(point)
		fissures.append(path)


func _process(delta: float) -> void:
	age += delta
	if age > (1.32 if gathering else reach / SPEED + 1.05):
		queue_free()
	else:
		queue_redraw()


func _halo(at: Vector2, size: Vector2, opacity: float) -> void:
	draw_texture_rect(FX.soft_tex(), Rect2(at - size * 0.5, size), false, Color(0.84,0.66,1.0,opacity))


func _draw() -> void:
	if gathering:
		var t := smoothstep(0.05,1.02,age)
		var fade := 1.0 - smoothstep(1.04,1.32,age)
		for glyph: Vector2 in GLYPHS:
			var ray := glyph - position
			for side in [-1,1]:
				var trail := PackedVector2Array()
				for i in 24:
					var f := maxf(0.0, t - (23-i)*0.019)
					trail.append(ray * (1.0-f) + ray.orthogonal() * (0.21*side*sin(PI*f)))
				if t > 0.01:
					draw_polyline(trail, Color(0.66,0.36,1,0.34*fade), 17,true)
					draw_polyline(trail, Color(1,0.92,0.76,fade), 4,true)
				_halo(trail[-1], Vector2(150,120),fade)
		_halo(Vector2.ZERO, Vector2(980,470)*t,t*fade)
		_halo(Vector2.ZERO, Vector2(1450,68)*t,t*fade)
		return
	var radius := age*SPEED
	var alpha := 1.0 - smoothstep(reach*0.78,reach,radius)
	for width in [86,28,6]:
		draw_arc(Vector2.ZERO,radius,0,TAU,128,Color(0.91,0.79,1,alpha*5.5/width),width,true)
	for path in fissures:
		for i in range(1,path.size()):
			var a := path[i-1]
			var b := path[i]
			var u := age - a.length()/SPEED
			if u <= 0:
				break
			var end := a.lerp(b,clampf(u*SPEED/a.distance_to(b),0,1))
			var fade := 1.0 - smoothstep(0.38,0.98,u)
			draw_line(a,end,Color(0.12,0.06,0.2,fade),10,true)
			draw_line(a,end,Color(1,0.78,1,1.0-smoothstep(0.06,0.43,u)),4,true)
			if i % 2 == 0:
				continue
			var k := minf(1.0,u/0.52)
			var ground := a + a.normalized()*98*k
			var rock := ground + Vector2.UP*460*k*(1-k)
			var dir := Vector2.from_angle(k*7+i)*11
			draw_circle(ground,9,Color(0.08,0.04,0.16,0.45*fade))
			draw_colored_polygon(PackedVector2Array([rock-dir,rock+dir.orthogonal(),rock+dir,rock-dir.orthogonal()*0.54]),Color(0.32,0.24,0.43,fade))
			draw_line(rock-dir,rock+dir.orthogonal(),Color(0.8,0.68,0.88,fade),3,true)
