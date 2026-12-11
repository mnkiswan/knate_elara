class_name NPC
extends Actor
## Friendly character. Talks when interacted with; can be animated
## (AnimatedSprite2D "Sprite") or a single painted sprite ("Body") that breathes.

signal talked(npc: NPC)

@export var portrait := ""
@export_multiline var lines: PackedStringArray = []
@export var talk_prompt := "Talk"
@export var face_player := true
@export var custom_talk := false    ## level script handles `talked`

var interact: Interactable
var _body: Sprite2D


func _ready() -> void:
	team = Team.NEUTRAL
	invulnerable = true
	super._ready()
	collision_layer = Combat.LAYER_WORLD
	collision_mask = 0
	_body = get_node_or_null("Body") as Sprite2D
	if _body:
		var t := create_tween().set_loops()
		t.tween_property(_body, "scale:y", _body.scale.y * 1.025, 1.1).set_trans(Tween.TRANS_SINE)
		t.tween_property(_body, "scale:y", _body.scale.y, 1.1).set_trans(Tween.TRANS_SINE)
	interact = Interactable.new()
	interact.prompt = talk_prompt
	interact.prompt_height = body_height + 40.0
	interact.radius = 170.0
	add_child(interact)
	interact.interacted.connect(_on_interacted)


func _tick(delta: float) -> void:
	move_input = Vector2.ZERO
	_apply_movement(delta, move_speed)
	if sprite and not sprite.animation.begins_with("run"):
		play_anim("idle")


func _on_interacted(by: Node) -> void:
	if face_player and sprite:
		face(by)
	talked.emit(self)
	if custom_talk or lines.is_empty():
		return
	UI.dialogue.name_override["villager"] = display_name
	await Director.say(Array(lines))
	UI.dialogue.name_override.erase("villager")
