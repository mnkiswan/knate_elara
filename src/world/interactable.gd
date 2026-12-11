class_name Interactable
extends Node2D
## Anything the player can inspect/talk to. The player picks the nearest
## enabled interactable within `radius` and shows its prompt.

signal interacted(by: Node)

@export var prompt := "Inspect"
@export var radius := 150.0
@export var enabled := true
@export var one_shot := false
@export var prompt_height := 150.0
@export var highlight := true

var _marker: Node2D


func _ready() -> void:
	add_to_group("interactables")
	if highlight:
		_marker = Node2D.new()
		_marker.z_index = 40
		add_child(_marker)
		var s := Sprite2D.new()
		s.texture = FX.soft_tex()
		s.modulate = Color(1.0, 0.9, 0.5, 0.55)
		s.scale = Vector2(0.35, 0.35)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = m
		_marker.add_child(s)
		_marker.position = Vector2(0, -prompt_height + 30)
		var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops()
		t.tween_property(_marker, "position:y", -prompt_height + 18, 0.8).set_trans(Tween.TRANS_SINE)
		t.tween_property(_marker, "position:y", -prompt_height + 30, 0.8).set_trans(Tween.TRANS_SINE)
	_update_marker()


func set_enabled(v: bool) -> void:
	enabled = v
	_update_marker()


func _update_marker() -> void:
	if _marker:
		_marker.visible = enabled


func interact(by: Node) -> void:
	if not enabled:
		return
	if one_shot:
		set_enabled(false)
	Audio.sfx("ui_confirm", -6.0)
	interacted.emit(by)
