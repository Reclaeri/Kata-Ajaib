# Detektif Kata Ajaib

Mini game pengganti "Lengkapi Percakapan". Anak menonton video situasi sehari-hari, lalu memilih kata sopan yang tepat: Tolong, Terima Kasih, Maaf, atau Permisi.

## Alur

1. Pengantar: judul, karakter detektif, deskripsi, tombol Mulai.
2. Instruksi singkat "Cara bermain" dengan VO G02.
3. Untuk tiap soal: video diputar otomatis dan empat pilihan belum tampil. Setelah video selesai, bingkai video mengecil, pertanyaan dan empat tombol muncul, VO G04 diputar. Tombol "Tonton Lagi" memutar ulang video.
4. Jawaban benar: SFX, animasi bintang, pesan "Hebat! Kamu memilih kata yang tepat!", VO G05, lalu transisi ke soal berikutnya.
5. Jawaban salah: SFX lembut, pesan "Belum tepat, ayo amati lagi!", VO G06. Tombol yang salah dinonaktifkan dan anak mencoba lagi.
6. Hasil: bintang 1 sampai 3, jumlah benar pada percobaan pertama, empat kata yang ditemukan, VO R01 (ditambah R02 bila bintang bonus didapat). Tombol Main Lagi dan Lanjut.

Satu sesi = 4 video: satu per kata, dipilih acak dari 3 video tiap kata (total 12 video), lalu diacak urutannya. Video yang baru dipakai di sesi sebelumnya dihindari, dan video pertama tidak sama dengan video pertama sesi sebelumnya. Logikanya ada di `DetectiveData.pick_session()`; ubah `SESSION_SIZE` bila ingin sesi lebih panjang.

## Format video

Godot 4 hanya memutar Ogg Theora (`.ogv`) secara bawaan. `.mp4` tidak bisa dibuka oleh `VideoStreamPlayer`, jadi keempat video sumber sudah di-transcode (bukan sekadar ganti ekstensi) ke `.ogv`:

```
ffmpeg -i detective_tolong.mp4 -c:v libtheora -q:v 7 -pix_fmt yuv420p -c:a libvorbis -q:a 4 detective_tolong.ogv
```

Letakkan hasilnya di `res://assets/video/`. Rasio video dibaca dari ukuran asli video, jadi video 16:9 maupun rasio lain tampil tanpa terpotong dan tanpa melar (video non-16:9 diberi latar gelap di sisinya).

## Mengganti video

Timpa file `.ogv` di `res://assets/video/` dengan nama yang sama. Tidak ada kode yang perlu diubah.

## Menambah soal atau video baru

1. Transcode video ke `.ogv` seperti di atas dan taruh di `res://assets/video/`.
2. Di `scripts/minigame/DetectiveData.gd`, salin satu blok di `ITEMS`, lalu ganti `id`, `video`, `correct_answer`, dan `situation`.
3. Jawaban benar harus sama persis dengan salah satu isi `options`.

Sesi memilih dari soal di `ITEMS` yang file videonya ada (lihat `pick_session`). Tiap kata sebaiknya punya minimal 2-3 video agar ada variasi. Bintang dihitung dari jumlah soal sesi (3 bintang bila semua benar pada percobaan pertama, 2 bila minimal 60 persen, selain itu 1), sama seperti mini game lain.

Untuk mengacak urutan tombol jawaban, ubah `SHUFFLE_OPTIONS` menjadi `true`.

## Audio

Semua lewat `VoiceManager` dan `AudioManager` yang sudah ada.

| Saat | SFX | VO |
|---|---|---|
| Mini game dibuka | `minigame_start` | - |
| Setelah Mulai | klik tombol (otomatis dari `UI.button`) | G02 |
| Video diputar | musik latar dijeda | tidak ada |
| Video selesai | `pop` | G04 |
| Benar | `correct`, `star` | G05 |
| Salah | `wrong` | G06 |
| Hasil | `minigame_complete` | R01, lalu R02 bila ada bintang bonus |

Sebelum video dimulai, `AudioManager.stop_voice()` dipanggil, dan soal berikutnya menunggu VO selesai. VO tidak bertumpuk dengan video. Audio dari dalam file video diputar lewat bus `Voice`, jadi ikut Volume Narator. Bila ada pemain yang mendengar kata jawaban dari suara video, matikan suara video dengan menghapus audio saat transcode (`-an`).

VO G05 ("Hebat! Kamu berhasil!") dan G06 ("Tidak apa-apa, ayo coba lagi!") berbeda kalimat dengan teks di layar. Bila ingin sama persis, rekam VO khusus lalu isi `vo_correct` dan `vo_wrong` di `DetectiveData.gd`. Bila file VO belum ada, VoiceManager memakai teks di layar lewat suara sistem.

## Integrasi misi, bintang, progres

- `SceneManager.SCENES` dan `GAMEPLAY`: kunci `detective_word` menggantikan `complete_conversation`.
- `MiniGameMenu.gd`: kartu ketiga menjadi "Detektif Kata Ajaib" dengan ikon `icon_detective`.
- Bintang bonus lewat `GameManager.complete_minigame("detective_word")`, hanya sekali, tersimpan di `SaveManager.data["minigames"]`. Karena id berbeda dari `complete_conversation`, pemain yang sudah mengambil bonus game lama bisa mengambil satu bonus lagi di game baru.
- Langkah dialog (`DialogStep`) di Misi Utama tidak diubah.

## Penanganan error

- Video yang tidak ditemukan: `push_error`, soal itu dilewati. Di mode pengembangan (debug build) halaman pengantar menampilkan banner merah berisi jalur video yang hilang.
- Video gagal dibuka atau tidak mulai dalam 2,5 detik: mode pengembangan menampilkan "ERROR VIDEO" dengan tombol "Lewati soal"; build rilis melewati soal itu diam-diam.
- Tidak ada satu pun video: halaman ramah dengan tombol Kembali.
- Video tidak pernah diganti dengan video lain.

## Daftar file

Baru:
- `scripts/minigame/DetectiveData.gd`
- `scripts/minigame/DetectiveWord.gd`
- `scenes/minigame/DetectiveWord.tscn`
- `assets/icons/icon_detective.svg`
- `assets/video/detective_tolong.ogv`, `detective_terima_kasih.ogv`, `detective_maaf.ogv`, `detective_permisi.ogv`
- `docs/DETEKTIF_KATA_AJAIB.md`

Diubah:
- `scripts/managers/SceneManager.gd`
- `scripts/minigame/MiniGameMenu.gd`

Tidak lagi dipakai (boleh dihapus): `scripts/minigame/CompleteConversation.gd`, `scenes/minigame/CompleteConversation.tscn`.

Setelah menyalin file ke project, buka project di editor sekali agar Godot membuat file `.uid` dan `.import` untuk file baru.

## Video tambahan (Desember 2026)
8 video baru (2 per kata) ditambahkan: `detective_<kata>_2.ogv` dan `_3.ogv` untuk tolong, terima_kasih, maaf, permisi. Durasi 4 detik, 1280x720, **tanpa jalur audio** (`-an`), sehingga tidak ada suara video yang membocorkan jawaban.
Perintah konversi yang dipakai:
```
ffmpeg -i sumber.mp4 -an -c:v libtheora -q:v 7 -pix_fmt yuv420p detective_<kata>_<n>.ogv
```
Empat video lama (`detective_tolong/terima_kasih/maaf/permisi.ogv`) tidak diubah dan masih punya jalur audio.
