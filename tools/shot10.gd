extends Node
## Tangkapan layar Tahap 10 (butuh GL, mis. xvfb-run): godot --path . res://tools/Shot10.tscn
## Hasil: /tmp/shots10/*.png (pengaturan, laporan, peta misi dengan tombol latihan, Misi Ulasan).
var out := "/tmp/shots10"

func _snap(name: String, wait: float = 1.8) -> void:
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(0.8).timeout
	SaveManager.data = SaveManager.defaults()
	SaveManager.set_player_profile("Sinta", "sinta")
	GameManager.select_class(1)
	for l in [[1, 5], [2, 4], [3, 4], [4, 2]]:
		GameManager.complete_mission(l[0], l[1])
	for i in 3:
		GameManager.record_word("Maaf", i == 2)
	for i in 4:
		GameManager.record_word("Tolong", true)
	GameManager.record_word("Permisi", true)
	GameManager.record_word("Permisi", false)
	GameManager.record_word("Permisi", true)
	GameManager.record_word("Permisi", true)
	var s := _mount("res://scenes/menu/SettingsMenu.tscn")
	await _snap("a_settings")
	s.queue_free()
	var m := _mount("res://scenes/mission/MissionMap.tscn")
	await _snap("d_map", 2.4)
	m.queue_free()
	GameManager.review_level = 3
	var g := _mount("res://scenes/mission/MissionGameplay.tscn")
	await _snap("e_review", 2.0)
	g._complete()
	await _snap("f_review_done", 1.2)
	GameManager.review_level = 0
	SaveManager.data = SaveManager.defaults()
	SaveManager.save_data()
	get_tree().quit()
