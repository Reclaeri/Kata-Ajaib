extends Node
## Kumpulkan semua kalimat yang dibacakan AudioManager.speak() ke tools/vo_texts.json
const Data := preload("res://scripts/mission/MissionData.gd")
const Menu := preload("res://scripts/menu/MainMenu.gd")
const Det := preload("res://scripts/minigame/DetectiveData.gd")
var out := {}

func add(t: String) -> void:
	if t.strip_edges() != "":
		out[t] = true

func _ready() -> void:
	for c in [1, 2, 3]:
		for lv in range(1, 5):
			for mi in range(1, 6):
				for p in ["bimo", "sinta", "riko", "dinda"]:
					var s: Dictionary = Data.story(c, lv, mi, p)
					add(s["h"])
					for st in s["steps"]:
						match st[0]:
							"c":
								add(st[1])
								for o in st.slice(2): add(o[2])
							"d":
								add(st[1]); add(st[3])
							"s":
								add(st[1]); add(st[3])
							"f":
								add(st[1]); add(st[3]); add(st[4])
							"t":
								add(st[3])
								for l in st[1]:
									add(l[1].replace("___", "... "))
									if "___" in l[1]: add(l[1].replace("___", st[2]))
	for p in Menu.GREET:
		add(Menu.GREET[p])
		add("Halo, aku %s! Ayo bermain!" % p.capitalize())
	for w in GameData.WORDS.values():
		for b in w["story"]["beats"]: add(b)
		add("%s %s Contoh kalimat: %s" % [w["label"], w["arti"], w["contoh"]])
	var lc: Node = load("res://scripts/minigame/ListenChoose.gd").new()
	for it in lc.make_items():   # soal diacak: ulangi sampai semua terkumpul
		add("%s Kata apa yang tepat?" % it["s"])
	for i in 60:
		for it in lc.make_items(): add("%s Kata apa yang tepat?" % it["s"])
	lc.free()
	add(Det.TEXT_CORRECT); add(Det.TEXT_WRONG)
	# kalimat tetap di dalam skrip (petunjuk salah, pembuka langkah, dsb.)
	var re := RegEx.new()
	re.compile("(?:say\\.emit|bad\\.emit|good\\.emit|finish|AudioManager\\.speak)\\(\"([^\"%]+)\"")
	var dirs := ["res://scripts/mission", "res://scripts/mission/steps"]
	for d in dirs:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for m in re.search_all(FileAccess.get_file_as_string(d + "/" + f)):
					add(m.get_string(1))
	var fa := FileAccess.open("res://tools/vo_texts.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(out.keys(), "  "))
	print("TOTAL ", out.size())
	get_tree().quit()
