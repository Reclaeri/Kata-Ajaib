extends Control
## Fitur LIHAT: video MP4/OGV lokal bila ada (assets/video/<id>.mp4 / .ogv),
## jika tidak ada, animasi cerita 3 adegan dari ilustrasi + Tween.

const Hub := preload("res://scripts/learning/LearningDetail.gd")

var wid := ""
var w: Dictionary = {}
var _beat_label: Label
var _play_btn: Button
var _chars: Array = []
var _obj: Control
var _running := false

func _ready() -> void:
	wid = GameManager.cur_word
	w = GameData.WORDS[wid]
	Hub.mark(wid, "video")
	var st: Dictionary = w["story"]
	UI.bg_node(self, st["bg"], 0.35)
	UI.back_button(self, "learning_detail")
	UI.star_counter(self)
	UI.ribbon(self, "Lihat: %s" % w["label"], Color(w["color"]), 640, 16, 480, 72, 38)
	var video := _find_video()
	if video != "":
		UI.panel(self, Color.WHITE, 245, 100, 790, 450, 34, Color("8eb8ff"), 8)
		var vp := VideoStreamPlayer.new()
		vp.stream = load(video)
		vp.expand = true
		vp.bus = "Voice"
		UI.place(vp, 261, 116, 758, 426)
		add_child(vp)
		vp.finished.connect(func() -> void:
			AudioManager.pause_music(false)
			_play_btn.show())
		tree_exiting.connect(func() -> void: AudioManager.pause_music(false))
		_play_btn = _play_button()
		_play_btn.pressed.connect(func() -> void:
			AudioManager.stop_voice()
			AudioManager.pause_music(true)
			vp.play()
			_play_btn.hide())
	else:
		var nodes := UI.situation_card(self, st["bg"], st["chars"], st["obj"], 130, 100, 1020, 440)
		_obj = nodes[nodes.size() - 1]
		for i in range(nodes.size() - 1):
			_chars.append(nodes[i])
		_reset_scene()
		_play_btn = _play_button()
		_play_btn.pressed.connect(_run_story)
	UI.panel(self, Color.WHITE, 220, 556, 780, 100, 30, Color("8eb8ff"), 5)
	var first_beat := 1 if video != "" else 0
	_beat_label = UI.label(self, w["story"]["beats"][first_beat], 236, 556, 748, 100, 30, Color("2b59c3"))
	UI.round_button(self, "lanjut", 1030, 556, 100).pressed.connect(SceneManager.go.bind("learning_listen"))
	# G09: ajak anak memperhatikan sebelum menonton. Tidak mengganggu bila pemain langsung menekan Play.
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(VoiceManager.narrate.bind(["G09"]))

func _find_video() -> String:
	for ext in ["mp4", "ogv", "webm"]:
		var p := "res://assets/video/%s.%s" % [wid, ext]
		if ResourceLoader.exists(p):
			return p
	return ""

func _play_button() -> Button:
	var b := UI.button(self, "", Color(1, 1, 1, 0), 580, 250, 120, 120, 10)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	UI.icon(b, "res://assets/ui/buttons/play.png", 0, 0, 120, 120)
	return b

func _reset_scene() -> void:
	if _chars.size() > 1:
		_chars[0].modulate.a = 1.0
		_chars[1].modulate.a = 1.0
	if _obj != null:
		_obj.scale = Vector2(1, 1)

func _run_story() -> void:
	if _running:
		return
	_running = true
	_play_btn.hide()
	var beats: Array = w["story"]["beats"]
	for i in beats.size():
		_beat_label.text = beats[i]
		AudioManager.speak(beats[i])
		match i:
			0:
				if _obj != null:
					var tw := _obj.create_tween()
					tw.tween_property(_obj, "scale", Vector2(1.3, 1.3), 0.3).set_trans(Tween.TRANS_BACK)
			1:
				if _chars.size() > 0:
					UI.sad(_chars[0])
			2:
				for c in _chars:
					UI.jump(c)
				if _obj != null:
					_obj.scale = Vector2(1, 1)
		await get_tree().create_timer(3.6).timeout
		if not is_inside_tree():
			return
	_running = false
	_play_btn.show()
	VoiceManager.narrate(["L04"])   # "Yuk, coba ucapkan bersama!" setelah cerita selesai
