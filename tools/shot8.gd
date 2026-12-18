extends Node
## Tangkapan layar Tahap 8 (butuh GL, mis. xvfb-run): godot --path . res://tools/Shot8.tscn
## Hasil: /tmp/shots8/*.png. Argumen setelah "--": nama grup (menu, misi, belajar, mini, hadiah).
var out := "/tmp/shots8"

func _snap(name: String, wait: float = 1.6) -> void:
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _drop(n: Node) -> void:
	n.queue_free()
	await get_tree().process_frame

func _profile(ch: String = "sinta", nm: String = "Revan") -> void:
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = true
	SaveManager.profile()["name"] = nm
	if SaveManager.profile().has("character_id"):
		SaveManager.profile()["character_id"] = ch
		SaveManager.profile()["character_name"] = ch.capitalize()
	SaveManager.profile()["character"] = ch

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(0.8).timeout
	var groups := OS.get_cmdline_user_args()
	if groups.is_empty():
		groups = PackedStringArray(["menu", "misi", "belajar", "mini", "hadiah"])
	_profile()
	GameManager.select_class(1)
	if "menu" in groups:
		SaveManager.profile()["created"] = false
		var cc := _mount("res://scenes/menu/CharacterCreator.tscn")
		await _snap("m01_character_creator", 2.8)
		await _drop(cc)
		SaveManager.profile()["created"] = true
		for pair in [["class_selection", "res://scenes/menu/ClassSelection.tscn"], ["main_menu", "res://scenes/menu/MainMenu.tscn"], ["settings", "res://scenes/menu/SettingsMenu.tscn"], ["mission_map", "res://scenes/mission/MissionMap.tscn"], ["level_selection", "res://scenes/mission/LevelSelection.tscn"]]:
			var s := _mount(pair[1])
			await _snap("m02_" + pair[0], 2.4)
			await _drop(s)
	if "misi" in groups:
		var only: Array = []
		for c in [1, 2, 3]:
			if "c%d" % c in groups:
				only.append(c)
		for c in [1, 2, 3]:
			if not only.is_empty() and not only.has(c):
				continue
			GameManager.select_class(c)
			for mi in range(1, 6):
				GameManager.cur_level = c
				GameManager.cur_mission = mi
				var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
				await get_tree().process_frame
				var n: int = mg.steps.size()
				for k in n:
					if k > 0:
						mg.index = k
						mg._start()
					await _snap("g_k%d_m%d_s%d" % [c, mi, k + 1], 1.5)
				await _drop(mg)
	if "belajar" in groups:
		for pair in [["learn_menu", "res://scenes/learning/LearningMenu.tscn"], ["learn_detail", "res://scenes/learning/LearningDetail.tscn"], ["learn_practice", "res://scenes/learning/LearningPractice.tscn"], ["learn_listen", "res://scenes/learning/LearningListen.tscn"]]:
			var s := _mount(pair[1])
			await _snap("b_" + pair[0], 2.0)
			await _drop(s)
	if "mini" in groups:
		for pair in [["mg_menu", "res://scenes/minigame/MiniGameMenu.tscn"], ["mg_match", "res://scenes/minigame/MatchWord.tscn"], ["mg_listen", "res://scenes/minigame/ListenChoose.tscn"], ["mg_detective", "res://scenes/minigame/DetectiveWord.tscn"]]:
			var s := _mount(pair[1])
			await _snap("n_" + pair[0], 2.4)
			await _drop(s)
	if "hadiah" in groups:
		GameManager.select_class(1)
		GameManager.cur_level = 1
		GameManager.cur_mission = 5
		for m in range(1, 5):
			GameManager.complete_mission(1, m)
		var mg2 := _mount("res://scenes/mission/MissionGameplay.tscn")
		await get_tree().process_frame
		mg2._complete()
		await _snap("h_hasil_misi", 3.0)
		await _drop(mg2)
		var rw := _mount("res://scenes/reward/RewardScreen.tscn")
		await _snap("h_reward", 3.0)
		await _drop(rw)
		var col := _mount("res://scenes/reward/CollectionMenu.tscn")
		await _snap("h_koleksi", 2.0)
		await _drop(col)
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = false
	SaveManager.save_data()
	get_tree().quit()
