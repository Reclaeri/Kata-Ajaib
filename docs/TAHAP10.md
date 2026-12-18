# Tahap 10 — Penguasaan Kata, Misi Ulasan, Laporan Orang Tua

Dibuat setelah VO selesai. Fokus: game mulai "tahu" kata mana yang lemah dan memberi jalan untuk berlatih.

## Yang berubah
| Fitur | Ringkasan | File |
|---|---|---|
| Pencatatan penguasaan | Hasil **percobaan pertama** per kata dicatat per kelas: total benar/salah + 8 hasil terakhir (`recent`). Hanya langkah pilih tindakan, susun kalimat, dan dialog yang dihitung. Langkah seret/cari benda **tidak** lagi dihitung, karena sebelumnya selalu tercatat "benar" dan menggelembungkan angka. | `GameManager.gd`, `SaveManager.gd`, `MissionGameplay.gd` |
| Status kata | `baru` (< 3 jawaban), `kuat` (>= 80%), `cukup` (>= 60%), `perlu` (< 60%) dari 8 jawaban terakhir. Kata yang dulu lemah bisa pulih setelah berlatih; total kumulatif tetap tersimpan. | `GameManager.word_stats()`, `weakest_word()` |
| Misi Ulasan | Tombol oranye **Latihan: <kata>** muncul di Peta Misi bila ada kata berstatus `perlu`. Isinya 3-4 langkah dari misi kelas yang sama (tanpa langkah yang bergantung cerita sebelumnya). Tanpa bintang, tidak menandai misi selesai. Teks identik dengan misi asli, jadi **tidak butuh VO baru**. | `MissionData.review_story()`, `MissionGameplay.gd`, `MissionMap.gd` |
| Laporan Orang Tua | Pengaturan > **Laporan Orang Tua**. Dikunci soal perkalian (6-9 x 6-9, 3 pilihan). Per kelas: misi selesai, bintang, kata dipelajari, mini game, dan bar penguasaan tiap kata + saran singkat. | `scripts/menu/ReportScreen.gd`, `scenes/menu/ReportScreen.tscn`, `SettingsMenu.gd`, `SceneManager.gd` |

Save lama tetap terbaca: kunci `recent` ditambahkan otomatis dengan nilai kosong. Versi save tidak berubah.

## Pengujian (Godot 4.5 headless)
| Alat | Hasil |
|---|---|
| `Smoke10.tscn` (baru) | 1391 pemeriksaan, 0 gagal: status kata, jendela hasil, ulasan 3 kelas x 4 tema dimainkan sampai selesai, gerbang laporan, tombol latihan, kompatibilitas save lama |
| `Smoke6.tscn` | 154 langkah, 0 gagal |
| `Smoke9.tscn` | 158 pemeriksaan, 0 gagal (dua pemeriksaan lama diperbarui, lihat bawah) |
| `nav_check.gd` | 22 scene, 50 tautan, 0 gagal |
| `Sweep.tscn` | 0 scene gagal |
| `Audit.tscn -- ulasan` (baru) / `-- menu` | 69 dan 19 layar, 0 temuan |
| `Shot10.tscn` | tangkapan layar pengaturan, gerbang, laporan, peta, ulasan -> `/tmp/shots10` |

Smoke9 sebelumnya punya 2 kegagalan lama dan satu error skrip (`name_edit`) yang membuat pemeriksaan layar sesudahnya tidak berjalan sama sekali. Penyebabnya fitur input nama sudah dihapus tetapi tesnya belum. Sudah disesuaikan: nama pemain = nama karakter.

## Detektif Kata Ajaib: 8 video baru
Video baru ditambahkan dan sesi dibuat seimbang (1 video per kata, acak dari 3). Lihat `docs/DETEKTIF_KATA_AJAIB.md`. Tidak butuh VO baru (memakai G02/G04/G05/G06/R01/R02).

## Belum diuji
Godot 4.7 asli, perangkat sentuh nyata, audio (sandbox tanpa perangkat suara), Web export.

## Voice over
- 39 ID VO + 1321 kalimat misi sudah ada. **2 kalimat belum punya file**:
  - `Permisi, Sinta. Boleh aku pinjam bukumu?`
  - `Sinta, ini bekalmu yang tertinggal.`
  Jalankan `BUAT_VO.bat` sekali lagi (aman diulang, hanya membuat yang kurang).
- Fitur Tahap 10 tidak menambah teks yang dibacakan. Layar laporan sengaja tanpa suara (khusus orang tua). Jika nanti menambah teks bersuara, tambahkan ke `tools/vo_texts.json` lalu jalankan `BUAT_VO.bat`.

## Berikutnya (usulan)
1. Kosakata per kelas (silakan, sama-sama; izin; menolak dengan sopan).
2. Bank mini game lebih besar dan dibedakan per kelas.
3. Multi-profil (beberapa anak di satu perangkat).
4. Mekanik "kata sebagai mantra" dan aksesori sebagai hadiah.
