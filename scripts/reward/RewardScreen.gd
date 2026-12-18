extends Control
## Reward penyelesaian cerita (tema): layar lencana, lalu lanjut ke level berikutnya / peta / ending.

const CHARS := ["bimo", "sinta", "riko", "dinda"]

var lv := 1
var last := false          # setelah ini menuju Ending (semua tema selesai, belum pernah melihat Ending)
var ch := "bimo"
var layer: Control
var avatar: TextureRect

func _ready() -> void:
	lv = clampi(GameManager.pending_reward if GameManager.pending_reward > 0 else GameManager.cur_level, 1, 4)
	last = GameManager.all_levels_done() and not GameManager.ending_seen()
	var prof: Dictionary = SaveManager.profile()
	if bool(prof["created"]) and CHARS.has(str(prof["character"])):
		ch = str(prof["character"])
	_background()
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_badge_stage()

# ---------- Latar + karakter pemain ----------
func _background() -> void:
	UI.panel(self, Color("ffb45e"), 0, 0, 1280, 720, 0)
	var rays := UI.draw_layer(self)
	rays.pivot_offset = Vector2(640, 300)
	rays.draw.connect(func() -> void:
		var c := Vector2(640, 300)
		for i in 16:
			var a := TAU * i / 16.0
			rays.draw_colored_polygon(PackedVector2Array([
				c, c + Vector2(cos(a - 0.09), sin(a - 0.09)) * 1100.0,
				c + Vector2(cos(a + 0.09), sin(a + 0.09)) * 1100.0]), Color(1, 0.96, 0.65, 0.26)))
	var spin := rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 24.0).from(0.0)
	UI.vignette(self, 0.16)
	UI.confetti(self, 16)
	RewardFX.fireworks(self, 0.3)
	# Karakter pemain merayakan di kiri; satu teman di kanan.
	avatar = UI.character(self, ch, 175, 710, 400)
	UI.pose(avatar, "menang")
	UI.bob(avatar)
	UI.jump_after(avatar, 0.4)
	var mates := CHARS.duplicate()
	mates.erase(ch)
	var mate := UI.character(self, mates[lv % mates.size()], 1105, 710, 380)
	UI.pose(mate, "senang")
	UI.bob(mate)
	UI.jump_after(mate, 0.7)

# ---------- Lencana ----------
## Lencana memakai bingkai sesuai kelas: Kelas 1 perunggu, Kelas 2 perak, Kelas 3 emas.
## Makin tinggi kelas, makin meriah (kembang api, hujan bintang, fanfare).
func _badge_stage() -> void:
	UI.clear(layer)
	var L: Dictionary = GameData.LEVELS[lv - 1]
	var cls := GameManager.cur_class
	var tc := Assets.tier_color(cls)
	var got_trophy: bool = bool(GameManager.last_reward.get("trophy", false))
	# lencana besar di atas, pita judul, lalu satu kartu berisi semua keterangan
	UI.spotlight(layer, 640, 150, 520, Assets.tier_soft(cls))
	RewardFX.present(layer, Assets.badge_tier(L["badge_icon"], cls), 640, 150, 250, 0.2)
	if got_trophy:
		RewardFX.present(layer, Assets.trophy_tier(cls), 850, 190, 130, 1.2).z_index = 1
	UI.ribbon(layer, "Tema Selesai!", tc, 640, 262, 480, 70, 44)
	var card := UI.panel(layer, Color(1, 1, 1, 0.95), 350, 318, 580, 322, 36, tc, 6)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.panel(card, Assets.tier_soft(cls), 150, 24, 280, 38, 19, tc, 4)
	UI.label(card, "Kelas %d  •  Tingkat %s" % [cls, Assets.tier_name(cls)], 150, 24, 280, 38, 22, tc.darkened(0.4))
	UI.label(card, L["name"], 20, 72, 540, 44, 30, Color("3b2a6b"), HORIZONTAL_ALIGNMENT_CENTER, true)
	var msg := "4/4 misi selesai! Kamu mendapat %s" % L["badge_name"]
	msg += " dan Piala Kata Ajaib!" if got_trophy else "!"
	UI.label(card, msg, 30, 118, 520, 58, 22, Color("5b2a00"))
	var tot := UI.panel(card, Color("fff0b0"), 110, 184, 360, 46, 23, Color("ffd24d"), 3)
	UI.icon(tot, Assets.icon("star"), 10, 0, 44, 44)
	UI.label(tot, "Tema ini: %d/5  •  Total: %d" % [GameManager.mission_stars(lv), GameManager.stars], 56, 0, 296, 46, 22, Color("c77700"))
	UI.button(card, "Lanjut", Color("ff6b00"), 40, 244, 270, 60, 30).pressed.connect(_next)
	UI.button(card, "Kembali ke Peta", Color("2f9bff"), 330, 244, 210, 60, 24).pressed.connect(_to_map)
	AudioManager.sfx("level_complete")
	if cls >= 2:
		RewardFX.fireworks(layer, 1.0)
		AudioManager.sfx("star")
	if cls >= 3:
		RewardFX.fireworks(layer, 2.0)
	if lv < 4:
		get_tree().create_timer(3.6).timeout.connect(func() -> void:
			if is_inside_tree():
				AudioManager.sfx("unlock"))   # tema berikutnya terbuka
	var tw := create_tween()
	tw.tween_interval(0.8)
	# R03 (semua misi level selesai), lalu nama lencana. Tanpa VO: kalimat lama.
	tw.tween_callback(VoiceManager.narrate.bind(["R03"], "Level selesai! Kamu mendapat %s!" % L["badge_name"], "Kamu mendapat %s!" % L["badge_name"]))

# ---------- Navigasi ----------
func _next() -> void:
	GameManager.pending_reward = 0
	if last:
		SceneManager.go("ending")
	else:
		GameManager.cur_level = mini(lv + 1, 4)
		SceneManager.go("level_selection")

func _to_map() -> void:
	GameManager.pending_reward = 0
	if last:
		SceneManager.go("ending")
	else:
		SceneManager.go("mission_map")
