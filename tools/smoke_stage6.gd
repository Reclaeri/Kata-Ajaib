extends Node
## Uji jalan Tahap 6 (butuh autoload, jadi dijalankan sebagai scene):
##   godot --headless --path . res://tools/Smoke6.tscn
## Membuka MissionGameplay untuk 3 kelas x 4 level x 5 misi, membangun setiap langkah, menguji
## tombol Petunjuk, lalu menyelesaikan langkah dengan jawaban benar bila mungkin.

const SCENE := "res://scenes/mission/MissionGameplay.tscn"
var built := 0
var solved := 0
var fails := 0

func _ready() -> void:
	await get_tree().process_frame
	SaveManager.reset_progress()
	for cls in range(1, 4):
		GameManager.select_class(cls)
		for lv in range(1, 5):
			for mi in range(1, 6):
				await _run(cls, lv, mi)
	_test_class_isolation()
	print("LANGKAH DIBANGUN: %d, DISELESAIKAN OTOMATIS: %d, GAGAL: %d" % [built, solved, fails])
	SaveManager.reset_progress()
	get_tree().quit(1 if fails > 0 else 0)

func _run(cls: int, lv: int, mi: int) -> void:
	GameManager.select_class(cls)
	GameManager.cur_level = lv
	GameManager.cur_mission = mi
	var g: Control = (load(SCENE) as PackedScene).instantiate()
	add_child(g)
	await get_tree().process_frame
	var n: int = g.steps.size()
	for i in n:
		await get_tree().process_frame
		built += 1
		if g.step == null:
			fails += 1
			print("GAGAL: step null K%d L%d M%d #%d" % [cls, lv, mi, i])
			break
		g._hint()                       # tombol Petunjuk tidak boleh error
		g.step.reveal()
		var ok := await _solve(g.step, g.steps[i])
		if ok:
			solved += 1
		g.step.queue_free()
		g.step = null
		g.index += 1
		if g.index < g.steps.size():
			g._start()
		await get_tree().process_frame
	g.queue_free()
	await get_tree().process_frame

func _solve(step: Control, data: Array) -> bool:
	match data[0]:
		"c", "f":
			if step.hint_node == null:
				fails += 1
				print("GAGAL: hint_node kosong (%s)" % data[1])
				return false
			(step.hint_node as Button).pressed.emit()
			return true
		"s":
			for w in String(data[2]).split("|"):
				for b in step._btns:
					if not b.disabled and b.text == w:
						b.pressed.emit()
						break
			return step.next == String(data[2]).split("|").size()
		"t":
			for _k in 6:
				if step.hint_node != null:
					(step.hint_node as Button).pressed.emit()
					break
				step._advance()
			return step.hint_node != null
		"d":
			for it in step.items:
				step.drop(it)   # dijatuhkan di posisi awal (di luar zona) -> harus menolak tanpa error
			return false
	return false

## Menyelesaikan misi di Kelas 2 tidak boleh mengubah progres Kelas 1 (dan sebaliknya).
func _test_class_isolation() -> void:
	SaveManager.reset_progress()
	GameManager.select_class(1)
	var k1_before := GameManager.class_missions_done(1)
	GameManager.select_class(2)
	GameManager.complete_mission(1, 1)
	GameManager.complete_mission(1, 2)
	var k2_done := GameManager.class_missions_done(2)
	var k1_after := GameManager.class_missions_done(1)
	var k3 := GameManager.class_missions_done(3)
	if k2_done != 2 or k1_after != k1_before or k3 != 0:
		fails += 1
		print("GAGAL: progres kelas tidak terpisah (k1 %d->%d, k2 %d, k3 %d)" % [k1_before, k1_after, k2_done, k3])
	else:
		print("OK progres terpisah: K1=%d, K2=%d, K3=%d" % [k1_after, k2_done, k3])
	# pindah kelas lalu kembali: progres kelas 2 tetap
	GameManager.select_class(3)
	GameManager.select_class(2)
	if GameManager.class_missions_done(2) != 2:
		fails += 1
		print("GAGAL: progres Kelas 2 hilang setelah pindah kelas")
	# bintang tidak diberikan dua kali untuk misi yang sama
	var st := GameManager.class_stars(2)
	GameManager.complete_mission(1, 1)
	if GameManager.class_stars(2) != st:
		fails += 1
		print("GAGAL: bintang diberikan berulang")
	else:
		print("OK bintang tidak berulang")
	SaveManager.reset_progress()
