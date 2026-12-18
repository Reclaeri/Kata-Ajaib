extends Control
## Character Creator (versi sederhana): pilih SATU dari 4 karakter asli (tanpa input nama).
## Karakter terpilih menjadi tokoh utama di semua misi petualangan (lihat MissionData.story).
## Tidak ada aksesori, inventori, atau penggantian pakaian: karakter tampil dengan desain aslinya.
## Koordinat memakai kanvas desain 1280x720 (UI.S memperbesar otomatis ke 1920x1080).

const CHARS := ["bimo", "sinta", "riko", "dinda"]
const NAMES := {"bimo": "Bimo", "sinta": "Sinta", "riko": "Riko", "dinda": "Dinda"}
# Warna pastel tiap karakter: latar kartu + preview (TINT) dan garis/tulisan saat terpilih (EDGE).
const TINT := {"bimo": Color("d6eaff"), "sinta": Color("ffdcec"), "riko": Color("daf5d5"), "dinda": Color("ffecc2")}
const EDGE := {"bimo": Color("4f9bff"), "sinta": Color("ff5f9e"), "riko": Color("36b862"), "dinda": Color("ff9f1c")}
const IDLE_EDGE := Color("c9b8f5")

# Tata letak (piksel kanvas desain).
const PREVIEW_RECT := Rect2(40, 104, 400, 590)
const PREVIEW_CX := 240.0
const PREVIEW_BOTTOM := 630.0
const PREVIEW_H := 410.0
const CARD_X := 480.0
const CARD_Y := 150.0
const CARD_W := 175.0
const CARD_H := 226.0
const CARD_GAP := 20.0
const HINT_Y := 440.0

var ch := "bimo"
var editing := false     # true bila dibuka lagi dari Menu Utama / Koleksi (profil sudah ada)
var _done := false

var preview_holder: Control
var preview_style: StyleBoxFlat
var avatar: TextureRect
var char_lbl: Label
var done_btn: Button
var ready_halo: Panel
var plate: Panel
var plate_lbl: Label
var plate_style: StyleBoxFlat
var intro_nodes: Array = []   # elemen preview yang meluncur masuk bersama
var name_nodes: Array = []    # judul + petunjuk yang meluncur masuk
var cards := {}          # id karakter -> {node, style, star, tw}

func _ready() -> void:
	var prof: Dictionary = SaveManager.profile()
	editing = bool(prof["created"])
	if SaveManager.CHARACTERS.has(str(prof["character"])):
		ch = str(prof["character"])
	UI.bg_node(self, "kelas", 0.28)
	UI.ambient(self, 3)
	if editing:
		UI.back_button(self, "main_menu")
	UI.ribbon(self, "Buat Karakterku", Color("ff6fa5"), 640, 14, 560, 72, 40)
	_build_preview()
	_build_cards()
	_build_hint()
	ready_halo = UI.halo(self, 700, 586, 340, 96, 48)   # cincin berdenyut: "sudah siap, tekan Selesai!"
	done_btn = UI.button(self, "Selesai", Color("3ec46d"), 700, 586, 340, 96, 44)
	done_btn.pressed.connect(_confirm)
	_show_character(false)
	_refresh_cards(false)
	_update_plate()
	_play_intro()
	AudioManager.sfx("whoosh")

# ---------- Pembangunan tampilan ----------
func _build_preview() -> void:
	var r := PREVIEW_RECT
	var p := UI.panel(self, Color(1, 1, 1, 0.85), r.position.x, r.position.y, r.size.x, r.size.y, 44, Color("ffc933"), 5)
	preview_style = p.get_theme_stylebox("panel") as StyleBoxFlat
	# Sorotan lembut di belakang karakter (berdenyut pelan) supaya karakter jadi pusat perhatian.
	var spot := UI.spotlight(self, 240, 400, 340)
	char_lbl = UI.label(self, "", r.position.x, r.position.y + 8, r.size.x, 60, 42, EDGE[ch])
	preview_holder = Control.new()
	preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_holder)
	# Papan nama: menampilkan nama yang sedang diketik, langsung di bawah karakter.
	plate = UI.panel(self, Color.WHITE, 90, 638, 300, 46, 23, EDGE[ch], 4)
	plate_style = plate.get_theme_stylebox("panel") as StyleBoxFlat
	plate_lbl = UI.label(plate, "", 0, 0, 300, 46, 28, Color("4b2e83"))
	intro_nodes = [p, spot, char_lbl, preview_holder, plate]

func _build_cards() -> void:
	name_nodes.append(UI.label(self, "Pilih karakter petualanganmu", CARD_X, 104, 760, 38, 28, Color("4b2e83")))
	for i in CHARS.size():
		var nm: String = CHARS[i]
		var x := CARD_X + i * (CARD_W + CARD_GAP)
		var card := Control.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(card, x, CARD_Y, CARD_W, CARD_H)
		card.pivot_offset = card.size / 2.0
		add_child(card)
		var bg := UI.panel(card, TINT[nm], 0, 0, CARD_W, CARD_H, 26, IDLE_EDGE, 4)
		# Ilustrasi asli karakter, utuh (tidak dipotong dan tidak diubah).
		var tex := Assets.load_tex(Assets.character(nm))
		if tex != null:
			var tr := UI.icon(card, Assets.character(nm), 10, 10, CARD_W - 20, CARD_H - 64)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		UI.label(card, NAMES[nm], 0, CARD_H - 52, CARD_W, 44, 30, Color("4b2e83"))
		var star := UI.icon(card, Assets.icon("star"), CARD_W - 46, -10, 48, 48)
		star.visible = false
		var hit := UI.button(card, "", Color.WHITE, 0, 0, CARD_W, CARD_H)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		hit.pressed.connect(_on_pick.bind(nm))
		hit.mouse_entered.connect(_hover_card.bind(nm, true))
		hit.mouse_exited.connect(_hover_card.bind(nm, false))
		cards[nm] = {"node": card, "style": bg.get_theme_stylebox("panel"), "star": star, "tw": null}

func _build_hint() -> void:
	# Penjelasan singkat: karakter ini akan menjadi tokoh utama di setiap misi.
	var box := UI.panel(self, Color(1, 1, 1, 0.9), CARD_X, HINT_Y, 760, 110, 30, IDLE_EDGE, 4)
	var lbl := UI.label(box, "Karakter yang kamu pilih akan menjadi tokoh utama di semua misi petualangan!", 20, 0, 720, 110, 28, Color("4b2e83"))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_nodes.append(box)

func _wipe(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

# ---------- Penyegaran ----------
func _show_character(animate: bool) -> void:
	_wipe(preview_holder)
	avatar = UI.character(preview_holder, ch, PREVIEW_CX, PREVIEW_BOTTOM, PREVIEW_H)
	UI.bob(avatar)
	char_lbl.text = NAMES[ch]
	char_lbl.add_theme_color_override("font_color", EDGE[ch])
	if animate:
		# Muncul dari bawah sambil memudar masuk (tidak memakai scale karena dipakai UI.bob).
		var y := avatar.position.y
		avatar.position.y = y + 40.0 * UI.S
		avatar.modulate.a = 0.0
		var tw := avatar.create_tween()
		tw.tween_property(avatar, "position:y", y, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(avatar, "modulate:a", 1.0, 0.18)
	var ptw := create_tween()
	ptw.tween_property(preview_style, "bg_color", TINT[ch].lightened(0.35), 0.25)
	ptw.parallel().tween_property(preview_style, "border_color", EDGE[ch].lightened(0.15), 0.25)

func _refresh_cards(animate_scale: bool = true) -> void:
	for nm in cards:
		var on: bool = nm == ch
		var c: Dictionary = cards[nm]
		var sb: StyleBoxFlat = c["style"]
		sb.border_color = EDGE[nm] if on else IDLE_EDGE
		sb.set_border_width_all(int((8 if on else 4) * UI.S))
		sb.bg_color = TINT[nm].lightened(0.25) if on else TINT[nm]
		(c["star"] as Control).visible = on
		if animate_scale:
			_scale_card(nm, 1.07 if on else 1.0)

func _scale_card(nm: String, target: float) -> void:
	var c: Dictionary = cards[nm]
	var node: Control = c["node"]
	if c["tw"] != null and (c["tw"] as Tween).is_valid():
		(c["tw"] as Tween).kill()
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(target, target), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c["tw"] = tw

func _hover_card(nm: String, inside: bool) -> void:
	if nm == ch:
		return
	_scale_card(nm, 1.04 if inside else 1.0)

## Papan nama di bawah karakter menampilkan nama karakter terpilih.
func _update_plate() -> void:
	plate_lbl.text = NAMES[ch]
	plate_lbl.add_theme_color_override("font_color", Color("4b2e83"))
	plate_style.border_color = EDGE[ch]

## Animasi masuk: preview dari kiri, kartu memantul satu per satu, judul dan petunjuk dari kanan, tombol dari bawah.
func _play_intro() -> void:
	for n in intro_nodes:
		UI.slide_in(n, -80, 0, 0.0)
	var i := 0
	for nm in CHARS:
		UI.pop_in(cards[nm]["node"], 0.2 + i * 0.09)
		i += 1
	i = 0
	for n in name_nodes:
		UI.slide_in(n, 90, 0, 0.45 + i * 0.07)
		i += 1
	UI.slide_in(done_btn, 0, 70, 0.75)
	# Setelah kartu selesai muncul, kartu terpilih membesar (menghindari bentrok dengan animasi muncul).
	get_tree().create_timer(0.95).timeout.connect(func() -> void:
		if is_inside_tree():
			_scale_card(ch, 1.07))

# ---------- Interaksi ----------
func _on_pick(nm: String) -> void:
	if _done:
		return
	if nm == ch:
		_hop(avatar)
		return
	ch = nm
	_show_character(true)
	_refresh_cards()
	_update_plate()
	UI.sparkle_burst(self, PREVIEW_CX * UI.S, 330.0 * UI.S, 8)
	AudioManager.sfx("pop")

func _hop(n: Control) -> void:
	var y := n.position.y
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", y - 30.0 * UI.S, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _confirm() -> void:
	if _done:
		return
	# Nama pemain = nama karakter yang dipilih (tidak ada input nama).
	if not SaveManager.set_player_profile(NAMES[ch], ch):
		AudioManager.sfx("wrong")
		return
	_done = true
	done_btn.disabled = true
	ready_halo.visible = false
	AudioManager.sfx("unlock")
	UI.confetti(self, 40)
	UI.jump(avatar)
	UI.say(self, "Halo, aku %s! Ayo mulai petualangan!" % NAMES[ch], PREVIEW_CX, 110, 340)
	var tw := create_tween()
	tw.tween_interval(1.5)
	# Pertama kali -> pilih kelas. Bila hanya mengubah karakter dari menu -> kembali ke Menu Utama.
	tw.tween_callback(SceneManager.go.bind("main_menu" if editing else "class_selection"))
