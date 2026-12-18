extends Node
## Tangkapan layar tampilan misi (butuh GPU/GL, mis. xvfb-run): godot --path . res://tools/Shot6.tscn
const CASES := [[3,1,1,2],[3,2,1,2],[2,3,5,1],[3,1,4,2]]  # kelas, level, misi, indeks langkah
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	SaveManager.reset_progress()
	for c in CASES:
		GameManager.select_class(c[0])
		GameManager.cur_level = c[1]
		GameManager.cur_mission = c[2]
		var g: Control = (load("res://scenes/mission/MissionGameplay.tscn") as PackedScene).instantiate()
		add_child(g)
		await get_tree().process_frame
		for i in c[3]:
			g.step.queue_free(); g.step = null
			g.index += 1
			g._start()
			await get_tree().process_frame
		if g.steps[c[3]][0] == "t":
			var t := 3 if c[0] == 3 else 1
			for _k in t:
				g.step._advance()
				await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(1.2).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/shots/k%d_l%d_m%d_s%d.png" % c)
		g.queue_free()
		await get_tree().process_frame
	SaveManager.reset_progress()
	get_tree().quit()
