extends Node
## Uji pembaruan Desember 2026 (2): 4 misi/level, bintang 1-1-1-2, urutan acak, alur kelas, VO, kereta, laporan dihapus.
##   godot --headless --path . res://tools/SmokeUpdate2.tscn
var fails := 0
var checks := 0

func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("GAGAL: ", msg)

func _wait(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame

func _fresh(cls: int = 1) -> void:
	SaveManager.data = SaveManager.defaults()
	SaveManager.profile()["created"] = true
	SaveManager.set_player_profile("Sinta", "sinta")
	GameManager.select_class(cls)
	GameManager.review_level = 0
	GameManager.level_orders.clear()

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _drop(n: Node) -> void:
	n.queue_free()
	await get_tree().process_frame

func _ready() -> void:
	await _wait(1)
	_test_missions_data()
	_test_stars()
	_test_save_flow()
	await _test_level_selection()
	await _test_gameplay_kinds()
	await _test_result_modal()
	await _test_voice_idle()
	print("PEMERIKSAAN: %d, GAGAL: %d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func _test_missions_data() -> void:
	for cls in [1, 2, 3]:
		for lv in range(1, 5):
			for mi in range(1, 5):
				for rep in 4:
					var m := MissionData.mission(cls, lv, mi)
					var steps: Array = m["steps"]
					ok(steps.size() == 1, "K%d L%d misi %d: tepat satu langkah" % [cls, lv, mi])
					ok(steps[0][0] == MissionData.kind_of(mi), "K%d L%d misi %d: jenis %s" % [cls, lv, mi, MissionData.kind_of(mi)])
	ok(MissionData.kind_name(1) == "Balon Kata" and MissionData.kind_name(2) == "Kereta Kata" and MissionData.kind_name(3) == "Chat Ajaib" and MissionData.kind_name(4) == "Senter Ajaib", "nama 4 jenis misi")

func _test_stars() -> void:
	_fresh(2)
	var order := [3, 1, 4, 2]   # urutan penyelesaian bebas
	var got := []
	for m in order:
		GameManager.complete_mission(1, m)
		got.append(int(GameManager.last_reward["stars"]))
	ok(got == [1, 1, 1, 2], "bintang 1,1,1,2 (dapat %s)" % str(got))
	ok(GameManager.stars == 5, "total 5 bintang per level (dapat %d)" % GameManager.stars)
	ok(GameManager.level_done(1) and GameManager.badge_earned(1), "level selesai setelah 4 misi, lencana didapat")
	ok(GameManager.level_unlocked(2), "level 2 terbuka")
	ok(GameManager.mission_stars(1) == 5, "mission_stars level selesai = 5")
	ok(not GameManager.complete_mission(1, 2) and int(GameManager.last_reward["stars"]) == 0, "mengulang misi tidak menambah bintang")
	for lv in [2, 3, 4]:
		for m in range(1, 5):
			GameManager.complete_mission(lv, m)
	ok(GameManager.stars == 20, "total 20 bintang per kelas (dapat %d)" % GameManager.stars)
	ok(GameManager.has_trophy(), "piala setelah 16 misi")
	ok(GameManager.class_missions_done(2) == 16, "16 misi per kelas")

func _test_save_flow() -> void:
	_fresh(1)
	SaveManager.profile()["class_chosen"] = false
	var ls := preload("res://scripts/loading/LoadingScreen.gd").new()
	ok(ls._first_scene() == "class_selection", "belum pilih kelas -> halaman kelas")
	GameManager.select_class(2)
	ok(bool(SaveManager.profile()["class_chosen"]), "memilih kelas tersimpan")
	ok(ls._first_scene() == "main_menu", "sudah pilih kelas -> langsung menu utama")
	SaveManager.profile()["created"] = false
	ok(ls._first_scene() == "character_creator", "belum punya karakter -> buat karakter")
	ls.free()
	# migrasi save lama: lencana = 4 misi selesai, ada progres = dianggap sudah pilih kelas
	SaveManager.data = SaveManager.defaults()
	SaveManager.class_prog(1)["badges"].append(1)
	SaveManager.class_prog(1)["stars"] = 9
	SaveManager._migrate_missions()
	ok(GameManager.level_done(1), "migrasi: lencana lama = level selesai")
	ok(bool(SaveManager.profile()["class_chosen"]), "migrasi: progres lama = kelas sudah dipilih")

func _test_level_selection() -> void:
	_fresh(1)
	GameManager.cur_level = 1
	var seen := {}
	for i in 12:
		GameManager.keep_level_order = false
		var n := _mount("res://scenes/mission/LevelSelection.tscn")
		await _wait(2)
		seen[str(GameManager.level_orders[1])] = true
		var o: Array = GameManager.level_orders[1]
		var sorted := o.duplicate()
		sorted.sort()
		ok(sorted == [1, 2, 3, 4], "urutan berisi 4 misi")
		await _drop(n)
	ok(seen.size() > 1, "posisi misi diacak (%d susunan berbeda)" % seen.size())
	var o1: Array = GameManager.level_orders[1].duplicate()
	GameManager.keep_level_order = true
	var n2 := _mount("res://scenes/mission/LevelSelection.tscn")
	await _wait(2)
	ok(GameManager.level_orders[1] == o1, "urutan tetap saat kembali dari misi")
	await _drop(n2)

func _test_gameplay_kinds() -> void:
	for cls in [1, 2, 3]:
		_fresh(cls)
		for mi in range(1, 5):
			GameManager.cur_level = 1 + (mi % 4)
			GameManager.cur_mission = mi
			var g := _mount("res://scenes/mission/MissionGameplay.tscn")
			await _wait(4)
			ok(g.steps.size() == 1, "gameplay K%d misi %d satu langkah" % [cls, mi])
			ok(g.step != null and is_instance_valid(g.step), "langkah tampil K%d misi %d" % [cls, mi])
			await _drop(g)

func _test_result_modal() -> void:
	_fresh(2)
	GameManager.cur_level = 1
	GameManager.cur_mission = 1
	var g := _mount("res://scenes/mission/MissionGameplay.tscn")
	await _wait(3)
	g._complete()
	await _wait(3)
	ok(GameManager.is_done(1, 1), "misi tercatat selesai")
	ok(g.finished, "modal hasil tampil")
	await _drop(g)
	# misi terakhir -> lencana
	for m in [2, 3]:
		GameManager.complete_mission(1, m)
	GameManager.cur_mission = 4
	var g2 := _mount("res://scenes/mission/MissionGameplay.tscn")
	await _wait(3)
	g2._complete()
	await _wait(3)
	ok(int(GameManager.last_reward["stars"]) == 2, "misi ke-4 memberi 2 bintang")
	ok(GameManager.pending_reward == 1, "menunggu layar lencana")
	await _drop(g2)

func _test_voice_idle() -> void:
	# run_when_idle harus menunggu SEMUA narator (termasuk suara cadangan) selesai.
	var fired := {"v": false}
	var waited := 0.0
	while AudioManager.narrator_busy() and waited < 40.0:   # sisa VO dari tes sebelumnya
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	VoiceManager.run_when_idle(func() -> void: fired["v"] = true)
	await _wait(2)
	await get_tree().create_timer(0.4).timeout
	ok(fired["v"], "callback idle dipanggil saat tidak ada suara")
	ok(not AudioManager.narrator_busy(), "narator tidak sibuk setelah selesai")
	# VO baru + callback: callback menunggu sampai VO selesai
	var fired2 := {"v": false}
	VoiceManager.play_sequence(["R01"])
	VoiceManager.run_when_idle(func() -> void: fired2["v"] = true)
	await _wait(3)
	ok(not fired2["v"] or not VoiceManager.is_busy(), "callback tidak jalan saat VO masih berbunyi")
	waited = 0.0
	while not fired2["v"] and waited < 20.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	ok(fired2["v"], "callback jalan setelah VO selesai (%.1f dtk)" % waited)
