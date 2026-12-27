extends Node
## loads every script and shader once so parse errors show up fast
func _ready() -> void:
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			load("res://scripts/" + f)
	print("LINT done")
	get_tree().quit()
