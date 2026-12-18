extends Control
## Pemilihan Kelas 1/2/3. Tiap kelas punya progres sendiri; karakter tetap sama.
## Latar = desain jadi (pilih_kelas_bg.png); nama, karakter, misi, dan bintang diisi lewat kode.

const PX := 1280.0 / 2132.0   # koordinat gambar desain -> koordinat game
const CARD_X := [630.0, 1015.0, 1404.0]
const CARD_W := [355.0, 358.0, 355.0]
const TEXT_COLORS := ["0d3c9e", "7a1f66", "14508c"]
const MISSIONS_PER_CLASS := 16

func _ready() -> void:
	UI.icon(self, "res://assets/extra/ui/pilih_kelas_bg.png", 0, 0, 1280, 720)
	_build_player()
	for i in 3:
		_build_slot(i + 1)
	if GameManager.class_select_from_menu:
		UI.back_button(self, "main_menu")
	AudioManager.sfx("whoosh")

func _build_player() -> void:
	var ch := str(SaveManager.profile()["character"])
	if ch == "":
		ch = "bimo"
	var av := UI.character(self, ch, 270 * PX, 1100 * PX, 690 * PX)
	UI.bob(av)
	UI.jump_after(av, 0.7)
	UI.label(self, GameManager.player_name(), 212 * PX, 274 * PX, 200 * PX, 62 * PX, 30, Color("12358f"))

func _build_slot(c: int) -> void:
	var x: float = CARD_X[c - 1] * PX
	var y := 493.0 * PX
	var w: float = CARD_W[c - 1] * PX
	var h := 389.0 * PX
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.pivot_offset = Vector2(x + w / 2.0, y + h / 2.0) * UI.S
	add_child(box)
	UI.icon(box, "res://assets/extra/ui/kartu_kelas_%d.png" % c, x, y, w, h)
	if c == GameManager.cur_class:   # bingkai berdenyut pada kelas yang sedang dipilih
		UI.pulse_soft(UI.panel(box, Color(1, 1, 1, 0.0), x - 4, y - 4, w + 8, h + 8, 32, Color("ffb100"), 6))
	var col := Color(TEXT_COLORS[c - 1])
	UI.label(box, "%d/%d misi" % [GameManager.class_missions_done(c), MISSIONS_PER_CLASS],
		x + 110 * PX, y + 248 * PX, 190 * PX, 44 * PX, 22, col)
	UI.label(box, "× %d" % GameManager.class_stars(c), x + 172 * PX, y + 311 * PX, 100 * PX, 44 * PX, 23, Color("a8500f"))
	var b := UI.button(self, "", Color.WHITE, x, y, w, h)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(_choose.bind(c))
	b.mouse_entered.connect(_lift.bind(box, true))
	b.mouse_exited.connect(_lift.bind(box, false))
	b.button_down.connect(_lift.bind(box, true))
	b.button_up.connect(_lift.bind(box, false))

func _lift(box: Control, up: bool) -> void:
	if box.has_meta("lift_tw"):
		var old: Tween = box.get_meta("lift_tw")
		if old.is_valid():
			old.kill()
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE * (1.05 if up else 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	box.set_meta("lift_tw", tw)

func _choose(c: int) -> void:
	GameManager.select_class(c)   # menyimpan pilihan: lain kali langsung ke menu utama
	GameManager.class_select_from_menu = false
	SceneManager.go("main_menu")
