extends Control
## Ending: halaman 1 perayaan, halaman 2 pesan penutup.

var layer: Control

func _ready() -> void:
	_pose_all.call_deferred()
	GameManager.mark_ending_seen()
	UI.bg_node(self, "main_menu")
	UI.ambient(self, 10)
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_page1()

func _page1() -> void:
	UI.clear(layer)
	var glow := UI.draw_layer(layer)
	glow.draw.connect(func() -> void:
		glow.draw_circle(Vector2(640, 220), 300, Color(1, 0.95, 0.6, 0.35))
		glow.draw_circle(Vector2(640, 220), 210, Color(1, 0.95, 0.6, 0.45)))
	UI.confetti(layer, 50)
	var t := UI.icon(layer, Assets.trophy_tier(GameManager.cur_class), 500, 20, 280, 280)
	UI.pulse(t)
	var xs := [170, 340, 940, 1110]
	var names := ["bimo", "sinta", "riko", "dinda"]
	for i in 4:
		var c := UI.character(layer, names[i], xs[i], 710, 430)
		UI.bob(c)
		UI.jump_after(c, 0.3 + i * 0.25)
	UI.ribbon(layer, "Selamat!", Color("ff8a00"), 640, 300, 420, 80, 48)
	UI.panel(layer, Color(1, 1, 1, 0.94), 440, 390, 400, 90, 28, Color("ffc933"), 4)
	UI.label(layer, "Kelas %d selesai! Kamu adalah\nPahlawan Kesopanan!" % GameManager.cur_class, 440, 390, 400, 90, 28, Color("3b2a6b"))
	var tot := UI.panel(layer, Color(1, 1, 1, 0.92), 540, 490, 200, 52, 26, Color("ffc933"), 4)
	UI.icon(tot, Assets.icon("star"), 10, 2, 48, 48)
	UI.label(tot, "x %d" % GameManager.stars, 60, 0, 130, 52, 30, Color("c77700"))
	for i in 4:
		UI.icon(layer, Assets.badge(GameData.LEVELS[i]["badge_icon"]), 470 + i * 85, 545, 80, 80)
	UI.button(layer, "Lanjut", Color("ff9f1c"), 490, 628, 300, 76, 38).pressed.connect(_page2)
	AudioManager.sfx("level_complete")
	VoiceManager.narrate(["G08"], "Selamat! Kamu adalah Pahlawan Kesopanan!", "Kamu adalah Pahlawan Kesopanan!")

func _page2() -> void:
	UI.clear(layer)
	UI.confetti(layer, 20)
	var bimo := UI.character(layer, "bimo", 1020, 720, 600)
	UI.bob(bimo)
	var sinta := UI.character(layer, "sinta", 1160, 720, 380)
	UI.bob(sinta)
	UI.panel(layer, Color(1, 1, 1, 0.95), 80, 90, 760, 540, 44, Color("ffc933"), 6)
	UI.label(layer, "Terima kasih sudah belajar bersama Kata Ajaib!", 110, 110, 700, 100, 36, Color("3b2a6b"))
	UI.label(layer, "Mari selalu menggunakan kata Tolong, Terima Kasih, Maaf, dan Permisi dalam kehidupan sehari-hari.", 110, 215, 700, 150, 28, Color("5b3b9a"))
	UI.label(layer, "Jadilah anak yang baik, ramah, dan sopan!", 110, 370, 700, 80, 32, Color("e8590c"))
	UI.button(layer, "Main Lagi", Color("3ec46d"), 130, 490, 300, 80, 34).pressed.connect(SceneManager.go.bind("mission_map"))
	UI.button(layer, "Kembali ke Menu Utama", Color("2f9bff"), 460, 490, 340, 80, 28).pressed.connect(SceneManager.go.bind("main_menu"))
	# R04 = penutup permainan. Tanpa VO: seluruh pesan penutup dibacakan seperti semula.
	VoiceManager.narrate(["R04"], "Terima kasih sudah belajar bersama Kata Ajaib! Mari selalu menggunakan kata Tolong, Terima Kasih, Maaf, dan Permisi dalam kehidupan sehari-hari. Jadilah anak yang baik, ramah, dan sopan!")

func _pose_all() -> void:
	UI.effect(self, "kembang_api", 60, 60, 220)
	UI.effect(self, "kembang_api", 1000, 60, 220)
	for c in find_children("*", "TextureRect", true, false):
		UI.pose(c, "menang")
