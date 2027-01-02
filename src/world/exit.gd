class_name LevelExit
extends Area2D
## Walk into it to travel to another level. Disabled exits show a gentle
## "not yet" message so players learn where the story wants them to go.

@export var target_level := ""
@export var target_spawn := "start"
@export var required_flag := ""
@export var enabled := true
@export var locked_message := ""
@export var size := Vector2(200, 200)

var _cool := 0.0


func _ready() -> void:
	collision_layer = Combat.LAYER_TRIGGER
	collision_mask = Combat.LAYER_PLAYER
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	add_child(cs)
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)


func _on_body(b: Node) -> void:
	if b != Game.player or Director.busy:
		return
	if not enabled or (not required_flag.is_empty() and not Game.flag(required_flag)):
		if locked_message != "" and _cool <= 0.0:
			_cool = 3.0
			UI.toast(locked_message)
		return
	if Game.level.level_id != "clearing":
		Audio.sfx("whoosh", -8.0)
	Game.use_door(Game.level.level_id, str(name), target_level, target_spawn)
