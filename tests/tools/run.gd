extends Node
## Runs a tool script that needs the autoloads:
##   godot --headless --path . res://tests/tools/run.tscn -- tool=gen_hud

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tool="):
			load("res://tests/tools/%s.gd" % a.substr(5)).new().run()
	get_tree().quit()
