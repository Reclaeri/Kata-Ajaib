extends Node
## Autoload: state permainan, bintang, level, lencana.

signal stars_changed
signal class_changed

## Kelas aktif (1..3). Setiap kelas punya progres sendiri; identitas karakter tidak berubah.
var cur_class: int:
	get:
		return SaveManager.current_class()

func select_class(c: int) -> void:
	SaveManager.set_current_class(c)
	cur_level = 1
	cur_mission = 1
	pending_reward = 0
	class_changed.emit()
	stars_changed.emit()

func class_stars(c: int) -> int:
	return int(SaveManager.class_prog(c)["stars"])

func class_missions_done(c: int) -> int:
	var n := 0
	var d: Dictionary = SaveManager.class_prog(c)["done"]
	for l in range(1, 5):
		for m in range(1, MISSIONS_PER_LEVEL + 1):
			if d.has("%d_%d" % [l, m]):
				n += 1
	return n

func ending_seen() -> bool:
	return bool(SaveManager.prog()["ending_seen"])

func mark_ending_seen() -> void:
	SaveManager.prog()["ending_seen"] = true
	SaveManager.save_data()

func has_trophy() -> bool:
	return bool(SaveManager.prog()["trophy"])

var cur_word := "tolong"
var cur_level := 1
var cur_mission := 1
var pending_reward := 0     # level yang baru selesai dan belum menampilkan Reward Screen
var minigame_index := 0
var level_orders := {}              # level -> urutan tampil misi (diacak tiap masuk level)
var keep_level_order := false       # true saat kembali dari misi: urutan tidak diacak ulang
var class_select_from_menu := false   # true bila halaman kelas dibuka dari menu utama (ada tombol kembali)
## Ringkasan hadiah dari complete_mission terakhir: stars (jumlah), first (penyelesaian pertama),
## badge (level yang lencananya baru didapat, 0 = tidak ada), trophy (piala kelas).
var last_reward: Dictionary = {}

var stars: int:
	get:
		return int(SaveManager.prog()["stars"])

func add_star(n: int = 1) -> void:
	SaveManager.prog()["stars"] = stars + n
	SaveManager.save_data()
	stars_changed.emit()

func is_done(level: int, m: int) -> bool:
	return SaveManager.prog()["done"].has("%d_%d" % [level, m])

## True jika misi baru pertama kali selesai (bintang diberikan hanya sekali).
## Hasilnya dicatat di last_reward supaya halaman hasil/reward menampilkan hadiah yang sama.
## Kata sopan per tema (indeks 0..3 = level 1..4). Kunci di data "words"/"recent" memakai ejaan ini.
const WORDS := ["Tolong", "Terima Kasih", "Maaf", "Permisi"]
const RECENT_MAX := 8        # jendela hasil terakhir yang dipakai untuk status penguasaan
const RECENT_MIN := 3        # minimal percobaan sebelum status dinilai
const STRONG_AT := 0.8
const OK_AT := 0.6

## Catat hasil percobaan pertama per kata: [benar, salah] kumulatif + jendela hasil terbaru.
## Hanya langkah yang menguji pengingatan kata yang boleh memanggil ini (pilih tindakan, susun kalimat, dialog).
func record_word(word: String, correct: bool, cls: int = 0) -> void:
	var p: Dictionary = SaveManager.prog() if cls == 0 else SaveManager.class_prog(cls)
	var words: Dictionary = p["words"]
	var w: Array = words.get(word, [0, 0])
	w[0 if correct else 1] += 1
	words[word] = w
	var recent: Dictionary = p["recent"]
	var r: Array = recent.get(word, [])
	r.append(1 if correct else 0)
	while r.size() > RECENT_MAX:
		r.pop_front()
	recent[word] = r
	SaveManager.save_data()

## Ringkasan penguasaan satu kata pada satu kelas (0 = kelas aktif).
## status: "baru" (data belum cukup) | "kuat" | "cukup" | "perlu" (perlu latihan).
func word_stats(word: String, cls: int = 0) -> Dictionary:
	var p: Dictionary = SaveManager.prog() if cls == 0 else SaveManager.class_prog(cls)
	var w: Array = (p["words"] as Dictionary).get(word, [0, 0])
	var r: Array = (p["recent"] as Dictionary).get(word, [])
	var n := r.size()
	var pct := 0.0
	if n > 0:
		var ok := 0
		for v in r:
			ok += int(v)
		pct = float(ok) / float(n)
	var status := "baru"
	if n >= RECENT_MIN:
		status = "kuat" if pct >= STRONG_AT else ("cukup" if pct >= OK_AT else "perlu")
	return {"right": int(w[0]), "wrong": int(w[1]), "recent_n": n, "recent_pct": pct, "status": status}

## Kata paling lemah (status "perlu", persentase terendah) pada kelas aktif. Kosong bila tidak ada.
func weakest_word(cls: int = 0) -> String:
	var best := ""
	var best_pct := 2.0
	for word in WORDS:
		var st := word_stats(word, cls)
		if st["status"] == "perlu" and float(st["recent_pct"]) < best_pct:
			best_pct = float(st["recent_pct"])
			best = word
	return best

## Satu level = 4 misi (balon, kereta, chat, senter). Misi ke-4 yang selesai (urutan bebas) memberi 2 bintang,
## sisanya 1 bintang, jadi total 5 bintang per level.
const MISSIONS_PER_LEVEL := 4
const MISSIONS_TOTAL := 16

func complete_mission(level: int, m: int, flawless: bool = false) -> bool:
	last_reward = {"stars": 0, "first": false, "badge": 0, "trophy": false}
	var key := "%d_%d" % [level, m]
	if flawless:
		SaveManager.prog()["flawless"][key] = true   # hanya dicatat (tidak menambah bintang)
	if is_done(level, m):
		return false
	var before := level_progress(level)
	SaveManager.prog()["done"][key] = true
	last_reward["first"] = true
	if level_done(level):
		if not SaveManager.prog()["badges"].has(level):
			SaveManager.prog()["badges"].append(level)
			last_reward["badge"] = level
		SaveManager.prog()["unlocked_levels"] = maxi(int(SaveManager.prog()["unlocked_levels"]), mini(level + 1, 4))
		pending_reward = level
		if all_levels_done():
			SaveManager.prog()["trophy"] = true
			last_reward["trophy"] = true
	var n := 2 if before == MISSIONS_PER_LEVEL - 1 else 1   # misi terakhir yang diselesaikan memberi 2 bintang
	last_reward["stars"] = n
	add_star(n)
	return true

## Bintang yang didapat dari misi satu tema pada kelas tertentu (0 = kelas aktif).
func mission_stars(level: int, c: int = 0) -> int:
	var done: Dictionary = (SaveManager.prog() if c == 0 else SaveManager.class_prog(c))["done"]
	var t := 0
	for m in range(1, MISSIONS_PER_LEVEL + 1):
		if done.has("%d_%d" % [level, m]):
			t += 1
	return t + (1 if t >= MISSIONS_PER_LEVEL else 0)

func level_progress(level: int) -> int:
	var c := 0
	for m in range(1, MISSIONS_PER_LEVEL + 1):
		if is_done(level, m):
			c += 1
	return c

func level_done(level: int) -> bool:
	return level_progress(level) >= MISSIONS_PER_LEVEL

func level_unlocked(level: int) -> bool:
	return level <= int(SaveManager.prog()["unlocked_levels"])

func badge_earned(level: int) -> bool:
	return SaveManager.prog()["badges"].has(level)

func all_levels_done() -> bool:
	for l in range(1, 5):
		if not level_done(l):
			return false
	return true

func missions_done() -> int:
	var t := 0
	for l in range(1, 5):
		t += level_progress(l)
	return t

func learned(word: String) -> bool:
	return SaveManager.prog()["learned"].has(word)

func complete_learning(word: String) -> bool:
	if learned(word):
		return false
	SaveManager.prog()["learned"][word] = true
	add_star(1)
	return true

func minigame_done(id: String) -> bool:
	return SaveManager.prog()["minigames"].has(id)

## Bintang bonus hanya untuk penyelesaian pertama tiap mini game.
func complete_minigame(id: String) -> bool:
	if minigame_done(id):
		return false
	SaveManager.prog()["minigames"][id] = true
	add_star(1)
	return true

## Simpan rating terbaik (1..3) sebuah mini game pada kelas aktif -> menjadi medali di Koleksi.
func record_medal(id: String, rating: int) -> void:
	var m: Dictionary = SaveManager.prog()["medals"]
	if rating > int(m.get(id, 0)):
		m[id] = clampi(rating, 1, 3)
		SaveManager.save_data()

func medal_of(id: String, c: int = 0) -> int:
	var p: Dictionary = SaveManager.prog() if c == 0 else SaveManager.class_prog(c)
	return int((p["medals"] as Dictionary).get(id, 0))

## Lencana/piala yang sudah didapat tetapi belum pernah dilihat di Koleksi (kunci "b1".."b4", "trophy").
func unseen_rewards(c: int = 0) -> Array:
	var p: Dictionary = SaveManager.prog() if c == 0 else SaveManager.class_prog(c)
	var out: Array = []
	for l in p["badges"]:
		if not (p["seen"] as Array).has("b%d" % int(l)):
			out.append("b%d" % int(l))
	if bool(p["trophy"]) and not (p["seen"] as Array).has("trophy"):
		out.append("trophy")
	return out

func mark_seen(key: String, c: int = 0) -> void:
	var p: Dictionary = SaveManager.prog() if c == 0 else SaveManager.class_prog(c)
	if not (p["seen"] as Array).has(key):
		(p["seen"] as Array).append(key)
		SaveManager.save_data()

func player_name() -> String:
	var n := str(SaveManager.profile()["name"])
	return n if n != "" else "Teman"

func character_id() -> String:
	return str(SaveManager.profile()["character_id"])

func character_name() -> String:
	return str(SaveManager.profile()["character_name"])

func reset_game() -> void:
	SaveManager.reset_progress()
	cur_level = 1
	cur_mission = 1
	pending_reward = 0
	stars_changed.emit()
