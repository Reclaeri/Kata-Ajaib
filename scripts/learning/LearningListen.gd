extends Control
## Fitur DENGARKAN: arti kata, contoh kalimat, putar audio, ulangi, lanjut.

const Hub := preload("res://scripts/learning/LearningDetail.gd")

var wid := ""
var w: Dictionary = {}
var _tok := 0
const PAUSE := 0.5   # jeda antar bagian suara (detik)

func _ready() -> void:
	wid = GameManager.cur_word
	w = GameData.WORDS[wid]
	Hub.mark(wid, "listen")
	UI.bg_node(self, w["story"]["bg"], 0.35)
	UI.back_button(self, "learning_detail")
	UI.star_counter(self)
	var c := UI.character(self, w["coba"]["char"], 220, 710, 560)
	UI.bob(c)
	UI.pose(c, "bicara")
	UI.effect(self, "kilau", 330, 150, 90)
	UI.panel(self, Color(1, 1, 1, 0.94), 420, 110, 780, 430, 40, Color("8eb8ff"), 6)
	var sp := UI.button(self, "", Color("3d8bff"), 450, 130, 84, 84, 20)
	UI.icon(sp, Assets.icon("speaker"), 12, 12, 60, 60)
	sp.pressed.connect(_play)
	UI.panel(self, Color("efe9ff"), 550, 135, 600, 76, 26)
	UI.label(self, w["label"], 570, 135, 560, 76, 46, Color("3b2a6b"), HORIZONTAL_ALIGNMENT_LEFT)
	UI.label(self, w["arti"], 460, 230, 700, 130, 32, Color("3b2a6b"))
	UI.panel(self, Color("ffe9a8"), 470, 375, 680, 140, 28, Color("ffc933"), 4)
	UI.label(self, "Contoh kalimat:", 480, 380, 660, 44, 28, Color("7a4a12"))
	UI.label(self, "\"%s\"" % w["contoh"], 480, 425, 660, 80, 38, Color("3b2a6b"))
	UI.button(self, "Ulangi", Color("2f9bff"), 520, 570, 280, 74, 32).pressed.connect(_play)
	UI.button(self, "Lanjut", Color("ff9f1c"), 830, 570, 280, 74, 32).pressed.connect(SceneManager.go.bind("learning_practice"))
	# L02 + L03 lebih dulu (jeda 0,5 detik antar-klip), lalu kata, arti, dan contoh kalimat bergantian.
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(VoiceManager.play_sequence.bind(["L02", "L03"], _play.bind(true)))

## Urutan suara: kata -> jeda -> arti -> jeda -> contoh kalimat. Setiap bagian selesai dulu baru
## jeda PAUSE detik, lalu bagian berikutnya. lead=true: beri jeda dulu (dipanggil setelah L02/L03).
## Menekan Ulangi/speaker saat suara masih jalan memulai ulang dari awal (token lama dibatalkan).
func _play(lead: bool = false) -> void:
	_tok += 1
	var tok := _tok
	AudioManager.stop_voice()
	if lead:
		await get_tree().create_timer(PAUSE).timeout
		if tok != _tok or not is_inside_tree():
			return
	var parts := [
		{"text": String(w["label"]), "id": "SAY_" + wid.to_upper()},
		{"text": String(w["arti"]), "id": ""},
		{"text": "Contoh kalimat: %s" % w["contoh"], "id": ""},
	]
	for i in parts.size():
		if tok != _tok or not is_inside_tree():
			return
		var pt: Dictionary = parts[i]
		if String(pt["id"]) != "" and VoiceManager.has_voice(String(pt["id"])):
			VoiceManager.play_voice(String(pt["id"]), true)
		else:
			AudioManager.speak(String(pt["text"]))
		if not await _wait_quiet(tok):
			return
		if i < parts.size() - 1:
			await get_tree().create_timer(PAUSE).timeout

## Menunggu narator benar-benar diam. false bila dibatalkan (token berganti / scene keluar).
func _wait_quiet(tok: int) -> bool:
	await get_tree().create_timer(0.3).timeout   # TTS sistem butuh sesaat untuk mulai bicara
	var calm := 0.0
	while is_inside_tree() and tok == _tok:
		if AudioManager.narrator_busy():
			calm = 0.0
		else:
			calm += 0.05
			if calm >= 0.15:
				return true
		await get_tree().create_timer(0.05).timeout
	return false
