extends "res://scripts/mission/steps/Step.gd"
## ["s", ajakan, "Kata|kata|kata", pesan_selesai]   (3-6 kata)
## Tampilan "kereta kata": tiap kata adalah balok warna yang naik ke gerbong sesuai urutan.

const MINI := "res://assets/extra/mini/"
const PALETTE := [Color("8e6bff"), Color("2f9bff"), Color("ff7a45"), Color("27ae60"), Color("ff5c8d"), Color("f0a500")]

var words: PackedStringArray
var next := 0
var _btns: Array = []
var _cars: Array = []        # gambar gerbong
var _slot_pos: Array = []    # posisi balok di tiap gerbong (koordinat desain)
var _loco: Control
var _slots: Array = []
var _marker: Control
var _tile := Vector2(100, 64)

func _ready() -> void:
	say.emit(d[1])
	words = String(d[2]).split("|")
	var n := words.size()
	# --- ukuran kereta mengikuti jumlah kata ---
	var cw := minf(186.0, (850.0 - 6.0 * n) / (n + 1.07))
	var ch := cw * 342.0 / 520.0
	var lh := ch * 1.3
	var lw := lh * 520.0 / 416.0
	var total := lw + n * (cw + 6.0)
	var x0 := (880.0 - total) / 2.0
	var base := 205.0                      # garis dasar roda
	_tile = Vector2(cw * 0.86, clampf(ch * 0.62, 52.0, 84.0))
	# --- rel ---
	UI.panel(self, Color("a8794a"), 4, base - 7, 872, 9, 4)
	for k in 22:
		UI.panel(self, Color("c99a63"), 14 + k * 40, base + 1, 22, 10, 3)
	# --- lokomotif dan gerbong ---
	_loco = UI.icon(self, MINI + "lokomotif.png", x0, base - lh, lw, lh)
	for i in n:
		var cx := x0 + lw + 6.0 + i * (cw + 6.0)
		var tx := cx + (cw - _tile.x) / 2.0
		var ty := base - ch + ch * 0.42 - _tile.y
		_slot_pos.append(Vector2(tx, ty))
		var slot := UI.panel(self, Color(1, 1, 1, 0.3), tx, ty, _tile.x, _tile.y, 18, Color(1, 1, 1, 0.9), 3)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slots.append(slot)
		_cars.append(UI.icon(self, MINI + "gerbong.png", cx, base - ch, cw, ch))
	_marker = UI.icon(self, "res://assets/effects/bintang_kecil.png", 0, 0, 36, 36)
	_move_marker()
	# --- balok kata di bawah ---
	var order: Array = Array(words)
	for _i in 8:
		order.shuffle()
		if order != Array(words):
			break
	var fsize := 30
	var room := (_tile.x - 24.0) * UI.S
	while fsize > 11:
		var widest := 0.0
		for k in words:
			widest = maxf(widest, UI._bold.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fsize * UI.S)).x)
		if widest <= room:
			break
		fsize -= 1
	var gap := minf(24.0, (860.0 - n * _tile.x) / maxf(1.0, n - 1.0))
	var row_w := n * _tile.x + (n - 1) * gap
	for i in n:
		var c: Color = PALETTE[Array(words).find(order[i]) % PALETTE.size()]
		var bx := (880.0 - row_w) / 2.0 + i * (_tile.x + gap)
		var by := 300.0 + (i % 2) * 26.0
		var b := skin(UI.button(self, order[i], c, bx, by, _tile.x, _tile.y, fsize), c)
		b.clip_text = true
		b.pivot_offset = b.size / 2.0
		b.pressed.connect(_pick.bind(b))
		_btns.append(b)
		UI.slide_in(b, 0, 90, 0.1 + i * 0.08)
		_sway(b, i)
	_refresh_hint()

func _sway(b: Button, i: int) -> void:
	var tw := b.create_tween().set_loops()
	tw.tween_interval(0.3 + i * 0.17)
	tw.tween_property(b, "rotation", 0.045, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "rotation", -0.045, 0.9).set_trans(Tween.TRANS_SINE)
	b.set_meta("sway", tw)

func _move_marker() -> void:
	if next >= words.size():
		_marker.visible = false
		return
	var p: Vector2 = _slot_pos[next]
	_marker.position = Vector2(p.x + _tile.x / 2.0 - 18.0, p.y - 40.0) * UI.S
	if _marker.has_meta("bob"):
		(_marker.get_meta("bob") as Tween).kill()
	var tw := _marker.create_tween().set_loops()
	tw.tween_property(_marker, "position:y", _marker.position.y - 8.0 * UI.S, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_marker, "position:y", _marker.position.y, 0.4).set_trans(Tween.TRANS_SINE)
	_marker.set_meta("bob", tw)

func _refresh_hint() -> void:
	hint_node = null
	if next >= words.size():
		return
	for b in _btns:
		if not b.disabled and b.text == words[next]:
			hint_node = b
			return

func _pick(b: Button) -> void:
	if _over:
		return
	if b.text != words[next]:
		UI.shake(b)
		bad.emit("Dengarkan lagi. Kata apa yang berikutnya?")
		return
	var i := next
	b.disabled = true
	if b.has_meta("sway"):
		(b.get_meta("sway") as Tween).kill()
	b.rotation = 0.0
	b.move_to_front()
	AudioManager.sfx("pickup")
	var tw := b.create_tween()
	tw.tween_property(b, "position", (_slot_pos[i] as Vector2) * UI.S, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_landed.bind(i, b))
	next += 1
	_refresh_hint()
	_move_marker()
	if next == words.size():
		# beri waktu: kata menyala satu per satu (+0,35 dtk), lalu kereta berangkat (~1,8 dtk)
		finish(d[3], 0.35 + words.size() * 0.28 + 2.7)

func _landed(i: int, b: Button) -> void:
	AudioManager.sfx("puzzle", 1.0 + 0.07 * i)
	var car: Control = _cars[i]
	var y0 := car.position.y
	var tw := car.create_tween()
	tw.tween_property(car, "position:y", y0 - 9.0 * UI.S, 0.1)
	tw.tween_property(car, "position:y", y0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var tb := b.create_tween()
	b.scale = Vector2(1.15, 0.85)
	tb.tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_puff()
	if i == words.size() - 1:
		_celebrate()

## Asap cerobong kecil setiap kata mendarat.
func _puff() -> void:
	for k in 2:
		var p := UI.panel(self, Color(1, 1, 1, 0.9), _loco.position.x / UI.S + _loco.size.x / UI.S * 0.27 + k * 8, _loco.position.y / UI.S + 4, 22, 22, 11)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.pivot_offset = p.size / 2.0
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "position:y", p.position.y - 70.0 * UI.S, 0.9)
		tw.tween_property(p, "position:x", p.position.x + (14.0 + k * 10.0) * UI.S, 0.9)
		tw.tween_property(p, "scale", Vector2(2.2, 2.2), 0.9)
		tw.tween_property(p, "modulate:a", 0.0, 0.9)
		tw.chain().tween_callback(p.queue_free)

## Kalimat selesai: kata menyala satu per satu (mengikuti bacaan), lalu kereta "tut-tut".
func _celebrate() -> void:
	for i in _btns.size():
		pass
	var order := _words_in_order()
	for i in order.size():
		var b: Button = order[i]
		var tw := b.create_tween()
		tw.tween_interval(0.35 + i * 0.28)
		tw.tween_callback(AudioManager.sfx.bind("pop", 1.0 + 0.08 * i))
		tw.tween_property(b, "scale", Vector2(1.22, 1.22), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.16)
		var car: Control = _cars[i]
		var tc := car.create_tween()
		tc.tween_interval(0.35 + i * 0.28)
		tc.tween_property(car, "position:y", car.position.y - 12.0 * UI.S, 0.12)
		tc.tween_property(car, "position:y", car.position.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var tl := _loco.create_tween()
	tl.tween_interval(0.35 + order.size() * 0.28)
	tl.tween_callback(UI.sparkle_burst.bind(self, 440.0, 90.0, 12))
	tl.tween_property(_loco, "position:y", _loco.position.y - 14.0 * UI.S, 0.12)
	tl.tween_property(_loco, "position:y", _loco.position.y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	# lalu seluruh kereta maju ke kiri (arah hadap lokomotif) dan keluar layar ("tut-tut!")
	var depart := 0.35 + order.size() * 0.28 + 0.55
	get_tree().create_timer(depart).timeout.connect(_depart)

## Kereta berjalan: lokomotif lebih dulu, gerbong menyusul; asap mengepul selama berjalan.
func _depart() -> void:
	if not is_inside_tree():
		return
	AudioManager.sfx("whoosh", 0.8)
	_marker.visible = false
	# potong di tepi kotak permainan: kereta hilang sedikit demi sedikit mulai dari depan,
	# tidak melewati tombol dan tokoh di sebelah kiri
	clip_contents = true
	var dist := 1250.0 * UI.S
	var parts: Array = [_loco]
	parts.append_array(_cars)
	parts.append_array(_slots)
	parts.append_array(_btns)
	# lokomotif memimpin; gerbong, tempat kata, dan kata di atasnya berangkat bersama gerbongnya
	var groups: Array = [[_loco]]
	for i in _cars.size():
		groups.append([_cars[i], _slots[i]])
	var word_btns := _words_in_order()
	for i in groups.size() - 1:
		if i < word_btns.size():
			groups[i + 1].append(word_btns[i])
	for g in groups.size():
		var delay := g * 0.07
		for n in groups[g]:
			var node: Control = n
			node.move_to_front()
			var tw := node.create_tween()
			tw.tween_interval(delay)
			tw.tween_property(node, "position:x", node.position.x - dist, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for k in 6:
		get_tree().create_timer(0.1 + k * 0.22).timeout.connect(_puff)
	for k in 3:
		get_tree().create_timer(0.15 + k * 0.45).timeout.connect(AudioManager.sfx.bind("pop", 0.7 + 0.1 * k))

func _words_in_order() -> Array:
	var out: Array = []
	for w in words:
		for b in _btns:
			if b.text == w and not out.has(b):
				out.append(b)
				break
	return out
