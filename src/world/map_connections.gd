@tool
extends Resource

## door key -> [destination level ID, arrival marker]. An empty pair disconnects it.
@export var links: Dictionary = {}
## level ID -> {user-named door: normalized location on the room background}.
@export var doors: Dictionary = {}
@export var positions: Dictionary = {}

func route(room: String, door: String, target: String, arrival: String) -> Array:
	# The rescue chapter reuses the market trigger for a separate story exit.
	if room == "village" and door == "South" and target == "path":
		return [target, arrival]
	return links.get(room + "/" + door, [target, arrival])
