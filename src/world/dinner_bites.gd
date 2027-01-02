extends Node2D

const REAR := preload("res://assets/levels/tree_home/supper_rear.png")
var rear := false
var skip := false
const BITES := preload("res://assets/levels/tree_home/supper_eat.png")
const EMPTY := preload("res://assets/levels/tree_home/supper_empty.png")
const REVEAL := preload("res://src/ui/supper_bites.gdshader")
const ART := preload("res://src/ui/supper_pose.gd")
const BY_HAND := ["fish_pie","berry_tart","apple_cakes","honey_pancakes"]
const TINT := {
	"pilaf":"e9b455", "porridge":"f8dcb1", "fruit_salad":"f49a52",
	"herb_trout":"d2854f", "garden_omelet":"ffd453", "curry":"f9a039",
	"mushroom_broth":"a45a31", "tomato_rice":"ed672c", "veg_stew":"d98d45"
}

var row: int
var dish: Node2D
var pose := Sprite2D.new()
var reach := Polygon2D.new()
var portion := Polygon2D.new()
var reveal := ShaderMaterial.new()
var done := false

func _crockery(id: String) -> void:
	var bowl := id in ART.BOWLS
	var pie := id == "fish_pie"
	var base := Sprite2D.new()
	base.texture = EMPTY
	base.region_enabled = true
	base.region_rect = Rect2(911,99,814,705) if bowl else Rect2(24,127,856,658)
	base.region_filter_clip_enabled = true
	var size := Vector2(84,37) if pie else (dish as Sprite2D).texture.get_size()*dish.scale
	if id == "honey_pancakes":
		size.y *= 0.80
		base.position.y = 5
	base.scale = size/base.region_rect.size
	dish.add_child(base)
	base.show_behind_parent = true
	base.scale /= dish.scale
	base.position /= dish.scale
	base.hide()
	reveal.shader = REVEAL
	reveal.set_shader_parameter("extent",Vector2(116,60) if pie else (dish as Sprite2D).texture.get_size())
	reveal.set_shader_parameter("center",Vector2(0,-6) if pie else Vector2.ZERO)
	reveal.set_shader_parameter("bowl",bowl)
	dish.material = reveal

func _frame(index: int) -> void:
	var left: int = [0,314,627,941][index]
	var top: int = [0,318,631,942][row]
	var bottom: int = [315,624,939,1254][row]
	# Feet point toward the table, behind the cushion and apron.
	if rear: bottom = [247,556,872,1183][row]
	var cell := Rect2(left,top,313,bottom-top)
	var hip := Vector2([158,470,784,1097][index],[247,556,872,1183][row])
	pose.region_rect = cell
	pose.position = (cell.get_center()-hip)*pose.scale
	# Bring just the extended wrist and utensil in front of the painted table.
	if rear:
		pose.position.y -= 5 if index == 0 else 0
		reach.hide()
		portion.hide()
		return
	reach.visible = index == 0
	if index == 0:
		var pts := PackedVector2Array([Vector2(-55,27),Vector2(-25,22),Vector2(9,49),Vector2(9,64),Vector2(-32,50),Vector2(-54,45)])
		reach.polygon = pts
		for i in pts.size(): pts[i] += hip
		reach.uv = pts
		reach.scale = pose.scale
	portion.visible = row < 2 and index == 1
	portion.position = Vector2(-1,-34 if row == 0 else -29)

func _pause(seconds: float) -> void:
	var remaining := seconds*0.72
	while remaining > 0 and not skip:
		await get_tree().process_frame
		remaining -= get_process_delta_time()


func _input(event: InputEvent) -> void:
	if not done and not event.is_echo() and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		skip = true

func dine(guest: AnimatedSprite2D, food: Node2D, id: String, save_corner: bool) -> void:
	var elf := guest.name == "Elara"
	row = (1 if elf else 0) + (2 if id in BY_HAND else 0)
	dish = food
	position = guest.position
	_crockery(id)
	rear = guest.position.y > 1200
	if rear: z_index = 3
	pose.texture = REAR if rear else BITES
	pose.region_enabled = true
	pose.region_filter_clip_enabled = true
	pose.scale = guest.scale
	add_child(pose)
	reach.texture = BITES
	reach.z_index = 2
	add_child(reach)
	portion.polygon = PackedVector2Array([Vector2(-6,1),Vector2(-4,-2),Vector2(1,-3),Vector2(5,-1),Vector2(6,1),Vector2(0,2)])
	portion.color = Color(TINT.get(id,"efb85a"))
	add_child(portion)
	_frame(3)
	if not rear: hide()
	if elf: await _pause(0.28)
	await create_tween().tween_property(dish,"position:y",1141.0 if rear else 1129.0,0.24).set_trans(Tween.TRANS_SINE).finished
	guest.hide()
	show()
	var count := 5 if id in ART.BOWLS else 4
	var leave := save_corner and not elf
	var take: Tween
	for n in range(count-int(leave)):
		if skip: break
		_frame(0)
		await _pause(0.26)
		dish.get_child(0).show()
		take = create_tween().set_trans(Tween.TRANS_SINE)
		take.tween_method(_eat_fraction,float(n)/count,float(n+1)/count,0.31)
		_frame(1)
		await _pause(0.22)
		_frame(2)
		await _pause(0.32 if id in ART.BOWLS else 0.23)
		_frame(3)
		await _pause(0.52 + 0.08*((n+int(elf))%3))
	if take and take.is_valid(): take.kill()
	dish.get_child(0).show()
	_eat_fraction(float(count-int(leave))/count)
	_frame(3)
	if not rear:
		hide()
		guest.show()
		guest.play("default")
	done = true

func _eat_fraction(value: float) -> void:
	reveal.set_shader_parameter("eaten",value)
