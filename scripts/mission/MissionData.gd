class_name MissionData
extends RefCounted
## Konten cerita & misi PER KELAS. Satu cerita = satu misi mandiri dengan lokasi, tokoh, dan
## tantangannya sendiri. Akses lewat MissionData.story(kelas, level, misi).
##
## Format cerita (K2/K3): [judul, lokasi, background, tokoh_utama, tokoh_lain, petunjuk, [langkah...]]
## Jenis langkah (lihat scripts/mission/steps/):
##   c  pilih tindakan / pahami situasi  [c, cerita, [obj, pilihan, reaksi] x3-4]  (yang pertama = benar)
##      obj "@bimo:bingung" = tokoh dengan ekspresi tertentu -> dipakai untuk soal "memahami ekspresi"
##   d  aksi mini (tahan/ketuk/gosok/putar lalu antar)   [d, ajakan, "benda>tujuan ...", pesan_selesai]
##   s  susun kalimat [s, ajakan, "Kata|kata|...", kalimat_jadi]
##   (Karakter pilihan pemain otomatis menjadi tokoh utama: lihat _with_player; data di bawah tetap ditulis dengan tokoh bawaan.)
##   t  lengkapi percakapan [t, [[nama, ucapan]...], kata_benar, reaksi, (jumlah_pilihan 3|4)]
##   f  cari objek    [f, ajakan, "benar pengecoh pengecoh ...", petunjuk, pesan_selesai]
## Kelas 1: situasi sederhana, 1-3 langkah, dialog pendek, 3 pilihan, petunjuk jelas.
## Kelas 2: situasi lebih bervariasi, 2-3 langkah, mulai memahami alasan (ekspresi + tindakan).
## Kelas 3: situasi sosial kompleks, 3-4 langkah, dialog 4 baris, 4 pilihan, perlu menimbang perasaan.

## ---- Misi Utama: 4 misi per level, masing-masing SATU jenis aktivitas ----
## Nomor misi (1..4) = jenis aktivitas tetap; letaknya di layar pilih misi diacak (lihat LevelSelection).
## Isi tiap misi diambil acak dari kumpulan cerita level itu pada kelas yang sedang dimainkan.
const MISSIONS_PER_LEVEL := 4
const MISSION_KINDS := ["c", "s", "t", "f"]
const MISSION_INFO := {
	"c": {"name": "Balon Kata", "desc": "Ketuk balon yang tepat", "color": "ff6f91"},
	"s": {"name": "Kereta Kata", "desc": "Susun kata jadi kalimat", "color": "2f9bff"},
	"t": {"name": "Chat Ajaib", "desc": "Lengkapi percakapan", "color": "3ec46d"},
	"f": {"name": "Senter Ajaib", "desc": "Cari benda dengan senter", "color": "8e6bff"},
}
static var _last_pick := {}   # "kelas_level_jenis" -> indeks pilihan terakhir (agar tidak berulang beruntun)

static func kind_of(mi: int) -> String:
	return MISSION_KINDS[clampi(mi, 1, MISSIONS_PER_LEVEL) - 1]

static func kind_name(mi: int) -> String:
	return str(MISSION_INFO[kind_of(mi)]["name"])

## Satu misi = satu langkah dari jenis tertentu, diambil acak dari cerita level ini. Format sama dengan story().
## Bila level ini pada kelas tersebut tidak punya langkah jenis itu (mis. Senter di Kelas 3 Level 1),
## dipakai langkah level yang sama dari kelas lain (kata sopan yang dipelajari tetap sama).
static func mission(cls: int, lv: int, mi: int, player: String = "") -> Dictionary:
	var kind := kind_of(mi)
	var classes: Array = [clampi(cls, 1, 3)]
	for c in [2, 1, 3]:
		if not classes.has(c):
			classes.append(c)
	var src: Array = []
	var from_cls := cls
	for c in classes:
		src = _pool(c, lv, kind, player)
		if not src.is_empty():
			from_cls = c
			break
	var key := "%d_%d_%s" % [cls, lv, kind]
	var idx := randi() % src.size()
	if src.size() > 1 and int(_last_pick.get(key, -1)) == idx:
		idx = (idx + 1 + randi() % (src.size() - 1)) % src.size()
	_last_pick[key] = idx
	var pick: Dictionary = src[idx]
	var out: Dictionary = (pick["story"] as Dictionary).duplicate()
	out["steps"] = [pick["step"]]
	return out

static func _pool(cls: int, lv: int, kind: String, player: String) -> Array:
	var pool: Array = []
	var good: Array = []
	for m in range(1, 6):
		var st := story(cls, lv, m, player)
		for step in st["steps"]:
			if step[0] != kind:
				continue
			var it := {"step": step, "story": st}
			pool.append(it)
			if kind != "c" or _self_contained(str(step[1])):
				good.append(it)
	return good if not good.is_empty() else pool

## Ambang bantuan otomatis (jumlah jawaban salah di satu langkah sebelum jawaban disorot).
const AUTO_HINT_AFTER := {1: 2, 2: 3, 3: 0}   # 0 = tidak pernah otomatis (hanya tombol Petunjuk berupa pertanyaan)

static func story(cls: int, lv: int, mi: int, player: String = "") -> Dictionary:
	var c := clampi(cls, 1, 3)
	var raw: Array
	if c == 1:
		var meta: Array = K1_META[lv - 1][mi - 1]
		raw = meta + [K1_STEPS[lv - 1][mi - 1]]
	elif c == 2:
		raw = K2[lv - 1][mi - 1]
	else:
		raw = K3[lv - 1][mi - 1]
	var s := {"t": raw[0], "loc": raw[1], "bg": raw[2], "c": raw[3], "o": raw[4], "h": raw[5], "steps": raw[6]}
	return _with_player(s, player if player != "" else str(SaveManager.profile().get("character", "")))

## Jadikan karakter pilihan pemain sebagai tokoh utama cerita. Tokoh utama bawaan (s["c"]) ditukar dengan
## karakter pemain di SEMUA teks, id gambar ("@sinta:bingung"), dan nama pembicara dialog. Penukaran dua arah
## (bawaan <-> pemain) menjaga cerita tetap konsisten bila karakter pemain sebelumnya tokoh pendamping.
static func _with_player(s: Dictionary, player: String) -> Dictionary:
	var orig := str(s["c"])
	if player == "" or player == orig or not SaveManager.CHARACTERS.has(player):
		return s
	var map := {orig: player, player: orig}
	var re := RegEx.new()
	re.compile("(?i)\\b(bimo|sinta|riko|dinda)\\b")
	return _swap(s, map, re)

static func _swap(v, map: Dictionary, re: RegEx):
	match typeof(v):
		TYPE_STRING:
			var out := ""
			var pos := 0
			for m in re.search_all(v):
				var word: String = m.get_string()
				var key := word.to_lower()
				out += v.substr(pos, m.get_start() - pos)
				if map.has(key):
					var to: String = map[key]
					out += to.capitalize() if word[0] == word[0].to_upper() else to
				else:
					out += word
				pos = m.get_end()
			return out + v.substr(pos)
		TYPE_ARRAY:
			var arr := []
			for e in v:
				arr.append(_swap(e, map, re))
			return arr
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[k] = _swap(v[k], map, re)
			return d
	return v

## Soal pilih tindakan yang tidak bergantung pada langkah sebelumnya dalam misi aslinya.
static func _self_contained(text: String) -> bool:
	if text.begins_with("Bagaimana perasaan"):
		return false   # soal emosi, bukan soal kata sopan
	return text.length() >= 55

static func title(cls: int, lv: int, mi: int) -> String:
	return kind_name(mi)

const K1_META := [
[["Buku Bimo", "Koridor Sekolah", "koridor", "bimo", "sinta", "Bimo membawa banyak buku. Siapa yang bisa membantu?"],
 ["Pensil Sinta", "Ruang Kelas", "kelas", "sinta", "riko", "Sinta butuh bantuan mengambil pensilnya."],
 ["Kelas Berantakan", "Ruang Kelas", "kelas", "riko", "dinda", "Pekerjaan berat lebih mudah bila dibantu."],
 ["Tali Sepatu", "Taman Sekolah", "taman", "dinda", "riko", "Dinda belum bisa mengikat tali sepatu."],
 ["Kotak Bekal", "Kantin Sekolah", "kantin", "bimo", "sinta", "Bimo tidak bisa membuka kotak bekalnya."]],
[["Hadiah Dinda", "Taman", "taman", "dinda", "sinta", "Sinta memberi hadiah. Dinda perlu menghargainya."],
 ["Berbagi Bekal", "Kantin Sekolah", "kantin", "bimo", "dinda", "Dinda berbagi bekal. Apa yang Bimo ucapkan?"],
 ["Taman Bersama", "Taman", "taman", "riko", "sinta", "Bekerja bersama membuat taman bersih."],
 ["Hadiah Kejutan", "Halaman Sekolah", "taman", "sinta", "riko", "Riko memberi kejutan. Kata apa yang cocok?"],
 ["Pesta Persahabatan", "Taman", "taman", "sinta", "riko", "Ucapkan terima kasih kepada semua teman."]],
[["Air Tumpah", "Rumah", "rumah", "sinta", "dinda", "Sinta membuat lantai basah. Apa yang pantas ia lakukan?"],
 ["Mainan Berantakan", "Rumah", "rumah", "riko", "bimo", "Riko membuat mainan berantakan."],
 ["Memperbaiki Kesalahan", "Ruang Kelas", "kelas", "dinda", "sinta", "Setelah salah, kita minta maaf dan memperbaiki."],
 ["Bimo dan Ibu", "Rumah", "rumah", "bimo", "", "Bimo mencoret dinding. Ia perlu jujur."],
 ["Gelas Tersenggol", "Kantin Sekolah", "kantin", "riko", "", "Riko menyenggol gelas. Ia perlu minta maaf."]],
[["Melewati Orang", "Kota", "kota", "dinda", "riko", "Dinda ingin lewat. Kata apa yang sopan?"],
 ["Ruang Guru", "Koridor Sekolah", "koridor", "bimo", "", "Bimo ingin masuk ke ruang guru."],
 ["Menata Kota", "Kota", "kota", "sinta", "riko", "Rapikan barang, lalu ingat kata permisi."],
 ["Meminjam Buku", "Perpustakaan", "kelas", "dinda", "sinta", "Dinda ingin meminjam buku Sinta dengan sopan."],
 ["Petualangan di Kota", "Kota", "kota", "sinta", "dinda", "Gunakan kata sopan di setiap tempat."]],
]

const K1_STEPS := [
[ # Level 1: Tolong
	[["c", "Bimo membawa banyak buku dan hampir jatuh. Apa yang Bimo lakukan?", ["@sinta", "Minta tolong Sinta", "Tolong bantu aku bawa buku, ya!"], ["buku", "Bawa semua sendiri", "Aduh, bukunya miring! Bimo butuh teman."], ["bola", "Pergi main bola", "Bukunya masih berat. Ayo cari bantuan."]]],
	[["d", "Pensil Sinta jatuh. Simpan pensil ke kotak pensil!", "pensil>kotakpensil", "Pensilnya ketemu dan tersimpan!"], ["s", "Susun ucapan Sinta kepada Riko.", "Tolong|ambilkan|pensilku|ya!", "Tolong ambilkan pensilku, ya!"]],
	[["d", "Kelas berantakan! Rapikan semua benda.", "buku>rak pensil>tas kursi>kursi", "Rapi! Kita sudah saling menolong. Kalau berat, bilang: Tolong bantu aku!"], ["s", "Sekarang susun kata ajaibnya!", "Tolong|bantu|aku,|ya!", "Tolong bantu aku, ya!"]],
	[["t", [["Riko", "Dinda, kenapa tali sepatumu?"], ["Dinda", "Aku kesulitan mengikatnya. Bisa ___ bantu aku?"], ["Riko", "Tentu! Aku bantu ikatkan."]], "Tolong", "Tali sepatu sudah terikat!"]],
	[["f", "Bimo mau makan. Ketuk benda yang susah ia buka!", "kotak_bekal nampan bola pensil", "Cari tempat makanan Bimo.", "Itu kotak bekalnya!"], ["s", "Minta bantuan Sinta dengan sopan.", "Tolong|bukakan|bekalku|ya!", "Tolong bukakan bekalku, ya!"], ["t", [["Sinta", "Sudah kubuka, Bimo!"], ["Bimo", "___, Sinta!"], ["Sinta", "Sama-sama. Selamat makan!"]], "Terima Kasih", "Bimo bisa makan bekalnya!"]],
],
[ # Level 2: Terima Kasih
	[["c", "Sinta memberi Dinda hadiah. Apa yang Dinda lakukan?", ["hadiah", "Ucapkan terima kasih", "Terima kasih hadiahnya, ya!"], ["pintu", "Langsung pergi", "Sinta jadi sedih. Coba yang lain."], ["@sinta", "Merebut hadiahnya", "Pelan-pelan, ya. Hargai kebaikan Sinta."]]],
	[["d", "Dinda berbagi bekal. Antar kotak bekal ke teman!", "kotak_bekal>teman", "Bimo menerima bekalnya."], ["s", "Susun ucapan Bimo.", "Terima|kasih|sudah|berbagi!", "Terima kasih sudah berbagi!"]],
	[["d", "Bereskan taman bersama-sama!", "bola>mainan bunga>pot buku_cerita>rak", "Taman bersih! Terima kasih sudah bekerja sama!"], ["s", "Sekarang susun kata ajaibnya!", "Terima|kasih,|teman-teman!", "Terima kasih, teman-teman!"]],
	[["t", [["Riko", "Kejutan! Ini untukmu, Sinta."], ["Sinta", "Wah, cantik sekali! ___, Riko."], ["Riko", "Sama-sama, Sinta!"]], "Terima Kasih", "Riko senang sekali!"]],
	[["f", "Pesta mulai! Ketuk hadiah untuk teman.", "hadiah air kursi pintu", "Cari kotak berpita.", "Hadiahnya ketemu!"], ["d", "Siapkan pesta persahabatan!", "hadiah>teman bunga>pot balok>mainan", "Pesta siap!"], ["s", "Ucapkan kepada semua teman.", "Terima|kasih,|teman-teman|semua!", "Terima kasih, teman-teman semua!"]],
],
[ # Level 3: Maaf
	[["c", "Sinta menumpahkan air di dekat Dinda. Apa yang Sinta lakukan?", ["@dinda", "Minta maaf, bersihkan", "Maaf, aku tidak sengaja. Aku bersihkan, ya!"], ["pintu", "Lari dan sembunyi", "Lantai masih basah. Ayo bertanggung jawab."], ["tv", "Pura-pura tidak tahu", "Dinda bisa terpeleset. Coba lagi."]]],
	[["d", "Mainan Riko berantakan. Simpan semuanya!", "mainan>mainan boneka>mainan balok>mainan buku_cerita>rak", "Sudah rapi!"], ["s", "Susun ucapan Riko.", "Maaf,|aku|membuat|berantakan.", "Maaf, aku membuat berantakan."]],
	[["d", "Perbaiki kesalahan: kembalikan benda ke tempatnya.", "gelas>meja bantal>kursi krayon>tas", "Beres! Setelah salah, kita minta maaf dan memperbaikinya."], ["s", "Sekarang susun kata ajaibnya!", "Maaf,|aku|akan|merapikannya.", "Maaf, aku akan merapikannya."]],
	[["t", [["Ibu", "Bimo, kenapa dindingnya dicoret?"], ["Bimo", "___, Bu. Aku akan membersihkannya."], ["Ibu", "Terima kasih sudah jujur, Nak."]], "Maaf", "Ibu tersenyum."]],
	[["f", "Riko menyenggol gelas. Ketuk yang harus dibersihkan!", "air bola hadiah pensil", "Cari yang basah.", "Air tumpahnya ketemu!"], ["s", "Susun ucapan Riko kepada Ibu.", "Maaf,|aku|tidak|sengaja.", "Maaf, aku tidak sengaja."], ["d", "Bantu Riko memperbaikinya.", "gelas>meja bantal>kursi mainan>mainan", "Rumah nyaman lagi. Hari yang menyenangkan!"]],
],
[ # Level 4: Permisi
	[["c", "Riko duduk di jalan. Dinda ingin lewat. Apa yang Dinda lakukan?", ["@riko", "Bilang permisi", "Permisi, aku boleh lewat?"], ["bola", "Melompati Riko", "Wah, berbahaya! Coba cara yang sopan."], ["tv", "Berteriak: Minggir!", "Riko kaget. Pakai suara lembut, ya."]]],
	[["d", "Bimo mencari ruang guru. Antar buku Bimo ke pintu!", "buku>pintu", "Sampai di depan pintu!"], ["s", "Susun ucapan Bimo.", "Permisi,|boleh|saya|masuk?", "Permisi, boleh saya masuk?"]],
	[["d", "Barang di kota berserakan. Tata kembali!", "bunga>pot buku_cerita>rak bola>mainan", "Rapi! Saat lewat dekat orang, bilang permisi."], ["s", "Sekarang susun kata ajaibnya!", "Permisi,|aku|mau|lewat.", "Permisi, aku mau lewat."]],
	[["t", [["Dinda", "___, Sinta. Boleh aku pinjam bukumu?"], ["Sinta", "Boleh, silakan."], ["Dinda", "Terima kasih, Sinta!"]], "Permisi", "Dinda meminjam dengan sopan."]],
	[["f", "Petualangan! Ketuk jalan masuk ke taman bacaan.", "pintu kursi gelas bola", "Cari yang bisa dibuka.", "Pintunya ketemu!"], ["s", "Ada orang di depan pintu. Susun ucapanmu.", "Permisi,|boleh|aku|lewat?", "Permisi, boleh aku lewat?"], ["t", [["Bu Guru", "Silakan. Mau mencari apa?"], ["Sinta", "___ ambilkan buku cerita itu, Bu."], ["Bu Guru", "Ini bukunya."], ["Sinta", "Terima kasih, Bu Guru!"]], "Tolong", "Petualangan di kota berhasil!"]],
],
]

## ===================== KELAS 2 =====================
const K2 := [
[ # Level 1: Tolong
["Tas yang Berat", "Koridor Sekolah", "koridor", "riko", "dinda", "Tasnya berat dan tangga masih jauh. Siapa yang bisa membantu?", [
	["c", "Tas Riko penuh buku dan sangat berat. Riko harus naik tangga ke kelasnya. Apa yang sebaiknya Riko lakukan?",
		["@dinda", "Minta Dinda membantu", "Dinda tersenyum dan ikut membawa tas Riko."],
		["tas", "Seret tasnya", "Tasnya bisa rusak. Lebih baik meminta bantuan."],
		["pintu", "Tunggu bel", "Nanti Riko terlambat. Meminta tolong lebih cepat."]],
	["s", "Susun permintaan Riko kepada Dinda.", "Tolong|bantu|aku|bawa|tasnya,|ya?", "Tolong bantu aku bawa tasnya, ya?"]]],
["Rak yang Tinggi", "Perpustakaan", "kelas", "sinta", "bimo", "Sinta sudah berusaha, tetapi belum sampai.", [
	["c", "Sinta berjinjit untuk mengambil buku di rak atas, tetapi tangannya belum sampai. Bagaimana perasaan Sinta?",
		["@sinta:bingung", "Bingung", "Betul. Sinta butuh bantuan."],
		["@sinta:menang", "Bangga", "Belum. Sinta belum berhasil mengambil buku."],
		["@sinta:senang", "Senang", "Hampir. Sinta belum bisa mengambil bukunya."]],
	["t", [["Sinta", "Bimo, rakku terlalu tinggi. ___ ambilkan buku itu, ya?"], ["Bimo", "Tentu, ini bukunya, Sinta."], ["Sinta", "Terima kasih, Bimo!"]], "Tolong", "Sinta mendapat bukunya."]]],
["Rapikan Kantin", "Kantin Sekolah", "kantin", "dinda", "riko", "Pekerjaan banyak. Bekerja bersama lebih cepat.", [
	["d", "Meja kantin berantakan. Bantu Dinda mengembalikan benda ke tempatnya!", "nampan>nampan gelas>meja kotak_bekal>tas", "Kantin rapi lagi. Dinda tidak sendirian."],
	["s", "Ajak Riko membantu merapikan meja.", "Tolong|bantu|aku|merapikan|meja.", "Tolong bantu aku merapikan meja."]]],
["Murid Baru", "Koridor Sekolah", "koridor", "dinda", "bimo", "Dinda tidak tahu jalan. Bertanya dengan sopan itu baik.", [
	["c", "Dinda murid baru dan bingung mencari ruang Kelas 2. Apa yang sebaiknya Dinda lakukan?",
		["@bimo", "Tanya Bimo baik-baik", "Bimo senang menunjukkan jalannya."],
		["pintu", "Buka semua pintu", "Itu mengganggu kelas lain. Coba bertanya."],
		["bola", "Pulang ke rumah", "Dinda tidak jadi belajar. Ayo minta bantuan."]],
	["t", [["Dinda", "___ tunjukkan jalan ke Kelas 2, ya."], ["Bimo", "Ayo ikut aku. Ruangnya di ujung koridor."], ["Dinda", "Terima kasih banyak, Bimo!"]], "Tolong", "Dinda sampai di kelasnya."]]],
["Lomba Kebersihan", "Ruang Kelas", "kelas", "bimo", "riko", "Tantangan akhir: benda berat perlu dikerjakan bersama.", [
	["f", "Kelas akan dibersihkan. Ketuk benda yang terlalu berat untuk Bimo sendiri!", "kursi pensil bola gelas", "Benda mana yang berat diangkat?", "Kursi itu berat. Bimo butuh teman."],
	["d", "Pindahkan benda ke tempat yang benar.", "buku>rak pensil>kotakpensil tas>tas", "Rapi! Bekerja bersama lebih menyenangkan."],
	["s", "Susun ajakan Bimo kepada Riko.", "Tolong|bantu|angkat|mejanya,|ya!", "Tolong bantu angkat mejanya, ya!"],
	["t", [["Bimo", "Mejanya berat. ___ bantu aku mengangkatnya."], ["Riko", "Satu, dua, tiga... angkat!"], ["Bimo", "Berkat bantuanmu, kelas jadi bersih."]], "Tolong", "Kelas bersih dan mereka senang!"]]],
],
[ # Level 2: Terima Kasih
["Meminjam Pensil", "Ruang Kelas", "kelas", "dinda", "sinta", "Sinta sudah baik hati. Bagaimana cara menghargainya?", [
	["c", "Dinda lupa membawa pensil. Sinta meminjamkan pensilnya. Bagaimana perasaan Dinda?",
		["@dinda:senang", "Senang dan lega", "Betul. Dinda lega karena dibantu."],
		["@dinda:bingung", "Masih bingung", "Dinda sudah terbantu, jadi ia lega."],
		["@dinda:minta_maaf", "Menyesal", "Dinda tidak berbuat salah. Ia diberi kebaikan."]],
	["c", "Apa yang sebaiknya Dinda ucapkan kepada Sinta?",
		["@sinta", "Terima kasih pensilnya", "Sinta tersenyum. Kebaikannya dihargai."],
		["pintu", "Langsung menulis", "Sinta tidak tahu bahwa Dinda menghargainya."],
		["kotak_pensil", "Ambil pensil Sinta", "Itu tidak sopan. Cukup ucapkan terima kasih."]],
	["s", "Susun ucapan Dinda.", "Terima|kasih|sudah|meminjamkan|pensil!", "Terima kasih sudah meminjamkan pensil!"]]],
["Makan Siang", "Kantin Sekolah", "kantin", "bimo", "dinda", "Dinda sudah mengambilkan nampan. Bagaimana Bimo menghargainya?", [
	["c", "Dinda membawakan nampan makanan untuk Bimo yang sedang membawa buku. Apa yang Bimo lakukan?",
		["@dinda", "Bilang terima kasih", "Dinda senang Bimo menghargainya."],
		["bola", "Makan tanpa bicara", "Dinda jadi merasa tidak dihargai."],
		["buku", "Suruh Dinda bawa buku", "Hargai dulu bantuan yang sudah diberikan."]],
	["t", [["Dinda", "Bimo, ini nampan makananmu."], ["Bimo", "___ sudah mengambilkan nampanku!"], ["Dinda", "Sama-sama. Ayo makan bersama."]], "Terima Kasih", "Mereka makan bersama."]]],
["Hadiah dari Nenek", "Rumah", "rumah", "riko", "sinta", "Nenek memberi hadiah. Riko perlu menghargainya.", [
	["c", "Nenek memberi Riko sepasang sepatu baru. Apa yang sebaiknya Riko lakukan?",
		["hadiah", "Berterima kasih", "Nenek tersenyum bahagia."],
		["pintu", "Pergi tanpa bicara", "Nenek jadi sedih. Hargai hadiahnya."],
		["bola", "Bilang sepatunya jelek", "Itu menyakiti perasaan Nenek."]],
	["s", "Susun ucapan Riko kepada Nenek.", "Terima|kasih,|Nek,|sepatunya|bagus!", "Terima kasih, Nek, sepatunya bagus!"]]],
["Dibantu di Taman", "Taman", "taman", "sinta", "riko", "Riko membantu Sinta memungut buku.", [
	["f", "Buku Sinta jatuh berserakan. Ketuk bukunya!", "buku bola gelas bunga", "Cari benda yang dibaca.", "Itu bukunya!"],
	["t", [["Sinta", "Buku-bukuku jatuh semua!"], ["Riko", "Aku bantu memungutnya, Sinta."], ["Sinta", "___, Riko. Kamu baik sekali."], ["Riko", "Sama-sama. Hati-hati, ya."]], "Terima Kasih", "Sinta dan Riko tersenyum."]]],
["Pesta Ulang Tahun", "Rumah", "rumah", "dinda", "sinta", "Tantangan akhir: hargai semua tamu yang datang.", [
	["d", "Tamu membawa hadiah. Letakkan hadiah di meja pesta.", "hadiah>meja boneka>mainan", "Hadiahnya tertata rapi!"],
	["s", "Susun ucapan Dinda kepada semua tamu.", "Terima|kasih|sudah|datang|ke|pestaku!", "Terima kasih sudah datang ke pestaku!"],
	["t", [["Sinta", "Selamat ulang tahun, Dinda!"], ["Dinda", "___, Sinta. Hadiahnya cantik."], ["Sinta", "Sama-sama. Semoga kamu bahagia."]], "Terima Kasih", "Pesta Dinda meriah!"]]],
],
[ # Level 3: Maaf
["Gelas Pecah", "Kantin Sekolah", "kantin", "riko", "dinda", "Riko berbuat salah. Apa yang pantas ia lakukan?", [
	["c", "Riko tidak sengaja menjatuhkan gelas Dinda sampai pecah. Bagaimana perasaan Riko?",
		["@riko:minta_maaf", "Menyesal", "Betul. Riko tahu ia berbuat salah."],
		["@riko:menang", "Bangga", "Riko baru membuat gelas pecah, ia tidak bangga."],
		["@riko:senang", "Biasa saja", "Riko merasa bersalah pada Dinda."]],
	["c", "Apa yang sebaiknya Riko lakukan?",
		["@dinda", "Maaf, lalu bersihkan", "Dinda memaafkan karena Riko bertanggung jawab."],
		["pintu", "Pergi tanpa bicara", "Dinda tetap kehilangan gelasnya. Ayo bertanggung jawab."],
		["gelas", "Menyalahkan Dinda", "Itu tidak benar. Riko perlu jujur."]],
	["s", "Susun ucapan Riko.", "Maaf,|aku|tidak|sengaja|memecahkan|gelasmu.", "Maaf, aku tidak sengaja memecahkan gelasmu."]]],
["Buku Basah", "Perpustakaan", "kelas", "bimo", "sinta", "Bimo membuat buku Sinta basah. Ia perlu jujur.", [
	["c", "Air minum Bimo tumpah dan membasahi buku Sinta di perpustakaan. Apa yang Bimo lakukan?",
		["@sinta", "Maaf, bantu keringkan", "Sinta menghargai kejujuran Bimo."],
		["buku", "Sembunyikan buku basah", "Sinta akan tetap tahu. Lebih baik jujur."],
		["botol", "Pura-pura tidak tahu", "Bimo perlu bertanggung jawab."]],
	["d", "Bantu Bimo memperbaiki keadaan.", "buku>rak botol>tas", "Buku sudah aman dan botol disimpan."],
	["t", [["Bimo", "Sinta, bukumu basah terkena air."], ["Sinta", "Aduh, bukuku..."], ["Bimo", "___, Sinta. Aku akan membantu mengeringkannya."], ["Sinta", "Terima kasih sudah jujur."]], "Maaf", "Sinta memaafkan Bimo."]]],
["Lupa Membawa Buku", "Rumah", "rumah", "dinda", "sinta", "Dinda lupa pada janjinya. Kata apa yang tepat?", [
	["c", "Dinda berjanji membawa buku Sinta, tetapi ia lupa. Apa yang sebaiknya Dinda katakan?",
		["@sinta", "Maaf, besok kubawa", "Sinta mengerti dan menghargai kejujuran Dinda."],
		["pintu", "Bilang bukunya hilang", "Itu tidak jujur. Katakan yang sebenarnya."],
		["bola", "Diam saja", "Sinta masih menunggu. Dinda perlu menjelaskan."]],
	["s", "Susun ucapan Dinda.", "Maaf,|aku|lupa|membawa|bukumu.", "Maaf, aku lupa membawa bukumu."]]],
["Menabrak di Koridor", "Koridor Sekolah", "koridor", "riko", "sinta", "Riko berlari dan menabrak Sinta.", [
	["f", "Riko menabrak Sinta dan sesuatu jatuh. Ketuk bukunya!", "buku pensil bola kursi", "Apa yang dibawa Sinta?", "Itu buku Sinta!"],
	["c", "Apa yang sebaiknya Riko lakukan?",
		["@sinta", "Pungut, minta maaf", "Sinta berkata tidak apa-apa."],
		["bola", "Terus berlari", "Sinta bisa terluka. Berhentilah membantu."],
		["tas", "Marah pada Sinta", "Itu menyalahkan orang lain. Minta maaf, ya."]],
	["t", [["Riko", "___, Sinta. Aku tidak melihatmu."], ["Sinta", "Tidak apa-apa, kamu tidak sengaja."]], "Maaf", "Riko belajar berjalan pelan."]]],
["Robot Adik", "Rumah", "rumah", "bimo", "riko", "Tantangan akhir: perbaiki kesalahan dengan tulus.", [
	["c", "Bimo tidak sengaja menginjak robot mainan adiknya sampai patah. Apa yang Bimo lakukan?",
		["@riko", "Minta maaf dan mengaku", "Adik senang Bimo jujur."],
		["mainan", "Sembunyikan robot", "Adik akan mencari robotnya. Jujur lebih baik."],
		["pintu", "Menyalahkan kucing", "Itu tidak jujur."]],
	["d", "Kumpulkan bagian mainan yang berserakan.", "mainan>mainan balok>mainan boneka>mainan", "Mainan sudah terkumpul."],
	["s", "Susun ucapan Bimo.", "Maaf,|Dik,|aku|merusak|mainanmu.", "Maaf, Dik, aku merusak mainanmu."],
	["t", [["Bimo", "___, Dik. Aku tidak sengaja merusak robotmu."], ["Adik", "Tidak apa-apa, Kak."], ["Ibu", "Kakak berani minta maaf. Hebat!"]], "Maaf", "Bimo lega dan adik tersenyum."]]],
],
[ # Level 4: Permisi
["Antre di Kantin", "Kantin Sekolah", "kantin", "dinda", "bimo", "Jalannya sempit dan ada banyak orang.", [
	["c", "Dinda ingin lewat di antara antrean kantin yang sempit. Apa yang sebaiknya Dinda katakan?",
		["@bimo", "Permisi, boleh lewat?", "Bimo bergeser memberi jalan."],
		["nampan", "Dorong orang", "Itu bisa membuat orang jatuh. Katakan permisi."],
		["bola", "Menyelip tanpa bicara", "Orang lain bisa kaget. Gunakan kata sopan."]],
	["s", "Susun ucapan Dinda.", "Permisi,|boleh|aku|lewat,|ya?", "Permisi, boleh aku lewat, ya?"],
	["d", "Antarkan nampan ke meja makan.", "nampan>meja", "Nampan sampai dengan selamat."]]],
["Ruang Guru", "Koridor Sekolah", "koridor", "bimo", "riko", "Pintu tertutup. Masuk perlu izin.", [
	["f", "Bimo ingin bertemu Bu Guru. Ketuk pintu yang harus ia ketuk!", "pintu bola kursi pensil", "Cari yang bisa dibuka.", "Itu pintu ruang guru!"],
	["s", "Susun ucapan Bimo.", "Permisi,|Bu,|boleh|saya|masuk?", "Permisi, Bu, boleh saya masuk?"],
	["t", [["Bimo", "___, Bu Guru. Boleh saya masuk?"], ["Bu Guru", "Silakan masuk, Bimo."], ["Bimo", "Terima kasih, Bu."]], "Permisi", "Bimo masuk dengan sopan."]]],
["Lorong Perpustakaan", "Perpustakaan", "kelas", "riko", "sinta", "Perpustakaan harus tenang.", [
	["c", "Riko ingin lewat, tetapi Sinta sedang membaca di lorong sempit. Bagaimana cara Riko berbicara?",
		["@riko:bicara", "Pelan dan sopan", "Betul. Perpustakaan harus tenang."],
		["@riko:menang", "Berteriak gembira", "Itu mengganggu orang membaca."],
		["@riko:bingung", "Diam dan bingung", "Lebih baik berkata permisi dengan pelan."]],
	["s", "Susun ucapan Riko.", "Permisi,|Sinta,|aku|mau|lewat.", "Permisi, Sinta, aku mau lewat."],
	["d", "Kembalikan buku ke rak.", "buku_cerita>rak buku>rak", "Buku kembali ke rak!"]]],
["Bertanya kepada Guru", "Ruang Kelas", "kelas", "bimo", "riko", "Bu Guru sedang berbicara. Tunggu dan izin dulu.", [
	["c", "Bimo ingin bertanya, tetapi Bu Guru sedang berbicara dengan Riko. Apa yang Bimo lakukan?",
		["@riko", "Tunggu, lalu permisi", "Bu Guru mempersilakan Bimo bertanya."],
		["bola", "Potong dengan keras", "Itu tidak sopan. Tunggu giliran."],
		["pintu", "Pergi tanpa bertanya", "Bimo tetap bingung. Ia boleh bertanya dengan sopan."]],
	["t", [["Bimo", "___, Bu. Boleh saya bertanya?"], ["Bu Guru", "Tentu, Bimo. Silakan."], ["Bimo", "Terima kasih, Bu."]], "Permisi", "Bimo bertanya dengan sopan."]]],
["Jalan-jalan Kota", "Kota", "kota", "sinta", "dinda", "Tantangan akhir: gunakan kata sopan di jalan.", [
	["f", "Sinta ingin masuk ke toko buku. Ketuk pintu tokonya!", "pintu bunga bola gelas", "Cari yang bisa dibuka.", "Itu pintu toko buku!"],
	["d", "Bantu penjaga toko menata barang.", "buku_cerita>rak bunga>pot bola>mainan", "Toko rapi!"],
	["s", "Susun ucapan Sinta kepada orang di depan pintu.", "Permisi,|Pak,|boleh|aku|lewat?", "Permisi, Pak, boleh aku lewat?"],
	["t", [["Sinta", "___, Dinda. Aku mau lewat."], ["Dinda", "Silakan, Sinta."], ["Sinta", "Terima kasih, Dinda."]], "Permisi", "Petualangan kota selesai!"]]],
],
]

## ===================== KELAS 3 =====================
const K3 := [
[ # Level 1: Tolong
["Poster Kelompok", "Ruang Kelas", "kelas", "bimo", "sinta", "Meminta tolong berbeda dengan menyuruh. Pikirkan perasaan Sinta.", [
	["c", "Bimo dan Sinta membuat poster lomba. Bimo sulit menggunting bentuk bintang dan waktu hampir habis. Apa pilihan terbaik Bimo?",
		["@sinta", "Minta Sinta mengajari", "Sinta tersenyum dan mengajari Bimo menggunting."],
		["kotak_pensil", "Biarkan poster jelek", "Posternya tidak selesai. Bimo bisa meminta bantuan."],
		["tas", "Suruh Sinta kerjakan", "Itu tidak adil. Meminta tolong berbeda dengan menyuruh."],
		["pintu", "Pulang karena kesal", "Pekerjaan belum selesai. Coba cara lain."]],
	["s", "Susun permintaan Bimo kepada Sinta.", "Tolong|ajari|aku|menggunting|bintang,|ya?", "Tolong ajari aku menggunting bintang, ya?"],
	["t", [["Bimo", "Sinta, guntinganku selalu miring."], ["Sinta", "Kamu butuh bantuan?"], ["Bimo", "Iya. ___ ajari aku caranya, ya."], ["Sinta", "Pegang kertas begini, lalu gunting pelan-pelan."]], "Tolong", "Poster mereka hampir selesai.", 4]]],
["Rak Paling Atas", "Perpustakaan", "kelas", "sinta", "riko", "Memanjat kursi berbahaya. Siapa yang bisa dimintai tolong?", [
	["c", "Sinta ingin mengambil buku sains di rak paling atas. Ia sudah berjinjit, tetapi belum sampai. Bagaimana perasaan Sinta?",
		["@sinta:bingung", "Bingung mencari cara", "Betul. Sinta butuh ide dan bantuan."],
		["@sinta:menang", "Bangga karena berhasil", "Sinta belum berhasil mengambil bukunya."],
		["@sinta:senang", "Gembira sekali", "Hampir. Sinta sedang kesulitan."],
		["@sinta:idle", "Tidak peduli", "Sinta peduli, ia ingin bukunya."]],
	["c", "Ada kursi di dekat rak, tetapi kursinya goyang. Apa yang paling aman?",
		["@riko", "Minta Riko ambilkan", "Riko mengambilkan bukunya dengan aman."],
		["kursi", "Panjat kursi goyang", "Itu bisa membuat Sinta jatuh. Cari cara aman."],
		["buku_cerita", "Tarik buku dari bawah", "Buku-buku bisa jatuh. Lebih baik minta tolong."],
		["bola", "Melempar bola ke buku", "Itu berbahaya dan merusak buku."]],
	["t", [["Sinta", "Riko, bukunya terlalu tinggi."], ["Riko", "Mau kuambilkan?"], ["Sinta", "Mau. ___, ambilkan buku sains itu."], ["Riko", "Ini. Jangan memanjat kursi, ya."]], "Tolong", "Sinta mendapat bukunya dengan aman.", 4]]],
["Pintu Kantin", "Kantin Sekolah", "kantin", "dinda", "bimo", "Tangan Dinda penuh. Pilih cara yang aman untuk makanannya.", [
	["c", "Dinda membawa dua nampan penuh. Pintu kantin tertutup dan banyak murid di belakangnya. Apa yang sebaiknya Dinda lakukan?",
		["@bimo", "Minta Bimo buka pintu", "Bimo segera membukakan pintu untuk Dinda."],
		["nampan", "Tendang pintu", "Makanannya bisa tumpah. Meminta tolong lebih aman."],
		["bola", "Tunggu semua pergi", "Makanannya jadi dingin. Ada cara yang lebih baik."],
		["tas", "Jatuhkan nampan", "Makanannya jatuh. Pikirkan cara yang lebih aman."]],
	["d", "Bantu Dinda menaruh barang di tempat yang tepat.", "nampan>nampan gelas>meja tas>tas", "Semua tertata. Dinda tidak perlu membawa semuanya sendiri."],
	["s", "Susun permintaan Dinda kepada Bimo.", "Tolong|bukakan|pintunya,|ya?", "Tolong bukakan pintunya, ya?"]]],
["Tugas Menumpuk", "Rumah", "rumah", "riko", "dinda", "Orang dewasa juga bisa dimintai tolong. Pilih tugas yang sulit.", [
	["c", "Riko harus merapikan kamar, menyusun buku, dan menyiram bunga sebelum sore. Ia mulai lelah. Apa yang sebaiknya Riko lakukan?",
		["@dinda", "Bagi tugas, minta bantu", "Tugas selesai lebih cepat karena dibantu."],
		["pintu", "Menyerah dan bermain", "Tugasnya belum selesai. Coba minta bantuan."],
		["bola", "Kerja sambil menangis", "Riko bisa kelelahan. Meminta tolong itu boleh."],
		["mainan", "Sembunyikan barang", "Kamarnya tetap berantakan."]],
	["d", "Bantu Riko merapikan kamarnya.", "buku>rak boneka>mainan bunga>pot", "Kamar Riko rapi!"],
	["t", [["Riko", "Bu, pekerjaanku banyak sekali."], ["Ibu", "Mana yang paling sulit, Nak?"], ["Riko", "Menyusun buku. ___ bantu aku, ya, Bu."], ["Ibu", "Tentu, kita kerjakan bersama."]], "Tolong", "Riko merasa lega dan semangat.", 4]]],
["Kerja Bakti Taman", "Taman", "taman", "bimo", "dinda", "Tantangan akhir: mintalah bantuan dengan kalimat yang sopan dan jelas.", [
	["c", "Sekolah mengadakan kerja bakti. Pot bunga besar terlalu berat untuk Bimo, dan teman-temannya sedang sibuk. Apa yang sebaiknya Bimo lakukan?",
		["@dinda", "Tunggu, minta sopan", "Dinda datang dan membantu Bimo."],
		["bunga", "Angkat sendiri", "Potnya bisa pecah. Mintalah bantuan."],
		["bola", "Teriak pada semua", "Itu tidak sopan. Mintalah dengan baik."],
		["pintu", "Biarkan pot di jalan", "Jalan jadi terhalang. Cari bantuan."]],
	["d", "Tata taman bersama-sama.", "bunga>pot bola>mainan buku_cerita>rak", "Taman bersih dan rapi."],
	["s", "Susun permintaan Bimo.", "Tolong|bantu|angkat|pot|ini,|ya?", "Tolong bantu angkat pot ini, ya?"],
	["t", [["Bimo", "Dinda, potnya berat sekali."], ["Dinda", "Aku bantu angkat dari sisi sana."], ["Bimo", "Terima kasih. ___ pegang yang kuat, ya."], ["Dinda", "Satu, dua, tiga, angkat!"]], "Tolong", "Kerja bakti selesai dengan gembira.", 4]]],
],
[ # Level 2: Terima Kasih
["Juara Kelas", "Ruang Kelas", "kelas", "sinta", "dinda", "Sinta berhasil karena bantuan Dinda. Hargai usahanya.", [
	["c", "Sinta menjadi juara kelas berkat Dinda yang rajin mengajarinya. Bagaimana perasaan Sinta?",
		["@sinta:menang", "Bangga dan bersyukur", "Betul. Sinta berhasil karena dibantu Dinda."],
		["@sinta:bingung", "Bingung", "Sinta sedang bahagia."],
		["@sinta:minta_maaf", "Menyesal", "Tidak ada kesalahan. Sinta mendapat kebaikan."],
		["@sinta:idle", "Biasa saja", "Sinta merasa ada hal yang istimewa."]],
	["c", "Apa cara terbaik Sinta menghargai Dinda?",
		["@dinda", "Sebutkan bantuannya", "Dinda merasa usahanya dihargai."],
		["pintu", "Salahkan diri sendiri", "Dinda sudah banyak membantu. Hargai dia."],
		["bola", "Langsung pergi bermain", "Dinda mungkin merasa tidak dihargai."],
		["tas", "Beri tugas Dinda", "Hargai bantuannya dulu."]],
	["s", "Susun ucapan Sinta.", "Terima|kasih|sudah|mengajariku|belajar,|Dinda!", "Terima kasih sudah mengajariku belajar, Dinda!"]]],
["Bekal Tertinggal", "Koridor Sekolah", "koridor", "bimo", "riko", "Riko sudah berusaha. Hargai usaha dan waktunya.", [
	["c", "Bekal Bimo tertinggal di rumah. Riko berlari mengambilkannya sebelum istirahat. Apa tanggapan Bimo yang paling tepat?",
		["@riko", "Hargai usaha Riko", "Riko senang kebaikannya dihargai."],
		["bola", "Bilang memang begitu", "Riko sudah berusaha keras. Hargai kebaikannya."],
		["pintu", "Makan tanpa bicara", "Riko merasa tidak dihargai."],
		["tas", "Suruh Riko ambil minum", "Itu kurang sopan. Hargai bantuan yang sudah ada."]],
	["f", "Ketuk benda yang dibawakan Riko untuk Bimo!", "kotak_bekal bola pensil kursi", "Benda itu dipakai untuk makan siang.", "Itu bekal Bimo!"],
	["t", [["Riko", "Bimo, ini bekalmu yang tertinggal."], ["Bimo", "Kamu pulang untuk ini? ___, Riko!"], ["Riko", "Sama-sama. Ayo makan."], ["Bimo", "Aku bagi lauknya untukmu."]], "Terima Kasih", "Mereka makan bekal bersama.", 4]]],
["Menu Hari Ini", "Kantin Sekolah", "kantin", "dinda", "sinta", "Ibu kantin sudah bekerja keras. Ucapkan terima kasih.", [
	["f", "Dinda mencari tulisan menu hari ini. Ketuk papan menunya!", "papan_menu nampan bola pintu", "Cari benda yang bertuliskan daftar makanan.", "Itu papan menunya!"],
	["c", "Ibu kantin menyiapkan makanan kesukaan Dinda sejak pagi. Apa yang sebaiknya Dinda lakukan?",
		["nampan", "Senyum, terima kasih", "Ibu kantin merasa senang dan dihargai."],
		["bola", "Ambil tanpa menyapa", "Ibu kantin sudah bekerja keras. Ucapkan terima kasih."],
		["pintu", "Mengeluh soal makanan", "Itu kurang menghargai. Bersyukurlah."],
		["tas", "Pergi sebelum dilayani", "Ibu kantin sudah menyiapkan makanan."]],
	["s", "Susun ucapan Dinda kepada Ibu Kantin.", "Terima|kasih,|Bu,|makanannya|enak!", "Terima kasih, Bu, makanannya enak!"]]],
["Kartu Perpustakaan", "Perpustakaan", "kelas", "sinta", "dinda", "Petugas sudah membantu membuatkan kartu.", [
	["f", "Petugas perpustakaan memberi Sinta sebuah kartu. Ketuk kartunya!", "kartu_perpustakaan pensil bola gelas", "Cari benda untuk meminjam buku.", "Itu kartu perpustakaan!"],
	["c", "Dinda menemani Sinta mendaftar dan petugas membantu membuatkan kartu. Apa yang sebaiknya Sinta lakukan?",
		["kartu_perpustakaan", "Ke petugas dan Dinda", "Kebaikan keduanya dihargai."],
		["bola", "Hanya ke petugas", "Dinda juga sudah menemani. Hargai keduanya."],
		["pintu", "Pergi tanpa bicara", "Mereka sudah membantu Sinta."],
		["tas", "Memarahi karena lama", "Mereka sudah menolong. Hargai usahanya."]],
	["t", [["Petugas", "Ini kartumu, Sinta."], ["Sinta", "___, Bu. Aku akan menjaganya."], ["Dinda", "Ayo kita cari buku, Sinta."], ["Sinta", "Ayo!"]], "Terima Kasih", "Sinta senang punya kartu perpustakaan.", 4]]],
["Pesta Kejutan", "Taman", "taman", "dinda", "bimo", "Tantangan akhir: hargai semua orang yang menyiapkan kejutan.", [
	["c", "Teman-teman menyiapkan pesta kejutan untuk Dinda di taman. Bagaimana perasaan Dinda?",
		["@dinda:senang", "Terharu dan senang", "Betul. Dinda terharu pada kebaikan temannya."],
		["@dinda:bingung", "Bingung dan kesal", "Dinda sedang diberi kejutan yang baik."],
		["@dinda:minta_maaf", "Menyesal", "Dinda tidak berbuat salah."],
		["@dinda:idle", "Tidak peduli", "Dinda peduli pada teman-temannya."]],
	["d", "Bantu menyiapkan pesta.", "hadiah>meja bola>mainan buku>tas", "Pesta siap!"],
	["s", "Susun ucapan Dinda kepada semua teman.", "Terima|kasih|atas|kejutan|ini,|teman-teman!", "Terima kasih atas kejutan ini, teman-teman!"],
	["t", [["Bimo", "Selamat ulang tahun, Dinda!"], ["Dinda", "Aku tidak menyangka! ___ semuanya!"], ["Bimo", "Kami ingin kamu bahagia."], ["Dinda", "Aku sangat bahagia."]], "Terima Kasih", "Dinda merasa dihargai.", 4]]],
],
[ # Level 3: Maaf
["Coretan di Buku", "Ruang Kelas", "kelas", "bimo", "sinta", "Jujur itu sulit, tetapi membuat hati lega.", [
	["c", "Bimo tanpa sadar mencoret buku Sinta saat menggambar. Sinta belum melihatnya. Apa yang sebaiknya Bimo lakukan?",
		["@sinta", "Jujur, maaf, menghapus", "Sinta menghargai kejujuran Bimo."],
		["buku", "Menutup buku dan diam", "Sinta akan tahu nanti. Lebih baik jujur sekarang."],
		["krayon", "Menyalahkan teman lain", "Itu tidak benar dan menyakiti orang lain."],
		["pintu", "Pindah tempat duduk", "Kesalahannya tidak hilang. Ayo jujur."]],
	["c", "Bagaimana perasaan Bimo saat ingin jujur?",
		["@bimo:minta_maaf", "Menyesal tetapi berani", "Betul. Berani jujur itu hebat."],
		["@bimo:menang", "Bangga karena menang", "Bimo sedang merasa bersalah."],
		["@bimo:senang", "Gembira sekali", "Bimo merasa tidak enak hati."],
		["@bimo:idle", "Tidak merasa apa-apa", "Bimo peduli pada perasaan Sinta."]],
	["s", "Susun ucapan Bimo.", "Maaf,|Sinta,|aku|mencoret|bukumu.", "Maaf, Sinta, aku mencoret bukumu."]]],
["Salah Paham", "Koridor Sekolah", "koridor", "riko", "dinda", "Cari tahu dulu sebelum menuduh orang.", [
	["c", "Riko mengira Dinda mengambil pensilnya dan marah. Ternyata pensil itu terjatuh di bawah meja. Apa yang sebaiknya Riko lakukan?",
		["@dinda", "Minta maaf menuduh", "Dinda memaafkan Riko."],
		["pensil", "Pura-pura tak marah", "Dinda sudah sakit hati. Riko perlu minta maaf."],
		["bola", "Bilang Dinda salah", "Riko yang keliru. Akui kesalahannya."],
		["pintu", "Menghindar dari Dinda", "Masalahnya belum selesai."]],
	["t", [["Riko", "Dinda, pensilku ketemu. Ternyata jatuh."], ["Dinda", "Tadi kamu menuduhku, lho."], ["Riko", "___, Dinda. Aku salah menuduhmu."], ["Dinda", "Tidak apa-apa. Lain kali tanya dulu, ya."]], "Maaf", "Mereka berbaikan.", 4],
	["s", "Susun ucapan Riko.", "Maaf,|aku|salah|menuduhmu.", "Maaf, aku salah menuduhmu."]]],
["Es Krim Jatuh", "Kantin Sekolah", "kantin", "sinta", "bimo", "Sinta menyenggol es krim Bimo.", [
	["f", "Es krim Bimo jatuh ke lantai. Ketuk es krimnya!", "es_krim gelas bola pensil", "Cari makanan dingin yang manis.", "Itu es krim Bimo!"],
	["c", "Sinta tanpa sengaja menyenggol es krim Bimo. Bimo kecewa. Apa yang sebaiknya Sinta lakukan?",
		["@bimo", "Maaf, tawarkan ganti", "Bimo merasa dihargai."],
		["es_krim", "Bilang itu salah Bimo", "Itu tidak adil. Sinta yang menyenggolnya."],
		["bola", "Pergi menghindar", "Bimo akan tetap kecewa. Bertanggung jawablah."],
		["pintu", "Tertawa saja", "Bimo sedih. Tunjukkan bahwa Sinta peduli."]],
	["s", "Susun ucapan Sinta.", "Maaf,|aku|akan|menggantinya,|ya?", "Maaf, aku akan menggantinya, ya?"]]],
["Janji yang Terlupa", "Rumah", "rumah", "dinda", "riko", "Janji adalah tanggung jawab. Maaf harus tulus.", [
	["c", "Dinda berjanji menemani Riko belajar tetapi malah bermain dan lupa. Bagaimana perasaan Dinda saat ingat?",
		["@dinda:minta_maaf", "Menyesal", "Betul. Dinda sadar sudah mengecewakan Riko."],
		["@dinda:menang", "Bangga", "Dinda sudah mengecewakan temannya."],
		["@dinda:senang", "Senang sekali", "Riko kecewa, jadi Dinda merasa bersalah."],
		["@dinda:idle", "Biasa saja", "Dinda peduli pada janjinya."]],
	["c", "Apa yang sebaiknya Dinda lakukan?",
		["@riko", "Maaf, temani belajar", "Riko memaafkan karena Dinda menepati janjinya."],
		["bola", "Ajak Riko bermain", "Riko masih kecewa. Minta maaf dulu."],
		["pintu", "Menunggu Riko marah", "Masalah tidak selesai dengan menunggu."],
		["buku", "Suruh Riko belajar", "Itu tidak menepati janji."]],
	["t", [["Dinda", "Riko, tadi aku lupa janji kita."], ["Riko", "Aku menunggu lama."], ["Dinda", "___, Riko. Ayo belajar sekarang."], ["Riko", "Baiklah. Terima kasih, Dinda."]], "Maaf", "Dinda menepati janjinya.", 4]]],
["Berbaikan", "Taman", "taman", "bimo", "sinta", "Tantangan akhir: minta maaf dan perbaiki kesalahan.", [
	["c", "Bimo tidak sengaja menendang bola ke bunga yang ditanam Sinta. Bunganya patah. Apa yang sebaiknya Bimo lakukan?",
		["@sinta", "Maaf, bantu menanam", "Sinta senang Bimo bertanggung jawab."],
		["bunga", "Sembunyikan bunga", "Sinta akan sedih jika tidak tahu."],
		["bola", "Bilang bolanya salah", "Bimo yang menendangnya. Akui kesalahan."],
		["pintu", "Pergi bermain", "Bunganya masih patah. Bimo perlu bertanggung jawab."]],
	["d", "Bantu Bimo memperbaiki taman.", "bunga>pot bola>mainan buku_cerita>rak", "Taman cantik lagi."],
	["s", "Susun ucapan Bimo.", "Maaf,|aku|tidak|sengaja|merusak|bungamu.", "Maaf, aku tidak sengaja merusak bungamu."],
	["t", [["Bimo", "Sinta, bunga yang kamu tanam patah karena bolaku."], ["Sinta", "Aduh, aku sedih sekali."], ["Bimo", "___, Sinta. Aku akan membantumu menanamnya lagi."], ["Sinta", "Terima kasih sudah jujur."]], "Maaf", "Persahabatan mereka makin kuat.", 4]]],
],
[ # Level 4: Permisi
["Terlambat Masuk", "Koridor Sekolah", "koridor", "bimo", "dinda", "Pelajaran sedang berlangsung. Izin dulu sebelum masuk.", [
	["c", "Bimo terlambat. Pelajaran sudah dimulai dan pintu kelas tertutup. Apa yang sebaiknya Bimo lakukan?",
		["pintu", "Ketuk, lalu minta izin", "Bu Guru mempersilakan Bimo masuk."],
		["bola", "Buka pintu keras", "Itu mengganggu kelas. Ketuk dengan pelan."],
		["tas", "Masuk tanpa izin", "Itu kurang sopan. Minta izin dulu."],
		["kursi", "Tunggu bel pulang", "Bimo kehilangan pelajaran."]],
	["s", "Susun ucapan Bimo kepada Bu Guru.", "Permisi,|Bu,|saya|boleh|masuk?", "Permisi, Bu, saya boleh masuk?"],
	["t", [["Bimo", "___, Bu. Maaf saya terlambat."], ["Bu Guru", "Silakan masuk, Bimo."], ["Bimo", "Terima kasih, Bu."], ["Bu Guru", "Ayo ikuti pelajaran."]], "Permisi", "Bimo masuk dengan sopan.", 4]]],
["Lorong Perpustakaan", "Perpustakaan", "kelas", "riko", "sinta", "Lorongnya sempit dan Sinta sedang fokus membaca.", [
	["c", "Riko ingin lewat, tetapi Sinta sedang membaca di lorong yang sempit. Bagaimana cara Riko berbicara?",
		["@riko:bicara", "Pelan dan sopan", "Betul. Perpustakaan harus tenang."],
		["@riko:menang", "Keras dan gembira", "Itu mengganggu orang membaca."],
		["@riko:bingung", "Diam dan bingung", "Lebih baik berkata permisi dengan pelan."],
		["@riko:minta_maaf", "Dengan wajah menyesal", "Riko belum berbuat salah, cukup bilang permisi."]],
	["c", "Apa yang paling tepat Riko lakukan?",
		["@sinta", "Permisi, lewat pelan", "Sinta bergeser sedikit dan Riko lewat."],
		["buku_cerita", "Melangkahi buku Sinta", "Itu tidak sopan dan bisa menginjak buku."],
		["bola", "Dorong Sinta", "Itu bisa menyakiti Sinta."],
		["pintu", "Pergi lewat jalan lain", "Itu boleh, tetapi bisa bilang permisi dulu."]],
	["s", "Susun ucapan Riko.", "Permisi,|Sinta,|aku|mau|lewat,|ya.", "Permisi, Sinta, aku mau lewat, ya."]]],
["Antrean Kantin", "Kantin Sekolah", "kantin", "dinda", "riko", "Antre itu adil. Jangan menyela tanpa izin.", [
	["c", "Dinda ingin mengambil sendok, tetapi antrean panjang menutup jalannya. Apa yang sebaiknya Dinda lakukan?",
		["@riko", "Permisi, lalu antre", "Riko memberi jalan dengan senang hati."],
		["nampan", "Menyelip tanpa bicara", "Itu tidak adil bagi yang sudah antre."],
		["bola", "Dorong orang", "Itu berbahaya. Bicara dengan sopan."],
		["pintu", "Ambil sendok orang", "Itu bukan milik Dinda."]],
	["d", "Bantu Dinda membawa nampan dengan benar.", "nampan>nampan gelas>meja", "Nampan sampai dengan aman."],
	["t", [["Dinda", "___, Riko. Aku mau mengambil sendok."], ["Riko", "Silakan, Dinda."], ["Dinda", "Terima kasih sudah memberi jalan."], ["Riko", "Sama-sama."]], "Permisi", "Antrean tertib dan Dinda senang.", 4]]],
["Pinjam Kotak Pensil", "Ruang Kelas", "kelas", "sinta", "dinda", "Meminjam barang butuh izin pemiliknya.", [
	["f", "Sinta ingin meminjam sesuatu milik Dinda. Ketuk kotak pensilnya!", "kotak_pensil kursi bola gelas", "Cari tempat menyimpan alat tulis.", "Itu kotak pensil Dinda!"],
	["c", "Dinda sedang menulis dan belum tahu Sinta ada di sampingnya. Apa yang sebaiknya Sinta lakukan?",
		["@dinda", "Permisi, izin pinjam", "Dinda mengizinkan karena Sinta sopan."],
		["kotak_pensil", "Mengambil tanpa bicara", "Itu tidak sopan. Minta izin dulu."],
		["bola", "Tarik kotak pensil", "Itu bisa merusak barangnya."],
		["pintu", "Tunggu Dinda pergi", "Lebih baik bertanya langsung."]],
	["t", [["Sinta", "___, Dinda. Boleh aku pinjam kotak pensilmu?"], ["Dinda", "Boleh, silakan."], ["Sinta", "Terima kasih, nanti kukembalikan."], ["Dinda", "Iya, sama-sama."]], "Permisi", "Sinta meminjam dengan sopan.", 4]]],
["Petualangan di Kota", "Kota", "kota", "sinta", "dinda", "Tantangan akhir: gunakan kata sopan di setiap tempat.", [
	["c", "Sinta dan Dinda mengunjungi toko buku. Di pintu ada orang yang sedang berbincang. Apa yang sebaiknya Sinta lakukan?",
		["@dinda", "Permisi lalu menunggu", "Orang itu bergeser dan mempersilakan mereka masuk."],
		["pintu", "Terobos di tengah", "Itu tidak sopan dan bisa menabrak."],
		["bola", "Berteriak agar minggir", "Itu kasar. Pakai kata sopan."],
		["bunga", "Pulang karena malu", "Sinta boleh sopan tanpa takut."]],
	["d", "Bantu penjaga toko menata barang.", "buku_cerita>rak bunga>pot bola>mainan", "Toko tertata rapi."],
	["s", "Susun ucapan Sinta kepada orang di pintu.", "Permisi,|Pak,|boleh|kami|lewat,|ya?", "Permisi, Pak, boleh kami lewat, ya?"],
	["t", [["Sinta", "___, Bu. Boleh aku bertanya?"], ["Penjaga", "Tentu, mau cari apa?"], ["Sinta", "Buku cerita petualangan, Bu."], ["Penjaga", "Ada di rak sebelah sana."]], "Permisi", "Mereka menemukan buku dan pulang gembira.", 4]]],
],
]
