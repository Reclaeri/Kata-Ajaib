extends "res://scripts/mission/steps/Step.gd"
## ["c", cerita, [obj, tindakan, reaksi] x3..4]  (yang pertama = benar)
## "Balon Kata": tiap pilihan ada di dalam balon yang melayang. Ketuk balon yang tepat.
## Balon yang keliru terbang pergi dengan lembut (tanpa tanda silang), balon benar pecah jadi bintang.
## obj "@sinta:bingung" menampilkan tokoh dengan ekspresi (soal memahami perasaan).
## Bila SEMUA pilihan berupa ekspresi tokoh ("Bagaimana perasaan ...?") tampilannya berganti menjadi
## "Cermin Perasaan": tokoh di dalam cermin meniru perasaan yang diketuk. Ini juga menjaga variasi,
## karena pertanyaan perasaan sering diikuti pertanyaan "apa yang sebaiknya dilakukan".

const MINI := "res://assets/extra/mini/"
## Misi jenis "c" bernama "Balon Kata", jadi pertanyaan perasaan pun tetap memakai balon.
## Ubah ke true bila ingin pertanyaan perasaan tampil sebagai "Cermin Perasaan" (tokoh meniru ekspresi).
const MIRROR_FOR_FEELINGS := false
const TILE_COLORS := [Color("ff7a45"), Color("2f9bff"), Color("27ae60"), Color("8e6bff")]
const BALLOONS := ["balon_merah", "balon_kuning", "balon_hijau", "balon_biru", "balon_ungu", "balon_jingga"]

var _balloons: Array = []
var _mirror_av: TextureRect

func _ready() -> void:
	say.emit(d[1])
	var opts: Array = d.slice(2)
	var right: Array = opts[0]
	opts.shuffle()
	if MIRROR_FOR_FEELINGS and _all_poses(opts):
		_mirror(opts, right)
		return
	var n := opts.size()
	var bh := 340.0 if n <= 3 else 312.0
	var bw := bh * 182.0 / 300.0
	var gap := (880.0 - n * bw) / (n + 1.0)
	var skin_ids := range(BALLOONS.size())
	skin_ids.shuffle()
	for i in n:
		var o: Array = opts[i]
		var b := _balloon(o, MINI + BALLOONS[skin_ids[i % skin_ids.size()]] + ".png", gap + i * (bw + gap), 34.0 + (i % 2) * 14.0, bw, bh, i)
		b.pressed.connect(_pick.bind(b, o, o == right))
		_balloons.append(b)
		if o == right:
			hint_node = b

func _balloon(o: Array, tex: String, x: float, y: float, w: float, h: float, i: int) -> Button:
	var b := UI.button(self, "", Color.WHITE, x, y, w, h)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pivot_offset = b.size / 2.0
	var vis := Control.new()
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vis.size = b.size
	vis.pivot_offset = Vector2(b.size.x / 2.0, b.size.y)   # bergoyang dari ujung tali
	b.add_child(vis)
	b.set_meta("vis", vis)
	UI.icon(vis, tex, 0, 0, w, h)
	# isi balon: gambar dan/atau tulisan di bagian bulat balon
	var bx := w * 0.13
	var by := h * 0.07
	var bww := w * 0.74
	var bhh := h * 0.5
	var text := str(o[1])
	var pose := ":" in str(o[0])
	if text == "":
		var ah := bhh * 1.02
		art(vis, o[0], bx + (bww - ah * 0.7) / 2.0, by, ah * 0.7, ah)
	else:
		var art_h := bhh * (0.46 if not pose else 0.5)
		art(vis, o[0], bx + (bww - art_h) / 2.0, by + 4.0, art_h, art_h)
		var ty := by + art_h + 2.0
		var th := bhh - art_h - 2.0
		var fs := 24
		while fs > 13:
			var sz := UI._bold.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, bww * UI.S, int(fs * UI.S))
			if sz.y <= th * UI.S:
				break
			fs -= 1
		UI.label(vis, text, bx - 4.0, ty, bww + 8.0, th, fs, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	UI.slide_in(b, 0, 420, 0.08 + i * 0.13)
	var tw := vis.create_tween().set_loops()
	tw.tween_interval(0.6 + i * 0.2)
	tw.tween_property(vis, "rotation", 0.05, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(vis, "rotation", -0.05, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	b.set_meta("sway", tw)
	return b

func _stop_sway(b: Button) -> void:
	if b.has_meta("sway"):
		(b.get_meta("sway") as Tween).kill()

func _pick(b: Button, o: Array, ok: bool) -> void:
	if _over or b.disabled:
		return
	_stop_sway(b)
	var vis: Control = b.get_meta("vis")
	if ok:
		b.disabled = true
		AudioManager.sfx("balloon")
		var cx := b.position.x / UI.S + b.size.x / UI.S / 2.0
		var cy := b.position.y / UI.S + b.size.y / UI.S * 0.35
		var tw := vis.create_tween()
		tw.tween_property(vis, "scale", Vector2(1.3, 1.3), 0.09).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(vis.hide)
		tw.tween_callback(UI.star_pop.bind(self, cx, cy))
		tw.tween_callback(UI.sparkle_burst.bind(self, cx, cy, 14))
		for other in _balloons:
			if other != b:
				_stop_sway(other)
				other.create_tween().tween_property(other, "modulate:a", 0.45, 0.3)
		finish(o[2])
	else:
		# balon yang keliru terbang pergi pelan-pelan
		b.disabled = true
		AudioManager.sfx("whoosh")
		var fly := b.create_tween().set_parallel(true)
		fly.tween_property(b, "position:y", -(b.size.y + 60.0 * UI.S), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		fly.tween_property(vis, "rotation", 0.25, 1.1)
		fly.chain().tween_callback(b.hide)
		bad.emit(o[2])

func _all_poses(opts: Array) -> bool:
	for o in opts:
		if not (str(o[0]).begins_with("@") and ":" in str(o[0])):
			return false
	return true

## Cermin Perasaan: ketuk satu perasaan, tokoh di cermin langsung meniru ekspresinya.
func _mirror(opts: Array, right: Array) -> void:
	var who := str(right[0]).substr(1).split(":")[0]
	UI.panel(self, Color("eaf6ff"), 40, 18, 300, 419, 44, Color("7cc4ff"), 10)
	UI.panel(self, Color(1, 1, 1, 0.6), 62, 40, 256, 375, 30)
	_mirror_av = UI.character(self, who, 190, 412, 350)
	UI.effect(self, "kerlip", 262, 36, 56)
	UI.effect(self, "bintang_kecil", 52, 372, 44)
	var n := opts.size()
	var th := minf(100.0, (376.0 - (n - 1) * 12.0) / n)   # sisakan ruang bawah untuk tombol "Lewati" saat terkunci
	for i in n:
		var o: Array = opts[i]
		var fs := 32
		while fs > 18 and UI._bold.get_string_size(str(o[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * UI.S)).x > 430.0 * UI.S:
			fs -= 1
		var b := UI.button(self, str(o[1]), TILE_COLORS[i % TILE_COLORS.size()], 380, 18 + i * (th + 12.0), 470, th, fs)
		b.pressed.connect(_mirror_pick.bind(b, o, o == right, str(o[0]).substr(1).split(":")[1]))
		UI.slide_in(b, 120, 0, 0.1 + i * 0.1)
		_balloons.append(b)
		if o == right:
			hint_node = b

func _mirror_pick(b: Button, o: Array, ok: bool, pose: String) -> void:
	if _over or b.disabled:
		return
	AudioManager.sfx("pop")
	UI.hop(_mirror_av)
	if ok:
		b.disabled = true
		UI.pose(_mirror_av, pose)
		AudioManager.sfx("star")
		UI.star_pop(self, 190.0, 150.0)
		UI.sparkle_burst(self, 190.0, 200.0, 12)
		finish(o[2])
	else:
		UI.pose_for(_mirror_av, pose, 1.3)   # cermin menunjukkan perasaan itu sebentar, lalu kembali netral
		UI.shake(b)
		bad.emit(o[2])
