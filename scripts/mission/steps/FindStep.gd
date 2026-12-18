extends "res://scripts/mission/steps/Step.gd"
## ["f", ajakan, "benar pengecoh pengecoh pengecoh", petunjuk, pesan_selesai]
## "Senter Ajaib": ruangan gelap, senter mengikuti jari/mouse. Benda hanya bisa dipilih bila tersinari.
## Mengetuk tempat gelap memindahkan senter ke sana (anak layar sentuh tidak perlu "menggeser" dulu).

const SPOTS := [Vector2(40, 30), Vector2(360, 20), Vector2(680, 30), Vector2(40, 250), Vector2(360, 260), Vector2(680, 250)]
const OBJ := 160.0
const RADIUS := 128.0
const SHADER := """
shader_type canvas_item;
uniform vec2 light = vec2(400.0, 200.0);
uniform float radius = 150.0;
uniform vec2 area = vec2(880.0, 455.0);
uniform float corner = 36.0;
void fragment() {
	vec2 p = UV * area;
	// Ruangan hampir gelap total; hanya lingkaran senter yang terang dan hangat.
	float a = smoothstep(radius * 0.60, radius * 1.02, distance(p, light));
	vec2 q = abs(p - area * 0.5) - (area * 0.5 - vec2(corner));
	float m = 1.0 - smoothstep(-1.0, 1.0, length(max(q, 0.0)) - corner);
	vec3 dark = vec3(0.01, 0.01, 0.06);
	vec3 lit = vec3(1.0, 0.92, 0.62);
	COLOR = vec4(mix(lit, dark, a), m * mix(0.10, 0.975, a));
}
"""

var _dark: ColorRect
var _mat: ShaderMaterial
var _light := Vector2.ZERO        # posisi senter (piksel, lokal terhadap langkah)
var _target := Vector2.ZERO
var _radius := 128.0
var _demo := true                 # senter berkeliling sendiri sampai pemain menyentuh
var _pin_until := 0
var _t := 0.0
var _torch: Control
var _objs: Array = []

func _ready() -> void:
	say.emit(d[1])
	var objs: Array = Array(String(d[2]).split(" "))
	var right: String = objs[0]
	objs.shuffle()
	var slots: Array = SPOTS.duplicate()
	slots.shuffle()
	for i in objs.size():
		var p: Vector2 = slots[i] + Vector2(randf_range(-14, 14), randf_range(-8, 8))
		var b := card(objs[i], "", p.x, p.y, OBJ, OBJ, Color.WHITE)
		b.set_meta("ok", objs[i] == right)
		if objs[i] == right:
			hint_node = b
		b.pressed.connect(_tap.bind(b))
		_objs.append(b)
	# lapisan gelap (klik menembus lapisan ini)
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_dark = ColorRect.new()
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.material = _mat
	_dark.size = Vector2(880, 455) * UI.S
	add_child(_dark)
	_radius = RADIUS * UI.S
	_light = Vector2(440, 227) * UI.S
	_target = _light
	_mat.set_shader_parameter("area", _dark.size)
	_mat.set_shader_parameter("corner", 36.0 * UI.S)
	_torch = Control.new()
	_torch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_torch)
	_torch.draw.connect(_draw_torch)
	_apply()

## Gambar senter kecil di dekat pusat cahaya (tanpa aset tambahan).
func _draw_torch() -> void:
	var s := UI.S
	_torch.draw_set_transform(Vector2.ZERO, -2.5, Vector2(s, s))
	_torch.draw_rect(Rect2(-6, -10, 62, 20), Color("3b2a6b"), true)
	_torch.draw_rect(Rect2(-6, -10, 62, 20), Color.WHITE, false, 3.0)
	_torch.draw_colored_polygon(PackedVector2Array([Vector2(-6, -10), Vector2(-26, -22), Vector2(-26, 22), Vector2(-6, 10)]), Color("ffc933"))
	_torch.draw_circle(Vector2(-22, 0), 8.0, Color("fff3b0"))

func _apply() -> void:
	_mat.set_shader_parameter("light", _light)
	_mat.set_shader_parameter("radius", _radius)
	_torch.position = _light + Vector2(70, 56) * UI.S

func _process(dt: float) -> void:
	_t += dt
	if _over:
		return
	if _demo:
		_target = Vector2(440 + cos(_t * 0.8) * 300, 227 + sin(_t * 1.25) * 120) * UI.S
	_light = _light.lerp(_target, 1.0 - exp(-12.0 * dt))
	_apply()
	# hanya benda yang tersinari yang bisa disentuh
	for b in _objs:
		var c: Vector2 = b.position + b.size / 2.0
		b.mouse_filter = Control.MOUSE_FILTER_STOP if c.distance_to(_light) < _radius * 0.92 else Control.MOUSE_FILTER_IGNORE

func _input(e: InputEvent) -> void:
	if _over or Time.get_ticks_msec() < _pin_until:
		return
	if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		var local: Vector2 = e.position - global_position
		if Rect2(Vector2.ZERO, _dark.size).has_point(local):
			_demo = false
			_target = local

func reveal() -> void:
	if hint_node and is_instance_valid(hint_node) and not _over and not hint_node.has_meta("pulsed"):
		_demo = false
		_pin_until = Time.get_ticks_msec() + 2500
		_target = hint_node.position + hint_node.size / 2.0
	super.reveal()

func _tap(b: Button) -> void:
	if _over:
		return
	if b.get_meta("ok"):
		UI.jump(b)
		set_process(false)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(r: float) -> void:
			_radius = r
			_apply(), _radius, 900.0 * UI.S, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_torch, "modulate:a", 0.0, 0.3)
		_light = b.position + b.size / 2.0
		_apply()
		AudioManager.sfx("star")
		finish(d[4])
	else:
		UI.shake(b)
		bad.emit(d[3])
