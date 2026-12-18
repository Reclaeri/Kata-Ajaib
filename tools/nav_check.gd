extends SceneTree
## Uji navigasi Tahap 9: godot --headless --path . --script res://tools/nav_check.gd
## Memastikan setiap scene terdaftar bisa dimuat, setiap target navigasi di script ada,
## semua scene dapat dicapai dari layar awal, dan tidak ada jalan buntu (selalu bisa kembali ke Menu Utama).
func _init() -> void:
	var scenes := {}
	var sc_re := RegEx.new()
	sc_re.compile("\"(\\w+)\":\\s*\"(res://scenes/[^\"]+)\"")
	for m in sc_re.search_all(FileAccess.get_file_as_string("res://scripts/managers/SceneManager.gd")):
		scenes[m.get_string(1)] = m.get_string(2)
	var fails := 0
	var edges := {}
	var key_re := RegEx.new()
	key_re.compile("\"([a-z_]+)\"")
	var script_re := RegEx.new()
	script_re.compile("path=\"(res://[^\"]+\\.gd)\"")
	var ext_re := RegEx.new()
	ext_re.compile("(?m)^extends\\s+\"?([^\"\\s]+)\"?")
	var classes := _class_map()
	for k in scenes:
		var tscn := FileAccess.get_file_as_string(scenes[k])
		if tscn == "":
			print("GAGAL: file scene tidak ada: ", scenes[k])
			fails += 1
			continue
		edges[k] = []
		# script scene + script induknya (mis. MiniGameBase) dipindai untuk tautan navigasi
		var todo: Array = []
		var sm := script_re.search(tscn)
		if sm:
			todo.append(sm.get_string(1))
		var done := {}
		while not todo.is_empty():
			var p: String = todo.pop_back()
			if done.has(p):
				continue
			done[p] = true
			var text := FileAccess.get_file_as_string(p)
			var em := ext_re.search(text)
			if em:
				var base := em.get_string(1)
				if base.begins_with("res://"):
					todo.append(base)
				elif classes.has(base):
					todo.append(classes[base])
			for line in text.split("\n"):
				for m in key_re.search_all(line):
					var t: String = m.get_string(1)
					if scenes.has(t) and t != k and not edges[k].has(t):
						edges[k].append(t)
	# Target navigasi di semua script harus terdaftar.
	var go_re := RegEx.new()
	go_re.compile("(?:SceneManager\\.go(?:\\.bind)?|back_button)\\((?:self, )?\"([a-zA-Z_]+)\"")
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for fn in DirAccess.get_files_at(d):
			if not fn.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(d + "/" + fn)
			for m in go_re.search_all(text):
				if not scenes.has(m.get_string(1)):
					print("GAGAL: target navigasi tidak terdaftar '%s' di %s/%s" % [m.get_string(1), d, fn])
					fails += 1
	# Dapat dicapai dari layar awal.
	var seen := {"loading": true}
	var q: Array = ["loading"]
	edges["main"] = ["loading"]
	edges["loading"] = ["class_selection", "character_creator"] if not edges.has("loading") else edges["loading"]
	while not q.is_empty():
		var cur: String = q.pop_front()
		for t in edges.get(cur, []):
			if not seen.has(t):
				seen[t] = true
				q.append(t)
	for k in scenes:
		if not seen.has(k) and k != "main":
			print("GAGAL: scene tidak bisa dicapai dari layar awal: ", k)
			fails += 1
	# Tanpa jalan buntu: dari tiap scene harus ada jalur ke main_menu.
	for k in scenes:
		if k in ["main", "loading", "main_menu"]:
			continue
		var s2 := {k: true}
		var q2: Array = [k]
		var found := false
		while not q2.is_empty() and not found:
			var c2: String = q2.pop_front()
			for t in edges.get(c2, []):
				if t == "main_menu":
					found = true
				elif not s2.has(t):
					s2[t] = true
					q2.append(t)
		if not found:
			print("GAGAL: jalan buntu (tidak ada jalur ke main_menu): ", k)
			fails += 1
	print("NAVIGASI: %d scene, %d tautan, GAGAL: %d" % [scenes.size(), _count(edges), fails])
	quit(1 if fails > 0 else 0)

func _count(e: Dictionary) -> int:
	var n := 0
	for k in e:
		n += (e[k] as Array).size()
	return n

func _class_map() -> Dictionary:
	var out := {}
	var dirs := ["res://scripts"]
	var cn := RegEx.new()
	cn.compile("(?m)^class_name\\s+(\\w+)")
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for fn in DirAccess.get_files_at(d):
			if fn.ends_with(".gd"):
				var m := cn.search(FileAccess.get_file_as_string(d + "/" + fn))
				if m:
					out[m.get_string(1)] = d + "/" + fn
	return out
