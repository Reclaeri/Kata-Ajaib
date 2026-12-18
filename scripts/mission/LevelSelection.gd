extends Control
## Pilih misi dalam satu level. Satu level = 4 misi, masing-masing SATU jenis aktivitas:
## Balon Kata, Kereta Kata, Chat Ajaib, Senter Ajaib. Letak kartu diacak setiap masuk level.
## Misi ke-4 yang selesai memberi 2 bintang (total 5 bintang per level).

const CARD_W := 250.0
const CARD_H := 330.0
const ICONS := {
	"c": "res://assets/extra/mini/balon_merah.png",
	"s": "res://assets/extra/mini/lokomotif.png",
	"t": "res://assets/icons/icon_chat.svg",
	"f": "res://assets/extra/mini/ikon_senter.png",
}

var lv := 1

func _ready() -> void:
	lv = clampi(GameManager.cur_level, 1, 4)
	var L: Dictionary = GameData.LEVELS[lv - 1]
	UI.bg_node(self, L["bg"], 0.08)
	UI.ambient(self, 6)
	UI.back_button(self, "mission_map")
	UI.star_counter(self)
	UI.slide_in(UI.ribbon(self, L["name"], Color("ff9f1c"), 640, 14, 520, 78, 44), 0, -50)
	UI.panel(self, Color(1, 1, 1, 0.92), 500, 100, 280, 48, 24)
	UI.label(self, "Fokus: %s" % GameData.label_of(L["word"]), 500, 100, 280, 48, 26, Color("3b2a6b"))
	var done_n := GameManager.level_progress(lv)
	UI.panel(self, Color(0.29, 0.18, 0.5, 0.85), 340, 154, 600, 40, 20)
	UI.label(self, "Kelas %d  •  Level %d dari 4  •  %d/%d misi" % [GameManager.cur_class, lv, done_n, GameManager.MISSIONS_PER_LEVEL], 340, 154, 600, 40, 24, Color.WHITE)
	var order := _order()
	var next_pos := -1
	for pos in order.size():
		if not GameManager.is_done(lv, int(order[pos])):
			next_pos = pos
			break
	for pos in order.size():
		_card(int(order[pos]), pos, pos == next_pos)
	# bilah bintang tema: 5 bintang (4 misi, misi terakhir bernilai 2)
	var bar := UI.panel(self, Color(1, 1, 1, 0.92), 420, 646, 440, 56, 28, Color("ffc933"), 4)
	var got := GameManager.mission_stars(lv)
	for k in 5:
		var st := UI.icon(bar, Assets.icon("star"), 20 + k * 52, 6, 44, 44)
		if k >= got:
			st.modulate = Color(0.45, 0.45, 0.55, 0.45)
	UI.label(bar, "%d/5 bintang" % got, 282, 0, 150, 56, 24, Color("c77700"))
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(VoiceManager.play_level_intro.bind(lv))   # LEVEL1..LEVEL4, tidak diulang saat kembali dari misi
	if lv > 1:
		UI.button(self, "<", Color("8e6bff"), 16, 300, 70, 90, 46).pressed.connect(_switch.bind(-1))
	if lv < 4:
		UI.button(self, ">", Color("8e6bff"), 1194, 300, 70, 90, 46).pressed.connect(_switch.bind(1))

## Urutan tampil misi: diacak tiap masuk level; tetap sama saat kembali dari sebuah misi.
func _order() -> Array:
	var o: Array = GameManager.level_orders.get(lv, [])
	if not (GameManager.keep_level_order and o.size() == GameManager.MISSIONS_PER_LEVEL):
		o = range(1, GameManager.MISSIONS_PER_LEVEL + 1)
		o.shuffle()
		GameManager.level_orders[lv] = o
	GameManager.keep_level_order = false
	return o

func _card(m: int, pos: int, is_next: bool) -> void:
	var kind := MissionData.kind_of(m)
	var info: Dictionary = MissionData.MISSION_INFO[kind]
	var col := Color(str(info["color"]))
	var done := GameManager.is_done(lv, m)
	var x := 95.0 + pos * (CARD_W + 30.0)
	var y := 232.0 + (pos % 2) * 34.0
	if is_next:
		UI.halo(self, x, y, CARD_W, CARD_H, 36)
	var b := UI.button(self, "", col, x, y, CARD_W, CARD_H, 30)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col if st == "normal" else (col.lightened(0.08) if st == "hover" else col.darkened(0.1))
		sb.set_corner_radius_all(int(38 * UI.S))
		sb.border_color = Color.WHITE
		sb.set_border_width_all(int(6 * UI.S))
		sb.shadow_color = Color(0, 0, 0, 0.22)
		sb.shadow_size = int(8 * UI.S)
		sb.shadow_offset = Vector2(0, 5 * UI.S)
		b.add_theme_stylebox_override(st, sb)
	# kilau + lingkaran cahaya di belakang ikon
	UI.panel(b, Color(1, 1, 1, 0.22), 24, 12, CARD_W - 48, 20, 10).mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.panel(b, Color(1, 1, 1, 0.3), CARD_W / 2.0 - 78, 34, 156, 156, 78).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.icon(b, ICONS[kind], CARD_W / 2.0 - 64, 48, 128, 128)
	UI.float_idle(ic, 4.0, 0.5 + pos * 0.2)
	UI.label(b, str(info["name"]), 8, 196, CARD_W - 16, 50, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	UI.label(b, str(info["desc"]), 14, 244, CARD_W - 28, 34, 20, Color(1, 1, 1, 0.96))
	var pill := UI.panel(b, Color("3ec46d") if done else Color(1, 1, 1, 0.95), 40, 280, CARD_W - 80, 40, 20, Color.WHITE, 3)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.label(pill, "Selesai!" if done else "Main!", 0, 0, CARD_W - 80, 40, 26, Color.WHITE if done else col.darkened(0.2))
	if done:
		var badge := UI.panel(b, Color.WHITE, CARD_W - 74, 8, 64, 64, 32, Color("ffc933"), 4)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.icon(badge, Assets.icon("star"), 8, 8, 48, 48)
	b.pressed.connect(_play.bind(m))
	UI.slide_in(b, 0, 80, 0.1 + pos * 0.09)

func _switch(d: int) -> void:
	var target := lv + d
	if not GameManager.level_unlocked(target):
		AudioManager.sfx("wrong")
		AudioManager.speak("Level itu masih terkunci. Selesaikan level sebelumnya dulu, ya!")
		return
	GameManager.cur_level = target
	GameManager.keep_level_order = false
	SceneManager.go("level_selection")

func _play(m: int) -> void:
	GameManager.cur_level = lv
	GameManager.cur_mission = m
	SceneManager.go("mission_gameplay")
