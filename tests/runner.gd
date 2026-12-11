extends Node
## Spawns the persistent test driver, then gets out of the way.


func _ready() -> void:
	var d := Node.new()
	d.set_script(load("res://tests/driver.gd"))
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(d)
