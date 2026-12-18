class_name CharacterAvatar
extends RefCounted
## Karakter pemain + lapisan aksesori. Aksesori menjadi anak dari gambar karakter, jadi ikut
## bergerak, membesar, dan bergoyang bersama karakter. Dipakai Character Creator dan halaman lain.

## Membuat karakter (dengan bayangan) lalu memasang aksesori yang dipilih.
static func build(parent: Node, ch: String, equipped: Dictionary, cx: float, bottom: float, h: float) -> TextureRect:
	var t := UI.character(parent, ch, cx, bottom, h)
	apply(t, equipped)
	return t

## Pasang ulang semua aksesori (aksesori yang tidak dipilih tidak dibuat sama sekali).
static func apply(t: TextureRect, equipped: Dictionary) -> void:
	for c in t.get_children():
		if c.has_meta("acc_layer"):
			t.remove_child(c)
			c.queue_free()
	var ch := str(t.get_meta("cname", "bimo"))
	var order: Array = ["tas"]
	order.append_array(AccessoryData.LAYER_ORDER)
	for cat in order:
		var id := str(equipped.get(cat, ""))
		if id == "":
			continue
		var item := AccessoryData.by_id(id)
		if item.is_empty():
			continue
		var tex := Assets.load_tex(AccessoryData.path_of(item))
		if tex == null:
			continue
		var a := AccessoryData.anchor_for(ch, str(item["anchor"]))
		var w := a.z * t.size.x
		var h := w * float(tex.get_height()) / float(tex.get_width())
		var r := TextureRect.new()
		r.set_meta("acc_layer", cat)
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(w, h)
		r.position = Vector2(a.x * t.size.x - w / 2.0, a.y * t.size.y - h / 2.0)
		r.show_behind_parent = (cat == "tas")   # tas sekolah di belakang badan
		t.add_child(r)
