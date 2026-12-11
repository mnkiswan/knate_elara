@tool
class_name EpisodeCard
extends Button
## A big picture button (main menu). Set its title, text and picture in the Inspector;
## the look comes from the theme's CardButton style.

@export var chapter := "":
	set(v):
		chapter = v
		_apply()
@export var title := "Episode":
	set(v):
		title = v
		_apply()
@export_multiline var subtitle := "":
	set(v):
		subtitle = v
		_apply()
@export var picture: Texture2D:
	set(v):
		picture = v
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	%Chapter.text = chapter
	%Title.text = title
	%Subtitle.text = subtitle
	%Picture.texture = picture
