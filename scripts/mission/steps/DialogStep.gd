extends "res://scripts/mission/steps/Step.gd"
## ["t", [[nama, ucapan]...], kata_benar, reaksi]. Satu ucapan berisi ___.

var _lines: Array
var _i := 0
var _y := 0.0
var _blank: Label
var _next: Button
var _status: Label
var _names := ""
var _row := 93.0
var _face: Panel
var _bubble: Panel

const INK := Color("3b2a6b")
const PEOPLE := ["Bimo", "Sinta", "Riko", "Dinda"]

func _ready() -> void:
	say.emit("Ayo dengarkan percakapannya!")
	_lines = d[1]
	_row = 279.0 / maxi(3, _lines.size())
	_y = 72
	_build_room()
	_next = skin(UI.button(self, "Dengar ▶", Color("2f9bff"), 320, 362, 240, 74, 30), Color("2f9bff"))
	_next.pressed.connect(_advance)
	VoiceManager.run_when_idle(_advance)   # tunggu VO petunjuk (M04) selesai sebelum baris pertama

## Ruang obrolan: latar berbintik, bilah judul, dan baki jawaban di bawah.
func _build_room() -> void:
	UI.panel(self, Color("eaf1ff"), 10, 8, 860, 442, 36)
	for k in 30:
		var dot := Color("ffd1e3") if k % 2 == 0 else Color("cfe0ff")
		var spot := UI.panel(self, dot, 40 + (k % 10) * 86 + (k / 10 % 2) * 40, 88 + (k / 10) * 92, 12, 12, 6)
		(spot.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	UI.panel(self, Color("8e6bff"), 18, 14, 844, 50, 25, Color("6f4fe0"), 3)
	UI.icon(self, "res://assets/effects/bintang_kecil.png", 38, 18, 42, 42)
	UI.label(self, "Chat Ajaib", 96, 14, 220, 50, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var who: Array = []
	for line in _lines:
		if not who.has(line[0]):
			who.append(line[0])
	_names = " & ".join(PackedStringArray(who))
	_status = UI.label(self, _names, 330, 14, 510, 50, 21, Color("fff0b0"), HORIZONTAL_ALIGNMENT_RIGHT)
	UI.panel(self, Color("ffffff"), 18, 354, 844, 90, 32, Color("cdbcff"), 3)

## Foto profil bundar berisi wajah tokoh (atau huruf awal untuk tokoh lain).
func _avatar(who: String, x: float, y: float, size: float, edge: Color) -> Panel:
	UI.panel(self, edge, x - 4, y - 4, size + 8, size + 8, int(size / 2.0) + 4)
	var face := UI.panel(self, Color("fff6df"), x, y, size, size, int(size / 2.0))
	face.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	(face.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	if who in PEOPLE:
		var pic := art(face, "@" + who.to_lower() + ":bicara", 0, 0, size, size)
		var ts := pic.texture.get_size()
		var w := size * 1.08
		UI.place(pic, (size - w) / 2.0, 3, w, w * ts.y / ts.x)
	else:
		UI.label(face, who.left(1), 0, 0, size, size, 32, INK)
	return face

## Tiga titik "sedang mengetik" sebelum isi pesan muncul.
func _typing(p: Panel, content: Array, w: float, h: float, edge: Color) -> void:
	var dots: Array = []
	for k in 3:
		var dot := UI.panel(p, edge, w / 2.0 - 29 + k * 23, h / 2.0 - 6, 13, 13, 7)
		var tw := dot.create_tween().set_loops()
		tw.tween_interval(0.01 + k * 0.08)
		tw.tween_property(dot, "position:y", dot.position.y - 8.0 * UI.S, 0.14)
		tw.tween_property(dot, "position:y", dot.position.y, 0.14)
		dots.append(dot)
	for c in content:
		c.modulate.a = 0.0
	var fade := p.create_tween()
	fade.tween_interval(0.5)
	fade.tween_callback(func() -> void:
		for dot in dots:
			dot.queue_free())
	for c in content:
		fade.tween_property(c, "modulate:a", 1.0, 0.12)

func _advance() -> void:
	if _i >= _lines.size():
		_next.hide()
		finish(d[3])
		return
	var who: String = _lines[_i][0]
	var text: String = _lines[_i][1]
	var right := _i % 2 == 1
	var tint := Color("ffe3ef") if right else Color.WHITE
	var edge := Color("ff7fae") if right else Color("5aa9ff")
	var h := minf(80.0, _row - 6.0)
	var av := h - 6.0
	var shown := text.replace("___", "______")
	# lebar gelembung mengikuti panjang kalimat (termasuk setelah kata diisi)
	var longest := text.replace("___", "Terima Kasih")
	var fs := 25
	var tw := UI._bold.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * UI.S)).x / UI.S
	while tw > 640.0 and fs > 17:
		fs -= 1
		tw = UI._bold.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * UI.S)).x / UI.S
	var w := clampf(tw + 48.0, 240.0, 690.0)
	var ax := 850.0 - av if right else 30.0
	var x := ax - 20.0 - w if right else ax + av + 20.0
	var face := _avatar(who, ax, _y + 3, av, edge)
	var p := UI.panel(self, tint, x, _y, w, h, 26, edge, 4)
	var tail := Polygon2D.new()
	var tx := w - 4.0 if right else 4.0
	var tip := w + 14.0 if right else -14.0
	tail.polygon = PackedVector2Array([Vector2(tx, h / 2.0 - 11) * UI.S, Vector2(tip, h / 2.0) * UI.S, Vector2(tx, h / 2.0 + 11) * UI.S])
	tail.color = edge
	p.add_child(tail)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var name_l := UI.label(p, who, 24, 3, w - 48, h * 0.34, 17, edge.darkened(0.2), align)
	var l := UI.label(p, shown, 24, h * 0.34, w - 48, h * 0.6, fs, INK, align)
	UI.pop_in(p)
	UI.pop_in(face)
	_typing(p, [name_l, l], w, h, edge)
	_status.text = who + " sedang mengetik…"
	var back := _status.create_tween()
	back.tween_interval(0.6)
	back.tween_callback(func() -> void:
		_status.text = "Pilih kata ajaib yang tepat!" if "___" in _blank_text() else _names)
	_y += _row
	_i += 1
	AudioManager.speak(text.replace("___", "... "))
	if "___" in text:
		_blank = l
		_bubble = p
		_face = face
		var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
		sb.bg_color = Color("fff4c2")
		sb.border_color = Color("ffb627")
		sb.set_border_width_all(int(6 * UI.S))
		tail.color = Color("ffb627")
		_next.hide()
		var n: int = int(d[4]) if d.size() > 4 else 3   # kelas 3: 4 pilihan (semua kata)
		var opts: Array = GameData.choices()
		opts.erase(d[2])
		opts.resize(n - 1)
		opts.append(d[2])
		opts.shuffle()
		for k in n:
			var c: Color = GameData.word_color(opts[k])
			var bw := 250.0 if n == 3 else 196.0
			var sp := 265.0 if n == 3 else 206.0
			var b := skin(UI.button(self, opts[k], c, (50 if n == 3 else 32) + k * sp, 362, bw, 74, 30 if n == 3 else 26), c)
			b.pressed.connect(_pick.bind(b))
			b.add_to_group("kata")
			UI.pop_in(b, 0.5 + k * 0.1)
			if opts[k] == d[2]:
				hint_node = b

func _pick(b: Button) -> void:
	if b.text != d[2]:
		UI.shake(b)
		bad.emit("Pikirkan lagi. Kata mana yang cocok dengan ceritanya?")
		return
	_blank.text = _blank.text.replace("______", b.text)
	var sb := _bubble.get_theme_stylebox("panel") as StyleBoxFlat
	sb.bg_color = Color("dcf8e4")
	sb.border_color = Color("3ec46d")
	for c in _bubble.get_children():
		if c is Polygon2D:
			c.color = Color("3ec46d")
	UI.sparkle_burst(self, (_bubble.position.x + _bubble.size.x / 2.0) / UI.S, (_bubble.position.y + _bubble.size.y / 2.0) / UI.S, 10)
	var hop := _face.create_tween()
	hop.tween_property(_face, "position:y", _face.position.y - 12.0 * UI.S, 0.14)
	hop.tween_property(_face, "position:y", _face.position.y, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_status.text = "Hebat, kata ajaibnya pas!"
	AudioManager.sfx("correct")
	AudioManager.speak(_blank.text)
	for x in get_tree().get_nodes_in_group("kata"):
		x.hide()
	_next.text = "Lanjut ▶"
	_next.show()

## Teks gelembung yang masih menunggu kata (kosong bila tidak ada).
func _blank_text() -> String:
	return _blank.text.replace("______", "___") if _blank else ""
