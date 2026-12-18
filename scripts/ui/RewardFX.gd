class_name RewardFX
extends RefCounted
## Animasi reward yang dipakai bersama: hasil misi, layar lencana, aksesori baru, Koleksi.
## Semua efek berasal dari aset tambahan (assets/extra/effects, hasil crop Magical Game Effects).
## Koordinat memakai kanvas desain 1280x720 (UI.S memperbesar otomatis).

const DIR := "res://assets/extra/effects/%s.png"

static func path(fx: String) -> String:
	return DIR % fx

## Sinar berputar pelan di belakang hadiah. Dikembalikan agar bisa dihapus bila perlu.
static func rays(parent: Node, cx: float, cy: float, d: float) -> TextureRect:
	var t := UI.icon(parent, path("sinar_kilau"), cx - d / 2.0, cy - d / 2.0, d, d)
	t.modulate.a = 0.0
	var tw := t.create_tween()
	tw.tween_property(t, "modulate:a", 0.95, 0.4)
	var spin := t.create_tween().set_loops()
	spin.tween_property(t, "rotation", TAU, 14.0).from(0.0)
	return t

## Cincin bintang yang berputar mengelilingi hadiah.
static func ring(parent: Node, cx: float, cy: float, d: float, delay: float = 0.0) -> TextureRect:
	var t := UI.icon(parent, path("cincin_bintang"), cx - d / 2.0, cy - d / 2.0, d, d)
	t.scale = Vector2(0.2, 0.2)
	t.modulate.a = 0.0
	var tw := t.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(t, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spin := t.create_tween().set_loops()
	spin.tween_property(t, "rotation", -TAU, 9.0).from(0.0)
	return t

## Ledakan bintang sekali (membesar lalu memudar), dengan suara bintang.
static func blast(parent: Node, cx: float, cy: float, d: float = 300.0, delay: float = 0.0, sound: bool = true) -> void:
	var t := UI.icon(parent, path("ledakan_bintang"), cx - d / 2.0, cy - d / 2.0, d, d)
	t.scale = Vector2(0.2, 0.2)
	t.modulate.a = 0.0
	var tw := t.create_tween()
	tw.tween_interval(delay)
	if sound:
		tw.tween_callback(AudioManager.sfx.bind("star"))
	tw.tween_property(t, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(t, "scale", Vector2(1.15, 1.15), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_property(t, "modulate:a", 0.0, 0.5)
	tw.tween_callback(t.queue_free)

## Bintang-bintang kecil yang melayang naik terus-menerus (tidak menambah node baru setelah dibuat).
static func twinkle(parent: Node, cx: float, cy: float, d: float) -> TextureRect:
	var t := UI.icon(parent, path("bintang_berkilau"), cx - d / 2.0, cy - d / 2.0, d, d)
	var y0 := t.position.y
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "position:y", y0 - 10.0 * UI.S, 1.1).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(t, "modulate:a", 0.55, 1.1)
	tw.tween_property(t, "position:y", y0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(t, "modulate:a", 1.0, 1.1)
	return t

## Kembang api di kedua sisi layar (untuk lencana dan piala).
static func fireworks(parent: Node, delay: float = 0.0) -> void:
	for x in [10.0, 970.0]:
		var t := UI.icon(parent, path("kembang_api"), x, 150, 300, 215)
		t.modulate.a = 0.0
		t.scale = Vector2(0.4, 0.4)
		var tw := t.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(t, "modulate:a", 1.0, 0.2)
		tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.6)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		tw.tween_callback(t.queue_free)

## Hadiah muncul besar dari kecil (pop + ayun), dengan semua efek di belakangnya.
## Mengembalikan gambar hadiahnya.
static func present(parent: Node, tex_path: String, cx: float, cy: float, size: float, delay: float = 0.0) -> TextureRect:
	rays(parent, cx, cy, size * 2.1)
	ring(parent, cx, cy, size * 1.5, delay)
	var it := UI.icon(parent, tex_path, cx - size / 2.0, cy - size / 2.0, size, size)
	it.scale = Vector2(0.05, 0.05)
	var tw := it.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(it, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blast(parent, cx, cy, size * 1.4, delay + 0.05)
	var sw := it.create_tween()
	sw.tween_interval(delay + 0.8)
	sw.tween_callback(func() -> void:
		var loop := it.create_tween().set_loops()
		loop.tween_property(it, "rotation", 0.05, 0.9).set_trans(Tween.TRANS_SINE)
		loop.tween_property(it, "rotation", -0.05, 0.9).set_trans(Tween.TRANS_SINE))
	return it

## Bintang hasil misi: tiap bintang muncul bergantian dengan ledakan kecil. Mengembalikan daftar bintang.
static func star_row(parent: Node, count: int, cx: float, cy: float, size: float = 100.0, delay: float = 0.3) -> Array:
	var out: Array = []
	var gap := size * 1.1
	for i in count:
		var x := cx - (count - 1) * gap / 2.0 + i * gap
		var s := UI.icon(parent, Assets.icon("star"), x - size / 2.0, cy - size / 2.0, size, size)
		s.scale = Vector2(0.05, 0.05)
		var tw := s.create_tween()
		tw.tween_interval(delay + i * 0.3)
		tw.tween_property(s, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		blast(parent, x, cy, size * 1.5, delay + i * 0.3, i == 0)
		if i > 0:
			var sf := s.create_tween()
			sf.tween_interval(delay + i * 0.3)
			sf.tween_callback(AudioManager.sfx_combo.bind(i))
		out.append(s)
	return out
