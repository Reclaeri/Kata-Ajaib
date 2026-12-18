extends Node
## Uji Tahap 9 (hadiah, penyimpanan, profil, layar). Jalankan sebagai scene karena butuh autoload:
##   godot --headless --path . res://tools/Smoke9.tscn
## Menguji: aturan hadiah (sekali per kelas), progres terpisah, migrasi save v1, save rusak,
## validasi profil/nama, Character Creator, serta layar Hasil Misi, Reward, Koleksi, Menu, Pilih Kelas.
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
	SaveManager.save_data()
	GameManager.select_class(1)

func _finish_level(lv: int) -> void:
	for m in range(1, 6):
		GameManager.complete_mission(lv, m)

func _ready() -> void:
	await get_tree().process_frame
	_test_rewards()
	_test_profile()
	_test_save()
	await _test_screens()
	await _test_drag()
	_fresh()
	SaveManager.profile()["created"] = false
	SaveManager.save_data()
	print("PEMERIKSAAN: %d, GAGAL: %d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

# ---------- Hadiah ----------
func _test_rewards() -> void:
	_fresh()
	for m in range(1, 5):
		var b := GameManager.stars
		ok(GameManager.complete_mission(1, m), "misi 1_%d baru" % m)
		ok(GameManager.stars - b == 1, "misi 1_%d = 1 bintang" % m)
		ok(int(GameManager.last_reward["badge"]) == 0, "belum ada lencana di misi %d" % m)
	var b5 := GameManager.stars
	ok(GameManager.complete_mission(1, 5), "misi 1_5 baru")
	ok(GameManager.stars - b5 == 3, "tantangan akhir = 3 bintang")
	ok(int(GameManager.last_reward["badge"]) == 1, "lencana tema 1")
	ok(GameManager.badge_earned(1) and GameManager.pending_reward == 1, "lencana tercatat + reward menunggu")
	ok(GameManager.level_unlocked(2), "tema 2 terbuka")
	ok(GameManager.mission_stars(1) == 7, "bintang tema 1 = 7 (dapat %d)" % GameManager.mission_stars(1))
	var total := GameManager.stars
	var nb: int = SaveManager.prog()["badges"].size()
	ok(not GameManager.complete_mission(1, 5), "ulang misi tidak baru")
	ok(GameManager.stars == total and SaveManager.prog()["badges"].size() == nb, "ulang: bintang & lencana tetap")
	# Terpisah per kelas.
	var c1 := GameManager.class_stars(1)
	GameManager.select_class(2)
	ok(GameManager.stars == 0 and not GameManager.badge_earned(1), "kelas 2 mulai kosong")
	_finish_level(1)
	ok(GameManager.badge_earned(1) and GameManager.class_stars(1) == c1, "kelas 2 punya lencana sendiri, kelas 1 utuh")
	GameManager.select_class(1)
	ok(GameManager.stars == c1, "kembali ke kelas 1: progres masih ada")
	# Piala.
	_finish_level(2)
	_finish_level(3)
	ok(not GameManager.has_trophy(), "belum piala sebelum tema 4")
	_finish_level(4)
	ok(GameManager.has_trophy() and bool(GameManager.last_reward["trophy"]), "piala kelas 1")
	GameManager.select_class(2)
	ok(not GameManager.has_trophy(), "kelas 2 belum piala")
	# Mini game & Learning: bintang bonus sekali saja.
	GameManager.select_class(3)
	var s0 := GameManager.stars
	ok(GameManager.complete_minigame("match_word") and GameManager.stars == s0 + 1, "bonus mini game pertama")
	ok(not GameManager.complete_minigame("match_word") and GameManager.stars == s0 + 1, "bonus mini game tidak ganda")
	ok(GameManager.complete_learning("tolong") and not GameManager.complete_learning("tolong"), "bintang Coba sekali saja")

# ---------- Profil & nama ----------
func _test_profile() -> void:
	_fresh()
	ok(SaveManager.clean_name("  Ani  ") == "Ani", "nama dirapikan")
	ok(not SaveManager.clean_name("[b]Ani[/b]").contains("["), "kurung siku dibuang")
	ok(SaveManager.clean_name("Abcdefghijklmnopqrstu").length() <= SaveManager.MAX_NAME_LENGTH, "nama dibatasi %d huruf" % SaveManager.MAX_NAME_LENGTH)
	ok(SaveManager.clean_name("A    B") == "A B", "spasi ganda dirapikan")
	ok(not SaveManager.set_player_profile("Ani", "naga"), "karakter tak dikenal ditolak")
	ok(not bool(SaveManager.profile()["created"]), "profil belum dibuat setelah penolakan")
	ok(SaveManager.set_player_profile("Ani", "dinda"), "profil valid diterima")
	var p: Dictionary = SaveManager.profile()
	ok(p["name"] == "Dinda" and p["character_id"] == "dinda" and p["character"] == "dinda" and p["character_name"] == "Dinda" and bool(p["created"]), "profil lengkap tersimpan")
	GameManager.select_class(2)
	ok(GameManager.character_id() == "dinda" and GameManager.player_name() == "Dinda", "karakter & nama sama di kelas lain")
	ok(SaveManager.set_player_profile("", "riko") and GameManager.character_name() == "Riko" and GameManager.player_name() == "Riko", "karakter bisa diganti, nama ikut karakter")
	# Karakter pilihan jadi tokoh utama di semua misi, kelas 1-3 (tukar dua arah, tidak ada nama ganda).
	for cls in [1, 2, 3]:
		for lv in range(1, 5):
			for mi in range(1, 6):
				var s := MissionData.story(cls, lv, mi, "riko")
				ok(s["c"] == "riko" and s["o"] != "riko", "tokoh utama = pilihan pemain (K%d L%d M%d)" % [cls, lv, mi])

# ---------- Penyimpanan ----------
func _test_save() -> void:
	# Bolak-balik simpan -> muat.
	_fresh()
	SaveManager.set_player_profile("Sari", "sinta")
	GameManager.select_class(2)
	_finish_level(1)
	GameManager.complete_minigame("detective_word")
	SaveManager.data["music_on"] = false
	SaveManager.save_data()
	SaveManager.data = SaveManager.defaults()
	SaveManager.load_data()
	ok(GameManager.cur_class == 2 and GameManager.stars == 7 + 1, "muat ulang: kelas aktif & bintang (%d)" % GameManager.stars)
	ok(GameManager.badge_earned(1) and GameManager.minigame_done("detective_word"), "muat ulang: lencana & mini game")
	ok(SaveManager.profile()["name"] == "Sinta" and SaveManager.profile()["character_id"] == "sinta", "muat ulang: profil (nama = nama karakter)")
	ok(SaveManager.class_prog(1)["stars"] == 0 and SaveManager.class_prog(3)["stars"] == 0, "muat ulang: kelas lain kosong")
	ok(SaveManager.data["music_on"] == false, "muat ulang: pengaturan suara")
	# Migrasi save v1 (progres global, tanpa profil).
	var cfg := ConfigFile.new()
	cfg.set_value("save", "stars", 5)
	cfg.set_value("save", "done", {"1_1": true, "1_2": true})
	cfg.set_value("save", "unlocked_levels", 2)
	cfg.set_value("save", "badges", [1])
	cfg.set_value("save", "trophy", false)
	cfg.set_value("save", "minigames", {"match_word": true})
	cfg.set_value("save", "learned", {"tolong": true})
	cfg.set_value("save", "ending_seen", false)
	cfg.set_value("save", "music_on", false)
	cfg.save(SaveManager.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.BACKUP_V1))
	SaveManager.data = SaveManager.defaults()
	SaveManager.load_data()
	ok(SaveManager.class_prog(1)["stars"] == 5 and SaveManager.class_prog(1)["done"].size() == 2, "migrasi v1: progres masuk Kelas 1")
	ok(SaveManager.class_prog(1)["badges"].has(1) and SaveManager.class_prog(1)["unlocked_levels"] == 2, "migrasi v1: lencana & tema terbuka")
	ok(SaveManager.class_prog(2)["stars"] == 0 and SaveManager.class_prog(3)["stars"] == 0, "migrasi v1: kelas 2 & 3 kosong")
	ok(SaveManager.data["music_on"] == false, "migrasi v1: pengaturan suara terjaga")
	ok(not bool(SaveManager.profile()["created"]), "migrasi v1: pemain lama diminta membuat karakter")
	ok(FileAccess.file_exists(SaveManager.BACKUP_V1), "migrasi v1: cadangan dibuat")
	var after := ConfigFile.new()
	after.load(SaveManager.PATH)
	ok(int(after.get_value("save", "version", 1)) == 2, "migrasi v1: file kini versi 2")
	# Save rusak: tipe salah tidak membuat crash.
	var bad := ConfigFile.new()
	bad.set_value("save", "version", 2)
	bad.set_value("save", "current_class", 99)
	bad.set_value("save", "profile", 42)
	bad.set_value("save", "classes", {"1": {"stars": "abc", "done": 5, "badges": "x"}, "2": "rusak"})
	bad.set_value("save", "music_volume", "keras")
	bad.save(SaveManager.PATH)
	SaveManager.data = SaveManager.defaults()
	SaveManager.load_data()
	ok(GameManager.cur_class == 3, "save rusak: kelas aktif dibatasi 1..3")
	ok(SaveManager.class_prog(1)["stars"] == 0 and SaveManager.class_prog(1)["done"] is Dictionary and SaveManager.class_prog(1)["badges"] is Array, "save rusak: nilai kembali ke default")
	ok(SaveManager.class_prog(2)["stars"] == 0, "save rusak: kelas 2")
	ok(typeof(SaveManager.data["music_volume"]) == TYPE_FLOAT, "save rusak: volume kembali default")
	ok(not bool(SaveManager.profile()["created"]), "save rusak: profil kembali kosong")
	# Profil rusak (dibuat tetapi tanpa nama) -> diminta membuat ulang, progres aman.
	var half := ConfigFile.new()
	half.set_value("save", "version", 2)
	half.set_value("save", "profile", {"created": true, "name": "", "character": "bimo"})
	half.set_value("save", "classes", {"1": {"stars": 4}})
	half.save(SaveManager.PATH)
	SaveManager.data = SaveManager.defaults()
	SaveManager.load_data()
	# Nama bebas sudah dihapus: nama otomatis mengikuti karakter yang valid, progres tidak disentuh.
	ok(bool(SaveManager.profile()["created"]) and SaveManager.profile()["name"] == "Bimo" and SaveManager.class_prog(1)["stars"] == 4, "profil tanpa nama: nama mengikuti karakter, progres aman")
	_fresh()

# ---------- Layar ----------
func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _test_screens() -> void:
	_fresh()
	# Character Creator: nama pemain = nama karakter terpilih (tidak ada input nama).
	var cc := _mount("res://scenes/menu/CharacterCreator.tscn")
	await _wait()
	for ch in ["bimo", "sinta", "riko", "dinda"]:
		cc._on_pick(ch)
		ok(cc.ch == ch, "creator: pilih %s" % ch)
	cc._confirm()
	var p: Dictionary = SaveManager.profile()
	ok(bool(p["created"]) and p["character_id"] == "dinda" and p["name"] == "Dinda", "creator: profil tersimpan dengan nama karakter (%s)" % str(p["name"]))
	cc.queue_free()
	await _wait()
	# Pilih kelas, Menu Utama, Koleksi.
	GameManager.select_class(1)
	_finish_level(1)
	GameManager.last_reward = {"stars": 3, "first": true, "badge": 1, "trophy": false}
	GameManager.pending_reward = 1
	for pair in [["class_selection", "res://scenes/menu/ClassSelection.tscn"], ["main_menu", "res://scenes/menu/MainMenu.tscn"], ["reward", "res://scenes/reward/RewardScreen.tscn"]]:
		var s := _mount(pair[1])
		await _wait(6)
		ok(s.get_child_count() > 5, "layar %s terisi" % pair[0])
		s.queue_free()
		await _wait()
	var col := _mount("res://scenes/reward/CollectionMenu.tscn")
	await _wait()
	for c in [1, 2, 3]:
		col._pick_class(c)
		await _wait()
		ok(col.view_class == c, "koleksi: lihat kelas %d" % c)
		ok(GameManager.cur_class == 1, "koleksi: kelas aktif tidak berubah saat melihat kelas %d" % c)
	col.queue_free()
	await _wait()
	# Hasil misi: misi terakhir tema.
	GameManager.select_class(2)
	GameManager.cur_level = 1
	GameManager.cur_mission = 5
	for m in range(1, 5):
		GameManager.complete_mission(1, m)
	var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
	await _wait()
	mg._complete()
	await _wait()
	ok(mg.finished and GameManager.badge_earned(1), "hasil misi: layar tampil, lencana kelas 2")
	mg.queue_free()
	await _wait()

# ---------- Seret & jatuhkan: selesaikan SEMUA langkah "d" di 60 misi ----------
func _test_drag() -> void:
	var total := 0
	for cls in range(1, 4):
		GameManager.select_class(cls)
		for lv in range(1, 5):
			for mi in range(1, 6):
				GameManager.cur_level = lv
				GameManager.cur_mission = mi
				var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
				await _wait()
				for k in mg.steps.size():
					if str(mg.steps[k][0]) != "d":
						continue
					mg.index = k
					mg._start()
					await _wait()
					var st: Node = mg.step
					total += 1
					for it in st.items:
						var z: Control = st.zones[it.get_meta("to")]
						it.position = z.position + z.size / 2.0 - it.size / 2.0
						st.drop(it)
					ok(st._over, "seret K%d L%d M%d langkah %d: semua benda masuk zona dan langkah selesai" % [cls, lv, mi, k + 1])
				mg.queue_free()
				await _wait()
	ok(total > 0, "ada langkah seret yang diuji (%d)" % total)
	print("LANGKAH SERET DIUJI: ", total)
