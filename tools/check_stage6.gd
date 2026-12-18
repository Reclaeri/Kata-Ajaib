extends SceneTree
## Uji otomatis Tahap 6: jalankan dengan
##   godot --headless --path . --script res://tools/check_stage6.gd
## Memeriksa semua konten misi (3 kelas x 4 level x 5 misi) dan memainkan tiap langkah.

var errors := 0
const KINDS := ["c", "d", "s", "t", "f"]
const WORD_LABELS := ["Tolong", "Terima Kasih", "Maaf", "Permisi"]

func _fail(msg: String) -> void:
	errors += 1
	print("GAGAL: ", msg)

func _init() -> void:
	var total_steps := 0
	var per_class := {1: 0, 2: 0, 3: 0}
	var titles := {}
	for cls in range(1, 4):
		for lv in range(1, 5):
			for mi in range(1, 6):
				var s := MissionData.story(cls, lv, mi)
				var tag := "K%d L%d M%d (%s)" % [cls, lv, mi, s["t"]]
				per_class[cls] += (s["steps"] as Array).size()
				for k in ["t", "loc", "bg", "c", "h", "steps"]:
					if not s.has(k) or str(s[k]) == "":
						_fail("%s: field %s kosong" % [tag, k])
				if not ResourceLoader.exists(Assets.background(s["bg"])):
					_fail("%s: background %s tidak ada" % [tag, s["bg"]])
				for ch in [s["c"], s["o"]]:
					if str(ch) != "" and not ResourceLoader.exists(Assets.character(ch, "idle")):
						_fail("%s: karakter %s tidak ada" % [tag, ch])
				if cls > 1 and lv == 1 and false:
					pass
				titles["%d|%s" % [cls, s["t"]]] = true
				var steps: Array = s["steps"]
				if steps.is_empty():
					_fail("%s: tidak ada langkah" % tag)
				for st in steps:
					total_steps += 1
					_check_step(tag, st)
	print("Langkah per kelas: ", per_class, "  total: ", total_steps)
	print("Judul unik: ", titles.size(), " dari 60")
	# kompleksitas harus naik antarkelas
	var avg := {}
	for cls in range(1, 4):
		avg[cls] = float(per_class[cls]) / 20.0
	print("Rata-rata langkah/misi: ", avg)
	if not (avg[1] < avg[2] and avg[2] < avg[3]):
		_fail("langkah per misi tidak naik tiap kelas")
	print("SELESAI. Jumlah kegagalan: ", errors)
	quit(1 if errors > 0 else 0)

func _check_step(tag: String, st: Array) -> void:
	var kind: String = st[0]
	if not KINDS.has(kind):
		_fail("%s: jenis langkah %s tidak dikenal" % [tag, kind])
		return
	match kind:
		"c":
			var opts: Array = st.slice(2)
			if opts.size() < 3 or opts.size() > 4:
				_fail("%s: pilihan harus 3-4, ada %d" % [tag, opts.size()])
			for o in opts:
				if (o as Array).size() != 3:
					_fail("%s: opsi tidak lengkap %s" % [tag, str(o)])
					continue
				_check_art(tag, str(o[0]))
		"d":
			for p in String(st[2]).split(" "):
				var item := p.get_slice(">", 0)
				var zone := p.get_slice(">", 1)
				if not ResourceLoader.exists(Assets.obj(item)):
					_fail("%s: benda drag %s tidak punya gambar" % [tag, item])
				var tg: Dictionary = _drag_targets()
				if not tg.has(zone):
					_fail("%s: tujuan drag %s tidak terdaftar" % [tag, zone])
				elif not ResourceLoader.exists(Assets.obj(tg[zone][0])) and not str(tg[zone][0]).begins_with("@"):
					_fail("%s: gambar tujuan %s tidak ada" % [tag, zone])
		"s":
			var n := String(st[2]).split("|").size()
			if n < 3 or n > 6:
				_fail("%s: kalimat %d kata (harus 3-6)" % [tag, n])
			if _norm(String(st[2]).replace("|", " ")) != _norm(str(st[3])):
				_fail("%s: kalimat jadi tidak cocok: %s" % [tag, st[3]])
		"t":
			var lines: Array = st[1]
			if lines.size() > 4:
				_fail("%s: dialog %d baris (maks 4)" % [tag, lines.size()])
			var blanks := 0
			for l in lines:
				if "___" in str(l[1]):
					blanks += 1
			if blanks != 1:
				_fail("%s: dialog harus punya tepat 1 ___ (ada %d)" % [tag, blanks])
			if not WORD_LABELS.has(str(st[2])):
				_fail("%s: kata benar %s tidak valid" % [tag, st[2]])
			var n2 := int(st[4]) if st.size() > 4 else 3
			if n2 != 3 and n2 != 4:
				_fail("%s: jumlah pilihan dialog %d" % [tag, n2])
		"f":
			var objs := String(st[2]).split(" ")
			if objs.size() < 3 or objs.size() > 4:
				_fail("%s: benda find %d" % [tag, objs.size()])
			for o in objs:
				if not ResourceLoader.exists(Assets.obj(o)):
					_fail("%s: benda find %s tidak punya gambar" % [tag, o])

func _check_art(tag: String, id: String) -> void:
	if id.begins_with("@"):
		var parts := id.substr(1).split(":")
		var pose := parts[1] if parts.size() > 1 else "senang"
		if not ResourceLoader.exists(Assets.character(parts[0], pose)):
			_fail("%s: karakter %s pose %s tidak ada" % [tag, parts[0], pose])
	elif not ResourceLoader.exists(Assets.obj(id)):
		_fail("%s: objek %s tidak punya gambar" % [tag, id])

func _norm(t: String) -> String:
	return t.replace(",", "").replace("?", "").replace("!", "").replace(".", "")

## DragStep.gd tidak bisa dimuat tanpa autoload UI pada mode --script, jadi TARGETS dibaca dari teks.
func _drag_targets() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://scripts/mission/steps/DragStep.gd")
	var rx := RegEx.new()
	rx.compile("\"([a-z_]+)\": \\[\"([a-z_@]+)\", \"([^\"]+)\"\\]")
	var out := {}
	for m in rx.search_all(src.get_slice("var items", 0)):
		out[m.get_string(1)] = [m.get_string(2), m.get_string(3)]
	return out
