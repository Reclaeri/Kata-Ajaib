# Tahap 8 — Percantik Tampilan (bertahap)

## Putaran 1 (selesai)
Tangkapan layar semua 17 halaman diperiksa (`tools/Shot8.tscn`), lalu masalah tata letak diperbaiki:

| Halaman | Masalah | Perbaikan |
|---|---|---|
| Semua tombol (`UI.button`) | Teks lebih lebar dari tombol membuat tombol melebar dan menimpa tombol sebelahnya (mis. "Koleksi Hadiah" menimpa "Pengaturan") | Ukuran huruf otomatis mengecil sesuai lebar tombol (`UI._fit_size`, tidak pernah memperbesar) |
| Pilih Misi | Judul misi putih kecil di atas background ramai, sulit dibaca | Label berupa pil putih: judul + lokasi, border emas bila selesai; info kelas/level dalam pil |
| Peta Misi | Lencana keluar dari kartu; progres tidak menyebut kelas | Lencana diperkecil & masuk kartu; "Kelas N • Misi selesai" dalam pil |
| Mini Game | Kartu polos | Deskripsi singkat tiap game, tombol "Main!" / "Main lagi", bintang + kerlip bila sudah selesai |
| Detail Kata | Teks langsung di background | Dalam pil berbingkai warna kata |
| Seret benda (misi) | Benda pucat sulit terlihat; tujuan "Dekat Meja" memakai gambar yang sama dengan "Meja" | Alas bulat putih di belakang benda; tujuan "Kursi" memakai gambar kursi |

## Putaran 2 (selesai)
| Halaman | Perbaikan |
|---|---|
| Pasangkan Kata, Dengarkan dan Pilih, Detektif | Teks instruksi dan penghitung "Soal n/m" kini dalam pil putih (sebelumnya teks gelap langsung di atas background) |
| Ending | Menyebut kelas yang diselesaikan ("Kelas 1 selesai!"), tombol Lanjut lebih besar |

## File diubah
`scripts/ui/UI.gd`, `scripts/mission/LevelSelection.gd`, `scripts/mission/MissionMap.gd`, `scripts/minigame/MiniGameMenu.gd`,
`scripts/learning/LearningDetail.gd`, `scripts/mission/steps/DragStep.gd`, `scripts/minigame/MiniGameBase.gd`, `MatchWord.gd`, `ListenChoose.gd`, `DetectiveWord.gd`, `scripts/ending/EndingScreen.gd`. Alat baru: `tools/shot8.gd` + `Shot8.tscn`.

## Cara menguji
- Tangkapan layar: `xvfb-run -a godot --path . res://tools/Shot8.tscn [-- nama_halaman ...]` -> `/tmp/shots8/*.png`
- Regresi: `Smoke6.tscn`, `Sweep.tscn`, `--script res://tools/check_stage6.gd` (semua lulus).

## Catatan
- `tools/Smoke7` masih memanggil `GameManager.sync_accessory_unlocks()` yang tidak ada lagi di versi ini
  (aksesori dihapus dari Character Creator/Koleksi/Reward). `docs/TAHAP7.md` juga masih menyebut aksesori; perlu disesuaikan.
- Belum diuji di Web export / perangkat sentuh.

## Berikutnya (usulan putaran 3)
Pengaturan (panel lebih lebar), umpan balik benar/salah di mini game, layar Reward, dan konsistensi gaya tombol menu utama.
