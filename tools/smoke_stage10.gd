extends Node
## Uji Tahap 10 (penguasaan kata, Misi Ulasan). Jalankan sebagai scene:
##   godot --headless --path . res://tools/Smoke10.tscn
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

func _fresh() -> void:
	SaveManager.data = SaveManager.defaults()
	SaveManager.profile()["created"] = true
	SaveManager.set_player_profile("Sinta", "sinta")
	GameManager.select_class(1)

func _ready() -> void:
	await _wait(1)
	_test_stats()
	await _test_record_only_recall_steps()
	await _test_detective()
	_fresh()
	print("PEMERIKSAAN: %d, GAGAL: %d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func _test_stats() -> void:
	_fresh()
	ok(GameManager.word_stats("Maaf")["status"] == "baru", "tanpa data -> baru")
	GameManager.record_word("Maaf", false)
	GameManager.record_word("Maaf", false)
	ok(GameManager.word_stats("Maaf")["status"] == "baru", "2 percobaan masih baru")
	GameManager.record_word("Maaf", true)
	var st := GameManager.word_stats("Maaf")
	ok(st["status"] == "perlu" and st["right"] == 1 and st["wrong"] == 2, "1/3 benar -> perlu latihan")
	ok(GameManager.weakest_word() == "Maaf", "kata terlemah = Maaf")
	for i in 12:
		GameManager.record_word("Maaf", true)
	st = GameManager.word_stats("Maaf")
	ok(st["recent_n"] == GameManager.RECENT_MAX and st["status"] == "kuat", "jendela terbaru memulihkan status (pulih setelah latihan)")
	ok(st["wrong"] == 2, "total kumulatif tetap tersimpan")
	ok(GameManager.weakest_word() == "", "tidak ada kata lemah lagi")
	GameManager.record_word("Tolong", true, 2)
	ok(SaveManager.class_prog(2)["words"].has("Tolong") and not SaveManager.class_prog(1)["words"].has("Tolong"), "catatan per kelas terpisah")
	# save lama tanpa kunci "recent" tetap terbaca
	var cp := SaveManager.class_prog(1)
	cp.erase("recent")
	var merged := SaveManager._merge(SaveManager.class_defaults(), cp)
	ok(merged["recent"] is Dictionary, "save lama diberi 'recent' kosong")

func _vo_hashes() -> Dictionary:
	var out := {}
	var f := FileAccess.open("res://tools/vo_texts.json", FileAccess.READ)
	if f == null:
		return out
	for t in JSON.parse_string(f.get_as_text()):
		out[str(t).md5_text()] = true
	return out

func _solve(g: Control, data: Array) -> void:
	match data[0]:
		"c":
			(g.step.hint_node as Button).pressed.emit()
		"s":
			for w in String(data[2]).split("|"):
				for b in g.step._btns:
					if not b.disabled and b.text == w:
						b.pressed.emit()
						break
		"t":
			for _k in 8:
				if g.step.hint_node != null:
					(g.step.hint_node as Button).pressed.emit()
					break
				g.step._advance()

func _test_record_only_recall_steps() -> void:
	_fresh()
	GameManager.cur_level = 1
	GameManager.cur_mission = 2   # K1 L1 M2 = seret (d) lalu susun kalimat (s)
	var g: Control = (load("res://scenes/mission/MissionGameplay.tscn") as PackedScene).instantiate()
	add_child(g)
	await _wait(2)
	ok(g.steps[0][0] == "d" and g.steps[1][0] == "s", "K1 L1 M2 = d lalu s")
	g._advance()   # langkah seret selesai -> tidak boleh tercatat sebagai pengingatan kata
	var w: Dictionary = SaveManager.prog()["words"]
	ok(not w.has("Tolong"), "langkah seret tidak dicatat sebagai latihan kata")
	await _wait(2)
	g._advance()   # langkah susun kalimat -> tercatat
	ok(SaveManager.prog()["words"].has("Tolong") and SaveManager.prog()["words"]["Tolong"][0] == 1, "langkah kalimat tercatat benar")
	g.queue_free()
	await _wait(2)

func _test_detective() -> void:
	var ids := {}
	var per_word := {}
	for it in DetectiveData.ITEMS:
		var id := String(it["id"])
		ok(not ids.has(id), "detektif: id unik (%s)" % id)
		ids[id] = true
		ok(DetectiveData.video_exists(it), "detektif: video ada (%s)" % id)
		ok((it["options"] as Array).has(it["correct_answer"]), "detektif: jawaban ada di pilihan (%s)" % id)
		per_word[it["correct_answer"]] = int(per_word.get(it["correct_answer"], 0)) + 1
	for w in DetectiveData.OPTIONS:
		ok(int(per_word.get(w, 0)) >= 3, "detektif: kata %s punya >= 3 video (%d)" % [w, int(per_word.get(w, 0))])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var prev_first := ""
	var repeats := 0
	for k in 60:
		var s := DetectiveData.pick_session(DetectiveData.playable_items(), rng)
		ok(s.size() == DetectiveData.SESSION_SIZE, "detektif: sesi berisi %d video" % DetectiveData.SESSION_SIZE)
		var words := {}
		for it in s:
			words[it["correct_answer"]] = true
		ok(words.size() == 4, "detektif: keempat kata muncul dalam satu sesi")
		if prev_first != "" and String(s[0]["id"]) == prev_first:
			repeats += 1
		prev_first = String(s[0]["id"])
	ok(repeats == 0, "detektif: video pertama tidak sama dengan sesi sebelumnya (%d kali)" % repeats)
	# Scene sungguhan: sesi terbentuk dari data.
	_fresh()
	var g: Control = (load("res://scenes/minigame/DetectiveWord.tscn") as PackedScene).instantiate()
	add_child(g)
	await _wait(3)
	ok(g.items.size() == DetectiveData.SESSION_SIZE, "detektif: scene memuat %d soal" % g.items.size())
	g.queue_free()
	await _wait(2)
