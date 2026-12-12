extends Interactable

const PanelUI = preload("res://src/ui/seal_panel.gd")
# Atlas centers differ between the three paintings. All five pieces share a pivot at y=711.
const CENTERS := {
	"sword": [2179, 3438, 4534, 5390, 6164],
	"spear": [2096, 3337, 4456, 5320, 6083],
	"bow": [2132, 3433, 4487, 5393, 6119],
}
const RADII := [615, 536, 426, 310, 179]
const START := {"sword":[1,3,2,1,2], "spear":[2,1,3,2,3], "bow":[3,2,1,3,1]}

@export var symbol: String
@export var sheet: Texture2D
var turns: Array
var mural: Node2D

func _ready() -> void:
	prompt = "Align the " + symbol + " seal"
	radius = 290
	highlight = not Game.flag("seal_" + symbol)
	enabled = highlight
	super()
	turns = Game.flag("rings_" + symbol, START[symbol]).duplicate()
	if not enabled:
		turns.fill(0)
	mural = make_mural()
	mural.scale = Vector2(0.36, 0.30)
	add_child(mural)
	interacted.connect(_open)

func make_mural() -> Node2D:
	var art := Node2D.new()
	for i in range(-1, 5):
		var piece := Sprite2D.new()
		var r: int = 654 if i < 0 else RADII[i]
		var x: int = 765 if i < 0 else CENTERS[symbol][i]
		piece.texture = sheet
		piece.region_enabled = true
		piece.region_filter_clip_enabled = true
		piece.region_rect = Rect2(x-r, 711-r, r*2, r*2)
		if i >= 0:
			piece.rotation = turns[i] * PI / 2
		art.add_child(piece)
	return art

func _open(_actor: Node) -> void:
	if get_tree().paused or Game.transitioning:
		return
	var panel := PanelUI.new()
	panel.seal = self
	get_tree().paused = true
	UI.open_modal(panel)

func rotate_piece(i: int) -> bool:
	turns[i] = (int(turns[i]) + 1) % 4
	mural.get_child(i+1).rotation = turns[i] * PI / 2
	Game.set_flag("rings_" + symbol, turns.duplicate())
	if turns.count(0) != 5:
		return false
	set_enabled(false)
	Game.set_flag("seal_" + symbol)
	Game.save_game()
	return true
