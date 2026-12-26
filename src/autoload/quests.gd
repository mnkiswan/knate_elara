extends Node
## Lightweight objective tracker. Each quest: title, description, progress/target.

# IDs stay stable across saves. Main story progression is the default.
const MISSION := "Mission"
const QUEST := "Quest"
const TASK := "Task"
const CATEGORIES := [MISSION, QUEST, TASK]
const SIDE_STORIES := [
	"hens", "ball", "farm_help", "snow_courier", "snow_eaves",
	"snow_medicine", "snow_prisoners", "snow_last_patrol",
]


signal quest_started(id: String)
signal quest_updated(id: String)
signal quest_completed(id: String)

var quests := {}   # id -> {title, text, progress, target, done}
var order: Array[String] = []


func category(id: String) -> String:
	if Jobs.DB.has(id):
		return QUEST if Jobs.DB[id].tag == "Favour" else TASK
	if id in SIDE_STORIES:
		return QUEST
	if id in ["fruit", "flowers"]:
		return TASK
	return MISSION


func grouped_active() -> Dictionary:
	var groups := {MISSION: [], QUEST: [], TASK: []}
	for id in active():
		groups[category(id)].append(id)
	return groups


func reset() -> void:
	quests.clear()
	order.clear()
	quest_updated.emit("")


func start(id: String, title: String, text: String, target := 0, announce := true) -> void:
	if quests.has(id) and not quests[id].done:
		return
	quests[id] = {"title": title, "text": text, "progress": 0, "target": target, "done": false}
	order.erase(id)
	order.append(id)
	if announce:
		quest_started.emit(id)
	quest_updated.emit(id)


func set_text(id: String, text: String) -> void:
	if quests.has(id):
		quests[id].text = text
		quest_updated.emit(id)


func progress(id: String, amount := 1) -> void:
	if not quests.has(id) or quests[id].done:
		return
	var q: Dictionary = quests[id]
	q.progress = mini(q.progress + amount, q.target) if q.target > 0 else q.progress + amount
	quest_updated.emit(id)
	if q.target > 0 and q.progress >= q.target:
		complete(id)


func set_progress(id: String, value: int) -> void:
	if quests.has(id):
		quests[id].progress = value
		quest_updated.emit(id)
		if quests[id].target > 0 and value >= quests[id].target:
			complete(id)


func complete(id: String) -> void:
	if not quests.has(id) or quests[id].done:
		return
	quests[id].done = true
	quest_completed.emit(id)
	quest_updated.emit(id)


func is_active(id: String) -> bool:
	return quests.has(id) and not quests[id].done


func is_done(id: String) -> bool:
	return quests.has(id) and quests[id].done


func active() -> Array:
	var out := []
	for id in order:
		# The linear route only lets players tend Bramble’s beds at River Bridge.
		if id == "farm_help" and Game.story_mode() and Game.current_level_id != "forest_bridge":
			continue
		if quests.has(id) and not quests[id].done:
			out.append(id)
	return out


func serialize() -> Dictionary:
	return {"quests": quests, "order": order}


func deserialize(d: Dictionary) -> void:
	quests = d.get("quests", {})
	order.clear()
	for id in d.get("order", []):
		order.append(str(id))
	for id in quests:
		quests[id].progress = int(quests[id].progress)
		quests[id].target = int(quests[id].target)
	quest_updated.emit("")
