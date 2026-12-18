extends Node
## Autoload: perpindahan halaman dengan transisi sapuan warna pastel + pemilihan musik.

const SCENES := {
	"main": "res://scenes/main/Main.tscn",
	"loading": "res://scenes/loading/LoadingScreen.tscn",
	"class_selection": "res://scenes/menu/ClassSelection.tscn",
	"character_creator": "res://scenes/menu/CharacterCreator.tscn",
	"main_menu": "res://scenes/menu/MainMenu.tscn",
	"settings": "res://scenes/menu/SettingsMenu.tscn",
	"learning_menu": "res://scenes/learning/LearningMenu.tscn",
	"learning_detail": "res://scenes/learning/LearningDetail.tscn",
	"learning_video": "res://scenes/learning/LearningVideo.tscn",
	"learning_listen": "res://scenes/learning/LearningListen.tscn",
	"learning_practice": "res://scenes/learning/LearningPractice.tscn",
	"mission_map": "res://scenes/mission/MissionMap.tscn",
	"level_selection": "res://scenes/mission/LevelSelection.tscn",
	"mission_gameplay": "res://scenes/mission/MissionGameplay.tscn",
	"minigame_menu": "res://scenes/minigame/MiniGameMenu.tscn",
	"match_word": "res://scenes/minigame/MatchWord.tscn",
	"listen_choose": "res://scenes/minigame/ListenChoose.tscn",
	"detective_word": "res://scenes/minigame/DetectiveWord.tscn",
	"tangkap_kata": "res://scenes/minigame/TangkapKata.tscn",
	"memory_game": "res://scenes/minigame/MemoryGame.tscn",
	"collection": "res://scenes/reward/CollectionMenu.tscn",
	"reward": "res://scenes/reward/RewardScreen.tscn",
	"ending": "res://scenes/ending/EndingScreen.tscn"
}
const GAMEPLAY := ["mission_gameplay", "match_word", "listen_choose", "detective_word", "tangkap_kata", "memory_game", "learning_practice"]

var _fade: ColorRect
var _wipes: Array = []   # tiga pita warna yang menyapu layar dari kiri ke kanan
const WIPE_COLORS := [Color("ff8fb8"), Color("ffd35e"), Color("7fd6a0")]
var _busy := false

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color("fff3d6")
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	for c in WIPE_COLORS:
		var r := ColorRect.new()
		r.color = c
		r.visible = false
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(r)
		_wipes.append(r)

## Tiga pita pastel menyapu masuk (menutup layar), halaman diganti, lalu menyapu keluar.
func _wipe(cover: bool) -> void:
	var sz := get_viewport().get_visible_rect().size
	var n := _wipes.size()
	var band := sz.y / float(n)
	var last: Tween = null
	for i in n:
		var r: ColorRect = _wipes[i]
		r.size = Vector2(sz.x + 4.0, band + 2.0)
		r.visible = true
		var x_cover := 0.0
		var x_in := -sz.x - 8.0
		var x_out := sz.x + 8.0
		r.position = Vector2(x_in if cover else x_cover, band * i)
		var tw := create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(r, "position:x", x_cover if cover else x_out, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if cover else Tween.EASE_IN)
		last = tw
	await last.finished
	if not cover:
		for r in _wipes:
			r.visible = false

func go(key: String) -> void:
	if _busy or not SCENES.has(key):
		return
	_busy = true
	AudioManager.sfx("whoosh")
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP   # cegah tap ganda saat transisi
	await _wipe(true)
	VoiceManager.cancel_all()   # hentikan VO & buang callback tertunda sebelum scene diganti
	AudioManager.stop_voice()
	get_tree().change_scene_to_file(SCENES[key])
	AudioManager.play_music("bgm_arcade" if key == "tangkap_kata" else ("bgm_memory" if key == "memory_game" else ("bgm_gameplay" if key in GAMEPLAY else "bgm_menu")))
	await get_tree().process_frame
	await get_tree().process_frame
	await _wipe(false)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
