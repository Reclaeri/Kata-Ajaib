class_name Assets
extends RefCounted
## Satu-satunya tempat yang tahu lokasi file aset. Ganti file di folder assets/ dengan nama yang sama
## (mis. assets/characters/bimo.png) dan semua halaman otomatis memakainya.

const CHARACTERS := "res://assets/characters/%s.png"
const BACKGROUNDS := "res://assets/backgrounds/%s.png"
const ICONS := "res://assets/icons/%s.svg"
const BADGES := "res://assets/badges/%s.svg"
const AUDIO_DIRS := ["res://assets/audio/%s", "res://assets/voice/%s"]
const FONT := "res://assets/fonts/rounded.ttf"

const OBJECTS := {"buku": "school/buku", "rak_buku": "school/rak_buku", "pensil": "school/pensil", "tas": "school/tas", "kotak_bekal": "school/kotak_bekal",
	"meja": "school/meja", "kursi": "school/kursi", "bola": "park/bola", "hadiah": "park/hadiah", "sepatu": "park/tali_sepatu",
	"air": "home/air_tumpah", "mainan": "home/mobil_mainan", "pintu": "town/pintu", "bunga": "town/pot_bunga",
	"boneka": "home/boneka", "balok": "home/balok", "buku_cerita": "town/buku_cerita"}

## Objek dari aset tambahan (hasil crop di assets/extra/objects).
const EXTRA_OBJECTS := {"kartu_perpustakaan": "kartu_perpustakaan", "nampan": "nampan_makan", "papan_menu": "papan_menu", "kotak_pensil": "kotak_pensil"}

static func _first(new_path: String, old_path: String) -> String:
	return new_path if ResourceLoader.exists(new_path) else old_path

static func character(n: String, pose: String = "idle") -> String:
	return _first("res://assets/characters/%s/%s.png" % [n, pose], CHARACTERS % n)

static func background(n: String) -> String:
	return _first("res://assets/extra/backgrounds/%s.png" % n, BACKGROUNDS % n)

static func icon(n: String) -> String:
	var f: String = {"star": "bintang", "star_off": "bintang", "trophy": "piala"}.get(n, "")
	return _first("res://assets/rewards/%s.png" % f, ICONS % n)

static func obj(n: String) -> String:
	if EXTRA_OBJECTS.has(n):
		return "res://assets/extra/objects/%s.png" % EXTRA_OBJECTS[n]
	return _first("res://assets/objects/%s.png" % OBJECTS.get(n, "-"), ICONS % ("obj_" + n))

static func badge(n: String) -> String:
	for k in ["penolong", "persahabatan", "kebaikan", "pahlawan"]:
		if k in n:
			return _first("res://assets/rewards/lencana_%s.png" % k, n if n.begins_with("res://") else BADGES % n)
	return BADGES % n

## Tingkat hadiah per kelas: Kelas 1 = Perunggu, Kelas 2 = Perak, Kelas 3 = Emas.
const TIER_NAMES := {1: "Perunggu", 2: "Perak", 3: "Emas"}
const TIER_COLORS := {1: "c9833f", 2: "7f93b8", 3: "f2a900"}
const TIER_SOFT := {1: "ffe3c7", 2: "e3ecff", 3: "fff0b3"}

static func tier_name(cls: int) -> String:
	return TIER_NAMES.get(clampi(cls, 1, 3), "Emas")

static func tier_color(cls: int) -> Color:
	return Color(TIER_COLORS.get(clampi(cls, 1, 3), "f2a900"))

static func tier_soft(cls: int) -> Color:
	return Color(TIER_SOFT.get(clampi(cls, 1, 3), "fff0b3"))

## Lencana tema dengan bingkai sesuai kelas (perunggu/perak/emas + segel angka kelas).
static func badge_tier(n: String, cls: int) -> String:
	for k in ["penolong", "persahabatan", "kebaikan", "pahlawan"]:
		if k in n:
			return _first("res://assets/rewards/lencana_%s_k%d.png" % [k, clampi(cls, 1, 3)], badge(n))
	return badge(n)

static func trophy_tier(cls: int) -> String:
	return _first("res://assets/rewards/piala_k%d.png" % clampi(cls, 1, 3), icon("trophy"))

static func medal_tier(cls: int) -> String:
	return _first("res://assets/rewards/medali_k%d.png" % clampi(cls, 1, 3), icon("star"))

## Medali baru per mini game dan per kelas (assets/rewards/medali/<id_game>_k<kelas>.png).
## Bila file belum ada, kembali ke medali umum kelas.
static func medal_game(game_id: String, cls: int) -> String:
	return _first("res://assets/rewards/medali/%s_k%d.png" % [game_id, clampi(cls, 1, 3)], medal_tier(cls))

static func word_icon(word_id: String) -> String:
	return _first("res://assets/ui/icons/%s.png" % word_id, ICONS % ("icon_" + word_id))

static func load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
