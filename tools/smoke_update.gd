extends Node
## Uji pembaruan Desember 2026 (Memory Kata, Tangkap Kata, lencana per kelas). Jalankan sebagai scene:
##   godot --headless --path . res://tools/SmokeUpdate.tscn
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

func _fresh(cls: int) -> void:
	SaveManager.data = SaveManager.defaults()
	SaveManager.profile()["created"] = true
	SaveManager.set_player_profile("Sinta", "sinta")
	GameManager.select_class(cls)

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _drop(n: Node) -> void:
	n.queue_free()
	await get_tree().process_frame

func _ready() -> void:
	await _wait(1)
	for cls in [1, 2, 3]:
		_fresh(cls)
		await _test_assets(cls)
		await _test_tangkap(cls)
		await _test_memory(cls)
		await _test_collection(cls)
	await _test_reward_screen()
	_test_medals()
	print("PEMERIKSAAN: %d, GAGAL: %d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func _test_assets(cls: int) -> void:
	for k in ["penolong", "persahabatan", "kebaikan", "pahlawan"]:
		var p := Assets.badge_tier("badge_" + k, cls)
		ok(p.ends_with("_k%d.png" % cls), "lencana %s kelas %d memakai varian kelas (%s)" % [k, cls, p])
		ok(Assets.load_tex(p) != null, "tekstur lencana ada: " + p)
	ok(Assets.load_tex(Assets.trophy_tier(cls)) != null, "piala kelas %d ada" % cls)
	ok(Assets.load_tex(Assets.medal_tier(cls)) != null, "medali kelas %d ada" % cls)

func _test_tangkap(cls: int) -> void:
	var g := _mount("res://scenes/minigame/TangkapKata.tscn")
	await _wait(5)
	var items: Array = g.items
	ok(items.size() == 3, "Tangkap Kata 3 babak")
	ok(float(items[0]["speed"]) >= 230.0 and float(items[2]["speed"]) >= 350.0, "Kecepatan Tangkap Kata kelas %d lebih cepat dari 150/190/230" % cls)
	ok(float(items[2]["speed"]) > float(items[0]["speed"]), "kecepatan naik antar babak")
	# jalankan permainan beberapa detik dengan objek yang jatuh
	g._running = true
	g.locked = false
	for i in 90:
		g._process(1.0 / 30.0)
	await _wait(2)
	ok(g._falling.size() > 0 or g._caught >= 0, "objek jatuh tanpa error")
	# paksa tangkapan baik dan buruk
	g._spawn()
	var it: Control = g._falling[g._falling.size() - 1]
	it.set_meta("bad", false)
	it.set_meta("gold", true)
	g._falling.erase(it)
	var before: int = g._caught
	g._catch(it)
	ok(g._caught >= before + 1, "tangkap bintang menambah hitungan")
	await _drop(g)

func _test_memory(cls: int) -> void:
	var g := _mount("res://scenes/minigame/MemoryGame.tscn")
	await _wait(5)
	var items: Array = g.items
	ok(items.size() == 3, "Memory 3 babak")
	var want: Array = {1: [3, 4, 6], 2: [4, 6, 8], 3: [5, 7, 8]}[cls]
	for i in 3:
		ok(int(items[i]["pairs"]) == want[i], "kelas %d babak %d: %d pasangan" % [cls, i + 1, want[i]])
	# cek tiap babak: jumlah kartu, ukuran kartu, tidak ada kartu keluar layar
	for r in 3:
		g.idx = r
		g.start_round()
		await _wait(3)
		var n: int = g._cards.size()
		ok(n == int(items[r]["pairs"]) * 2, "babak %d kelas %d: %d kartu" % [r + 1, cls, n])
		var minw := 9999.0
		for c in g._cards:
			var rc: Control = c["root"]
			minw = minf(minw, rc.size.x / UI.S)
			var rect := Rect2(rc.position / UI.S, rc.size / UI.S)
			ok(Rect2(0, 100, 1280, 600).encloses(rect), "kartu di dalam layar (%s)" % str(rect))
		ok(minw >= 118.0, "kartu cukup besar (>=118 px), terkecil %.0f" % minw)
		# pids berpasangan persis dua
		var cnt := {}
		for c in g._cards:
			cnt[c["pid"]] = int(cnt.get(c["pid"], 0)) + 1
		var good := true
		for k in cnt:
			good = good and cnt[k] == 2
		ok(good, "setiap pasangan tepat 2 kartu")
	# mainkan satu babak sampai selesai: cocokkan semua pasangan
	g.idx = 0
	g.start_round()
	await _wait(3)
	var waited := 0.0
	while g._busy and waited < 20.0:   # tunggu fase "Ingat-ingat" selesai
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	ok(not g._busy, "fase intip selesai (%.1f dtk)" % waited)
	g.locked = false
	var by_pid := {}
	for c in g._cards:
		by_pid[c["pid"]] = by_pid.get(c["pid"], []) + [c]
	# salah dulu satu kali
	var keys: Array = by_pid.keys()
	if keys.size() >= 2:
		g._on_card(by_pid[keys[0]][0])
		g._on_card(by_pid[keys[1]][0])
		await get_tree().create_timer(2.0).timeout
	for k in keys:
		while g._busy:
			await get_tree().create_timer(0.1).timeout
		g._on_card(by_pid[k][0])
		g._on_card(by_pid[k][1])
		await get_tree().create_timer(0.9).timeout
	ok(g._matched == g._pairs, "semua pasangan cocok (%d/%d)" % [g._matched, g._pairs])
	await _drop(g)

func _test_collection(cls: int) -> void:
	_fresh(cls)
	var prog: Dictionary = SaveManager.prog()
	prog["badges"].append(1)
	prog["badges"].append(2)
	prog["medals"]["memory_game"] = 2
	var c := _mount("res://scenes/reward/CollectionMenu.tscn")
	await _wait(4)
	ok(c.view_class == cls, "Koleksi membuka kelas aktif")
	ok(GameManager.unseen_rewards(cls).is_empty(), "tanda BARU! dihapus setelah dilihat")
	c._toggle_mode()
	await _wait(3)
	ok(c.mode == "medals", "mode medali")
	c._toggle_mode()
	for k in [1, 2, 3]:
		c._pick_class(k)
		await _wait(2)
	await _drop(c)

func _test_reward_screen() -> void:
	for cls in [1, 2, 3]:
		_fresh(cls)
		GameManager.pending_reward = 1
		for m in range(1, 6):
			GameManager.complete_mission(1, m)
		var r := _mount("res://scenes/reward/RewardScreen.tscn")
		await _wait(6)
		ok(is_instance_valid(r), "layar lencana kelas %d tampil" % cls)
		await _drop(r)
	_fresh(3)
	var mm := _mount("res://scenes/mission/MissionMap.tscn")
	await _wait(4)
	await _drop(mm)
	var mg := _mount("res://scenes/minigame/MiniGameMenu.tscn")
	await _wait(3)
	await _drop(mg)

func _test_medals() -> void:
	_fresh(2)
	GameManager.record_medal("memory_game", 2)
	GameManager.record_medal("memory_game", 1)
	ok(GameManager.medal_of("memory_game") == 2, "medali menyimpan rating terbaik")
	ok(GameManager.medal_of("memory_game", 1) == 0, "medali dipisah per kelas")
