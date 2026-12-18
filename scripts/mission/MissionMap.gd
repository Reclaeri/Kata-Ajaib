extends Control
## Peta dunia: empat lokasi/level. Level terkunci sampai level sebelumnya selesai.

func _ready() -> void:
	UI.bg_node(self, "main_menu", 0.12)
	var lay := UI.draw_layer(self)
	lay.draw.connect(func() -> void:
		# jejak petualangan putus-putus antar level
		var pts := [Vector2(205, 370), Vector2(505, 410), Vector2(805, 370), Vector2(1105, 410)]
		for i in 3:
			for k in 13:
				var p: Vector2 = pts[i].lerp(pts[i + 1], k / 12.0)
				lay.draw_circle(p, 15.0, Color.WHITE)
				lay.draw_circle(p, 9.0, Color("ff8a4c")))
	UI.ambient(self, 6)
	UI.back_button(self, "main_menu")
	UI.star_counter(self)
	var title := UI.ribbon(self, "Peta Misi Utama", Color("3ec46d"), 640, 16, 520, 76, 40)
	UI.slide_in(title, 0, -50)
	for i in 4:
		_card(i)
	UI.panel(self, Color(1, 1, 1, 0.92), 420, 646, 440, 50, 25, Color("ffc933"), 4)
	UI.label(self, "Kelas %d  •  Misi selesai: %d/16" % [GameManager.cur_class, GameManager.missions_done()], 420, 646, 440, 50, 26, Color("4b2e83"))
	VoiceManager.reset_level_intro()   # masuk lagi ke level dari peta -> VO pembuka level boleh diputar
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(VoiceManager.narrate_once.bind("map_intro", ["G03" if GameManager.missions_done() == 0 else "G07"]))

func _card(i: int) -> void:
	var lv := i + 1
	var L: Dictionary = GameData.LEVELS[i]
	var unlocked := GameManager.level_unlocked(lv)
	var x := 70.0 + i * 300.0
	var y := 150.0 + (i % 2) * 40.0
	var current := unlocked and GameManager.level_progress(lv) < GameManager.MISSIONS_PER_LEVEL and (lv == 1 or GameManager.level_done(lv - 1))
	if current:
		UI.halo(self, x, y, 270, 440, 36)
	var tint: Color = [Color("ffd86b"), Color("ffb3c8"), Color("ffc59a"), Color("a9dcff")][i]
	var btn := UI.button(self, "", tint, x, y, 270, 440, 30)
	UI.slide_in(btn, 0, 80, 0.1 + i * 0.1)
	_thumb(btn, L["bg"], 12, 12, 246, 150)
	UI.label(btn, "Level %d" % lv, 10, 166, 250, 32, 24, Color("7a4a12"))
	UI.label(btn, L["name"], 10, 198, 250, 62, 32, Color("3b2a6b"))
	UI.label(btn, "Fokus: %s" % GameData.label_of(L["word"]), 10, 262, 250, 36, 24, Color("5b3b9a"))
	var done := GameManager.mission_stars(lv)
	for k in 5:
		var star := UI.icon(btn, Assets.icon("star"), 18 + k * 47, 302, 42, 42)
		if k >= done:
			star.modulate = Color(0.45, 0.45, 0.55, 0.45)
	if GameManager.badge_earned(lv):
		var bd := UI.icon(btn, Assets.badge_tier(L["badge_icon"], GameManager.cur_class), 99, 356, 72, 72)
		RewardFX.twinkle(btn, 168, 358, 26)
		UI.pulse(bd)
	if not unlocked:
		UI.panel(btn, Color(0.25, 0.2, 0.45, 0.35), 12, 12, 246, 150, 20)
		UI.padlock(btn, 135, 87)
	btn.pressed.connect(_open.bind(lv, unlocked, btn))

func _thumb(parent: Node, bg: String, x: float, y: float, w: float, h: float) -> void:
	var box := Control.new()
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(box, x, y, w, h)
	parent.add_child(box)
	var t := TextureRect.new()
	t.texture = Assets.load_tex(Assets.background(bg))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size = box.size
	box.add_child(t)

func _open(lv: int, unlocked: bool, btn: Button) -> void:
	if not unlocked:
		AudioManager.sfx("wrong")
		UI.shake(btn)
		AudioManager.speak("Selesaikan level sebelumnya dulu, ya!")
		return
	GameManager.cur_level = lv
	SceneManager.go("level_selection")
