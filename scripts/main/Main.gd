extends Control
## Titik masuk game: langsung menuju Loading Screen.

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	get_tree().change_scene_to_file(SceneManager.SCENES["loading"])
