extends Node
## Tangkapan layar pembaruan (butuh GL, mis. xvfb-run): godot --path . res://tools/ShotUpdate.tscn
var out := "/tmp/shotsu"

func _snap(name: String, wait: float = 1.0) -> void:
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _drop(n: Node) -> void:
	n.queue_free()
	await get_tree().process_frame

func _fresh(cls: int) -> void:
	SaveManager.data = SaveManager.defaults()
	SaveManager.profile()["created"] = true
	SaveManager.set_player_profile("Sinta", "sinta")
	GameManager.select_class(cls)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(0.8).timeout
	# Memory: kelas 3 babak 3 (kartu terbanyak) saat intip, lalu kelas 1 babak 1
	_fresh(3)
	var g := _mount("res://scenes/minigame/MemoryGame.tscn")
	g.idx = 2
	g.start_round()
	await _snap("mem_k3_r3_peek", 4.2)
	await _drop(g)
	_fresh(1)
	g = _mount("res://scenes/minigame/MemoryGame.tscn")
	await _snap("mem_k1_r1_peek", 4.0)
	await _drop(g)
	# Tangkap Kata kelas 2
	_fresh(2)
	var t := _mount("res://scenes/minigame/TangkapKata.tscn")
	await _snap("tangkap_k2", 5.5)
	await _drop(t)
	# Layar lencana tiap kelas
	for cls in [1, 2, 3]:
		_fresh(cls)
		for m in range(1, 6):
			GameManager.complete_mission(1, m)
		var r := _mount("res://scenes/reward/RewardScreen.tscn")
		await _snap("reward_k%d" % cls, 3.2)
		await _drop(r)
	# Koleksi
	for cls in [1, 3]:
		_fresh(cls)
		SaveManager.prog()["badges"].append(1)
		SaveManager.prog()["badges"].append(2)
		SaveManager.prog()["done"]["3_1"] = true
		SaveManager.prog()["done"]["3_2"] = true
		SaveManager.prog()["medals"]["memory_game"] = 3
		SaveManager.prog()["medals"]["tangkap_kata"] = 2
		var c := _mount("res://scenes/reward/CollectionMenu.tscn")
		await _snap("koleksi_k%d" % cls, 1.8)
		if cls == 3:
			c._toggle_mode()
			await _snap("medali_k3", 1.8)
		await _drop(c)
	get_tree().quit()
