class_name DetectiveData
extends RefCounted
## Bank soal mini game "Detektif Kata Ajaib". Semua isi soal ada di sini, bukan di script UI.
##
## Menambah soal  : salin satu blok di ITEMS, ganti id, video, correct_answer (dan word_id).
## Mengganti video: timpa file di VIDEO_DIR dengan nama yang sama (format Ogg Theora, .ogv).
## Panduan lengkap: docs/DETEKTIF_KATA_AJAIB.md
##
## Catatan format video: Godot 4 hanya memutar Ogg Theora (.ogv) bawaan. File .mp4 tidak bisa
## dibuka VideoStreamPlayer, jadi keempat video sumber sudah di-transcode (bukan sekadar ganti
## ekstensi) ke .ogv Theora + Vorbis.

const VIDEO_DIR := "res://assets/video/"
const QUESTION := "Kata apa yang sebaiknya diucapkan?"

## Urutan pilihan tetap (sama persis tiap soal) agar anak terbiasa. Ubah ke true untuk mengacak
## urutan tombol di setiap soal.
const SHUFFLE_OPTIONS := false

const OPTIONS := ["Tolong", "Terima Kasih", "Maaf", "Permisi"]

## Nama pilihan -> id kata di GameData.WORDS (dipakai untuk warna tombol agar sama dengan Belajar Kata).
const OPTION_IDS := {"Tolong": "tolong", "Terima Kasih": "terima_kasih", "Maaf": "maaf", "Permisi": "permisi"}
## Warna cadangan bila GameData.WORDS tidak punya warna untuk kata tersebut.
const FALLBACK_COLORS := {"Tolong": "3d8bff", "Terima Kasih": "ff6fa5", "Maaf": "ff9f1c", "Permisi": "2fb36d"}

## Field tiap soal:
##   id              pengenal unik soal
##   video           jalur video (res://...)
##   aspect          lebar/tinggi video; dipakai sebelum video mulai, lalu disesuaikan otomatis
##                   dengan ukuran sebenarnya
##   question        teks pertanyaan setelah video selesai
##   correct_answer  harus sama persis dengan salah satu isi options
##   options         pilihan jawaban
##   vo_question     VO setelah video selesai (G04 = "Pilih jawaban yang paling tepat!")
##   vo_correct      VO jawaban benar (G05)
##   vo_wrong        VO jawaban salah (G06)
##   sfx_correct / sfx_wrong   nama efek di AudioManager
##   situation       catatan situasi video (dokumentasi, tidak ditampilkan ke anak)
## VO petunjuk mini game (G02) dan VO penyelesaian (R01) berlaku untuk seluruh sesi, lihat
## INTRO_VO dan FINISH_VO di bawah.
const ITEMS := [
	{
		"id": "detective_tolong",
		"video": "res://assets/video/detective_tolong.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Tolong",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Bimo kesulitan membawa tumpukan buku di perpustakaan, meminta bantuan lewat gerakan tubuh; temannya membantu membawa buku.",
	},
	{
		"id": "detective_terima_kasih",
		"video": "res://assets/video/detective_terima_kasih.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Terima Kasih",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Sinta menerima bunga kertas buatan tangan dari temannya dan menunjukkan wajah senang.",
	},
	{
		"id": "detective_maaf",
		"video": "res://assets/video/detective_maaf.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Maaf",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Raka tidak sengaja menyenggol menara balok temannya hingga roboh, menyesal, lalu membantu menyusun kembali.",
	},
	{
		"id": "detective_permisi",
		"video": "res://assets/video/detective_permisi.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Permisi",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Dita ingin lewat di depan pintu kelas, menunggu dua anak yang berbincang, lalu meminta izin dengan gerakan tangan.",
	},
	{
		"id": "detective_tolong_2",
		"video": "res://assets/video/detective_tolong_2.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Tolong",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak laki-laki di perpustakaan tidak sampai mengambil buku di rak tinggi, lalu temannya membantu.",
	},
	{
		"id": "detective_tolong_3",
		"video": "res://assets/video/detective_tolong_3.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Tolong",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Riko membawa tumpukan buku yang berat, meminta bantuan Dinda, lalu Dinda ikut membawakan.",
	},
	{
		"id": "detective_terima_kasih_2",
		"video": "res://assets/video/detective_terima_kasih_2.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Terima Kasih",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Pensil anak laki-laki jatuh berserakan, teman perempuannya membantu memungut, ia tersenyum dan mengacungkan jempol.",
	},
	{
		"id": "detective_terima_kasih_3",
		"video": "res://assets/video/detective_terima_kasih_3.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Terima Kasih",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak perempuan menerima kartu ucapan buatan tangan dari temannya dan tersenyum senang.",
	},
	{
		"id": "detective_maaf_2",
		"video": "res://assets/video/detective_maaf_2.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Maaf",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak laki-laki tidak sengaja menginjak gambar temannya hingga sobek, lalu merapatkan tangan menyesal.",
	},
	{
		"id": "detective_maaf_3",
		"video": "res://assets/video/detective_maaf_3.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Maaf",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak perempuan membawa buku bertabrakan dengan temannya di lorong; temannya kesakitan, ia terlihat menyesal.",
	},
	{
		"id": "detective_permisi_2",
		"video": "res://assets/video/detective_permisi_2.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Permisi",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak laki-laki menunggu guru yang sedang menulis, lalu mengangkat tangan untuk menarik perhatian dengan sopan.",
	},
	{
		"id": "detective_permisi_3",
		"video": "res://assets/video/detective_permisi_3.ogv",
		"aspect": 16.0 / 9.0,
		"question": QUESTION,
		"correct_answer": "Permisi",
		"options": OPTIONS,
		"vo_question": ["G04"],
		"vo_correct": ["G05"],
		"vo_wrong": ["G06"],
		"sfx_correct": "correct",
		"sfx_wrong": "wrong",
		"situation": "Anak perempuan ingin lewat pintu yang terhalang dua anak, mereka bergeser, lalu ia lewat.",
	},
]

## Satu sesi = SESSION_SIZE video: satu per kata (acak dari video kata itu), jadi keempat kata selalu muncul.
## Video yang baru dipakai di sesi sebelumnya dihindari selama masih ada pilihan lain.
const SESSION_SIZE := 4
## Jumlah soal per kelas (kelas 1 paling sedikit, kelas 3 paling banyak).
const SESSION_BY_CLASS := [3, 4, 5]
static var _last_session: Array = []

const INTRO_VO := ["G02"]        # "Perhatikan situasinya baik-baik, ya!"
const FINISH_VO := ["R01"]       # "Selamat! Kamu berhasil menyelesaikan misi!"
const FINISH_VO_BONUS := ["R01", "R02"]

const TEXT_INTRO := "Ayo amati video dan temukan kata sopan yang tepat!"
const TEXT_CORRECT := "Hebat! Kamu memilih kata yang tepat!"
const TEXT_WRONG := "Belum tepat, ayo amati lagi!"

static func video_exists(item: Dictionary) -> bool:
	return ResourceLoader.exists(String(item["video"]))

## Soal yang file videonya ada. Urutan sesuai ITEMS; pengacakan dilakukan oleh mini game.
static func playable_items() -> Array:
	var res: Array = []
	for it in ITEMS:
		if video_exists(it):
			res.append(it)
	return res

## Pilih video untuk satu sesi dari `pool` (hasil playable_items). Hasilnya diacak; video pertama
## tidak sama dengan video pertama sesi sebelumnya bila memungkinkan.
static func pick_session(pool: Array, rng: RandomNumberGenerator = null, size: int = SESSION_SIZE) -> Array:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var by_word := {}
	for it in pool:
		var w := String(it["correct_answer"])
		if not by_word.has(w):
			by_word[w] = []
		by_word[w].append(it)
	var picked: Array = []
	for w in OPTIONS:
		var group: Array = by_word.get(w, [])
		if group.is_empty():
			continue
		var fresh: Array = group.filter(func(x: Dictionary) -> bool: return not _last_session.has(String(x["id"])))
		var src: Array = fresh if not fresh.is_empty() else group
		picked.append(src[r.randi_range(0, src.size() - 1)])
	# Bila ada kata tanpa video, isi dari sisa pool agar sesi tetap utuh.
	var rest: Array = pool.filter(func(x: Dictionary) -> bool: return not picked.has(x))
	while picked.size() < mini(size, pool.size()) and not rest.is_empty():
		var j := r.randi_range(0, rest.size() - 1)
		picked.append(rest[j])
		rest.remove_at(j)
	for i in range(picked.size() - 1, 0, -1):   # acak (Fisher-Yates) dengan rng yang sama
		var k := r.randi_range(0, i)
		var t = picked[i]
		picked[i] = picked[k]
		picked[k] = t
	if picked.size() > 1 and not _last_session.is_empty() and String(picked[0]["id"]) == String(_last_session[0]):
		var j2 := r.randi_range(1, picked.size() - 1)
		var t2 = picked[0]
		picked[0] = picked[j2]
		picked[j2] = t2
	if picked.size() > size:   # kelas rendah: sesi lebih pendek, kata yang dibuang acak
		picked = picked.slice(0, size)
	_last_session = picked.map(func(x: Dictionary) -> String: return String(x["id"]))
	return picked

## Jalur video yang tidak ditemukan (untuk pesan error mode pengembangan).
static func missing_videos() -> Array:
	var res: Array = []
	for it in ITEMS:
		if not video_exists(it):
			res.append(String(it["video"]))
	return res
