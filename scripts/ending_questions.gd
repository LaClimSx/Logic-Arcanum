extends Control

func _on_submit_pressed() -> void:
	if Global.sending:
		Analytics.send_final(
			%GameRating.get_selected_index(),
			%Improvement.get_selected_index(),
			%Familiarity.get_selected_index(),
			%Gender.selected,
			%Age.selected,
			%XP.selected,
			%Comments.text
		)
	get_tree().change_scene_to_file("res://scenes/end_screen.tscn")
