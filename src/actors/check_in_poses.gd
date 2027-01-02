extends RefCounted
const SIDE := preload("res://assets/characters/heroes/check_side.png")
const VERTICAL := preload("res://assets/characters/heroes/check_vertical.png")
# Each beat is speaker then listener. t talk, w worry, d downcast,
# s smile, l laugh, n attentive, g gentle reassurance.
const BEATS := {
	"rain":"wn dw gw", "trust":"wn dw ww dd", "safe":"wn wn gd",
	"recipe":"tn ts ll", "counter":"tn dn wn sg", "pie":"wn gn tn sl",
	"rows":"wn ts sl ll", "mud":"tn ts ss ll", "2":"wn ts sl sl",
	"3":"wn dg gs", "5":"wn wg gs", "7":"tn tn ts sl",
	"10":"tn tn ts sl", "15":"tn tn ts sl", "20":"sn ts ss sl",
	"30":"wn dw gg sg", "40":"sn ts ts sg", "50":"wn dg ww gg",
	"51":"wn ts ss sl", "52":"gn dg ss sl", "desk":"tn gs ls",
	"market":"wn ts ss sl", "served":"tn gs ss", "farm":"wn tn tg",
	"pace":"wn ts gs", "quiet":"wn dw gg", "habit":"wn dn tn sl",
	"company":"wn gg gs"
}


static var right_sheet: ImageTexture


static func install(sprite: AnimatedSprite2D, elf: bool) -> void:
	if sprite.sprite_frames.has_animation("check_0_left"): return
	var frames := sprite.sprite_frames.duplicate(false) as SpriteFrames
	var foot := -sprite.offset
	# Flipping the sprite disables hero_blend. Mirror the atlas once instead.
	if right_sheet == null:
		var image := SIDE.get_image()
		if image.is_compressed(): image.decompress()
		image.flip_x()
		right_sheet = ImageTexture.create_from_image(image)
	for direction in ["left","right","down","up"]:
		var side: bool = direction in ["left","right"]
		var sheet := SIDE if side else VERTICAL
		var cell := sheet.get_width() / 4.0
		for index in 8:
			var clip := "check_%d_%s" % [index,direction]
			frames.add_animation(clip)
			# Front/back use the original neutral and relaxed poses.
			if not side and index in [0,2,4,7]:
				var idle := "idle_" + str(direction)
				frames.add_frame(clip,frames.get_frame_texture(idle,3 if index == 2 else 0))
				continue
			var col := index % 4 if side else [1,3,5,6].find(index)
			var row := (2 if elf else 0) + ((index >> 2) if side else int(direction == "up"))
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.filter_clip = true
			tex.region = Rect2(Vector2(col,row)*cell+Vector2(2,2),Vector2.ONE*(cell-4))
			var boot := Vector2(158,297 if row == 2 else 300)
			if side: boot = Vector2(141 if elf else 146,298)
			if direction == "right":
				tex.atlas = right_sheet
				tex.region.position.x = sheet.get_width() - tex.region.end.x
				boot.x = 313.5 - boot.x
			var inset := (foot + Vector2(2,2) - boot * cell / 313.5).round()
			tex.margin = Rect2(inset, frames.get_frame_texture("idle_left",0).get_size()-tex.region.size)
			frames.add_frame(clip,tex)
	sprite.sprite_frames = frames


static func pose(beat: String, talking: bool, elapsed: float, left: float) -> String:
	var mood := beat[0 if talking else 1]
	var time := elapsed - (0.09 if talking else 0.46)
	var frame := 0
	if time >= 0 and left > 0.18:
		match mood:
			"w": frame = 5 if talking and time > 0.2 and time < 1.5 and left > 0.48 else 4
			"d": frame = 4 if time < 0.3 or left < 0.55 else (5 if talking and time < 0.87 else 6)
			"l": frame = 2 if time < 0.36 or left < 0.63 or (time > 0.83 and time < 1.14) else 3
			"s","g":
				frame = 1 if talking and time < 0.58 else (2 if mood == "s" else 7)
			"t": frame = 1 if left > 0.48 and time < 1.45 else 0
	if frame == 0: return "idle"
	return "check_%d" % frame
