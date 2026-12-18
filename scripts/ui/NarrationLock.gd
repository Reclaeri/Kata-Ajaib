class_name NarrationLock
extends Control
## Mengunci area permainan selama narator bicara (perintah/cerita), lalu membukanya otomatis.
## Selama terkunci: area diredupkan, sentuhan diblokir, tombol bantuan dinonaktifkan,
## dan ikon pengeras suara berdenyut. Anak tahu harus mendengarkan dulu sebelum bermain.
##
## Pakai: NarrationLock.guard(host, Rect2(x, y, w, h), [node_yang_diredupkan], [tombol_yang_dinonaktifkan], jendela_detik)
## jendela_detik = berapa lama menunggu narator mulai bicara (0 = hanya bila sudah bicara saat dipasang).

const CALM_SECONDS := 0.35     # narator harus diam sebentar sebelum kunci dibuka (jeda antar-klip/TTS)
const MAX_SECONDS := 25.0      # pengaman: kunci tidak pernah menahan permainan selamanya

var _host: Control
var _rect: Rect2
var _dim: Array = []
var _buttons: Array = []
var _was_disabled: Array = []
var _window := 0.0
var _age := 0.0
var _calm := 0.0
var _active := false
var _gone := false

static func guard(host: Control, rect: Rect2, dim: Array = [], buttons: Array = [], window: float = 0.0) -> NarrationLock:
	var l := NarrationLock.new()
	l._host = host
	l._rect = rect
	l._dim = dim
	l._buttons = buttons
	l._window = window
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(l)
	return l

func _ready() -> void:
	UI.place(self, _rect.position.x, _rect.position.y, _rect.size.x, _rect.size.y)
	if AudioManager.narrator_busy():
		_show()

func _process(dt: float) -> void:
	if _gone:
		return
	_age += dt
	if not _active:
		if AudioManager.narrator_busy():
			_show()
		elif _age > _window:
			_finish(false)
		return
	_calm = 0.0 if AudioManager.narrator_busy() else _calm + dt
	if _calm >= CALM_SECONDS or _age > MAX_SECONDS:
		_finish(true)

func _show() -> void:
	_active = true
	_calm = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	for n in _dim:
		if is_instance_valid(n):
			(n as CanvasItem).create_tween().tween_property(n, "modulate:a", 0.45, 0.2)
	_was_disabled.clear()
	for b in _buttons:
		if is_instance_valid(b):
			_was_disabled.append(b.disabled)
			b.disabled = true
	var cx := _rect.size.x / 2.0
	var cy := _rect.size.y / 2.0 - 20.0
	for k in 2:   # gelombang suara yang membesar
		var ring := UI.panel(self, Color(1, 1, 1, 0.0), cx - 70, cy - 70, 140, 140, 70, Color("8e6bff"), 6)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.pivot_offset = ring.size / 2.0
		var tw := ring.create_tween().set_loops()
		tw.tween_interval(k * 0.6)
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(1.9, 1.9), 1.2).from(Vector2(0.8, 0.8))
		tw.tween_property(ring, "modulate:a", 0.0, 1.2).from(0.9)
		tw.chain().tween_interval(0.01)
	UI.panel(self, Color("8e6bff"), cx - 70, cy - 70, 140, 140, 70, Color.WHITE, 6).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sp := UI.icon(self, Assets.icon("speaker"), cx - 48, cy - 48, 96, 96)
	UI.pulse(sp)
	var pill := UI.panel(self, Color(1, 1, 1, 0.96), cx - 190, cy + 96, 380, 54, 27, Color("c9b6f5"), 4)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.label(self, "Dengarkan dulu, ya...", cx - 190, cy + 96, 380, 54, 28, Color("4b2e83"))
	# tombol Lewati: ketuk sekali untuk melewati penjelasan (suara berhenti, permainan langsung terbuka)
	var skip := UI.button(self, "Lewati", Color("ff9f1c"), cx - 120, cy + 164, 240, 64, 30)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(26, 15)])
	tri.color = Color.WHITE
	tri.position = Vector2(180, 17) * UI.S
	tri.scale = Vector2(UI.S, UI.S)
	skip.add_child(tri)
	skip.pressed.connect(_skip_now)

## Dibuka sendiri saat narator selesai. silent=false: bunyi "pop" dan kilau sebagai tanda "ayo main!".
func _finish(announce: bool) -> void:
	if _gone:
		return
	_gone = true
	for n in _dim:
		if is_instance_valid(n):
			(n as CanvasItem).create_tween().tween_property(n, "modulate:a", 1.0, 0.2)
	for i in _buttons.size():
		if is_instance_valid(_buttons[i]) and i < _was_disabled.size():
			_buttons[i].disabled = _was_disabled[i]
	if announce:
		AudioManager.sfx("pop")
		UI.sparkle_burst(_host, _rect.position.x + _rect.size.x / 2.0, _rect.position.y + _rect.size.y / 2.0 - 20.0, 10)
	queue_free()

## Dibatalkan (misalnya langkah berganti): kembalikan semuanya tanpa tanda.
func cancel() -> void:
	_finish(false)

func _skip_now() -> void:
	AudioManager.stop_voice()
	_finish(true)
