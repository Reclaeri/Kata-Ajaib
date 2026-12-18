extends Control
## Hub kata: tiga langkah belajar berurutan (Lihat > Dengarkan > Coba).
## Langkah yang sudah dikunjungi diberi lencana bintang, langkah berikutnya diberi cincin cahaya.

const STEPS := [
	{"key": "video", "title": "Lihat", "sub": "Tonton ceritanya", "color": "3d8bff", "scene": "learning_video", "icon": "play"},
	{"key": "listen", "title": "Dengarkan", "sub": "Dengar dan ucapkan", "color": "ff9f1c", "scene": "learning_listen", "icon": "speaker"},
	{"key": "practice", "title": "Coba", "sub": "Jawab pertanyaan", "color": "3ec46d", "scene": "learning_practice", "icon": "star"},
]
const CARD_W := 300.0
const CARD_H := 290.0

## Langkah yang sudah dibuka pada sesi ini (kunci "kata:langkah"). Coba dihitung dari kemajuan tersimpan.
static var _seen := {}

static func mark(word: String, key: String) -> void:
	_seen[word + ":" + key] = true

static func done(word: String, key: String) -> bool:
	if key == "practice":
		return GameManager.learned(word)
	return _seen.has(word + ":" + key)

## Indeks langkah pertama yang belum selesai (3 bila semuanya selesai).
static func next_step(word: String) -> int:
	for i in STEPS.size():
		if not done(word, STEPS[i]["key"]):
			return i
	return STEPS.size()

func _ready() -> void:
	var id := GameManager.cur_word
	var w: Dictionary = GameData.WORDS[id]
	var col := Color(w["color"])
	UI.bg_node(self, w["story"]["bg"], 0.3)
	UI.ambient(self, 6)
	UI.back_button(self, "learning_menu")
	UI.star_counter(self)
	UI.ribbon(self, "Belajar Kata", col, 640, 16, 400, 72, 42)
	# kartu kata: ikon, kata, arti
	var card := UI.panel(self, Color(1, 1, 1, 0.95), 300, 104, 680, 150, 40, col, 6)
	UI.icon(card, Assets.word_icon(id), 18, 8, 140, 134)
	UI.label(card, w["label"], 170, 10, 490, 76, 54, col.darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT, true)
	UI.label(card, w["arti"], 170, 84, 490, 60, 24, Color("3b2a6b"), HORIZONTAL_ALIGNMENT_LEFT)
	UI.pop_in(card)
	UI.bob(UI.character(self, w["coba"]["char"], 150, 262, 190))
	UI.effect(self, "hati", 1040, 112, 120)
	# tiga langkah dengan penghubung bertitik
	var nxt := next_step(id)
	for i in STEPS.size():
		var st: Dictionary = STEPS[i]
		var x := 110.0 + i * 370.0
		var b := UI.button(self, "", Color(st["color"]), x, 290, CARD_W, CARD_H, 30)
		UI.panel(b, Color(1, 1, 1, 0.9), 16, 16, 56, 56, 28)
		UI.label(b, str(i + 1), 16, 16, 56, 56, 36, Color(st["color"]).darkened(0.25), HORIZONTAL_ALIGNMENT_CENTER, true)
		UI.icon(b, Assets.icon(st["icon"]), 75, 44, 150, 140)
		UI.label(b, st["title"], 10, 190, CARD_W - 20, 56, 42, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		UI.label(b, st["sub"], 10, 240, CARD_W - 20, 36, 22, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
		if done(id, st["key"]):
			var badge := UI.panel(b, Color(1, 1, 1, 0.96), CARD_W - 76, 12, 62, 62, 31, Color("ffc933"), 4)
			UI.pulse(UI.icon(badge, Assets.icon("star"), 6, 6, 50, 50))
		elif i == nxt:
			_guide_ring(b)
		b.pressed.connect(_go.bind(st["scene"]))
		UI.pop_in(b, 0.12 + i * 0.1)
		if i < STEPS.size() - 1:
			for k in 3:
				UI.panel(self, Color(1, 1, 1, 0.95), x + CARD_W + 14 + k * 18, 430, 11, 11, 6, Color(col.darkened(0.2)), 2)
	# petunjuk langkah di bawah
	var msg := "Mulai dari langkah 1: Lihat, ya!"
	if nxt >= STEPS.size():
		msg = "Hebat! Semua langkah sudah kamu coba."
	elif nxt > 0:
		msg = "Lanjut ke langkah %d: %s" % [nxt + 1, STEPS[nxt]["title"]]
	UI.panel(self, Color(1, 1, 1, 0.94), 340, 624, 600, 60, 30, Color("c9b6f5"), 4)
	UI.label(self, msg, 340, 624, 600, 60, 29, Color("3b2a6b"))
	# L01 (pembuka belajar kata) + penjelasan kata. Bila VO belum ada: ucapkan nama kata seperti semula.
	VoiceManager.narrate_once("learn_hub_" + id, ["L01", VoiceManager.word_voice_id(id)], w["label"], "", id)

func _go(scene: String) -> void:
	SceneManager.go(scene)

## Cincin putih berdenyut di tepi kartu langkah berikutnya.
func _guide_ring(card: Button) -> void:
	var ring := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(1, 1, 1, 0.0)
	rs.set_corner_radius_all(int(36 * UI.S))
	rs.border_color = Color(1, 1, 1, 0.95)
	rs.set_border_width_all(int(6 * UI.S))
	ring.add_theme_stylebox_override("panel", rs)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(ring, -8, -8, CARD_W + 16.0, CARD_H + 16.0)
	ring.pivot_offset = ring.size / 2.0
	card.add_child(ring)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "scale", Vector2(1.035, 1.035), 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 0.35, 0.7)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 1.0, 0.7)
