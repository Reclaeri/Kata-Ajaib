extends Node
## Uji Tahap 7 (Reward & Koleksi). Dijalankan sebagai scene karena butuh autoload:
##   godot --headless --path . res://tools/Smoke7.tscn
## Menguji logika hadiah (sekali saja, terpisah per kelas, piala), migrasi save, dan menjalankan
## layar Hasil Misi, Reward (2 tahap) serta Koleksi (2 tab, 3 kelas) secara nyata.

var fails := 0
var checks := 0

func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("GAGAL: ", msg)

func _ready() -> void:
	await get_tree().process_frame
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = true
	SaveManager.profile()["character"] = "sinta"
	SaveManager.profile()["name"] = "Uji"
	GameManager.select_class(1)
	GameManager.sync_accessory_unlocks()
	_test_logic()
	await _test_screens()
	_test_migration()
	print("PEMERIKSAAN: %d, GAGAL: %d" % [checks, fails])
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = false
	SaveManager.save_data()
	get_tree().quit(1 if fails > 0 else 0)

func _finish_level(lv: int) -> void:
	for m in range(1, 6):
		GameManager.complete_mission(lv, m)

func _test_logic() -> void:
	# Misi 1-4: 1 bintang, belum ada lencana.
	for m in range(1, 5):
		var before := GameManager.stars
		ok(GameManager.complete_mission(1, m), "misi 1_%d harus baru" % m)
		ok(GameManager.stars - before == 1, "misi 1_%d memberi 1 bintang" % m)
		ok(int(GameManager.last_reward["badge"]) == 0, "belum ada lencana di misi %d" % m)
	# Misi 5: 3 bintang + lencana + aksesori tema 1.
	var b5 := GameManager.stars
	ok(GameManager.complete_mission(1, 5), "misi 1_5 baru")
	ok(GameManager.stars - b5 == 3, "tantangan akhir 3 bintang")
	ok(int(GameManager.last_reward["badge"]) == 1, "lencana tema 1")
	var acc: Array = GameManager.last_reward["accessories"]
	ok(acc.has("syal") and acc.has("jepit_bintang"), "aksesori tema 1 terbuka: %s" % str(acc))
	ok(GameManager.new_accessories().has("syal"), "syal bertanda BARU")
	ok(not GameManager.new_accessories().has("topi"), "aksesori gratis tidak bertanda BARU")
	ok(GameManager.pending_reward == 1, "pending_reward = 1")
	ok(GameManager.mission_stars(1) == 7, "bintang misi tema 1 = 7, dapat %d" % GameManager.mission_stars(1))
	# Diulang: tidak ada hadiah lagi.
	var total := GameManager.stars
	var badges: int = SaveManager.prog()["badges"].size()
	var news: int = GameManager.new_accessories().size()
	ok(not GameManager.complete_mission(1, 5), "misi 1_5 ulang tidak baru")
	ok(int(GameManager.last_reward["stars"]) == 0 and not bool(GameManager.last_reward["first"]), "ulang: last_reward kosong")
	ok(GameManager.stars == total, "ulang: bintang tetap")
	ok(SaveManager.prog()["badges"].size() == badges, "ulang: lencana tidak ganda")
	ok(GameManager.new_accessories().size() == news, "ulang: tanda BARU tidak ganda")
	# Kelas 2 terpisah: bintang & lencana sendiri, aksesori tema 1 tidak diberikan dua kali.
	var c1_stars := GameManager.class_stars(1)
	GameManager.select_class(2)
	ok(GameManager.stars == 0, "kelas 2 mulai dari 0 bintang")
	_finish_level(1)
	ok(GameManager.badge_earned(1), "kelas 2 punya lencana tema 1")
	ok(GameManager.last_reward["accessories"].is_empty() or GameManager.last_reward["accessories"].size() == 0, "kelas 2: aksesori tidak diberikan ulang")
	ok(GameManager.class_stars(1) == c1_stars, "bintang kelas 1 tidak berubah")
	var profile_acc: Array = SaveManager.profile()["unlocked_accessories"]
	var dupes := false
	for id in profile_acc:
		if profile_acc.count(id) > 1:
			dupes = true
	ok(not dupes, "tidak ada aksesori ganda")
	# Piala hanya saat 4 tema selesai, per kelas.
	GameManager.select_class(1)
	_finish_level(2)
	_finish_level(3)
	ok(not GameManager.has_trophy(), "belum piala sebelum tema 4")
	_finish_level(4)
	ok(GameManager.has_trophy() and bool(GameManager.last_reward["trophy"]), "piala kelas 1")
	GameManager.select_class(2)
	ok(not GameManager.has_trophy(), "kelas 2 belum piala")
	var all_ids: Array = []
	for it in AccessoryData.ITEMS:
		all_ids.append(it["id"])
	for id in all_ids:
		ok(AccessoryData.is_unlocked(id), "semua aksesori terbuka setelah 4 lencana: " + str(id))
	GameManager.clear_new_accessories()
	ok(GameManager.new_accessories().is_empty(), "tanda BARU bisa dihapus")

func _wait(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame

func _test_screens() -> void:
	# Siapkan keadaan "baru selesai tema 1" di kelas bersih agar ada aksesori baru.
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = true
	SaveManager.profile()["character"] = "sinta"
	SaveManager.profile()["equipped"] = {}
	GameManager.select_class(3)
	GameManager.sync_accessory_unlocks()
	GameManager.cur_level = 1
	GameManager.cur_mission = 5
	for m in range(1, 5):
		GameManager.complete_mission(1, m)
	# Layar hasil misi (misi 5 -> lencana menanti).
	var mg: Control = (load("res://scenes/mission/MissionGameplay.tscn") as PackedScene).instantiate()
	add_child(mg)
	await _wait()
	mg._complete()
	await _wait()
	ok(mg.finished, "layar hasil misi tampil")
	ok(GameManager.pending_reward == 1, "misi 5 selesai memunculkan reward tertunda")
	mg.queue_free()
	await _wait()
	# Layar reward: tahap lencana lalu aksesori, lalu pakai sekarang.
	var rw: Control = (load("res://scenes/reward/RewardScreen.tscn") as PackedScene).instantiate()
	add_child(rw)
	await _wait()
	ok(rw.new_ids.has("syal") and rw.new_ids.has("jepit_bintang"), "reward membawa aksesori baru")
	rw._accessory_stage()
	await _wait()
	rw._wear_now()
	await _wait()
	var eq: Dictionary = SaveManager.profile()["equipped"]
	ok(str(eq.get("syal", "")) == "syal", "syal terpasang & tersimpan")
	ok(str(eq.get("rambut", "")) == "jepit_bintang", "jepit bintang terpasang (karakter perempuan)")
	ok(rw.avatar.get_child_count() >= 2, "lapisan aksesori tampil di avatar")
	rw.queue_free()
	await _wait()
	# Anak laki-laki tidak boleh memakai hiasan rambut perempuan.
	SaveManager.profile()["character"] = "bimo"
	SaveManager.profile()["equipped"] = {}
	var rw2: Control = (load("res://scenes/reward/RewardScreen.tscn") as PackedScene).instantiate()
	add_child(rw2)
	await _wait()
	rw2._accessory_stage()
	await _wait()
	rw2._wear_now()
	await _wait()
	var eq2: Dictionary = SaveManager.profile()["equipped"]
	ok(str(eq2.get("syal", "")) == "syal", "bimo memakai syal")
	ok(not eq2.has("rambut"), "bimo tidak memakai jepit rambut perempuan")
	rw2.queue_free()
	await _wait()
	# Koleksi: kedua tab, ketiga kelas, lalu tanda BARU hilang saat keluar.
	ok(not GameManager.new_accessories().is_empty(), "ada tanda BARU sebelum Koleksi dibuka")
	var col: Control = (load("res://scenes/reward/CollectionMenu.tscn") as PackedScene).instantiate()
	add_child(col)
	await _wait()
	for c in range(1, 4):
		col._pick_class(c)
		await _wait(2)
	col._show("aksesori")
	await _wait()
	ok(col.content.get_child_count() > 20, "tab aksesori terisi")
	col.queue_free()
	await _wait()
	ok(GameManager.new_accessories().is_empty(), "tanda BARU hilang setelah Koleksi ditutup")

func _test_migration() -> void:
	# Save lama (profil tanpa new_accessories) tidak boleh error dan mendapat nilai bawaan.
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", 2)
	cfg.set_value("save", "current_class", 2)
	cfg.set_value("save", "profile", {"created": true, "character": "riko", "name": "Lama", "equipped": {}, "unlocked_accessories": ["topi"]})
	cfg.save(SaveManager.PATH)
	SaveManager.data = SaveManager.defaults()
	SaveManager.load_data()
	ok(SaveManager.profile().has("new_accessories"), "migrasi: new_accessories ditambahkan")
	ok(str(SaveManager.profile()["name"]) == "Lama" and SaveManager.current_class() == 2, "migrasi: data lama utuh")
