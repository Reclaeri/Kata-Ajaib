extends "res://scripts/mission/steps/Step.gd"
## ["d", cerita, "benda>tujuan benda>tujuan", pesan_selesai]   "Aksi Mini" (mouse & sentuh).
## Tiap benda disiapkan dengan satu gerakan: TAHAN, KETUK-KETUK, GOSOK, atau PUTAR (botol).
## Setelah siap, benda bersinar dan pemain mengetuk tempat tujuannya (pemain tetap menimbang ke mana benda itu pergi).
const TARGETS := {"meja": ["meja", "Meja"], "tas": ["tas", "Tas"], "rak": ["rak_buku", "Rak Buku"],
	"kursi": ["kursi", "Kursi"], "teman": ["@dinda", "Untuk Teman"], "kotak": ["kotak_bekal", "Kotak Bekal"],
	"mainan": ["balok", "Kotak Mainan"], "pot": ["bunga", "Taman Bunga"], "lantai": ["air", "Lantai Basah"],
	"pintu": ["pintu", "Pintu"], "nampan": ["nampan", "Tempat Nampan"], "kotakpensil": ["kotak_pensil", "Kotak Pensil"],
	"papan": ["papan_menu", "Papan Menu"], "kartu": ["kartu_perpustakaan", "Meja Pustaka"]}

const MINI := "res://assets/extra/mini/"
const ACTIONS := {"botol": "putar", "gelas": "gosok", "nampan": "gosok", "kotak_bekal": "gosok",
	"kursi": "ketuk", "bantal": "ketuk", "meja": "ketuk", "tas": "ketuk", "bola": "ketuk", "balok": "ketuk", "mainan": "ketuk", "boneka": "ketuk"}   # selain itu: tahan
const LABELS := {"tahan": "Tahan!", "ketuk": "Ketuk-ketuk!", "gosok": "Gosok!", "putar": "Putar!"}
const ACTION_VO := {"tahan": "M09", "ketuk": "M08", "gosok": "M07", "putar": "M10"}
const TAPS_NEEDED := 5
const ITEM := 140.0

var items: Array = []
var zones: Dictionary = {}
var vo_ids: Array = ["M16"]
var _left := 0
var _carry: TextureRect
var _heard := {}
var _zone_pulse: Array = []

func _ready() -> void:
	say.emit(d[1])
	var pairs: PackedStringArray = String(d[2]).split(" ")
	var ids: Array = []
	for p in pairs:
		if not ids.has(p.get_slice(">", 1)):
			ids.append(p.get_slice(">", 1))
	if ids.size() == 1:
		ids.append("pintu" if ids[0] != "pintu" else "meja")   # pengecoh
	ids.shuffle()
	var w := 880.0 / ids.size()
	for i in ids.size():
		var z := UI.panel(self, [Color("e3f1ff"), Color("ffeaf2"), Color("e6f8e4")][i % 3], i * w + 18, 232, w - 36, 205, 34, [Color("5aa9ff"), Color("ff7fae"), Color("55c46a")][i % 3], 6)
		z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art(z, TARGETS[ids[i]][0], 10, 10, w - 56, 135)
		UI.label(z, TARGETS[ids[i]][1], 0, 148, w - 36, 48, 28)
		zones[ids[i]] = z
		var zb := UI.button(z, "", Color.WHITE, 0, 0, w - 36, 205)   # seluruh tujuan bisa diketuk
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			zb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		zb.pressed.connect(_tap_zone.bind(ids[i]))
	_left = pairs.size()
	var iw := 880.0 / _left
	for i in _left:
		var obj_id := pairs[i].get_slice(">", 0)
		var it := UI.icon(self, Assets.obj(obj_id), i * iw + iw / 2 - ITEM / 2, 10 + (i % 2) * 26, ITEM, ITEM)
		it.mouse_filter = Control.MOUSE_FILTER_STOP
		it.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# alas bulat putih di belakang benda: benda tipis/pucat tetap terlihat jelas di atas background
		var token := UI.panel(it, Color(1, 1, 1, 0.92), -10, -10, ITEM + 20, ITEM + 20, int(ITEM / 2) + 10, Color("ffc933"), 5)
		token.show_behind_parent = true
		var act: String = ACTIONS.get(obj_id, "tahan")
		it.set_meta("to", pairs[i].get_slice(">", 1))
		it.set_meta("home", it.position)
		it.set_meta("act", act)
		it.set_meta("p", 0.0)
		it.set_meta("ready", false)
		it.set_meta("done", false)
		var ring := Control.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.size = it.size
		it.add_child(ring)
		ring.draw.connect(func() -> void:
			var p: float = it.get_meta("p")
			if p > 0.0:
				ring.draw_arc(ring.size / 2.0, ring.size.x * 0.62, -PI / 2.0, -PI / 2.0 + TAU * p, 48, Color("ff9f1c"), 9.0 * UI.S, true))
		it.set_meta("ring", ring)
		UI.panel(it, Color("ffe08a"), 4, ITEM + 8, ITEM - 8, 32, 16, Color("ffb627"), 3)
		UI.label(it, LABELS[act], 4, ITEM + 8, ITEM - 8, 32, 21, Color("3b2a6b"))
		if act == "gosok":
			it.self_modulate = Color(0.7, 0.68, 0.62)   # kotor: akan bersih setelah digosok
		elif act == "putar":
			it.texture = Assets.load_tex(MINI + "botol.png")
			var cap := UI.icon(it, MINI + "tutup_botol.png", ITEM * 0.2, -34, ITEM * 0.6, ITEM * 0.42)
			it.set_meta("cap", cap)
		it.gui_input.connect(_input_item.bind(it))
		UI.pop_in(it, i * 0.1)
		items.append(it)

func reveal() -> void:
	for it in items:
		if it.visible and not _over and not it.get_meta("done"):
			if it.get_meta("ready"):
				UI.jump(zones[it.get_meta("to")])
			else:
				UI.jump(it)
			return

# ---------- Gerakan ----------
func _input_item(e: InputEvent, it: TextureRect) -> void:
	if _over or it.get_meta("done"):
		return
	if it.get_meta("ready"):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_select(it)
		return
	match str(it.get_meta("act")):
		"tahan": _act_hold(e, it)
		"ketuk": _act_tap(e, it)
		"gosok", "putar": _act_rub(e, it)

func _hear(act: String) -> void:
	if _heard.has(act):
		return
	_heard[act] = true
	if VoiceManager.has_voice(ACTION_VO[act]):
		VoiceManager.play_voice(ACTION_VO[act])

func _set_p(v: float, it: TextureRect) -> void:
	it.set_meta("p", v)
	(it.get_meta("ring") as Control).queue_redraw()

func _act_hold(e: InputEvent, it: TextureRect) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if it.has_meta("tw"):
		(it.get_meta("tw") as Tween).kill()
	var p: float = it.get_meta("p")
	var tw := it.create_tween()
	it.set_meta("tw", tw)
	if e.pressed:
		_hear("tahan")
		AudioManager.sfx("pickup")
		tw.set_parallel(true)
		tw.tween_method(_set_p.bind(it), p, 1.0, 1.1 * (1.0 - p))
		tw.tween_property(it, "scale", Vector2(1.14, 1.14), 0.3).set_trans(Tween.TRANS_BACK)
		tw.chain().tween_callback(_make_ready.bind(it))
	else:   # dilepas sebelum penuh: kembali pelan-pelan
		tw.set_parallel(true)
		tw.tween_method(_set_p.bind(it), p, 0.0, 0.25)
		tw.tween_property(it, "scale", Vector2.ONE, 0.2)

func _act_tap(e: InputEvent, it: TextureRect) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	_hear("ketuk")
	var n := int(round(float(it.get_meta("p")) * TAPS_NEEDED)) + 1
	_set_p(float(n) / TAPS_NEEDED, it)
	AudioManager.sfx("pop", 0.85 + 0.09 * n)
	it.scale = Vector2(1.18, 0.86)
	it.create_tween().tween_property(it, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n >= TAPS_NEEDED:
		_make_ready(it)

## Gosok dan putar: gerakan jari/mouse apa pun di atas benda mengisi cincin; benda bereaksi sesuai jenisnya.
func _act_rub(e: InputEvent, it: TextureRect) -> void:
	var act := str(it.get_meta("act"))
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		it.set_meta("rub", e.pressed)
		if e.pressed:
			_hear(act)
			if act == "gosok" and not it.has_meta("sponge"):
				var sp := UI.icon(it, MINI + "spons.png", 0, 0, 80, 74)
				sp.pivot_offset = sp.size / 2.0
				it.set_meta("sponge", sp)
			if it.has_meta("sponge"):
				(it.get_meta("sponge") as Control).show()
		elif it.has_meta("sponge"):
			(it.get_meta("sponge") as Control).hide()
		return
	if not (e is InputEventMouseMotion and bool(it.get_meta("rub", false))):
		return
	var step_px := (e as InputEventMouseMotion).relative.length()
	var p := minf(1.0, float(it.get_meta("p")) + step_px / (820.0 * UI.S))
	_set_p(p, it)
	if act == "gosok":
		it.self_modulate = Color(0.7, 0.68, 0.62).lerp(Color.WHITE, p)
		var sp: Control = it.get_meta("sponge")
		sp.position = (e as InputEventMouseMotion).position - sp.size / 2.0
		sp.rotation = sin(p * 40.0) * 0.25
		_tick(it, "scrub", 0.16)
		if randf() < 0.18:
			UI.sparkle_burst(self, (it.position.x + (e as InputEventMouseMotion).position.x) / UI.S, (it.position.y + (e as InputEventMouseMotion).position.y) / UI.S, 1)
	else:
		var cap: Control = it.get_meta("cap")
		cap.position.y = lerpf(-34.0 * UI.S, 4.0 * UI.S, p)
		cap.pivot_offset = cap.size / 2.0
		cap.rotation = sin(p * 50.0) * 0.3
		_tick(it, "twist", 0.2)
	if p >= 1.0:
		it.set_meta("rub", false)
		if it.has_meta("sponge"):
			(it.get_meta("sponge") as Control).queue_free()
			it.remove_meta("sponge")
		it.self_modulate = Color.WHITE
		_make_ready(it)

func _tick(it: TextureRect, snd: String, gap: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(it.get_meta("t_" + snd, -1000)) > gap * 1000.0:
		it.set_meta("t_" + snd, now)
		AudioManager.sfx(snd)

# ---------- Benda siap -> antar ke tujuan ----------
func _make_ready(it: TextureRect) -> void:
	it.set_meta("ready", true)
	_set_p(0.0, it)
	it.scale = Vector2.ONE
	AudioManager.sfx("star")
	UI.sparkle_burst(self, (it.position.x + it.size.x / 2.0) / UI.S, (it.position.y + it.size.y / 2.0) / UI.S, 8)
	var glow := UI.icon(it, "res://assets/extra/effects/cincin_bintang.png", -26, -26, ITEM + 52, ITEM + 52)
	glow.show_behind_parent = true
	UI.pulse(glow)
	it.set_meta("glow", glow)
	_select(it)

func _select(it: TextureRect) -> void:
	_carry = it
	for o in items:
		if o != it and o.get_meta("ready") and not o.get_meta("done"):
			o.scale = Vector2.ONE
	it.scale = Vector2(1.12, 1.12)
	_pulse_zones(true)

func _pulse_zones(on: bool) -> void:
	for t in _zone_pulse:
		(t as Tween).kill()
	_zone_pulse.clear()
	for z in zones.values():
		(z as Control).modulate = Color.WHITE
		if on:
			var tw := (z as Control).create_tween().set_loops()
			tw.tween_property(z, "modulate", Color(1.1, 1.1, 1.05), 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(z, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)
			_zone_pulse.append(tw)

func _tap_zone(zone_id: String) -> void:
	if _over:
		return
	if _carry == null or not is_instance_valid(_carry) or _carry.get_meta("done"):
		AudioManager.sfx("click")
		return
	if str(_carry.get_meta("to")) != zone_id:
		UI.shake(_carry)
		UI.shake(zones[zone_id])
		bad.emit("Bukan di situ. Cari tempat yang cocok, ya!")
		return
	_deliver(_carry)

func _deliver(it: TextureRect) -> void:
	it.set_meta("done", true)
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carry = null
	var any := false
	for o in items:
		any = any or (o.get_meta("ready") and not o.get_meta("done"))
	_pulse_zones(any)
	if it.has_meta("glow"):
		(it.get_meta("glow") as Control).queue_free()
	var z: Panel = zones[it.get_meta("to")]
	var a := it.position
	var b := z.position + (z.size - it.size) / 2.0
	AudioManager.sfx("whoosh")
	var tw := it.create_tween()
	tw.tween_method(func(t: float) -> void:
		it.position = a.lerp(b, t) + Vector2(0, -sin(PI * t) * 120.0 * UI.S)
		it.scale = Vector2.ONE * lerpf(1.12, 0.9, t), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_accept.bind(it))

## Menjatuhkan benda di posisi tertentu (dipakai uji otomatis): diterima bila pusatnya berada di zona yang benar.
func drop(it: TextureRect) -> void:
	var z: Panel = zones[it.get_meta("to")]
	var c := it.position + it.size / 2
	if z.get_rect().has_point(c):
		it.set_meta("done", true)
		_accept(it)
	else:
		AudioManager.sfx("whoosh")
		it.create_tween().tween_property(it, "position", it.get_meta("home"), 0.25)
		for other in zones.values():
			if other.get_rect().has_point(c):
				bad.emit("Bukan di situ. Cari tempat yang cocok, ya!")

func _accept(it: TextureRect) -> void:
	var z: Panel = zones[it.get_meta("to")]
	var c := it.position + it.size / 2
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# benda mengecil ke dalam tujuan lalu hilang, supaya tidak menimpa gambar
	var t := it.create_tween().set_parallel()
	t.tween_property(it, "position", z.position + (z.size - it.size) / 2, 0.25)
	t.tween_property(it, "scale", Vector2(0.1, 0.1), 0.35)
	t.tween_property(it, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(it.hide)
	AudioManager.sfx("drop")
	UI.star_pop(self, c.x / UI.S, c.y / UI.S)
	_left -= 1
	if _left == 0:
		finish(d[3])
