extends Node
## Membuka semua scene terdaftar (Learning, 3 mini game, menu, misi) dan memastikan tidak ada error.
func _ready() -> void:
	await get_tree().process_frame
	var bad := 0
	for k in SceneManager.SCENES:
		if k in ["main", "loading", "ending"]:
			continue
		GameManager.cur_level = 1
		GameManager.cur_mission = 1
		var ps := load(SceneManager.SCENES[k]) as PackedScene
		if ps == null:
			bad += 1
			print("GAGAL load ", k)
			continue
		var n := ps.instantiate()
		add_child(n)
		await get_tree().process_frame
		await get_tree().process_frame
		n.queue_free()
		await get_tree().process_frame
		print("OK ", k)
	print("SCENE GAGAL: ", bad)
	get_tree().quit(bad)
