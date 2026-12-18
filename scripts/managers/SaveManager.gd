extends Node
## Autoload: penyimpanan (ConfigFile, user://kata_ajaib.cfg; kompatibel PC & Web).
## Struktur v2:
##   - pengaturan suara            -> data["music_on"], dst. (global)
##   - profil karakter             -> data["profile"]   (global, tidak ikut berganti kelas)
##   - progres per kelas 1..3      -> data["classes"]["1"|"2"|"3"]
## Save lama (v1, progres global) otomatis dipindahkan ke Kelas 1 dan dicadangkan.

const PATH := "user://kata_ajaib.cfg"
const BACKUP_V1 := "user://kata_ajaib_v1_backup.cfg"
const VERSION := 2
const CLASS_COUNT := 3
const MAX_NAME_LENGTH := 12
## Karakter pemain yang tersedia (id -> nama tampilan).
const CHARACTERS := {"bimo": "Bimo", "sinta": "Sinta", "riko": "Riko", "dinda": "Dinda"}
const CLASS_KEYS := ["stars", "done", "unlocked_levels", "badges", "trophy", "minigames", "learned", "ending_seen", "words", "flawless", "recent", "medals", "seen"]

var data: Dictionary = {}

## Progres satu kelas.
static func class_defaults() -> Dictionary:
	return {
		"stars": 0,
		"done": {},            # "level_misi" -> true
		"unlocked_levels": 1,
		"badges": [],          # nomor tema/level yang lencananya sudah didapat
		"trophy": false,
		"minigames": {},       # id mini game -> true (bintang bonus sudah diambil)
		"learned": {},         # id kata -> true (bintang latihan Coba sudah diambil)
		"ending_seen": false,
		"words": {},           # kata -> [benar, salah] pada percobaan pertama
		"flawless": {},        # "level_misi" -> true (selesai tanpa salah)
		"medals": {},          # id mini game -> rating terbaik (1..3 bintang) pada kelas ini
		"seen": [],            # lencana/piala yang sudah dilihat di Koleksi (untuk tanda "BARU!")
		"recent": {}           # kata -> hasil percobaan pertama terakhir (1 benar, 0 salah), maksimal 8
	}

## Identitas pemain: sama untuk semua kelas.
static func profile_defaults() -> Dictionary:
	return {
		"created": false,              # sudah selesai Character Creator?
		"name": "",                    # Player Name
		"character": "",               # Selected Character ID: bimo | sinta | riko | dinda (kunci lama, dipakai banyak halaman)
		"character_id": "",            # salinan eksplisit dari "character" (selalu sama)
		"character_name": "",          # Selected Character Name: Bimo | Sinta | Riko | Dinda
		"class_chosen": false          # sudah pernah memilih kelas? (ya -> langsung ke menu utama, tanpa memilih lagi)
	}

static func defaults() -> Dictionary:
	var classes := {}
	for c in range(1, CLASS_COUNT + 1):
		classes[str(c)] = class_defaults()
	return {
		"version": VERSION,
		"current_class": 1,
		"profile": profile_defaults(),
		"classes": classes,
		"music_on": true,
		"sfx_on": true,
		"music_volume": 0.6,
		"sfx_volume": 0.8,
		"voice_volume": 0.9    # volume Voice Over narator (terpisah dari musik & efek)
	}

func _ready() -> void:
	data = defaults()
	load_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	for k in data:
		cfg.set_value("save", k, data[k])
	cfg.save(PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	var d := defaults()
	var ver := int(cfg.get_value("save", "version", 1))
	# Pengaturan suara (ada di semua versi).
	for k in ["music_on", "sfx_on", "music_volume", "sfx_volume", "voice_volume"]:
		data[k] = _typed(cfg.get_value("save", k, d[k]), d[k])
	if ver < 2:
		_migrate_v1(cfg)
		return
	data["current_class"] = clampi(int(cfg.get_value("save", "current_class", 1)), 1, CLASS_COUNT)
	data["profile"] = _merge(profile_defaults(), cfg.get_value("save", "profile", {}))
	_normalize_profile()
	var saved_classes = cfg.get_value("save", "classes", {})
	if typeof(saved_classes) != TYPE_DICTIONARY:
		saved_classes = {}
	for c in range(1, CLASS_COUNT + 1):
		data["classes"][str(c)] = _merge(class_defaults(), saved_classes.get(str(c), {}))
	_migrate_missions()

## Save lama (5 misi per level): lencana yang sudah didapat berarti keempat misi barunya sudah selesai.
## Pemain yang sudah punya progres dianggap sudah memilih kelas.
func _migrate_missions() -> void:
	var any_progress := false
	for c in range(1, CLASS_COUNT + 1):
		var p: Dictionary = data["classes"][str(c)]
		for lv in p["badges"]:
			for m in range(1, 5):
				p["done"]["%d_%d" % [int(lv), m]] = true
		if int(p["stars"]) > 0 or not (p["done"] as Dictionary).is_empty():
			any_progress = true
	if any_progress:
		data["profile"]["class_chosen"] = true

## Save v1 (progres global) -> seluruhnya menjadi progres Kelas 1. Cadangan disimpan dulu.
func _migrate_v1(cfg: ConfigFile) -> void:
	cfg.save(BACKUP_V1)
	var old := {}
	for k in CLASS_KEYS:
		if cfg.has_section_key("save", k):
			old[k] = cfg.get_value("save", k)
	data["classes"]["1"] = _merge(class_defaults(), old)
	data["current_class"] = 1
	save_data()

## Progres kelas yang sedang aktif.
func prog() -> Dictionary:
	return data["classes"][str(int(data["current_class"]))]

func class_prog(c: int) -> Dictionary:
	return data["classes"][str(clampi(c, 1, CLASS_COUNT))]

func current_class() -> int:
	return int(data["current_class"])

func set_current_class(c: int) -> void:
	data["current_class"] = clampi(c, 1, CLASS_COUNT)
	data["profile"]["class_chosen"] = true
	save_data()

func profile() -> Dictionary:
	return data["profile"]

## Rapikan nama: buang kurung siku (BBCode), spasi ganda/tepi, dan batasi panjangnya.
static func clean_name(raw: String) -> String:
	var s := raw.replace("[", "").replace("]", "").replace("\n", " ").replace("\t", " ").strip_edges()
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s.substr(0, MAX_NAME_LENGTH).strip_edges()

## Simpan profil dari Character Creator. Tidak ada input nama: nama pemain selalu = nama karakter terpilih.
## Mengembalikan false bila karakter tidak valid.
## Hanya menyentuh bagian identitas; progres kelas dan aksesori hadiah tidak berubah.
func set_player_profile(player_name: String, character_id: String) -> bool:
	if not CHARACTERS.has(character_id):
		return false
	var nm: String = CHARACTERS[character_id]
	var p: Dictionary = data["profile"]
	p["created"] = true
	p["name"] = nm
	p["character"] = character_id
	p["character_id"] = character_id
	p["character_name"] = CHARACTERS[character_id]
	save_data()
	return true

## Pastikan profil tersimpan konsisten (save lama belum punya character_id / character_name).
func _normalize_profile() -> void:
	var p: Dictionary = data["profile"]
	var id := str(p["character"])
	if id == "":
		id = str(p["character_id"])
	if not CHARACTERS.has(id):
		id = ""
	p["character"] = id
	p["character_id"] = id
	p["character_name"] = CHARACTERS.get(id, "")
	p["name"] = CHARACTERS.get(id, "")   # fitur nama dihapus: save lama dengan nama bebas ikut nama karakter
	if bool(p["created"]) and id == "":
		p["created"] = false   # profil rusak -> minta pemain membuat ulang; progres kelas tidak disentuh

## Gabungkan nilai tersimpan ke default; tipe yang tidak cocok diabaikan (anti-crash).
static func _merge(base: Dictionary, src) -> Dictionary:
	var out := {}
	if typeof(src) != TYPE_DICTIONARY:
		src = {}
	for k in base:
		out[k] = _typed(src.get(k, base[k]), base[k])
	return out

static func _typed(v, fallback):
	if typeof(v) == typeof(fallback):
		return v
	if typeof(fallback) in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		return v
	return fallback.duplicate(true) if fallback is Array or fallback is Dictionary else fallback

## Reset semua progres kelas; pengaturan suara dan identitas karakter tetap.
func reset_progress() -> void:
	var d := defaults()
	data["classes"] = d["classes"]
	save_data()
