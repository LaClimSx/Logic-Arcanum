extends Control
class_name LevelQuestions

var level: int
var gave_up: bool
var used_hints: bool

func set_up(lvl:int, gaveup:bool, hints:bool) -> void:
	level = lvl
	gave_up = gaveup
	used_hints = hints

func _ready() -> void:
	%Hints.visible = used_hints
	%Giveup.visible = gave_up
	if Global.VERSION == Global.Version.BOTTOM_OUT:
		%Hints.set_item_name("Did you find the solution useful ?")

func _on_submit_pressed() -> void:
	if Global.sending :
		Analytics.send_survey(level,
			%Difficulty.get_selected_index(),
			%Frustration.get_selected_index(),
			%Boring.get_selected_index(),
			%Hints.get_selected_index() if used_hints else -1,
			%Giveup.text if gave_up else "")
	Global.next_level()
