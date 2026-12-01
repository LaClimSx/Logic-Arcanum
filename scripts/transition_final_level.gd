extends MerlinPopup
class_name TransitionScreen

@export_multiline var label_no_help: String
@export_multiline var label_with_help: String


func _ready() -> void:
	if Global.actual_version == Global.Version.NO_HELP:
		set_label_text(label_no_help)
	else: 
		set_label_text(label_with_help)


func _on_next_button_pressed() -> void:
	Global.next_level()
