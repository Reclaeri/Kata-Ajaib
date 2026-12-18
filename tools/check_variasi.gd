extends Node
## Memastikan tidak ada dua langkah berurutan dengan jenis permainan yang sama dalam satu misi.
## Jalankan: godot --headless --path . res://tools/CheckVariasi.tscn
func _mech(s: Array) -> String:
	if s[0] == "c":
		for o in s.slice(2):
			if not (str(o[0]).begins_with("@") and ":" in str(o[0])):
				return "balon"
		return "cermin"       # semua pilihan = ekspresi tokoh -> Cermin Perasaan
	return str(s[0])

func _ready() -> void:
	var total := 0
	var bad := 0
	for cls in [1, 2, 3]:
		for lv in [1, 2, 3, 4]:
			for mi in [1, 2, 3, 4, 5]:
				var m: Dictionary = MissionData.story(cls, lv, mi, "Sinta")
				if m.is_empty():
					continue
				total += 1
				var prev := ""
				for s in m["steps"]:
					var k := _mech(s)
					if k == prev:
						bad += 1
						print("GAGAL: K%d L%d M%d jenis berulang: %s" % [cls, lv, mi, k])
					prev = k
	print("MISI DIPERIKSA: %d, PELANGGARAN VARIASI: %d" % [total, bad])
	get_tree().quit()
