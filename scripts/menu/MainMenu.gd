extends Control
## Menu utama: karakter pemain di depan, lima akses (Petualangan, Belajar Kata, Mini Game,
## Koleksi Hadiah, Pengaturan) dan tombol cepat untuk ganti Kelas / Karakterku.

const GREET := {
	"bimo": "Halo! Aku Bimo. Ayo belajar kata ajaib!",
	"sinta": "Hai! Aku Sinta. Ayo bermain!",
	"riko": "Halo, aku Riko. Ayo kita mulai!",
	"dinda": "Hai, aku Dinda. Aku suka kata sopan!",
}
const CHARS := ["bimo", "sinta", "riko", "dinda"]

func _ready() -> void:
	UI.bg_node(self, "main_menu")
	UI.ambient(self, 10)
	var prof: Dictionary = SaveManager.profile()
	var me := str(prof["character"])
	if not CHARS.has(me):
		me = "bimo"
	_build_crew(me)
	UI.panel(self, Color(1, 1, 1, 0.92), 60, 22, 420, 66, 33, Color("ffc933"), 4)
	UI.label(self, "Halo, %s!" % GameManager.player_name(), 70, 22, 400, 66, 34, Color("4b2e83"))
	UI.logo_image(self, 930, 48, 500)
	# Petualangan = akses utama (besar); lima tombol lain dalam kisi dua kolom. Gaya tombol: assets/ui/menu.
	var bx := 660.0
	var bw := 540.0
	UI.halo(self, bx, 262, bw, 104, 52)   # cincin berdenyut: ajakan menekan tombol utama
	var main_btn := UI.menu_button(self, "Petualangan", "petualangan", bx, 262, bw, 104, 48)
	main_btn.pressed.connect(SceneManager.go.bind("mission_map"))
	UI.float_idle(main_btn, 3.0, 1.0)
	UI.slide_in(main_btn, 380, 0, 0.2)
	var items := [
		["Belajar Kata", "belajar", "learning_menu", Color("ff9f1c")],
		["Mini Game", "minigame", "minigame_menu", Color("ff5c8d")],
		["Hadiah", "koleksi", "collection", Color("2f9bff")],
		["Kelas %d" % GameManager.cur_class, "kelas", "", Color("17b8a6")],
		["Karakterku", "karakter", "character_creator", Color("8e6bff")],
		["Pengaturan", "pengaturan", "settings", Color("7d8bb8")]
	]
	var cw := (bw - 24.0) / 3.0
	for i in items.size():
		var b := UI.tile_button(self, items[i][0], items[i][1], items[i][3], bx + (i % 3) * (cw + 12.0), 384 + (i / 3) * 128, cw, 118)
		if items[i][2] == "":
			b.pressed.connect(_open_classes)   # Kelas N -> halaman pilih kelas
		else:
			b.pressed.connect(SceneManager.go.bind(items[i][2]))
		UI.float_idle(b, 3.0, 1.2 + i * 0.15)
		UI.slide_in(b, 380, 0, 0.3 + i * 0.09)
	UI.panel(self, Color(1, 1, 1, 0.88), bx + 30, 644, bw - 60, 38, 19)
	UI.label(self, "Ketuk teman-temanmu untuk menyapa!", bx + 30, 644, bw - 60, 38, 21, Color("5b3b9a"))
	UI.star_counter(self)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(VoiceManager.narrate_once.bind("menu_welcome", ["G01"], "Selamat datang di Kata Ajaib!"))

## Karakter pemain di depan, tiga teman lain di belakang.
func _build_crew(me: String) -> void:
	var friends: Array = []
	for c in CHARS:
		if c != me:
			friends.append(c)
	var spots := [[100.0, 350.0], [500.0, 330.0], [600.0, 290.0]]
	for i in friends.size():
		var nm: String = friends[i]
		var c := UI.character(self, nm, spots[i][0], 706, spots[i][1])
		UI.bob(c)
		c.create_tween().tween_callback(_make_tappable.bind(c, nm, float(spots[i][0]), float(spots[i][1]), false)).set_delay(0.8)
		UI.slide_in(c, 0, 120, 0.05 + i * 0.1)
	UI.spotlight(self, 300, 470, 520, Color(1, 0.97, 0.8))
	var p := UI.character(self, me, 300, 712, 540)
	UI.bob(p)
	_idle_life(p)
	p.create_tween().tween_callback(_make_tappable.bind(p, me, 300.0, 540.0, true)).set_delay(0.8)
	UI.slide_in(p, 0, 120, 0.25)

## Karakter pemain sesekali tersenyum dan melompat kecil sendiri, supaya menu terasa hidup.
func _idle_life(p: Control) -> void:
	var tw := p.create_tween().set_loops()
	tw.tween_interval(randf_range(6.0, 9.0))
	tw.tween_callback(func() -> void:
		UI.pose_for(p, "senang", 1.2)
		UI.hop(p))

func _make_tappable(c: Control, nm: String, cx: float, h: float, is_me: bool) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(_on_char_input.bind(c, nm, cx, h, is_me))

func _on_char_input(ev: InputEvent, c: Control, nm: String, cx: float, h: float, is_me: bool) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.sfx("pop")
		UI.sparkle_burst(self, cx * UI.S, (706.0 - h - 20.0) * UI.S, 6)
		var text: String = GREET[nm]
		if is_me:
			text = "Halo, aku %s! Ayo bermain!" % GameManager.player_name()
			UI.hop(c)
		else:
			UI.jump(c)
		UI.say(self, text, clampf(cx, 190.0, 560.0), 706.0 - h - 125.0)
		AudioManager.speak(text)

func _open_classes() -> void:
	GameManager.class_select_from_menu = true
	SceneManager.go("class_selection")
