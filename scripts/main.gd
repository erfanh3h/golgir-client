extends Control

## Root scene controller switching cleanly between Menu, Gameplay, and Tutorials.

var _menu: MenuView
var _gameplay: GameplayView
var _tutorials: TutorialsView

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR # explicit positioning for world rig accuracy; Persian text uses RTL individually!

	_gameplay = GameplayView.new()
	_gameplay.visible = false
	_gameplay.back_to_menu.connect(_show_menu)
	_gameplay.open_tutorials.connect(_show_tutorials)
	add_child(_gameplay)

	_tutorials = TutorialsView.new()
	_tutorials.visible = false
	_tutorials.back_to_menu.connect(_show_menu)
	add_child(_tutorials)

	_menu = MenuView.new()
	_menu.start_game.connect(_show_gameplay)
	_menu.open_tutorials.connect(_show_tutorials)
	add_child(_menu)

	_show_menu()

func _show_menu() -> void:
	_menu.visible = true
	_gameplay.visible = false
	_tutorials.visible = false
	_menu.refresh_stats()

func _show_gameplay() -> void:
	_menu.visible = false
	_tutorials.visible = false
	_gameplay.visible = true
	_gameplay.start_session()

func _show_tutorials(is_ostad: bool) -> void:
	_menu.visible = false
	_gameplay.visible = false
	_tutorials.visible = true
	_tutorials.open_tab(is_ostad)
