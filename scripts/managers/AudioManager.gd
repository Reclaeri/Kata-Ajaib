extends Node
## Autoload: musik, efek suara, voice over. Tidak error jika file audio belum ada.
## Musik: assets/audio/bgm_menu.mp3, bgm_gameplay.mp3
## Efek:  assets/audio/click.mp3, correct.mp3, wrong.mp3, reward.mp3, level_complete.mp3
## Voice: assets/voice/<kunci>.mp3  (tolong, terima_kasih, maaf, permisi, misi_1_1, ...)
## Bila file voice tidak ada, dipakai Text-to-Speech bahasa Indonesia milik sistem (jika tersedia).
## Voice Over narator terjadwal (ID G01, M01, LEVEL1, ...) dikelola VoiceManager.gd; keduanya
## memakai bus "Voice" dan saling menghentikan agar tidak bertumpuk.

## Audio baru (v2). Bila file kj_* ada dipakai lebih dulu; jika tidak, kembali ke nama lama.
const NEW_PREFIX := "kj_"
const MUSIC_DB := -3.0        # level dasar musik latar
const DUCK_DB := -9.0         # musik mengecil sedikit saat narator berbicara
const CROSSFADE := 0.9
## Level dasar tiap efek (dB). Efek tombol dibuat pelan; efek hadiah boleh lebih jelas.
const SFX_DB := {"click": -5.0, "pop": -5.0, "back": -5.0, "whoosh": -9.0, "pickup": -4.0, "drop": -3.0, "puzzle": -3.0,
	"correct": -2.0, "wrong": -4.0, "star": -3.0, "mission_complete": -2.0, "reward": -2.0, "unlock": -3.0,
	"hover": -14.0, "minigame_start": -3.0, "minigame_complete": -2.0, "level_complete": -2.0}
## Efek ringan ini tidak boleh menutupi narator.
const SFX_QUIET_TALKING := ["hover", "click", "pop", "back", "whoosh", "pickup", "drop", "puzzle"]

var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer
var _duck := 0.0              # 0 = normal, 1 = penuh mengecil
var _music_tw: Tween
var _voice: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _cache := {}
var _music_name := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # suara tombol tetap terdengar di menu jeda
	for b in ["Music", "SFX", "Voice"]:
		_ensure_bus(b)
	_music = _make_player("Music")
	_music_old = _make_player("Music")
	_voice = _make_player("Voice")
	for i in 6:
		_sfx_pool.append(_make_player("SFX"))
	_music.volume_db = MUSIC_DB
	apply_settings()

func _process(delta: float) -> void:
	# musik latar otomatis mengecil saat narator/voice sedang bicara, lalu naik lagi
	var talking: bool = _voice.playing or VoiceManager.is_busy()
	_duck = move_toward(_duck, 1.0 if talking else 0.0, delta * (4.0 if talking else 1.2))
	var db := MUSIC_DB + DUCK_DB * _duck
	if _music_tw == null or not _music_tw.is_running():
		_music.volume_db = db

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _ensure_bus(n: String) -> void:
	if AudioServer.get_bus_index(n) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, n)
	AudioServer.set_bus_send(idx, "Master")

func _find(file_name: String) -> String:
	for nm in [NEW_PREFIX + file_name, file_name]:
		var found := _find_exact(nm)
		if found != "":
			return found
	return ""

func _find_exact(file_name: String) -> String:
	for dir in Assets.AUDIO_DIRS:
		for ext in ["mp3", "ogg", "wav"]:
			var p: String = dir % ("%s.%s" % [file_name, ext])
			if ResourceLoader.exists(p):
				return p
	return ""

func _stream(file_name: String, loop: bool = false) -> AudioStream:
	var key := "%s|%s" % [file_name, loop]
	if _cache.has(key):
		return _cache[key]
	var path := _find(file_name)
	var s: AudioStream = null
	if path != "":
		s = load(path) as AudioStream
		if s != null and loop:
			if s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_end = s.data.size() / (4 if s.stereo else 2)
			elif "loop" in s:
				s.loop = true
	_cache[key] = s
	return s

# ---------- Pengaturan ----------
func apply_settings() -> void:
	var d: Dictionary = SaveManager.data
	_set_bus("Music", float(d["music_volume"]), not bool(d["music_on"]))
	_set_bus("SFX", float(d["sfx_volume"]), not bool(d["sfx_on"]))
	_set_bus("Voice", float(d["voice_volume"]), false)
	if bool(d["music_on"]):
		if _music.stream != null and not _music.playing:
			_music.play()
	else:
		_music.stop()

func _set_bus(n: String, vol: float, muted: bool) -> void:
	var i := AudioServer.get_bus_index(n)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vol, 0.0001)))
	AudioServer.set_bus_mute(i, muted or vol <= 0.0)

func set_music_enabled(v: bool) -> void:
	SaveManager.data["music_on"] = v
	SaveManager.save_data()
	apply_settings()

func set_sfx_enabled(v: bool) -> void:
	SaveManager.data["sfx_on"] = v
	SaveManager.save_data()
	apply_settings()

func set_music_volume(v: float) -> void:
	SaveManager.data["music_volume"] = v
	SaveManager.save_data()
	apply_settings()

func set_sfx_volume(v: float) -> void:
	SaveManager.data["sfx_volume"] = v
	SaveManager.save_data()
	apply_settings()

func set_voice_volume(v: float) -> void:
	SaveManager.data["voice_volume"] = v
	SaveManager.save_data()
	apply_settings()

# ---------- Pemutaran ----------
func play_music(track: String) -> void:
	if track == _music_name and _music.playing:
		return
	_music_name = track
	var s := _stream(track, true)
	if _music_tw != null:
		_music_tw.kill()
	# musik lama memudar keluar, musik baru memudar masuk (crossfade)
	_music_old.stop()
	if _music.playing and _music.stream != null:
		_music_old.stream = _music.stream
		_music_old.volume_db = _music.volume_db
		_music_old.play(_music.get_playback_position())
		var fo := _music_old.create_tween()
		fo.tween_property(_music_old, "volume_db", -60.0, CROSSFADE)
		fo.tween_callback(_music_old.stop)
	_music.stop()
	_music.stream = s
	if s != null and bool(SaveManager.data["music_on"]):
		_music.volume_db = -60.0
		_music.play()
		_music_tw = _music.create_tween()
		_music_tw.tween_property(_music, "volume_db", MUSIC_DB + DUCK_DB * _duck, CROSSFADE)

## Jeda/lanjut musik latar (dipakai saat video diputar).
func pause_music(paused: bool) -> void:
	_music.stream_paused = paused

func stop_music() -> void:
	_music_name = ""
	_music.stop()
	_music_old.stop()

func sfx(sfx_name: String, pitch: float = 1.0) -> void:
	if not bool(SaveManager.data["sfx_on"]):
		return
	var s := _stream(sfx_name)
	if s == null:
		return
	var p := _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	p.stream = s
	# klik/pop dibuat sedikit berbeda tiap kali agar terdengar hidup
	var jitter := randf_range(0.96, 1.06) if sfx_name in ["click", "pop"] else 1.0
	p.pitch_scale = pitch * jitter
	p.volume_db = float(SFX_DB.get(sfx_name, -3.0)) - (7.0 if (_voice.playing or VoiceManager.is_busy()) and sfx_name in SFX_QUIET_TALKING else 0.0)
	p.play()

## Dentingan naik untuk rangkaian jawaban benar berturut-turut (0, 1, 2, ...).
func sfx_combo(step: int) -> void:
	sfx("correct", pow(1.0594631, float(clampi(step, 0, 4)) * 2.0))

## Hentikan semua suara narator: VO terjadwal (VoiceManager) dan suara cadangan.
func stop_voice() -> void:
	VoiceManager.interrupt()
	stop_legacy_voice()

## True selama narator masih bicara: klip VO, urutan VO, rekaman per kalimat, atau TTS sistem.
func narrator_busy() -> bool:
	return VoiceManager.is_busy() or legacy_busy()

## True selama pemutar voice lama (rekaman per kalimat) atau TTS sistem masih bicara.
func legacy_busy() -> bool:
	if _voice != null and _voice.playing:
		return true
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and DisplayServer.tts_is_speaking()

## Hanya menghentikan pemutar voice lama (assets/voice) dan TTS sistem.
func stop_legacy_voice() -> void:
	_voice.stop()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()

## Memutar voice over. Voice sebelumnya selalu dihentikan agar tidak bertumpuk.
func speak(text: String, key: String = "") -> void:
	stop_voice()
	if float(SaveManager.data["voice_volume"]) <= 0.0:
		return
	if key != "":
		var s := _stream(key)
		if s != null:
			_voice.stream = s
			_voice.play()
			return
	# VO rekaman per kalimat (dibuat tools/buat_semua_vo.py, nama file = md5 teks)
	for ext in ["wav", "ogg", "mp3"]:
		var p := "res://Audio/VoiceOver/Text/%s.%s" % [text.md5_text(), ext]
		if ResourceLoader.exists(p):
			_voice.stream = load(p)
			_voice.play()
			return
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("id")
		if voices.is_empty():
			return
		DisplayServer.tts_speak(text, voices[0], int(float(SaveManager.data["voice_volume"]) * 100.0), 1.0, 1.15)

func stop_all() -> void:
	stop_voice()
	_music.stop()
	for p in _sfx_pool:
		p.stop()
