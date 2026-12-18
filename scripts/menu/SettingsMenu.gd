extends Control

func _ready() -> void:
	UI.bg_node(self, "sekolah", 0.3)
	UI.ambient(self, 5)
	UI.back_button(self, "main_menu")
	UI.panel(self, Color("fff1cf"), 290, 90, 700, 592, 40, Color("c98a4b"), 8)
	UI.ribbon(self, "Pengaturan", Color("8d5524"), 640, 56, 420, 90, 46)
	var d: Dictionary = SaveManager.data
	UI.bob(UI.character(self, "dinda", 150, 700, 430))
	# Tiga baris dengan kolom yang sama: ikon | judul | slider | tombol.
	_group(168, "res://assets/ui/buttons/musik.png", "Musik", "music",
		bool(d["music_on"]), AudioManager.set_music_enabled, float(d["music_volume"]), AudioManager.set_music_volume)
	_group(278, "res://assets/ui/buttons/audio.png", "Efek Suara", "sfx",
		bool(d["sfx_on"]), AudioManager.set_sfx_enabled, float(d["sfx_volume"]), _sfx_volume)
	_group(388, Assets.icon("icon_chat"), "Narator", "voice",
		true, Callable(), float(d["voice_volume"]), _voice_volume)
	# Tombol bawah selebar baris di atasnya, dengan gaya dan tinggi yang sama.
	UI.button(self, "Kembali", Color("2f9bff"), 320, 520, 312, 72, 32).pressed.connect(SceneManager.go.bind("main_menu"))
	var rb := UI.button(self, "Tahan: Reset", Color("ef4b4b"), 648, 520, 312, 72, 30)
	_hold_fill = UI.panel(rb, Color(1, 1, 1, 0.38), 0, 0, 312, 72, 30)
	_hold_fill.size.x = 0.0
	rb.button_down.connect(_hold_reset.bind(rb))
	rb.button_up.connect(_hold_cancel.bind(rb))
	rb.mouse_exited.connect(_hold_cancel.bind(rb))
	# Gerbang orang tua: tombol harus ditahan 3 detik.

func _sfx_volume(v: float) -> void:
	AudioManager.set_sfx_volume(v)

func _voice_volume(v: float) -> void:
	VoiceManager.set_voice_volume(v)

## Satu kelompok pengaturan. toggle_cb kosong = tanpa tombol ON/OFF (mis. Narator).
func _group(y: float, icon_path: String, title: String, kind: String, on: bool,
		toggle_cb: Callable, vol: float, vol_cb: Callable) -> void:
	UI.panel(self, Color("fff9ea"), 320, y, 640, 96, 28, Color("e6c58f"), 4)
	var ico := UI.icon(self, icon_path, 336, y + 15, 66, 66)
	UI.label(self, title, 414, y + 13, 176, 70, 32, Color("5b3b17"), HORIZONTAL_ALIGNMENT_LEFT)
	var sl := _slider(600, y + 28, 196, vol, vol_cb, kind)
	var b := UI.button(self, "", Color.WHITE, 820, y + 17, 122, 62, 30)
	if toggle_cb.is_valid():
		_apply_toggle(b, on)
		_dim(sl, ico, on)
		b.pressed.connect(_flip.bind(b, toggle_cb, sl, ico))
	else:
		# Narator tidak bisa dimatikan: kolom tombol dipakai untuk mendengar contoh suara.
		b.text = "Coba"
		UI.style_button(b, Color("2f9bff"))
		b.pressed.connect(_after_slider.bind("voice"))

func _apply_toggle(b: Button, on: bool) -> void:
	b.set_meta("on", on)
	b.text = "ON" if on else "OFF"
	UI.style_button(b, Color("3ec46d") if on else Color("9a9a9a"))

func _flip(b: Button, cb: Callable, sl: HSlider, ico: Control) -> void:
	var on := not bool(b.get_meta("on"))
	_apply_toggle(b, on)
	cb.call(on)
	_dim(sl, ico, on)

## Saat dimatikan: slider tidak bisa digeser dan ikon memudar, jadi jelas bahwa bagian itu mati.
func _dim(sl: HSlider, ico: Control, on: bool) -> void:
	sl.editable = on
	sl.modulate.a = 1.0 if on else 0.45
	ico.modulate.a = 1.0 if on else 0.5

func _slider(x: float, y: float, w: float, v: float, cb: Callable, kind: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = v
	UI.place(s, x, y, w, 40)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("ead3a2")
	track.set_corner_radius_all(int(12 * UI.S))
	track.border_color = Color("c9a766")
	track.set_border_width_all(int(3 * UI.S))
	track.content_margin_top = 9 * UI.S
	track.content_margin_bottom = 9 * UI.S
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color("ffb100")
	fill.border_color = Color("d98a00")
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob_texture(int(46 * UI.S))   # bulatan besar supaya mudah digeser jari anak
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	s.add_theme_icon_override("grabber_disabled", knob)
	s.value_changed.connect(cb)
	s.drag_ended.connect(func(_changed: bool) -> void: _after_slider(kind))
	add_child(s)
	return s

## Gambar bulatan: tepi putih, isi oranye bergradasi, kilau kecil di kiri atas. Dibuat sekali lewat kode.
func _knob_texture(d: int) -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c := (d - 1) / 2.0
	var r := d / 2.0 - 1.0
	var rim := d * 0.13
	for py in d:
		for px in d:
			var dist := Vector2(px - c, py - c).length()
			var a := clampf(r - dist + 0.5, 0.0, 1.0)
			if a <= 0.0:
				img.set_pixel(px, py, Color(0, 0, 0, 0))
				continue
			var col := Color("ffffff")
			if dist < r - rim:
				var t := clampf(float(py) / float(d), 0.0, 1.0)
				col = Color("ffc233").lerp(Color("ff8f00"), t)
				var hl := Vector2(px - (c - r * 0.3), py - (c - r * 0.35)).length()
				col = col.lerp(Color.WHITE, clampf(1.0 - hl / (r * 0.28), 0.0, 1.0) * 0.55)
			elif dist > r - rim * 1.5:
				col = Color("e0a15a")   # garis tipis di tepi luar agar knob terlihat di atas trek terang
			img.set_pixel(px, py, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)

## Setelah slider dilepas: beri contoh suaranya (klik untuk musik/efek, kalimat pendek untuk narator).
func _after_slider(kind: String) -> void:
	if kind == "voice":
		VoiceManager.narrate(["G10"], "Kamu pasti bisa!")
	else:
		AudioManager.sfx("click")

var _hold_id := 0

const HOLD_SECONDS := 3.0
var _hold_tw: Tween
var _hold_fill: Control
var _hold_tick := -1

## Selama ditahan: isian putih memenuhi tombol, tombol bergetar makin kuat dan membesar,
## dan tulisan menghitung mundur. Dilepas sebelum selesai = semuanya kembali.
func _hold_reset(b: Button) -> void:
	_hold_id += 1
	_hold_tick = -1
	if not b.has_meta("home_x"):
		b.set_meta("home_x", b.position.x)
	if _hold_tw:
		_hold_tw.kill()
	b.pivot_offset = b.size / 2.0
	_hold_tw = create_tween()
	_hold_tw.tween_method(_hold_progress.bind(b), 0.0, 1.0, HOLD_SECONDS)
	_hold_tw.tween_callback(_hold_done.bind(b))

func _hold_progress(t: float, b: Button) -> void:
	_hold_fill.size.x = b.size.x * t
	var amp := t * t * 6.0 * UI.S
	b.position.x = float(b.get_meta("home_x")) + sin(t * HOLD_SECONDS * 38.0) * amp
	b.scale = Vector2.ONE * (1.0 + 0.07 * t)
	var left := ceili(HOLD_SECONDS * (1.0 - t))
	b.text = "Reset dalam %d..." % left
	if left != _hold_tick:
		_hold_tick = left
		AudioManager.sfx("pop")

func _hold_done(b: Button) -> void:
	_hold_id += 1
	_hold_restore(b, false)
	AudioManager.sfx("whoosh")
	var flash := UI.panel(self, Color(1, 1, 1, 0.6), 0, 0, 1280, 720, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.tween_callback(flash.queue_free)
	_ask_reset()

func _hold_cancel(b: Button) -> void:
	if _hold_tw == null or not _hold_tw.is_running():
		return
	_hold_id += 1
	_hold_tw.kill()
	_hold_restore(b, true)

func _hold_restore(b: Button, animated: bool) -> void:
	b.text = "Tahan: Reset"
	b.position.x = float(b.get_meta("home_x"))
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "scale", Vector2.ONE, 0.18 if animated else 0.0)
	tw.tween_property(_hold_fill, "size:x", 0.0, 0.25 if animated else 0.0)

func _ask_reset() -> void:
	UI.confirm(self, "Yakin ingin menghapus semua progres?\nBintang dan lencana akan hilang.", "Ya, Reset", "Batal", _do_reset)

func _do_reset() -> void:
	GameManager.reset_game()
	SceneManager.go("main_menu")
