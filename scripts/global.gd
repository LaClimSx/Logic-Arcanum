extends Node

const NB_OF_LEVELS: int = 8
var current_level: int = 0

var sending: bool = false

enum Version {
	NO_HELP,
	ITS,
	BOTTOM_OUT,
	ALL
}

var actual_version: Version #used for transitions
var VERSION: Version
#V1 : No help, V2: Point and teach, V3: Bottom-out, V4: Point, teach, bottom-out
@onready var rng : RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	VERSION = rng.randi_range(0, 3) as Version

#This has become very ugly with the transitions, might refactor later with something smooth
#Current order of levels: 0 (tuto), 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 (with transitions between 7 and 8 and 8 and 9)
func next_level() -> void:
	# Case after transition to final level -> final level
	if current_level == -1:
		current_level = NB_OF_LEVELS
		var path: String = "res://scenes/levels/level_" + str(NB_OF_LEVELS) + ".tscn"
		get_tree().change_scene_to_file(path)
		
	# Case after transition to transfer levels -> tuto transfer level
	elif current_level == -2:
		current_level = NB_OF_LEVELS + 1
		get_tree().change_scene_to_file("res://scenes/levels/level_transfer_tuto.tscn")
		
	# Case normal level
	elif current_level < NB_OF_LEVELS - 1:
		current_level += 1
		var path: String = "res://scenes/levels/level_" + str(current_level) + ".tscn"
		get_tree().change_scene_to_file(path)
		
	# Case done last normal level -> transition to final
	elif current_level == NB_OF_LEVELS - 1:
		transition_to_final()
		
	# Case done final level -> transition to transfer
	elif current_level == NB_OF_LEVELS:
		VERSION = actual_version
		current_level = -2
		get_tree().change_scene_to_file("res://scenes/transition_transfer_levels.tscn")
	elif current_level == NB_OF_LEVELS + 1:
		VERSION = Version.NO_HELP
		current_level += 1
		get_tree().change_scene_to_file("res://scenes/levels/level_transfer.tscn")
	else:
		if sending:
			get_tree().change_scene_to_file("res://scenes/ending_questions.tscn")
		else: 
			get_tree().change_scene_to_file("res://scenes/end_screen.tscn")


func transition_to_final() -> void:
	actual_version = VERSION
	VERSION = Version.NO_HELP
	current_level = -1 # Special value for transition to final level
	get_tree().change_scene_to_file("res://scenes/transition_final_level.tscn")
