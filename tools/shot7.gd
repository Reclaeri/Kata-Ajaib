extends Node
## Tangkapan layar Tahap 7 (butuh GL, mis. xvfb-run): godot --path . res://tools/Shot7.tscn
## Hasil: /tmp/shots/s7_*.png
func _snap(name: String, wait: float = 2.2) -> void:
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/shots/s7_%s.png" % name)

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _ready() -> void:
	await get_tree().create_timer(0.8).timeout
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = true
	SaveManager.profile()["character"] = "sinta"
	SaveManager.profile()["name"] = "Uji"
	GameManager.select_class(2)
	GameManager.sync_accessory_unlocks()
	GameManager.cur_level = 1
	GameManager.cur_mission = 5
	for m in range(1, 5):
		GameManager.complete_mission(1, m)
	var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
	await get_tree().process_frame
	mg._complete()
	await _snap("hasil_misi")
	mg.queue_free()
	var rw := _mount("res://scenes/reward/RewardScreen.tscn")
	await _snap("reward_lencana", 3.0)
	rw._accessory_stage()
	await _snap("reward_aksesori", 2.4)
	rw._wear_now()
	await _snap("reward_pakai", 1.0)
	rw.queue_free()
	await get_tree().process_frame
	GameManager.select_class(1)
	for lv in range(1, 3):
		for m in range(1, 6):
			GameManager.complete_mission(lv, m)
	var col := _mount("res://scenes/reward/CollectionMenu.tscn")
	await _snap("koleksi_lencana", 1.5)
	col._show("aksesori")
	await _snap("koleksi_aksesori", 1.5)
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = false
	SaveManager.save_data()
	get_tree().quit()
