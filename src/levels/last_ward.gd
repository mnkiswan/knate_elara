extends Node2D
## The energy left after the ritual becomes a shield between the blade and the well.
var stored := 0
var age := 0.0
var impact := 0.0


func _process(delta: float) -> void:
	age += delta
	impact = move_toward(impact, 0.0, delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var a := smoothstep(0.0,0.24,age)
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.65))
	for i in 3:
		var radius := 234.0 + i * (10.0 + 7.0*impact)
		draw_arc(Vector2.ZERO,radius,-0.28,PI+0.28,64,Color(0.63,0.78,1,a*(0.8-i*0.27)),3.0+i*2,true)
	for i in stored:
		var point := Vector2.from_angle(PI*(i+1.0)/(stored+1.0))*244.0
		draw_circle(point,8.0+impact*5.0,Color(1,0.85,0.46,a))
	for i in 32:
		var v := Vector2.from_angle(PI*i/31.0)
		var h := (60.0 + 40.0*sin(age*6+i*2.0)+impact*175.0)
		draw_line(v*235.0, v*235.0-Vector2.DOWN*h, Color(0.65,0.78,1,a*(0.25+impact*0.45)),2.0,true)
