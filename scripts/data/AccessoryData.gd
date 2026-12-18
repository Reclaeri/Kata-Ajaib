class_name AccessoryData
extends RefCounted
## Katalog aksesori Character Creator: kategori, item, aturan buka, dan titik pasang per karakter.
## Titik pasang = Vector3(x, y, lebar), semuanya pecahan dari ukuran gambar karakter (idle.png):
## x/y = pusat aksesori, z = lebar aksesori. Ubah angka di ANCHORS bila gambar karakter diganti.

const GIRLS := ["sinta", "dinda"]
const CATS := ["topi", "kacamata", "rambut", "syal", "tas"]
const CAT_LABEL := {"topi": "Topi", "kacamata": "Kacamata", "rambut": "Hiasan Rambut", "syal": "Syal", "tas": "Tas Sekolah"}
const CAT_ICON := {"topi": "topi", "kacamata": "kacamata_biru", "rambut": "bando", "syal": "syal", "tas": "tas"}
## Urutan gambar di atas karakter (tas selalu di belakang karakter).
const LAYER_ORDER := ["syal", "rambut", "topi", "kacamata"]

# badge = nomor tema yang lencananya membuka item (0 = langsung terbuka); girls = hanya karakter perempuan
const ITEMS := [
	{"id": "tas", "cat": "tas", "anchor": "tas", "path": "res://assets/objects/school/tas.png", "label": "Tas Sekolah", "girls": false, "badge": 0},
	{"id": "topi", "cat": "topi", "anchor": "topi", "path": "res://assets/extra/accessories/topi.png", "label": "Topi Bintang", "girls": false, "badge": 0},
	{"id": "kacamata_biru", "cat": "kacamata", "anchor": "kacamata", "path": "res://assets/extra/accessories/kacamata_biru.png", "label": "Kacamata Biru", "girls": false, "badge": 0},
	{"id": "jepit_bunga", "cat": "rambut", "anchor": "jepit", "path": "res://assets/extra/accessories/jepit_bunga.png", "label": "Jepit Bunga", "girls": true, "badge": 0},
	{"id": "syal", "cat": "syal", "anchor": "syal", "path": "res://assets/extra/accessories/syal.png", "label": "Syal Bintang", "girls": false, "badge": 1},
	{"id": "jepit_bintang", "cat": "rambut", "anchor": "jepit", "path": "res://assets/extra/accessories/jepit_bintang.png", "label": "Jepit Bintang", "girls": true, "badge": 1},
	{"id": "kacamata_merah", "cat": "kacamata", "anchor": "kacamata", "path": "res://assets/extra/accessories/kacamata_merah.png", "label": "Kacamata Merah", "girls": false, "badge": 2},
	{"id": "bando", "cat": "rambut", "anchor": "bando", "path": "res://assets/extra/accessories/bando.png", "label": "Bando Pita", "girls": true, "badge": 2},
	{"id": "kacamata_ungu", "cat": "kacamata", "anchor": "kacamata", "path": "res://assets/extra/accessories/kacamata_ungu.png", "label": "Kacamata Ungu", "girls": false, "badge": 3},
	{"id": "jepit_pita", "cat": "rambut", "anchor": "jepit", "path": "res://assets/extra/accessories/jepit_pita.png", "label": "Jepit Pita", "girls": true, "badge": 3},
	{"id": "kacamata_coklat", "cat": "kacamata", "anchor": "kacamata", "path": "res://assets/extra/accessories/kacamata_coklat.png", "label": "Kacamata Coklat", "girls": false, "badge": 4},
	{"id": "jepit_hati", "cat": "rambut", "anchor": "jepit", "path": "res://assets/extra/accessories/jepit_hati.png", "label": "Jepit Hati", "girls": true, "badge": 4}
]

const ANCHORS := {
	"bimo": {"topi": Vector3(0.5, 0.045, 0.74), "bando": Vector3(0.5, 0.13, 0.63), "jepit": Vector3(0.3, 0.17, 0.15), "kacamata": Vector3(0.5, 0.27, 0.4), "syal": Vector3(0.5, 0.5, 0.47), "tas": Vector3(0.5, 0.52, 0.8)},
	"sinta": {"topi": Vector3(0.5, 0.05, 0.64), "bando": Vector3(0.5, 0.13, 0.54), "jepit": Vector3(0.34, 0.165, 0.15), "kacamata": Vector3(0.5, 0.25, 0.39), "syal": Vector3(0.51, 0.5, 0.43), "tas": Vector3(0.51, 0.5, 0.76)},
	"riko": {"topi": Vector3(0.5, 0.045, 0.72), "bando": Vector3(0.5, 0.13, 0.61), "jepit": Vector3(0.3, 0.17, 0.15), "kacamata": Vector3(0.49, 0.255, 0.4), "syal": Vector3(0.5, 0.5, 0.47), "tas": Vector3(0.5, 0.52, 0.78)},
	"dinda": {"topi": Vector3(0.52, 0.04, 0.72), "bando": Vector3(0.52, 0.13, 0.58), "jepit": Vector3(0.72, 0.17, 0.15), "kacamata": Vector3(0.53, 0.24, 0.37), "syal": Vector3(0.51, 0.5, 0.45), "tas": Vector3(0.51, 0.52, 0.8)}
}

static func is_girl(ch: String) -> bool:
	return GIRLS.has(ch)

static func by_id(id: String) -> Dictionary:
	for it in ITEMS:
		if it["id"] == id:
			return it
	return {}

static func path_of(item: Dictionary) -> String:
	return str(item.get("path", ""))

static func icon_path(cat: String) -> String:
	return path_of(by_id(str(CAT_ICON.get(cat, ""))))

static func anchor_for(ch: String, anchor: String) -> Vector3:
	var a: Dictionary = ANCHORS.get(ch, ANCHORS["bimo"])
	return a.get(anchor, Vector3(0.5, 0.2, 0.3))

## Item dalam satu kategori yang cocok untuk karakter tersebut.
static func items_for(ch: String, cat: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if it["cat"] != cat:
			continue
		if bool(it["girls"]) and not is_girl(ch):
			continue
		out.append(it)
	return out

## Kategori yang punya item untuk karakter tersebut (anak laki-laki tidak punya Hiasan Rambut).
static func cats_for(ch: String) -> Array:
	var out: Array = []
	for c in CATS:
		if not items_for(ch, c).is_empty():
			out.append(c)
	return out

static func is_unlocked(id: String) -> bool:
	return SaveManager.profile()["unlocked_accessories"].has(id)

static func unlock_hint(item: Dictionary) -> String:
	var b := int(item.get("badge", 0))
	if b >= 1 and b <= GameData.LEVELS.size():
		return "Dapatkan %s untuk membuka %s!" % [GameData.LEVELS[b - 1]["badge_name"], item["label"]]
	return "Aksesori ini belum terbuka."

## Buang pilihan yang tidak cocok untuk karakter atau belum terbuka.
static func clean_equipped(ch: String, equipped: Dictionary) -> Dictionary:
	var out := {}
	for c in CATS:
		var id := str(equipped.get(c, ""))
		if id == "":
			continue
		for it in items_for(ch, c):
			if it["id"] == id and is_unlocked(id):
				out[c] = id
	return out
