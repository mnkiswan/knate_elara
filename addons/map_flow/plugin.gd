@tool
extends EditorPlugin

var board: Control

func _enter_tree() -> void:
	board = preload("res://addons/map_flow/region_board.gd").new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(board)
	board.hide()

func _exit_tree() -> void:
	board.free()

func _has_main_screen() -> bool:
	return true

func _make_visible(on: bool) -> void:
	if board:
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
		board.visible = on
		if on:
			board.open_board()

func _get_plugin_name() -> String:
	return "Map Flow"

func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("GraphEdit", "EditorIcons")

