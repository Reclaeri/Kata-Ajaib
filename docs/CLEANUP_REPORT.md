# CLEANUP REPORT — Kata Ajaib: Petualangan Kata Ajaib

**Status: Tahap 1 (audit) dan Tahap 2 (karantina) SELESAI. Tahap 3 (validasi Godot) BELUM dilakukan** karena Godot tidak tersedia di lingkungan audit. Project **belum boleh dinyatakan bersih** sampai langkah validasi di bawah dijalankan. Tidak ada file yang dihapus permanen; semuanya ada di `_cleanup_quarantine/`.

## Ringkasan angka (tidak termasuk `.godot/`)
| | Sebelum | Sesudah karantina |
|---|---|---|
| Jumlah file | 750 | 649 |
| Ukuran | 115.8 MB | 101.1 MB |
| Dipindah ke karantina | | 101 file (~14,7 MB) |

Backup: file `kata-ajaib.zip` asli yang Anda unggah adalah backup penuh. Isi karantina mempertahankan path aslinya, daftar lengkap ada di `docs/cleanup_manifest.txt`.

## Metode
Peta referensi dibuat dari semua `res://`, `uid://`, `class_name`, autoload, `SceneManager.SCENES`, dan pola pemuatan dinamis (`Assets.gd` dengan `%s`, awalan `kj_` di `AudioManager`, `VoiceManager` per ID, `steps/%s.gd` di `MissionGameplay`). Karena sebagian besar aset dimuat lewat pola nama, pencarian path biasa hanya menemukan 125 dari 750 file. Maka kandidat hanya dipindah bila **tidak ada referensi path, UID, maupun nama/pola** di kode game, scene, resource, dan `project.godot`.

## A. Dipastikan masih digunakan (dipertahankan)
Seluruh scene dan script di `scenes/`, `scripts/` (kecuali yang tercantum di C), semua autoload (SaveManager, AudioManager, VoiceManager, GameManager, SceneManager, UI), Learning (5 scene, video, VO), tiga mini-game (Match Word, Listen & Choose, Detective Word), karakter Bimo/Sinta/Riko/Dinda beserta pose, `assets/backgrounds`, `assets/extra/backgrounds|effects|objects`, `assets/objects`, `assets/badges`, `assets/icons` dan `assets/ui/{buttons,menu,icons}`, `assets/video`, `assets/fonts`, dan `Audio/VoiceOver/*`.

## B. Kemungkinan masih digunakan (SENGAJA DIPERTAHANKAN)
| File | Alasan dipertahankan |
|---|---|
| `scripts/data/AccessoryData.gd`, `scripts/ui/CharacterAvatar.gd`, `assets/extra/accessories/*` (11 PNG, ~3,1 MB) | **Tidak dipanggil oleh `CharacterCreator.gd` saat ini**; hanya `tools/smoke_stage7.gd` dan docs yang memakainya. Prompt mewajibkan aksesori Character Creator dilindungi, jadi tidak disentuh. Kemungkinan integrasi aksesori belum tersambung ke UI. **Perlu keputusan Anda.** |
| `assets/audio/*.mp3` (click, correct, pop, star, whoosh, wrong, level_complete, reward, bgm_*) | Cadangan: `AudioManager` mencari `kj_<nama>` dulu, lalu `<nama>`. |
| `assets/icons/obj_*.svg` | Cadangan di `Assets.obj()`. |
| `assets/ui/menu/*`, `assets/ui/buttons/*`, `assets/rewards/lencana_*` | Dimuat lewat pola `btn_%s`, `ikon_%s`, `panjang_%s`, `lencana_%s`. |
| `assets/extra/ui/{bingkai_level,bingkai_taman,panel_inventori,panel_inventori_polos,tiang_papan}.png` (~3,7 MB) | Tidak ada referensi di kode, tetapi `docs/AUDIT_TAHAP1.md` mencatatnya sebagai aset UI yang diintegrasikan; mungkin disiapkan untuk panel inventori/aksesori. |
| `Audio/VoiceOver/MiniGame/MG04.wav`, `MG05.wav` | Termasuk set VO terdaftar (MG01–MG07), belum dipanggil kode. |
| `asset baru/` (9 file sumber sheet, ~18 MB) | File sumber hasil crop; dipertahankan sesuai aturan. Opsi: pindahkan ke luar project agar tidak ikut diimpor Godot. |
| `tools/` | Skrip validasi dan pembuat VO. Tidak ikut gameplay; disarankan dikecualikan dari export. |
| `docs/*` | Dokumentasi tahap pengembangan. |

## C. Dipastikan tidak digunakan (dipindah ke karantina)
| Item | File | Alasan |
|---|---|---|
| `assets/character/` | 8 | Folder tunggal tidak pernah direferensikan; 4 file duplikat identik `assets/characters/*.png`, 4 file `*_cut.png` tanpa referensi |
| `assets/background/` | 4 | Tidak pernah direferensikan; `taman`, `sekolah` identik dengan `assets/backgrounds/`; `kota`, `rumah` versi lama berbeda |
| `assets/ui/*.svg` (level akar) | 20 | Salinan identik dari `assets/icons/` dan `assets/badges/`; tidak ada yang memuat dari `assets/ui/` akar |
| `assets/audio/_lama/` | 7 mp3 | Folder tidak ada di jalur pencarian `AudioManager` |
| `assets/audio/{benar,coba,klik,musik}.wav` | 4 | Nama tidak pernah dipanggil |
| `assets/effects/{awan_poof,komet,piala_bersinar,sinar}.png` | 4 | Tanpa referensi; efek aktif memakai `kilau`, `bintang_meledak`, dan `assets/extra/effects/` |
| `CompleteConversation` (scene, script, `.uid`) | 3 | Tidak ada referensi; diizinkan prompt |
| `scripts/ui/ProcBackground.gd` (+`.uid`) | 2 | Tanpa referensi |
| `asset baru/` 3 file | 3 | Duplikat identik dari `assets/backgrounds/{kota,rumah,main_menu}.png` |

File `.import` pendamping ikut dipindah. Daftar lengkap per file: `docs/cleanup_manifest.txt`.

## D. Duplikat identik
Ada 27 grup duplikat (hash MD5). Yang dikarantina: kelompok di atas. Yang **tidak** disentuh karena dipakai dengan nama berbeda: `assets/icons/icon_tolong.svg` = `obj_tangan.svg`, `icon_terima_kasih.svg` = `obj_hadiah.svg`, `icon_permisi.svg` = `obj_pintu.svg` (nama dipanggil kode lewat `Assets.icon` / `Assets.obj`).

## Pemeriksaan yang SUDAH dilakukan (statis)
- Tidak ada file yang dikarantina masih direferensikan lewat path `res://` atau `uid://` oleh file mana pun yang tersisa.
- Jumlah referensi `res://`/`uid://` yang tidak ditemukan sama sebelum dan sesudah (6, lihat berikut), tidak ada yang baru.
- `.godot/`, `project.godot`, `icon.svg`, file `.uid`, dan `.import` aset yang dipertahankan tidak diubah. Tidak ada isi file yang dipertahankan diubah, tidak ada file diganti nama.

Enam referensi yang sudah putus sebelum cleanup (bukan akibat cleanup): `assets/characters/detektif.png` dan `detektif/idle.png` di `DetectiveWord.gd` (kemungkinan dijaga `ResourceLoader.exists`), tiga teks pola/regex/komentar, dan satu placeholder `...`.

## Yang BELUM dilakukan (wajib sebelum hapus permanen)
1. Buka project di Godot 4.7 (biarkan reimport selesai).
2. Jalankan: `godot --headless --path . --check-only --script res://tools/nav_check.gd` dan `tools/Sweep.tscn` (sweep semua scene), serta `Smoke6/7/9.tscn`. Pastikan tidak ada error parse atau missing resource.
3. Uji manual: Learning, tiga mini-game, Character Creator, kelas, misi, reward/koleksi, save/load, lalu Web export.
4. Jika semuanya bersih, hapus folder `_cleanup_quarantine/` (folder ini sudah diberi `.gdignore` sehingga tidak diimpor atau diekspor).
5. Jika ada masalah: `python3 tools/restore_quarantine.py` mengembalikan semuanya ke path asli.

## Optimasi aset (belum dilakukan, hanya rekomendasi)
Terbesar: `assets/video` 12,7 MB, `assets/backgrounds` + `extra/backgrounds` ~13,5 MB, pose karakter ~5 MB. Resolusi dan kompresi tidak diubah agar kualitas tidak turun; pertimbangkan kompresi VRAM/lossy di pengaturan import untuk target Android/Web setelah validasi.

## Pembersihan lanjutan (Tahap 3)
Dihapus permanen karena tidak ada referensi di kode, scene, resource, maupun pola pemuatan dinamis:
- Folder `_cleanup_quarantine/` (15 MB) beserta `tools/restore_quarantine.py`.
- `assets/extra/ui/`: `papan_kelas`, `bingkai_taman`, `tiang_papan`, `panel_inventori`, `panel_inventori_polos`, `bingkai_level` (4,5 MB).
- `assets/ui/buttons/replay.png`, `assets/icons/gear.svg`, `assets/icons/arrow_left.svg`, `tools/__pycache__/`.
- Cache `.godot/` tidak disertakan di zip (dibuat ulang otomatis saat project dibuka di Godot).
Sengaja dipertahankan: `asset baru/` (file sumber), `index.*` (hasil ekspor web lama), `docs/`, `tools/`, `Audio/VoiceOver/`.
