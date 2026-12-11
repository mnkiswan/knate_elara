extends Control
## Compatibility for editor sessions that still run boot.tscn.
const TITLE := preload("res://scenes/main/title.tscn")


func _ready() -> void:
	get_tree().change_scene_to_packed.call_deferred(TITLE)
