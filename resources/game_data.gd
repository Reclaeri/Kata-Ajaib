class_name GameData
extends RefCounted
## Semua konten game (kata, misi, mini game). Edit di sini untuk mengubah soal/cerita.

const WORD_ORDER := ["tolong", "terima_kasih", "maaf", "permisi"]

# story = cerita fitur LIHAT (3 adegan), coba = latihan fitur COBA
const WORDS := {
	"tolong": {
		"label": "Tolong", "color": "3d8bff",
		"arti": "Kata tolong digunakan ketika kita membutuhkan bantuan dari orang lain.",
		"contoh": "Tolong bantu aku, ya!",
		"story": {"bg": "sekolah", "chars": ["bimo", "sinta"], "obj": "buku", "beats": [
			"Bimo membawa banyak buku dari perpustakaan.",
			"Bimo kesulitan. Ia berkata, \"Tolong bantu aku, ya!\"",
			"Sinta membantu membawakan buku. Bimo senang!"]},
		"coba": {"char": "bimo", "obj": "buku", "bg": "sekolah", "text": "Bimo kesulitan membawa buku.",
			"q": "Kata apa yang sebaiknya diucapkan Bimo?", "hint": "Bimo butuh bantuan. Kata apa yang dipakai untuk meminta bantuan?"}
	},
	"terima_kasih": {
		"label": "Terima Kasih", "color": "ff6fa5",
		"arti": "Kita mengucapkan terima kasih ketika menerima bantuan atau kebaikan.",
		"contoh": "Terima kasih sudah membantuku!",
		"story": {"bg": "taman", "chars": ["riko", "sinta"], "obj": "hadiah", "beats": [
			"Riko datang membawa sebuah hadiah untuk Sinta.",
			"Sinta menerima hadiahnya dan berkata, \"Terima kasih, ya!\"",
			"Riko tersenyum. Mereka berdua senang!"]},
		"coba": {"char": "sinta", "obj": "hadiah", "bg": "taman", "text": "Sinta menerima hadiah dari temannya.",
			"q": "Kata apa yang sebaiknya diucapkan Sinta?", "hint": "Sinta diberi hadiah yang baik. Kata apa untuk menghargai kebaikan?"}
	},
	"maaf": {
		"label": "Maaf", "color": "3ec46d",
		"arti": "Kita mengucapkan maaf ketika melakukan kesalahan.",
		"contoh": "Maaf, aku tidak sengaja.",
		"story": {"bg": "taman", "chars": ["riko", "dinda"], "obj": "air", "beats": [
			"Riko tidak sengaja menumpahkan air di dekat Dinda.",
			"Riko berkata, \"Maaf, aku tidak sengaja.\"",
			"Dinda memaafkan Riko. Mereka membersihkannya bersama."]},
		"coba": {"char": "riko", "obj": "air", "bg": "taman", "text": "Riko tidak sengaja menumpahkan air.",
			"q": "Kata apa yang sebaiknya diucapkan Riko?", "hint": "Riko melakukan kesalahan. Kata apa yang dipakai setelah berbuat salah?"}
	},
	"permisi": {
		"label": "Permisi", "color": "ff9f1c",
		"arti": "Kita mengucapkan permisi ketika ingin melewati seseorang atau meminta izin.",
		"contoh": "Permisi, boleh aku lewat?",
		"story": {"bg": "sekolah", "chars": ["bimo", "dinda"], "obj": "kursi", "beats": [
			"Bimo sedang duduk di dekat pintu kelas.",
			"Dinda ingin lewat. Ia berkata, \"Permisi, boleh aku lewat?\"",
			"Bimo bergeser. Dinda pun lewat dengan sopan."]},
		"coba": {"char": "dinda", "obj": "kursi", "bg": "sekolah", "text": "Dinda ingin melewati seseorang yang sedang duduk.",
			"q": "Kata apa yang sebaiknya diucapkan Dinda?", "hint": "Dinda ingin lewat di depan orang. Kata apa yang sopan untuk itu?"}
	}
}

# t=judul, c=karakter utama, o=karakter lain, obj=ikon benda, s=kejadian, q=pertanyaan,
# a=jawaban benar, f=feedback benar, h=feedback salah + petunjuk
const LEVELS := [
	{"name": "Sekolah Ceria", "word": "tolong", "badge": "Bintang Penolong", "badge_name": "Lencana Bintang Penolong", "badge_icon": "badge_penolong", "bg": "sekolah",
	"missions": [
		{"t": "Buku Bimo", "c": "bimo", "o": "sinta", "obj": "buku",
		"s": "Di depan kelas, Bimo membawa setumpuk buku tugas yang tinggi sekali. Buku-bukunya hampir jatuh.",
		"q": "Kata apa yang sebaiknya diucapkan Bimo kepada Sinta?", "a": "Tolong",
		"f": "Hebat! Bimo berkata, \"Tolong bantu aku bawa buku, ya!\"",
		"h": "Belum tepat. Bimo butuh bantuan membawa buku. Ayo coba lagi!"},
		{"t": "Pensil Sinta", "c": "sinta", "o": "riko", "obj": "pensil",
		"s": "Pensil Sinta menggelinding ke kolong meja. Tangan Sinta tidak sampai untuk mengambilnya.",
		"q": "Kata apa yang sebaiknya diucapkan Sinta kepada Riko?", "a": "Tolong",
		"f": "Pintar! Sinta berkata, \"Tolong ambilkan pensilku, ya!\"",
		"h": "Hampir. Sinta tidak bisa mengambil pensil sendiri, jadi ia perlu meminta apa?"},
		{"t": "Kelas Berantakan", "c": "riko", "o": "dinda", "obj": "kursi",
		"s": "Setelah bermain, kursi di kelas berantakan. Kursinya berat dan Riko tidak kuat mengangkatnya sendirian.",
		"q": "Kata apa yang sebaiknya diucapkan Riko kepada Dinda?", "a": "Tolong",
		"f": "Keren! Riko berkata, \"Tolong bantu aku merapikan kelas, ya!\"",
		"h": "Belum tepat. Pekerjaan ini berat, Riko perlu dibantu. Coba lagi, ya!"},
		{"t": "Tali Sepatu", "c": "dinda", "o": "bimo", "obj": "sepatu",
		"s": "Tali sepatu Dinda terlepas. Dinda belum pandai mengikatnya, padahal sebentar lagi masuk kelas.",
		"q": "Kata apa yang sebaiknya diucapkan Dinda kepada Bimo?", "a": "Tolong",
		"f": "Betul! Dinda berkata, \"Tolong ikatkan tali sepatuku, ya!\"",
		"h": "Hampir benar. Dinda belum bisa mengikat tali sepatu. Kata apa untuk meminta bantuan?"},
		{"t": "Kotak Bekal", "c": "bimo", "o": "sinta", "obj": "kotak_bekal",
		"s": "Waktu istirahat, Bimo sudah lapar. Tutup kotak bekalnya sangat rapat dan tidak bisa dibuka.",
		"q": "Kata apa yang sebaiknya diucapkan Bimo kepada Sinta?", "a": "Tolong",
		"f": "Hebat! Bimo berkata, \"Tolong bukakan kotak bekalku, ya!\"",
		"h": "Belum tepat. Bimo tidak bisa membuka kotak bekalnya. Ia butuh apa dari temannya?"}
	]},
	{"name": "Taman Persahabatan", "word": "terima_kasih", "badge": "Hati Persahabatan", "badge_name": "Lencana Hati Persahabatan", "badge_icon": "badge_persahabatan", "bg": "taman",
	"missions": [
		{"t": "Hadiah Dinda", "c": "dinda", "o": "sinta", "obj": "hadiah",
		"s": "Hari ini Dinda berulang tahun. Sinta datang membawa sebuah hadiah cantik untuk Dinda.",
		"q": "Kata apa yang sebaiknya diucapkan Dinda kepada Sinta?", "a": "Terima Kasih",
		"f": "Pintar! Dinda berkata, \"Terima kasih hadiahnya, ya!\"",
		"h": "Belum tepat. Dinda diberi hadiah yang baik. Bagaimana cara menghargainya?"},
		{"t": "Berbagi Bekal", "c": "bimo", "o": "dinda", "obj": "kotak_bekal",
		"s": "Bola Riko menggelinding jauh ke semak-semak. Bimo mencarinya dan membawakannya kembali.",
		"q": "Kata apa yang sebaiknya diucapkan Riko kepada Bimo?", "a": "Terima Kasih",
		"f": "Hebat! Riko berkata, \"Terima kasih sudah menemukan bolaku!\"",
		"h": "Hampir. Bimo sudah berbuat baik pada Riko. Kata apa yang pantas Riko ucapkan?"},
		{"t": "Taman Bersama", "c": "riko", "o": "sinta", "obj": "bunga",
		"s": "Riko ingin bermain balok susun, tetapi ia tidak membawa mainan. Sinta meminjamkan mainannya.",
		"q": "Kata apa yang sebaiknya diucapkan Riko kepada Sinta?", "a": "Terima Kasih",
		"f": "Keren! Riko berkata, \"Terima kasih sudah meminjamkan mainan!\"",
		"h": "Belum tepat. Sinta sudah berbaik hati meminjamkan mainan. Coba lagi, ya!"},
		{"t": "Hadiah Kejutan", "c": "sinta", "o": "riko", "obj": "hadiah",
		"s": "Bimo lupa membawa bekal. Dinda membuka bekalnya dan membaginya dengan Bimo.",
		"q": "Kata apa yang sebaiknya diucapkan Bimo kepada Dinda?", "a": "Terima Kasih",
		"f": "Betul! Bimo berkata, \"Terima kasih sudah berbagi bekal!\"",
		"h": "Hampir benar. Dinda berbagi bekal dengan baik. Kata apa untuk berterima kasih?"},
		{"t": "Pesta Persahabatan", "c": "sinta", "o": "riko", "obj": "hadiah",
		"s": "Sinta terpeleset di taman dan terjatuh. Riko datang dan mengulurkan tangan untuk membantu Sinta berdiri.",
		"q": "Kata apa yang sebaiknya diucapkan Sinta kepada Riko?", "a": "Terima Kasih",
		"f": "Hebat! Sinta berkata, \"Terima kasih sudah menolongku!\"",
		"h": "Belum tepat. Riko sudah menolong Sinta. Kata apa yang tepat untuk Sinta?"}
	]},
	{"name": "Rumah Bahagia", "word": "maaf", "badge": "Matahari Kebaikan", "badge_name": "Lencana Matahari Kebaikan", "badge_icon": "badge_kebaikan", "bg": "rumah",
	"missions": [
		{"t": "Air Tumpah", "c": "sinta", "o": "dinda", "obj": "air",
		"s": "Saat membawa gelas, Sinta tersandung. Air tumpah dan membasahi lantai rumah.",
		"q": "Kata apa yang sebaiknya diucapkan Sinta?", "a": "Maaf",
		"f": "Pintar! Sinta berkata, \"Maaf, aku tidak sengaja. Aku bersihkan, ya!\"",
		"h": "Belum tepat. Sinta membuat lantai basah tanpa sengaja. Kata apa setelah berbuat salah?"},
		{"t": "Mainan Berantakan", "c": "riko", "o": "bimo", "obj": "mainan",
		"s": "Riko meminjam mobil mainan Bimo. Tanpa sengaja, roda mobil itu patah.",
		"q": "Kata apa yang sebaiknya diucapkan Riko kepada Bimo?", "a": "Maaf",
		"f": "Hebat! Riko berkata, \"Maaf, aku tidak sengaja merusak mainanmu.\"",
		"h": "Hampir. Riko merusak mainan milik temannya. Ia perlu mengucapkan apa?"},
		{"t": "Memperbaiki Kesalahan", "c": "dinda", "o": "sinta", "obj": "gelas",
		"s": "Saat berlari di ruang keluarga, Dinda tidak sengaja menginjak kaki Sinta.",
		"q": "Kata apa yang sebaiknya diucapkan Dinda kepada Sinta?", "a": "Maaf",
		"f": "Keren! Dinda berkata, \"Maaf, aku tidak sengaja menginjak kakimu.\"",
		"h": "Belum tepat. Kaki Sinta jadi sakit karena Dinda. Kata apa yang tepat?"},
		{"t": "Percakapan dengan Ibu", "c": "bimo", "obj": "krayon",
		"s": "Bimo bermain krayon. Tanpa sadar, krayonnya mencoret dinding rumah yang bersih.",
		"q": "Kata apa yang sebaiknya diucapkan Bimo kepada ibu?", "a": "Maaf",
		"f": "Betul! Bimo berkata, \"Maaf, aku salah. Aku akan membersihkannya.\"",
		"h": "Hampir benar. Bimo membuat dinding menjadi kotor. Kata apa yang sebaiknya ia ucapkan?"},
		{"t": "Hari yang Menyenangkan", "c": "riko", "obj": "air",
		"s": "Adik sedang tidur siang. Riko bermain terlalu ribut sampai adik terbangun dan menangis.",
		"q": "Kata apa yang sebaiknya diucapkan Riko kepada adik?", "a": "Maaf",
		"f": "Hebat! Riko berkata, \"Maaf ya, Dik. Aku tidak akan mengganggumu lagi.\"",
		"h": "Belum tepat. Riko membuat adik menangis. Kata apa untuk menyesali kesalahan?"}
	]},
	{"name": "Kota Sopan", "word": "permisi", "badge": "Pahlawan Kesopanan", "badge_name": "Lencana Pahlawan Kesopanan", "badge_icon": "badge_pahlawan", "bg": "kota",
	"missions": [
		{"t": "Melewati Orang", "c": "dinda", "o": "riko", "obj": "kursi",
		"s": "Di halte bus kota, Riko sedang duduk di jalan setapak. Dinda ingin lewat membawa belanjaan.",
		"q": "Kata apa yang sebaiknya diucapkan Dinda kepada Riko?", "a": "Permisi",
		"f": "Pintar! Dinda berkata, \"Permisi, aku boleh lewat?\"",
		"h": "Belum tepat. Dinda ingin lewat di depan orang. Kata apa yang sopan untuk itu?"},
		{"t": "Mencari Jalan", "c": "bimo", "obj": "pintu",
		"s": "Bimo ingin menemui Bu Guru di ruang guru. Pintunya sedang tertutup.",
		"q": "Kata apa yang sebaiknya diucapkan Bimo sebelum masuk?", "a": "Permisi",
		"f": "Hebat! Bimo berkata, \"Permisi, Bu Guru, boleh saya masuk?\"",
		"h": "Hampir. Bimo ingin masuk ke ruangan orang lain. Kata apa yang sopan?"},
		{"t": "Menata Barang", "c": "sinta", "o": "riko", "obj": "bunga",
		"s": "Riko sedang asyik mengobrol dengan temannya. Sinta ingin mengajak Riko bermain.",
		"q": "Kata apa yang sebaiknya diucapkan Sinta untuk meminta perhatian?", "a": "Permisi",
		"f": "Keren! Sinta berkata, \"Permisi, Riko, boleh aku bicara sebentar?\"",
		"h": "Belum tepat. Sinta ingin memanggil tanpa mengganggu. Kata apa yang sopan?"},
		{"t": "Meminta Izin", "c": "dinda", "o": "sinta", "obj": "buku",
		"s": "Dinda dan teman-teman sedang menonton televisi. Riko ingin lewat di depan mereka.",
		"q": "Kata apa yang sebaiknya diucapkan Riko?", "a": "Permisi",
		"f": "Betul! Riko berkata, \"Permisi, aku lewat dulu, ya.\"",
		"h": "Hampir benar. Riko lewat di depan orang yang sedang menonton. Kata apa yang sopan?"},
		{"t": "Petualangan di Kota", "c": "sinta", "o": "dinda", "obj": "pintu",
		"s": "Di taman bacaan, Dinda ingin meminjam buku yang sedang dipegang Sinta.",
		"q": "Kata apa yang dipakai Dinda untuk memulai meminta izin?", "a": "Permisi",
		"f": "Hebat! Dinda berkata, \"Permisi, boleh aku pinjam buku itu?\"",
		"h": "Belum tepat. Dinda ingin meminta izin dengan sopan. Kata apa untuk memulainya?"}
	]}
]

# c = yang bicara dengan kata yang hilang, o = teman bicara
# k = kalimat KUNCI sangat pendek (maks 4 kata, untuk kartu Pasangkan Kata)
# s = kejadian (dibacakan di Dengarkan dan Pilih)
# l1 = ucapan o, l2 = ucapan c (___ = kata yang hilang)
const MINI := [
	{"k": "Botol susah dibuka", "a": "Tolong", "c": "bimo", "o": "sinta", "obj": "botol", "s": "Bimo tidak bisa membuka tutup botol minumnya.", "l1": "Bimo, kamu kenapa?", "l2": "___ bukakan botol ini, ya!"},
	{"k": "Buku di rak tinggi", "a": "Tolong", "c": "sinta", "o": "riko", "obj": "buku", "s": "Sinta tidak sampai mengambil buku di rak yang tinggi.", "l1": "Sinta, kamu mau ambil apa?", "l2": "___ ambilkan buku itu, ya!"},
	{"k": "Kursi sangat berat", "a": "Tolong", "c": "riko", "o": "dinda", "obj": "kursi", "s": "Riko tidak kuat mengangkat kursi yang berat.", "l1": "Kursinya berat sekali, ya.", "l2": "___ bantu aku mengangkatnya!"},
	{"k": "Dapat pensil", "a": "Terima Kasih", "c": "dinda", "o": "sinta", "obj": "pensil", "s": "Sinta meminjamkan pensil kepada Dinda.", "l1": "Ini pensil untukmu, Dinda.", "l2": "___ sudah meminjamkan pensil!"},
	{"k": "Mainan jadi rapi", "a": "Terima Kasih", "c": "riko", "o": "bimo", "obj": "mainan", "s": "Bimo membantu Riko merapikan mainan.", "l1": "Mainanmu sudah rapi sekarang.", "l2": "___ sudah membantuku!"},
	{"k": "Diberi es krim", "a": "Terima Kasih", "c": "bimo", "o": "dinda", "obj": "es_krim", "s": "Dinda memberi Bimo sebuah es krim.", "l1": "Ini es krim untukmu, Bimo.", "l2": "___ es krimnya, ya!"},
	{"k": "Menabrak teman", "a": "Maaf", "c": "sinta", "o": "riko", "obj": "bola", "s": "Sinta tidak sengaja menabrak Riko.", "l1": "Aduh!", "l2": "___, aku tidak sengaja!"},
	{"k": "Gelas jatuh", "a": "Maaf", "c": "bimo", "o": "dinda", "obj": "gelas", "s": "Bimo tidak sengaja memecahkan gelas.", "l1": "Gelasnya jatuh!", "l2": "___, aku akan membersihkannya."},
	{"k": "Buku lupa dibawa", "a": "Maaf", "c": "dinda", "o": "sinta", "obj": "buku", "s": "Dinda lupa membawa buku milik Sinta.", "l1": "Mana bukuku, Dinda?", "l2": "___, bukumu lupa kubawa."},
	{"k": "Lorong sempit", "a": "Permisi", "c": "riko", "o": "dinda", "obj": "kursi", "s": "Riko ingin lewat di lorong yang sempit.", "l1": "Lorongnya sempit, ya.", "l2": "___, aku mau lewat, ya!"},
	{"k": "Pintu tertutup", "a": "Permisi", "c": "dinda", "o": "bimo", "obj": "pintu", "s": "Dinda ingin masuk ke kelas yang pintunya tertutup.", "l1": "Itu Bu Guru ada di dalam kelas.", "l2": "___, boleh aku masuk?"},
	{"k": "Bu Guru sibuk", "a": "Permisi", "c": "sinta", "o": "riko", "obj": "gelembung", "s": "Sinta ingin bertanya kepada Bu Guru yang sedang sibuk.", "l1": "Bu Guru sedang sibuk menulis.", "l2": "___, Bu, boleh bertanya?"}
]

const MATCH_BOARDS := 2

## Pose karakter pada kartu Pasangkan Kata, menurut kata yang cocok: anak langsung menangkap suasananya.
const WORD_POSE := {"Tolong": "bingung", "Terima Kasih": "senang", "Maaf": "minta_maaf", "Permisi": "idle"}
## Kesulitan Pasangkan Kata per kelas: [jumlah papan, jumlah pasangan per papan].
const MATCH_LEVEL := {1: [2, 3], 2: [2, 4], 3: [3, 4]}

static func label_of(id: String) -> String:
	return WORDS[id]["label"]

static func word_color(label: String) -> Color:
	for id in WORD_ORDER:
		if WORDS[id]["label"] == label:
			return Color(WORDS[id]["color"])
	return Color("8e6bff")

static func word_id(label: String) -> String:
	for id in WORD_ORDER:
		if WORDS[id]["label"] == label:
			return id
	return ""

## Empat pilihan jawaban (semua kata) dengan urutan acak.
static func choices(_answer: String = "") -> Array:
	var all: Array = []
	for id in WORD_ORDER:
		all.append(WORDS[id]["label"])
	all.shuffle()
	return all
