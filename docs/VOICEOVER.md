# Voice Over Kata Ajaib

## Status singkat

| Bagian | Status |
|---|---|
| VoiceManager.gd, integrasi di 20 script, slider Volume Narator | Selesai, lolos pemeriksaan sintaks GDScript |
| Script generator TTS (`tools/generate_vo.py`) | Selesai, sudah diuji alurnya |
| File audio narator (39 ID + 1321 kalimat misi di `Audio/VoiceOver/Text/`) | **Sudah dibuat** (id-ID-GadisNeural). Kurang 2 kalimat, lihat `docs/TAHAP10.md`; jalankan `BUAT_VO.bat` untuk melengkapi. |
| Uji di Godot | Belum bisa dijalankan (Godot tidak tersedia di sana). Lihat daftar uji manual di bawah. |

Selama file audio belum ada, game berjalan seperti sebelumnya: VoiceManager hanya memberi peringatan
satu kali per ID di panel Output, lalu teks lama dibacakan lewat `AudioManager.speak` (TTS sistem).

## Pasang

1. Salin folder `scripts/`, `tools/`, `Audio/` dan `docs/` ke root project Godot (timpa file `scripts/` yang berubah).
2. Daftarkan autoload di **Project > Project Settings > Globals > Autoload**, di bawah `AudioManager`:
   `VoiceManager` → `res://scripts/managers/VoiceManager.gd` (Enable dicentang).
   (atau di `project.godot`: `VoiceManager="*res://scripts/managers/VoiceManager.gd"`)
3. Buat audio (bagian berikut), buka project di Godot agar file `.wav` diimpor.

## Membuat audio

Satu suara narator dikunci di `Audio/VoiceOver/voice_lock.json`. Skrip menolak mencampur suara lain.

```bash
python tools/generate_vo.py --list                  # daftar 39 ID dan statusnya
python tools/generate_vo.py --provider edge         # gratis, tanpa key (pip install edge-tts, perlu ffmpeg)
export ELEVENLABS_API_KEY=...  ELEVENLABS_VOICE_ID=...   # pilih suara perempuan sendiri
python tools/generate_vo.py --provider elevenlabs
# alternatif: --provider azure (AZURE_SPEECH_KEY, AZURE_SPEECH_REGION) atau google (GOOGLE_TTS_API_KEY)
python tools/generate_vo.py --validate              # cek semua file ada, tidak kosong, tidak terpotong
```

Suara default perempuan: edge/azure `id-ID-GadisNeural`, google `id-ID-Wavenet-D`. Tempo diperlambat 8%.
Dengarkan hasilnya sebelum dipakai; kualitas "natural" tergantung layanan yang kamu pilih.
`--provider selftest` hanya membuat nada uji untuk mengecek alur di game, bukan suara narator.
Provider asli otomatis menimpa nada uji saat dijalankan.

Mengganti suara: `python tools/generate_vo.py --provider X --voice Y --force` (membuat ulang semua).

## Mengganti atau menambah VO

- Ganti naskah: ubah `text` di `tools/voice_manifest.json`, lalu `--only ID --force`.
- Tambah VO: tambah item `{id, folder, text}` di manifest (awalan ID menentukan folder:
  `WORD_`/`L` → Learning, `LEVEL` → Level, `MG` → MiniGame, `M` → Mission, `G` → Global, `R` → Reward),
  jalankan generator, lalu panggil `VoiceManager.play_voice("ID")` atau `VoiceManager.narrate(["ID"], "teks cadangan")`.
- Ganti rekaman manual: taruh file bernama `<ID>.wav` (atau `.ogg`/`.mp3`) di folder yang sama.

API VoiceManager: `play_voice(id, force=false)`, `play_sequence(ids, on_done)`, `narrate(ids, teks_bila_tak_ada_vo, teks_setelah_vo, key)`,
`stop_voice()`, `is_voice_playing()`, `set_voice_volume(0..1)`, `has_voice(id)`.

## ID VO dan lokasi pemanggilan

| ID | Dipanggil di | Saat |
|---|---|---|
| G01 | `MainMenu.gd` | Menu utama dibuka, sekali per sesi |
| G03 / G07 | `MissionMap.gd` | Peta misi dibuka sekali per sesi: G03 bila belum ada misi selesai, selain itu G07 |
| G02 + M01 | `MissionGameplay.gd` (`STEP_VO`) | Langkah "pilih tindakan" dimulai |
| M02 | idem | Langkah "seret benda" dimulai |
| M03 | idem | Langkah "susun kalimat" dimulai |
| M04 | idem | Langkah "lengkapi percakapan" dimulai; baris dialog pertama menunggu VO selesai |
| M05 | idem | Awal Tantangan Akhir (misi 5), sebelum petunjuk jenis langkah |
| MG02 | idem | Langkah "cari benda" dimulai |
| G05 | `MissionGameplay._good`, `LearningPractice`, `MiniGameBase.round_correct` | Jawaban benar |
| G06 (+G10 mulai salah ke-3) | `MissionGameplay._bad`; G06 saja di `LearningPractice`, `MiniGameBase.round_wrong` | Jawaban salah |
| G10 | `SettingsMenu.gd` | Contoh suara saat slider Volume Narator dilepas |
| LEVEL1–4 | `LevelSelection.gd` via `play_level_intro` | Masuk/pindah level; tidak diulang saat kembali dari misi di level yang sama |
| L01 + WORD_* | `LearningDetail.gd` | Hub kata dibuka, sekali per kata per sesi |
| G09 | `LearningVideo.gd` | Halaman Lihat dibuka |
| L04 | `LearningVideo.gd` | Cerita selesai |
| L02 + L03 | `LearningListen.gd` | Halaman Dengarkan dibuka, lalu contoh kalimat dibacakan seperti semula |
| L05 | `LearningPractice.gd` | Latihan dimulai, lalu situasi dan pertanyaan |
| MG01 | `ListenChoose.gd` | Soal pertama |
| MG03 / MG06 | `MatchWord.gd` | Papan pertama / papan berikutnya |
| MG07 | `MatchWord.gd` | Pasangan ke-3 dari 4 benar |
| G04 | `CompleteConversation.gd` | Soal pertama |
| G08 | `MiniGameBase.finish`, `EndingScreen` halaman 1 | Mini game selesai / ending |
| R01 (+R02) | `MissionGameplay._complete` | Misi selesai (+R02 bila dapat bintang), urut, tidak bersamaan |
| R02 | `LearningPractice`, `MiniGameBase.finish` | Bintang pertama dari latihan / bonus mini game |
| R03 | `RewardScreen.gd` | Layar lencana (semua misi level selesai), lalu nama lencana |
| R04 | `EndingScreen.gd` halaman 2 | Penutup permainan |

**Tidak terpasang: MG04 dan MG05.** Game saat ini tidak punya mini game "susun gambar urut" maupun "pilih gambar tindakan baik".
Audionya tetap dibuat; panggil `VoiceManager.narrate(["MG04"])` bila mini game itu ditambahkan.

## Perubahan perilaku yang perlu diketahui

- Voice bus kini punya volume sendiri (`voice_volume`, default 0.9, tersimpan di `user://kata_ajaib.cfg`). Sebelumnya mengikuti volume efek.
  Slider baru "Volume Narator" ada di Pengaturan; slider efek diganti nama "Volume Efek".
- Pujian setelah jawaban benar menunggu VO selesai sebelum lanjut ke langkah/soal berikutnya (hanya bila file VO ada).
- Beberapa `await` di `LearningVideo` dan `MiniGameBase` kini berhenti bila scene sudah ditinggalkan.
- Seluruh perubahan ada di `docs/perubahan_script.diff`.

## Kendala yang belum selesai

1. **Audio asli belum dibuat** (lihat status). Jalankan generator di komputer yang terhubung internet.
2. **Suara narator belum sepenuhnya tunggal.** Kalimat dinamis yang tidak ada dalam daftar 39 ID (cerita misi, dialog,
   contoh kalimat, umpan balik khusus) tetap dibacakan `AudioManager.speak` dengan TTS sistem atau `assets/voice/*.mp3` lama.
   Agar semuanya satu suara, tambahkan kalimat-kalimat itu ke manifest dan buat ID-nya.
3. `GameData.gd` tidak ada di berkas yang dikirim. Nama VO kata dibentuk dari id kata (`tolong`, `terima_kasih`, `maaf`, `permisi`
   → `WORD_TOLONG`, ...). Bila id-nya berbeda, sesuaikan `VoiceManager.word_voice_id`.
4. `project.godot` tidak ada di berkas yang dikirim, jadi autoload harus didaftarkan manual (langkah 2).

## Uji manual di Godot (belum dijalankan)

1. `python tools/generate_vo.py --validate` lulus; tidak ada peringatan "File VO ... tidak ditemukan" di Output.
2. Menu utama: G01 sekali. Ketuk karakter: sapaan memotong G01, tidak bertumpuk.
3. Peta → Level 1–4 (tombol `<` `>`): LEVEL1–4 sesuai. Kembali dari misi ke level yang sama: tidak diulang.
4. Satu misi tiap jenis: petunjuk benar; salah → G06; benar → G05, lanjut setelah selesai; selesai → R01 lalu R02.
5. Misi 5 level apa pun: M05 lalu petunjuk jenis langkah; selesai level: R03 di layar lencana.
6. Belajar Kata: L01 + WORD_*, G09, L04, L02/L03, L05, G05/G06.
7. Tiga mini game: MG01, MG03/MG06/MG07, G04, akhir G08.
8. Tekan tombol kembali saat VO berbunyi: tidak ada suara tersisa di scene berikutnya, tidak ada error.
9. Slider Volume Narator mengubah volume VO saja; musik dan efek tetap. Nilai tersimpan setelah restart.
10. Mainkan ke-20 misi seperti biasa; dialog tidak macet saat VO M04 berbunyi.

## Suara lebih manusiawi dan ekspresif

Suara bawaan (Edge TTS `id-ID-GadisNeural`) terdengar datar. Untuk suara yang lebih hidup:

```bash
export ELEVENLABS_API_KEY=...  ELEVENLABS_VOICE_ID=...   # pilih suara perempuan hangat berbahasa Indonesia
export ELEVENLABS_MODEL=eleven_v3                        # atau eleven_multilingual_v2
python tools/buat_vo_ekspresif.py --ringkas   # lihat emosi tiap kalimat
python tools/buat_vo_ekspresif.py --contoh    # 12 contoh untuk didengar dulu
python tools/buat_vo_ekspresif.py --semua     # ganti semua suara (yang lama disimpan di Audio/VoiceOver/_cadangan)
```

Emosi ditentukan otomatis: semangat (pujian, hadiah, ajakan), lembut (saat anak salah), penasaran (pertanyaan),
hangat (selebihnya). Nama dan format file sama dengan sebelumnya, jadi kode game tidak perlu diubah.
