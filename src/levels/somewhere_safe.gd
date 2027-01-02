extends Node
## One-time arrival choreography. Actor positions remain the anchors for shadows and dialogue.
const POSES := preload("res://assets/levels/tree_home/shelter.png")
const BOOKS := preload("res://assets/levels/tree_home/books.png")
const BOOTS := [174,470,764,1100,172,471,779,1098,162,470,791,1094,166,470,789,1094]
const SAFE := Vector2(1390,542)
const GRIMOIRE := Rect2(683,980,205,258)
const RECIPE := Rect2(994,977,210,262)
const SIZE := 0.535
var room: Level
var ella: Actor
var knate: Actor
var pair: Sprite2D

func setup(lvl: Level) -> void:
	room = lvl
	ella = lvl.buddy
	knate = lvl.player

static func icon(rect: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = BOOKS
	atlas.region = rect
	atlas.filter_clip = true
	return atlas

static func place_safe(lvl: Level) -> void:
	var box := Sprite2D.new()
	box.name = "GrimoireSafe"
	box.texture = icon(Rect2(45,970,225,260))
	box.scale = Vector2.ONE*0.52
	box.offset.y = -130
	lvl.add_actor(box,SAFE)
	var solid := StaticBody2D.new()
	var hit := CollisionShape2D.new()
	var base := RectangleShape2D.new()
	base.size = Vector2(101,52)
	hit.shape = base
	solid.add_child(hit)
	lvl.add_actor(solid,SAFE-Vector2(0,23))
	if not Game.flag("elara_recipe_book"):
		var book := Sprite2D.new()
		book.name = "Cookbook"
		book.texture = icon(RECIPE)
		book.scale = Vector2.ONE*0.23
		lvl.add_actor(book,SAFE+Vector2(-17,-155))

func _sound(stream: AudioStream, gain: float) -> void:
	var cue := AudioStreamPlayer.new()
	add_child(cue)
	cue.bus = "SFX"
	cue.stream = stream
	cue.volume_db = gain
	cue.finished.connect(cue.queue_free)
	cue.play()

func pose(actor: Actor, index: int) -> void:
	var sprite := actor.get_node_or_null("ShelterPose") as Sprite2D
	actor.sprite.visible = index < 0
	if index < 0:
		if sprite: sprite.hide()
		return
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "ShelterPose"
		sprite.texture = POSES
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.centered = false
		sprite.scale = Vector2.ONE*SIZE
		actor.add_child(sprite)
	var x := (index%4)*313
	var y := floori(index/4.0)*313
	sprite.region_rect = Rect2(x,y,313,313)
	sprite.offset = Vector2(x-BOOTS[index],-301)
	sprite.show()

func _exchange(index: int) -> void:
	if not pair:
		pair = Sprite2D.new()
		pair.texture = BOOKS
		pair.region_enabled = true
		pair.region_filter_clip_enabled = true
		pair.scale = Vector2.ONE*SIZE
		pair.centered = false
		room.add_actor(pair,ella.position)
	var x := (index%2)*627
	var y := floori(index/2.0)*314
	pair.region_rect = Rect2(x,y,627,313)
	pair.offset = Vector2(-181,-305)
	pair.show()
	for actor in [ella,knate]:
		pose(actor,-1)
		actor.sprite.hide()

func _separate() -> void:
	pair.hide()
	ella.sprite.show()
	knate.sprite.show()

func _drip(at: Vector2) -> void:
	for i in 9:
		var drop := Polygon2D.new()
		drop.polygon = PackedVector2Array([Vector2(0,-5),Vector2(-2,1),Vector2(0,3),Vector2(2,1)])
		drop.color = Color(0.62,0.86,1,0.85)
		room.add_actor(drop,at+Vector2(randf_range(-12,12),0))
		drop.z_index = 2
		var fall := drop.create_tween()
		fall.tween_interval(i*0.063)
		fall.tween_property(drop,"position",drop.position+Vector2(randf_range(-14,14),63),0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(drop,"modulate:a",0.0,0.13)
		fall.tween_callback(drop.queue_free)

func _tracks(actor: Actor) -> void:
	var last := actor.position
	var side := 1
	while is_inside_tree() and actor.position.y > 862:
		await get_tree().physics_frame
		if not is_instance_valid(actor): return
		if actor.position.distance_to(last) < 49: continue
		last = actor.position
		var mark := Sprite2D.new()
		mark.texture = FX.soft_tex()
		mark.scale = Vector2(30,45)/mark.texture.get_size()
		mark.modulate = Color(0.20,0.12,0.11,0.66)
		mark.rotation = 0.17*side
		mark.z_index = -2
		room.add_actor(mark,last+Vector2(11*side,0))
		side *= -1
		var dry := mark.create_tween()
		dry.tween_property(mark,"modulate:a",0.0,9.0)
		dry.tween_callback(mark.queue_free)

func _carry(actor: Actor, rect: Rect2, offset: Vector2) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = icon(rect)
	item.scale = Vector2.ONE*0.23
	item.position = offset
	actor.add_child(item)
	return item

# The brass key is sampled from the same cel as Elara's outstretched hand.
static func brass_key() -> Sprite2D:
	var key := Sprite2D.new()
	key.name = "SafeKey"
	key.texture = POSES
	key.region_enabled = true
	key.region_filter_clip_enabled = true
	key.region_rect = Rect2(572,157,34,24)
	key.scale = Vector2.ONE*0.7
	key.z_index = 4
	return key


func _turn_key() -> void:
	pose(ella,0)
	await Director.wait(0.34)
	pose(ella,1)
	await Director.wait(0.27)
	_sound(preload("res://assets/audio/sfx/plate_on.wav"),-18)
	await Director.wait(0.25)
	pose(ella,-1)


func _give_key() -> void:
	room.camera.pan_to(Vector2(1190,739),0.84,1.53)
	pose(ella,0)
	await Director.say(["elara/default: Here. The key to the safe.",
		"knate/thinking: You want me to keep it?",
		"elara/default: He wrote those notes for you. You shouldn't have to ask me to read them."])
	pose(knate,8)
	pose(ella,1)
	await Director.wait(0.45)
	var key := brass_key()
	room.add_actor(key,ella.position+Vector2(64,-71))
	pose(ella,-1)
	var pass_key := key.create_tween().set_trans(Tween.TRANS_SINE)
	pass_key.tween_property(key,"position",knate.position+Vector2(-48,-91),0.27)
	await pass_key.finished
	await Director.wait(0.31)
	pose(knate,10)
	var keep := key.create_tween().set_trans(Tween.TRANS_SINE)
	keep.tween_property(key,"position",knate.position+Vector2(-25,-61),0.26)
	keep.tween_property(key,"scale",Vector2.ZERO,0.18)
	await keep.finished
	key.queue_free()
	Audio.sfx("rustle",-9)
	Game.set_flag("knate_safe_key")
	await Director.say(["knate/default: I'll keep it close."])
	pose(knate,-1)


static func retrieve(lvl: Level) -> void:
	var box := lvl.world.get_node_or_null("GrimoireSafe") as Sprite2D
	if not box: return
	# Saves made before the handoff was added still have the stored book.
	if not Game.flag("knate_safe_key"): Game.set_flag("knate_safe_key")
	lvl.player.face(box)
	var key := brass_key()
	lvl.add_actor(key,lvl.player.position+Vector2(0,-72))
	var unlock := key.create_tween().set_trans(Tween.TRANS_SINE)
	unlock.tween_property(key,"position",SAFE+Vector2(0,-65),0.45)
	unlock.tween_property(key,"rotation",PI/2,0.23)
	await unlock.finished
	key.queue_free()
	Audio.sfx("gate_open",-12)
	box.texture = icon(Rect2(345,970,263,260))
	box.offset.x = 15
	await Director.wait(0.62)
	var book := Sprite2D.new()
	book.texture = icon(GRIMOIRE)
	book.scale = Vector2.ONE*0.23
	book.z_index = 3
	lvl.add_actor(book,SAFE+Vector2(0,-60))
	box.texture = icon(Rect2(45,970,225,260))
	box.offset.x = 0
	await book.create_tween().tween_property(book,"position",lvl.player.position+Vector2(0,-68),0.58).finished
	Game.set_flag("grimoire_in_safe",false)
	book.queue_free()


func _safekeeping() -> void:
	_exchange(0)
	await Director.wait(0.46)
	_exchange(1)
	Audio.sfx("book",-6)
	await Director.wait(0.54)
	_exchange(2)
	await Director.wait(0.9)
	_separate()
	var book := _carry(ella,GRIMOIRE,Vector2(18,-62))
	knate.face(Vector2.UP)
	room.camera.pan_to(Vector2(1240,608),1.5,1.40)
	await Director.walk_path(ella,[Vector2(1318,920),Vector2(1308,590),Vector2(1318,550)],212)
	ella.face(Vector2.RIGHT)
	var box := room.world.get_node("GrimoireSafe") as Sprite2D
	book.position = Vector2(-18,-54)
	await _turn_key()
	Audio.sfx("gate_open",-13)
	box.texture = icon(Rect2(345,970,263,260))
	box.offset.x = 15
	# Cover the painted contents until the actual carried book is seated.
	var recess := Polygon2D.new()
	recess.polygon = PackedVector2Array([Vector2(-74,-190),Vector2(53,-190),Vector2(53,-50),Vector2(-74,-50)])
	recess.color = Color("211923")
	box.add_child(recess)
	book.z_index = 3
	var place := book.create_tween()
	place.tween_interval(0.32)
	place.tween_property(book,"global_position",SAFE+Vector2(0,-60),0.52).set_trans(Tween.TRANS_SINE)
	await place.finished
	book.queue_free()
	recess.queue_free()
	await Director.wait(1.02)
	box.texture = icon(Rect2(45,970,225,260))
	box.offset.x = 0
	_sound(preload("res://assets/audio/sfx/thud.wav"),-12)
	await _turn_key()
	Game.set_flag("grimoire_in_safe")
	await Director.wait(0.5)
	room.camera.pan_to(Vector2(1180,800),1.3,1.34)
	await Director.walk_path(ella,[Vector2(1318,920),Vector2(1120,835)],212)
	ella.face(knate)
	knate.face(ella)
	await _give_key()
	# Return for the cookbook after Knate has put the key away.
	await Director.say(["elara/happy: Now there's a book I'd like you to read."])
	room.camera.pan_to(Vector2(1240,640),1.2,1.40)
	await Director.walk_path(ella,[Vector2(1318,920),Vector2(1308,565)],240)
	ella.face(Vector2.RIGHT)
	var recipe := room.world.get_node("Cookbook") as Sprite2D
	recipe.z_index = 3
	var pick := recipe.create_tween()
	pick.tween_property(recipe,"global_position",ella.position+Vector2(18,-65),0.48).set_trans(Tween.TRANS_SINE)
	await pick.finished
	recipe.reparent(ella)
	Audio.sfx("rustle",-8)
	room.camera.pan_to(Vector2(1180,800),1.3,1.34)
	await Director.walk_path(ella,[Vector2(1318,920),Vector2(1120,835)],235)
	recipe.queue_free()
	ella.face(knate)
	knate.face(ella)
	_exchange(3)
	await Director.wait(0.46)
	_exchange(4)
	await Director.wait(0.68)
	Audio.sfx("book",-4)
	_exchange(5)
	Game.set_flag("elara_recipe_book")
	await Director.wait(0.8)
	await Director.say(["knate/default: A recipe book. You write in the margins, too.",
		"elara/default: Important corrections. Look under fish pie.",
		"knate/grin: “Two handfuls of berries. Three if you eat one on the way.”"])
	_sound(preload("res://assets/audio/sfx/knate_hungry.wav"),-9)
	await Director.wait(1.25)
	_separate()
	pose(ella,3)
	pose(knate,11)
	await Director.say(["elara/laugh: I think you’ve got a volunteer for that third handful.",
		"knate/grin: Unfortunately.",
		"elara/happy: Kitchen’s upstairs. Come help me make dinner."])
	pose(ella,-1)
	pose(knate,-1)

func shelter() -> void:
	UI.hud_visible(false)
	ella.scripted = true
	ella.position = Vector2(982,1610)
	knate.position = Vector2(1097,1665)
	room.camera.snap_to_target()
	_tracks(ella)
	_tracks(knate)
	await Director.walk_all([[ella,Vector2(933,1310)],[knate,Vector2(1123,1340)]],249)
	ella.face(knate)
	knate.face(ella)
	await Director.pan(Vector2(1030,1220),1.1,1.29)
	# A breath between getting through the door and checking the pages.
	for actor in [ella,knate]:
		var breath: Tween = actor.sprite.create_tween().set_loops(2).set_trans(Tween.TRANS_SINE)
		breath.tween_property(actor.sprite,"position:y",actor.sprite.position.y-3.0,0.28)
		breath.tween_property(actor.sprite,"position:y",actor.sprite.position.y,0.39)
	await Director.wait(1.35)
	pose(ella,4)
	pose(knate,10)
	Audio.sfx("rustle",-6)
	_drip(ella.position+Vector2(43,-62))
	_drip(knate.position+Vector2(-52,-67))
	await Director.wait(1.2)
	pose(ella,5)
	pose(knate,-1)
	await Director.wait(0.48)
	pose(ella,6)
	await Director.wait(0.46)
	pose(ella,7)
	_drip(ella.position+Vector2(34,-62))
	await Director.wait(0.95)
	pose(knate,12)
	Audio.sfx("book",-6)
	await Director.wait(0.6)
	pose(ella,-1)
	pose(knate,13)
	await Director.wait(0.8)
	pose(knate,14)
	await Director.wait(1.25)
	await Director.say(["elara/worried: Was it his?"])
	pose(knate,15)
	await Director.say(["knate/default: Grandpa used to write in the margins. Even with a whole desk full of blank paper."])
	pose(knate,14)
	await Director.say(["knate/worried: Here. He started a note to me. The ink’s running."])
	await Director.wait(1.1)
	await Director.say(["elara/default: There’s blotting paper by the safe. Let’s get some between those pages.",
		"knate/default: I’ll need the book when Willow Bark sends for me.",
		"elara/default: Then you’ll know exactly where to find it."])
	pose(knate,13)
	await Director.wait(0.68)
	pose(knate,-1)
	var held := _carry(knate,GRIMOIRE,Vector2(-15,-61))
	room.camera.pan_to(Vector2(1170,802),2.2,1.3)
	await Director.walk_all([[ella,Vector2(1120,835)],[knate,Vector2(1260,835)]],208)
	held.queue_free()
	ella.face(knate)
	knate.face(ella)
	await Director.say(["elara/default: Knate, you can stay here. For as long as you need."])
	await Director.wait(1.0)
	await Director.say(["knate/default: ...Thank you, Elara."])
	await _safekeeping()
	room.camera.zoom_to(room.camera_zoom,1.2)
	await Director.walk_all([[ella,Vector2(510,935)],[knate,Vector2(700,954)]],245)
	ella.face(Vector2.LEFT)
	knate.face(ella)
	ella.scripted = false
	room.buddy.reset_trail()
	UI.hud_visible(true)
