extends Node
const Folk := preload("res://src/actors/market_villager.gd")
const Stories := preload("res://src/world/colony_stories.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ready() -> void:
	check(Stories.CHILDREN.size() == 12, "Child roster changed")
	check(Folk.CAST.size() == 24, "Resident roster changed")
	for who in Folk.CAST:
		var r := Folk.new()
		r.display_name = who
		r.role = "sit" if who in ["Bud", "Reed"] else "wander"
		add_child(r)
		check(r.sprite.scale.x == r.sprite.scale.y, who + " distorted")
		check((r.body_height < 130) == (who in Stories.CHILDREN), who + " age scale")
		var frames := r.sprite.sprite_frames
		for clip in frames.get_animation_names():
			check(frames.get_frame_count(clip) >= 2, who + " static " + clip)
			for i in frames.get_frame_count(clip):
				var tex := frames.get_frame_texture(clip, i) as AtlasTexture
				check(Rect2(Vector2.ZERO, tex.atlas.get_size()).encloses(tex.region), who + " outside sheet")
		r._animate(0.01)
		check(r.sprite.animation == &"idle_down", who + " idle")
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			r.velocity = dir * 100
			r._animate(0.1)
			var expected := "run_up" if dir == Vector2.UP else "run_down" if dir == Vector2.DOWN else "run_right"
			check(r.sprite.animation == expected, who + " walk " + expected)
			if dir.x != 0:
				check(r.sprite.flip_h == (dir.x < 0), who + " side facing")
		r.velocity = Vector2.ZERO
		r._next_task = 0
		r._animate(0.1)
		check(r.sprite.animation == &"work_down", who + " task")
		r._animate(1.9)
		r._animate(0.1)
		check(r.sprite.animation == &"idle_down", who + " return to idle")
		r.free()
	print("colony_motion_test: ", failures, " failure(s)")
	get_tree().quit(int(failures > 0))
