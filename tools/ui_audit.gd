extends Node
## Audit tata letak Tahap 8/9 (butuh renderer, mis. xvfb-run):
##   xvfb-run -a godot --path . res://tools/Audit.tscn -- [semua|menu|misi|lain]
## Memeriksa tiap layar setelah animasinya tenang: tombol bertumpuk, teks terpotong,
## elemen keluar layar, dan target sentuh terlalu kecil. Keluar dengan kode 1 bila ada temuan.
const MIN_TOUCH := 58.0      # piksel nyata (kanvas 1920x1080)
const OVERLAP_MIN := 400.0   # luas tumpang tindih (px^2) yang dianggap bermasalah

var flags: Array = []
var scenes_checked := 0
var steps_checked := 0

func _mount(path: String) -> Control:
	var n: Control = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _drop(n: Node) -> void:
	n.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _profile(c: int = 1) -> void:
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = true
	SaveManager.profile()["name"] = "Revan"
	if SaveManager.profile().has("character_id"):
		SaveManager.profile()["character_id"] = "sinta"
		SaveManager.profile()["character_name"] = "Sinta"
	SaveManager.profile()["character"] = "sinta"
	GameManager.select_class(c)

func _controls(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			out.append(c)
		_controls(c, out)

func _is_ancestor(a: Node, b: Node) -> bool:
	return a.is_ancestor_of(b) or b.is_ancestor_of(a)

func _text_w(c: Control, text: String, size_key: String) -> float:
	var f: Font = c.get_theme_font("font")
	var fs: int = c.get_theme_font_size("font_size")
	if f == null:
		return 0.0
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func audit(tag: String, root: Node) -> void:
	scenes_checked += 1
	var vp := Rect2(Vector2.ZERO, Vector2(get_viewport().get_visible_rect().size))
	var all: Array = []
	_controls(root, all)
	var btns: Array = []
	for c in all:
		var ctl: Control = c
		var r := ctl.get_global_rect()
		if ctl is Button:
			var b := ctl as Button
			if b.mouse_filter == Control.MOUSE_FILTER_IGNORE or b.disabled:
				continue
			btns.append(b)
			if b.text != "":
				var avail := r.size.x - 16.0
				if _text_w(b, b.text, "font_size") > avail * 1.02 and not b.autowrap_mode != TextServer.AUTOWRAP_OFF:
					flags.append("%s | TEKS TERPOTONG tombol '%s' (lebar teks %.0f > %.0f)" % [tag, b.text, _text_w(b, b.text, ""), avail])
			var within := vp.grow(6.0).encloses(r)
			if not within and r.size.x > 4.0:
				flags.append("%s | TOMBOL KELUAR LAYAR '%s' %s" % [tag, b.text, str(r)])
			elif minf(r.size.x, r.size.y) < MIN_TOUCH and b.get_parent() != null and not (b.get_parent() is Button):
				flags.append("%s | TARGET SENTUH KECIL '%s' %s" % [tag, b.text, str(r.size)])
		elif ctl is Label:
			var l := ctl as Label
			if l.text == "" or l.mouse_filter == Control.MOUSE_FILTER_STOP:
				pass
			if l.text != "" and l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.clip_text == false:
				var w := _text_w(l, l.text.get_slice("\n", 0), "")
				if l.text.contains("\n"):
					for part in l.text.split("\n"):
						w = maxf(w, _text_w(l, part, ""))
				if w > r.size.x * 1.04 + 4.0 and r.size.x > 20.0:
					flags.append("%s | TEKS MELUBER label '%s' (%.0f > %.0f)" % [tag, l.text.left(40), w, r.size.x])
			elif l.text != "" and l.autowrap_mode != TextServer.AUTOWRAP_OFF:
				var need := l.get_line_count() * l.get_line_height()
				if need > r.size.y + 6.0 and r.size.y > 10.0:
					flags.append("%s | TEKS TERPOTONG label '%s' (tinggi %.0f > %.0f)" % [tag, l.text.left(40), need, r.size.y])
			if l.text != "" and r.size.x > 0 and not vp.grow(8.0).intersects(r):
				pass
	for i in btns.size():
		for j in range(i + 1, btns.size()):
			var a: Button = btns[i]
			var b2: Button = btns[j]
			if _is_ancestor(a, b2):
				continue
			# Kunci narator menutupi area permainan dan memblokir sentuhan, jadi tombol di bawahnya
			# memang tidak terjangkau; tombol "Lewati" milik kunci tidak dihitung bertumpuk dengannya.
			if _in_lock(a) != _in_lock(b2):
				continue
			var ia := a.get_global_rect().intersection(b2.get_global_rect())
			if ia.size.x > 0 and ia.size.y > 0 and ia.get_area() > OVERLAP_MIN:
				flags.append("%s | TOMBOL BERTUMPUK '%s' & '%s' (%.0f px2)" % [tag, a.text, b2.text, ia.get_area()])

func _in_lock(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is NarrationLock:
			return true
		p = p.get_parent()
	return false

func _settle(t: float = 1.7) -> void:
	await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().create_timer(0.8).timeout
	var groups := OS.get_cmdline_user_args()
	if groups.is_empty() or "semua" in groups:
		groups = PackedStringArray(["menu", "misi", "lain"])
	if "menu" in groups:
		for c in [1, 2, 3]:
			_profile(c)
			for pair in [["class_selection", "res://scenes/menu/ClassSelection.tscn"], ["main_menu", "res://scenes/menu/MainMenu.tscn"], ["settings", "res://scenes/menu/SettingsMenu.tscn"], ["mission_map", "res://scenes/mission/MissionMap.tscn"], ["level_selection", "res://scenes/mission/LevelSelection.tscn"], ["collection", "res://scenes/reward/CollectionMenu.tscn"]]:
				var s := _mount(pair[1])
				await _settle()
				audit("K%d %s" % [c, pair[0]], s)
				await _drop(s)
		_profile(1)
		SaveManager.profile()["created"] = false
		var cc := _mount("res://scenes/menu/CharacterCreator.tscn")
		await _settle(2.6)
		audit("character_creator", cc)
		await _drop(cc)
		SaveManager.profile()["created"] = true
	if "misi" in groups:
		var only: Array = []
		for c in [1, 2, 3]:
			if "c%d" % c in groups:
				only.append(c)
		for c in [1, 2, 3]:
			if not only.is_empty() and not only.has(c):
				continue
			_profile(c)
			for lv in range(1, 5):
				for mi in range(1, 6):
					GameManager.cur_level = lv
					GameManager.cur_mission = mi
					var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
					await get_tree().process_frame
					var n: int = mg.steps.size()
					for k in n:
						if k > 0:
							mg.index = k
							mg._start()
						await _settle(1.2)
						steps_checked += 1
						audit("K%d L%d M%d langkah %d/%d [%s]" % [c, lv, mi, k + 1, n, str(mg.steps[k][0])], mg)
					await _drop(mg)
	if "lain" in groups:
		_profile(1)
		for pair in [["learning_menu", "res://scenes/learning/LearningMenu.tscn"], ["learning_detail", "res://scenes/learning/LearningDetail.tscn"], ["learning_listen", "res://scenes/learning/LearningListen.tscn"], ["learning_practice", "res://scenes/learning/LearningPractice.tscn"], ["minigame_menu", "res://scenes/minigame/MiniGameMenu.tscn"], ["match_word", "res://scenes/minigame/MatchWord.tscn"], ["listen_choose", "res://scenes/minigame/ListenChoose.tscn"], ["detective_word", "res://scenes/minigame/DetectiveWord.tscn"], ["ending", "res://scenes/ending/EndingScreen.tscn"], ["reward", "res://scenes/reward/RewardScreen.tscn"]]:
			if pair[0] == "reward":
				GameManager.pending_reward = 1
				GameManager.last_reward = {"stars": 3, "first": true, "badge": 1, "trophy": false}
			var s := _mount(pair[1])
			await _settle(2.2)
			audit(pair[0], s)
			await _drop(s)
	if "lain" in groups or "ulasan" in groups:
		await _audit_stage10()
	var seen := {}
	for f in flags:
		if not seen.has(f):
			seen[f] = true
			print("TEMUAN: ", f)
	print("AUDIT: %d layar/langkah diperiksa, %d temuan unik (%d total)" % [scenes_checked, seen.size(), flags.size()])
	SaveManager.reset_progress()
	SaveManager.profile()["created"] = false
	SaveManager.save_data()
	get_tree().quit(1 if seen.size() > 0 else 0)

## Tahap 10: gerbang & isi Laporan Orang Tua (3 kelas), Misi Ulasan (4 tema), tombol Latihan di Peta Misi.
func _audit_stage10() -> void:
	for c in [1, 2, 3]:
		_profile(c)
		GameManager.record_word("Maaf", false)
		GameManager.record_word("Maaf", false)
		GameManager.record_word("Maaf", true)
		GameManager.record_word("Tolong", true)
		GameManager.record_word("Permisi", true)
		GameManager.record_word("Permisi", false)
		for i in 3:
			GameManager.record_word("Terima Kasih", true)
		var m := _mount("res://scenes/mission/MissionMap.tscn")
		await _settle(1.8)
		audit("K%d mission_map (tombol latihan)" % c, m)
		await _drop(m)
		for lv in range(1, 5):
			GameManager.review_level = lv
			var mg := _mount("res://scenes/mission/MissionGameplay.tscn")
			await get_tree().process_frame
			var n: int = mg.steps.size()
			for k in n:
				if k > 0:
					mg.index = k
					mg._start()
				await _settle(1.2)
				steps_checked += 1
				audit("K%d ulasan L%d langkah %d/%d [%s]" % [c, lv, k + 1, n, str(mg.steps[k][0])], mg)
			mg._complete()
			await _settle(1.0)
			audit("K%d ulasan L%d selesai" % [c, lv], mg)
			await _drop(mg)
		GameManager.review_level = 0
