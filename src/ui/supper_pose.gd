extends RefCounted
## A portion stays on the same sprite from the first step to the table.
const FOOD := preload("res://assets/levels/tree_home/supper_meal.png")
const HANDS := preload("res://assets/levels/tree_home/supper_hand.png")
const WALK := preload("res://assets/levels/tree_home/supper_front.png")
# Content bounds in the art sheet, then width at the hands and on the table.
const PORTIONS := {
	"pilaf":[Rect2(7,78,374,261),52,71],
	"porridge":[Rect2(386,64,325,282),47,62],
	"fruit_salad":[Rect2(728,64,330,279),48,64],
	"herb_trout":[Rect2(1059,108,388,211),61,82],
	"garden_omelet":[Rect2(2,393,364,270),54,72],
	"curry":[Rect2(367,377,343,296),48,64],
	"berry_tart":[Rect2(711,384,356,282),53,70],
	"apple_cakes":[Rect2(1069,392,375,269),55,73],
	"honey_pancakes":[Rect2(6,697,362,296),51,68],
	"mushroom_broth":[Rect2(369,700,335,295),46,62],
	"tomato_rice":[Rect2(705,705,368,288),52,70],
	"veg_stew":[Rect2(1074,696,365,302),49,65],
}
const BOWLS := ["porridge","fruit_salad","curry","mushroom_broth","veg_stew"]
const BOOTS := [310,622,934,1247]
const PALMS := [[826,845,872],[1146,1164,1188]]
const ROWS := [0,315,627,940,1254]

static func texture(id: String) -> Texture2D:
	if not PORTIONS.has(id): return Items.icon(id)
	var art := AtlasTexture.new()
	art.atlas = FOOD
	art.region = PORTIONS[id][0]
	art.filter_clip = true
	return art

static func width(id: String) -> float:
	return PORTIONS[id][2] if PORTIONS.has(id) else 85.0

static func portion(id: String) -> Sprite2D:
	var meal := Sprite2D.new()
	meal.texture = texture(id)
	meal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	meal.z_index = 1
	return meal

static func _grip(meal: Sprite2D, id: String, palm: Vector2, side: bool) -> void:
	var size := float(PORTIONS[id][1])/meal.texture.get_width()
	meal.scale = Vector2(size, size*(0.69 if side else 0.79))
	meal.position = palm - Vector2(0,meal.texture.get_height()*meal.scale.y*0.47)
	meal.show()

static func _frame(pic: Sprite2D, row: int, frame: int, feet: Vector2, mirror: bool) -> void:
	var rect := Rect2(roundi(313.5*frame),ROWS[row],313,ROWS[row+1]-ROWS[row])
	var center: float = [163,476,790,1103][frame]
	var pivot := Vector2(center,BOOTS[row])-rect.get_center()
	pic.texture = HANDS
	pic.region_enabled = true
	pic.region_filter_clip_enabled = true
	pic.region_rect = rect
	pic.flip_h = mirror
	pic.scale = Vector2.ONE*0.52
	if mirror: pivot.x *= -1
	pic.position = feet - pivot*pic.scale
	pic.show()

static func side_step(pic: Sprite2D, meal: Sprite2D, id: String, i: int, f: int, feet: Vector2, left: bool) -> void:
	_frame(pic,i,f,feet,left)
	var reach := 34.0 + (float(PORTIONS[id][1])-48.0)*0.35
	var lift := -53.0 if i == 0 else -51.0
	_grip(meal,id,feet+Vector2(-reach if left else reach,lift),true)

static func front_step(meal: Sprite2D, id: String, i: int, feet: Vector2) -> void:
	_grip(meal,id,feet+Vector2(0,-46 if i == 0 else -45),false)

static func lower(pic: Sprite2D, meal: Sprite2D, id: String, i: int, f: int, feet: Vector2) -> void:
	_frame(pic,i+2,f,feet,false)
	if f < 3:
		_grip(meal,id,feet+Vector2(0,(PALMS[i][f]-BOOTS[i+2])*0.52),false)
