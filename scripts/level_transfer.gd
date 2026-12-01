extends Level
class_name TransferLevel

func _ready() -> void:
	super()
	%LiarLabel.text = "Find the 1 shapeshifter" if liar_quantity == 1 else "Find the " + str(liar_quantity) + " shapeshifters" 
