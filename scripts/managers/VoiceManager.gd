extends Node
## Autoload "VoiceManager": pemutar Voice Over narator (satu suara) berdasarkan ID VO.
##
## File dicari di res://Audio/VoiceOver/<Folder>/<ID>.wav (atau .ogg / .mp3):
##   Global/G01..G10   Mission/M01..M05   MiniGame/MG01..MG07
##   Learning/L01..L05 + WORD_*           Level/LEVEL1..4     Reward/R01..R04
##
## Aturan:
##  - VO baru selalu menghentikan VO sebelumnya (tidak bertumpuk), termasuk suara sistem
##    (AudioManager.speak) yang dipakai sebagai cadangan.
##  - Permintaan VO yang sama berulang dalam waktu singkat diabaikan (anti sinyal ganda).
##  - File tidak ada -> peringatan sekali per ID, game tidak crash; fungsi "narrate"
##    otomatis memakai teks cadangan lewat AudioManager.speak seperti sebelumnya.
##  - Pindah scene -> SceneManager memanggil cancel_all().
##  - Bus "Voice" terpisah dari "Music" dan "SFX"; volumenya: Pengaturan > Volume Narator.

signal voice_started(voice_id: String)
signal voice_finished(voice_id: String)
signal _clip_ended

const ROOT := "res://Audio/VoiceOver/"
const EXTENSIONS := ["wav", "ogg", "mp3"]
## Urutan penting: awalan yang lebih panjang diperiksa lebih dulu (MG sebelum M, LEVEL sebelum L).
const PREFIX_FOLDERS := [
	["WORD_", "Learning"], ["SAY_", "Learning"], ["LEVEL", "Level"], ["MG", "MiniGame"],
	["M", "Mission"], ["L", "Learning"], ["G", "Global"], ["R", "Reward"],
]
const REPEAT_GUARD_MS := 400
const SEQUENCE_GAP := 0.5   # jeda antar-VO dalam satu urutan (detik)

var current_id := ""

var _player: AudioStreamPlayer
var _paths := {}
var _streams := {}
var _warned := {}
var _once := {}
var _token := 0
var _seq_active := false
var _seq_key := ""
var _seq_ms := -10000
var _last_id := ""
var _last_ms := -10000
var _level_intro_done := 0
var _idle_callbacks: Array[Callable] = []
var _idle_calm := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Voice") == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Voice")
		AudioServer.set_bus_send(idx, "Master")
	_player = AudioStreamPlayer.new()
	_player.bus = "Voice"
	add_child(_player)
	_player.finished.connect(_on_player_finished)

# ---------- Pencarian file ----------
static func folder_for(voice_id: String) -> String:
	for pf in PREFIX_FOLDERS:
		if voice_id.begins_with(pf[0]):
			return pf[1]
	return ""

func voice_path(voice_id: String) -> String:
	if _paths.has(voice_id):
		return _paths[voice_id]
	var path := ""
	var folder := folder_for(voice_id)
	if folder != "":
		for ext in EXTENSIONS:
			var p := "%s%s/%s.%s" % [ROOT, folder, voice_id, ext]
			if ResourceLoader.exists(p):
				path = p
				break
	_paths[voice_id] = path
	return path

func has_voice(voice_id: String) -> bool:
	return voice_path(voice_id) != ""

## ID kata sopan -> ID VO penjelasannya, mis. "terima_kasih" -> "WORD_TERIMA_KASIH".
static func word_voice_id(word: String) -> String:
	return "WORD_" + word.strip_edges().to_upper().replace(" ", "_")

func _stream(voice_id: String) -> AudioStream:
	if _streams.has(voice_id):
		return _streams[voice_id]
	var path := voice_path(voice_id)
	var s: AudioStream = null
	if path == "":
		_warn_once(voice_id, "[VoiceManager] File VO '%s' tidak ditemukan di %s%s/ (dilewati)." % [voice_id, ROOT, folder_for(voice_id)])
	else:
		s = load(path) as AudioStream
		if s == null:
			_warn_once(voice_id, "[VoiceManager] File VO '%s' gagal dimuat: %s" % [voice_id, path])
	_streams[voice_id] = s
	return s

func _warn_once(key: String, msg: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(msg)

# ---------- Volume ----------
func get_voice_volume() -> float:
	return float(SaveManager.data.get("voice_volume", 0.9))

func set_voice_volume(volume: float) -> void:
	AudioManager.set_voice_volume(clampf(volume, 0.0, 1.0))

# ---------- Pemutaran satu klip ----------
func is_voice_playing() -> bool:
	return _player != null and _player.playing

## True bila ada VO yang sedang berjalan, urutan VO yang belum selesai, atau suara cadangan
## (rekaman per kalimat / TTS) yang masih bicara. Dipakai agar suara tidak pernah bertumpuk.
func is_busy() -> bool:
	return is_voice_playing() or _seq_active or AudioManager.legacy_busy()

func play_voice(voice_id: String, force: bool = false) -> bool:
	var now := Time.get_ticks_msec()
	if not force and voice_id == current_id and is_voice_playing():
		return true
	if not force and voice_id == _last_id and now - _last_ms < REPEAT_GUARD_MS:
		return is_voice_playing()
	_halt(false, false)
	var ok := _start_clip(voice_id)
	if not ok:
		_flush_idle()
	return ok

func _start_clip(voice_id: String) -> bool:
	if get_voice_volume() <= 0.0:
		return false
	var s := _stream(voice_id)
	if s == null:
		return false
	_player.stream = s
	_player.play()
	current_id = voice_id
	_last_id = voice_id
	_last_ms = Time.get_ticks_msec()
	voice_started.emit(voice_id)
	return true

func _on_player_finished() -> void:
	var finished_id := current_id
	current_id = ""
	voice_finished.emit(finished_id)
	_clip_ended.emit()
	if not _seq_active:
		_flush_idle()

# ---------- Urutan VO ----------
## Memutar beberapa VO berurutan. on_done dipanggil setelah semua selesai (atau langsung
## bila semua file tidak ada). Jika dihentikan/diganti, on_done tidak dipanggil.
func play_sequence(ids: Array, on_done: Callable = Callable(), force: bool = false) -> void:
	var key := ",".join(PackedStringArray(ids))
	var now := Time.get_ticks_msec()
	if not force and key == _seq_key and (is_busy() or now - _seq_ms < REPEAT_GUARD_MS):
		return
	_halt(false, false)
	_seq_key = key
	_seq_ms = now
	_run_sequence(ids.duplicate(), on_done, _token)

func _run_sequence(ids: Array, on_done: Callable, token: int) -> void:
	_seq_active = true
	for i in ids.size():
		if token != _token:
			return
		if _start_clip(String(ids[i])):
			await _clip_ended
			if token != _token:
				return
			if i < ids.size() - 1:
				await get_tree().create_timer(SEQUENCE_GAP).timeout
				if token != _token:
					return
	if token != _token:
		return
	_seq_active = false
	if on_done.is_valid():
		on_done.call()
	_flush_idle()

## Narasi dengan cadangan:
##  - Bila (sebagian) file VO dari `ids` ada: putar urutannya, lalu ucapkan `text_after_voice`
##    (jika tidak kosong) lewat AudioManager.speak(text, key).
##  - Bila tidak ada satu pun file: perilaku lama, AudioManager.speak(text_if_no_voice, key).
func narrate(ids: Array, text_if_no_voice: String = "", text_after_voice: String = "", key: String = "") -> void:
	var avail: Array = []
	for id in ids:
		if has_voice(String(id)):
			avail.append(id)
	if avail.is_empty():
		if text_if_no_voice != "":
			AudioManager.speak(text_if_no_voice, key)
		return
	var after := Callable()
	if text_after_voice != "":
		after = func() -> void: AudioManager.speak(text_after_voice, key)
	play_sequence(avail, after)

## Seperti narrate, tetapi bila file VO ada maka hanya diputar sekali per sesi untuk `once_key`.
func narrate_once(once_key: String, ids: Array, text_if_no_voice: String = "", text_after_voice: String = "", key: String = "") -> void:
	for id in ids:
		if has_voice(String(id)):
			if first_time(once_key):
				narrate(ids, text_if_no_voice, text_after_voice, key)
			return
	narrate(ids, text_if_no_voice, text_after_voice, key)

## True hanya pada panggilan pertama untuk key ini (selama aplikasi berjalan).
func first_time(once_key: String) -> bool:
	if _once.has(once_key):
		return false
	_once[once_key] = true
	return true

# ---------- Pembuka level ----------
func play_level_intro(level: int) -> void:
	if level == _level_intro_done:
		return
	_level_intro_done = level
	play_sequence(["LEVEL%d" % level])

## Dipanggil saat pemain kembali ke peta supaya pembuka level boleh diputar lagi.
func reset_level_intro() -> void:
	_level_intro_done = 0

# ---------- Menunggu hening ----------
## Menjalankan cb setelah VO selesai. Bila tidak ada VO berjalan, cb dipanggil langsung.
## Callback dibuang saat pindah scene (cancel_all).
func run_when_idle(cb: Callable) -> void:
	if is_busy():
		_idle_callbacks.append(cb)
	else:
		cb.call()

func _process(dt: float) -> void:
	# Narator cadangan (TTS/rekaman kalimat) tidak punya sinyal selesai: periksa berkala.
	if _idle_callbacks.is_empty():
		_idle_calm = 0.0
		return
	if is_busy():
		_idle_calm = 0.0
		return
	_idle_calm += dt
	if _idle_calm >= 0.15:
		_idle_calm = 0.0
		_flush_idle()

func _flush_idle() -> void:
	if _idle_callbacks.is_empty() or is_busy():
		return
	var cbs := _idle_callbacks.duplicate()
	_idle_callbacks.clear()
	for cb in cbs:
		if cb.is_valid():
			cb.call()

# ---------- Berhenti ----------
## Menghentikan semua VO (termasuk suara sistem cadangan).
func stop_voice() -> void:
	_halt(false, true)
	AudioManager.stop_legacy_voice()

## Dipanggil AudioManager.stop_voice(): hentikan VO + urutan; callback tertunda tetap dijalankan
## agar alur permainan (mis. dialog) tidak macet.
func interrupt() -> void:
	_halt(false, true)

## Dipanggil sebelum pindah scene: hentikan semuanya dan buang callback tertunda.
func cancel_all() -> void:
	_halt(true, false)
	AudioManager.stop_legacy_voice()

func _halt(drop_pending: bool, flush_pending: bool) -> void:
	_token += 1
	_seq_active = false
	if _player != null and _player.playing:
		_player.stop()
	AudioManager.stop_legacy_voice()   # satu suara pada satu waktu: suara cadangan ikut berhenti
	current_id = ""
	_clip_ended.emit()
	if drop_pending:
		_idle_callbacks.clear()
	elif flush_pending:
		_flush_idle.call_deferred()
