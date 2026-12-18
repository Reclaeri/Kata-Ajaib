# Tahap 6 — Cerita dan Misi per Kelas

## Yang berubah
- `scripts/mission/MissionData.gd` (class_name `MissionData`): semua cerita kini per kelas.
  `MissionData.story(kelas, level, misi)` -> judul, lokasi, background, tokoh, petunjuk, langkah.
  60 cerita mandiri (3 kelas x 4 tema x 5 misi), 60 judul unik, lokasi bervariasi:
  Ruang Kelas, Koridor, Kantin, Perpustakaan, Taman, Rumah, Kota.
- Perbedaan kelas (bukan sekadar label):
  | | Kelas 1 | Kelas 2 | Kelas 3 |
  |---|---|---|---|
  | Langkah/misi (rata-rata) | 1,6 | 2,7 | 3,2 |
  | Pilihan jawaban | 3, teks pendek | 3, alasan/ekspresi | 4, situasi sosial |
  | Dialog | 3 baris | 3-4 baris | 4 baris, 4 kata |
  | Kalimat susun | 3-4 kata | 5-6 kata | 5-6 kata |
  | Bantuan | sorot jawaban setelah 2x salah + tombol Petunjuk menyorot | setelah 3x salah | hanya tombol Petunjuk (teks, tanpa jawaban) |
- Aktivitas baru: **memahami ekspresi** (kartu tokoh dengan pose bingung/senang/menang/minta_maaf/bicara/idle),
  **memahami situasi sosial** (4 pilihan tindakan dengan alasan di umpan balik), baris pilihan lebar untuk teks panjang.
- Aset tambahan dipakai dalam gameplay: `nampan`, `papan_menu`, `kotak_pensil`, `kartu_perpustakaan`
  (benda seret, benda cari, pilihan), background `kelas`, `kantin`, `koridor`.
- Tombol **Petunjuk** di halaman misi; pita judul kini "Judul • Lokasi"; pilih-misi menampilkan judul sesuai kelas.
- Progres/bintang tetap per kelas (SaveManager), bintang tidak berulang.

## File yang diubah
MissionData.gd (ditulis ulang), MissionGameplay.gd, LevelSelection.gd, Assets.gd,
steps/Step.gd, ChoiceStep.gd (ditulis ulang), SentenceStep.gd (ditulis ulang), DialogStep.gd, DragStep.gd, FindStep.gd.

## Cara menguji
1. Data: `godot --headless --path . --script res://tools/check_stage6.gd`
2. Jalan semua 60 misi: `godot --headless --path . res://tools/Smoke6.tscn`
3. Semua scene (Learning, 3 mini game, menu): `godot --headless --path . res://tools/Sweep.tscn`
4. Manual: pilih Kelas 1/2/3 -> Misi Utama -> mainkan misi; ganti kelas dan pastikan bintang/misi kelas lain tetap.

## Keterbatasan
- Tidak ada aset background perpustakaan; misi "Perpustakaan" memakai background ruang kelas + benda perpustakaan.
- Cerita baru memakai suara TTS cadangan (VO khusus per cerita belum ada); VO petunjuk umum tetap dipakai.
- Aktivitas seret (drag) diuji untuk pembuatan dan penolakan, bukan diselesaikan otomatis; uji manual disarankan.
- Belum diuji di Web export/Android.
