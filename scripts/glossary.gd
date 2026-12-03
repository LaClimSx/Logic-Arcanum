extends PanelContainer
class_name Glossary

signal closed

func _on_button_pressed() -> void:
	closed.emit()
	queue_free()
