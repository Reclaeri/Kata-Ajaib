# Tahap 8-9 — UI/UX, Animasi, dan Pengujian

## Perbaikan (Tahap 8)
- `scripts/ui/UI.gd` (`_candy`): margin isi tombol permen diset kecil. Sebelumnya margin tekstur dianggap margin isi,
  sehingga tombol melebar melewati kotaknya dan menumpuk tombol di sebelahnya.
- `scripts/menu/MainMenu.gd`: kisi tombol 240 px dengan jarak lebih lega (tidak lagi bertumpuk).
- `scripts/mission/steps/SentenceStep.gd`: ukuran huruf kata diukur dengan font sebenarnya; kalimat 6 kata tidak terpotong lagi.
- `scripts/reward/RewardScreen.gd`: teks lencana dipersempit (tidak menabrak karakter), tombol dinaikkan dari tepi bawah.
- `scripts/mission/LevelSelection.gd`: alas gelap transparan di belakang judul misi agar terbaca di latar apa pun.

## Alat uji baru (`tools/`)
| Alat | Perintah | Fungsi |
|---|---|---|
| Audit.tscn | `xvfb-run -a godot --path . res://tools/Audit.tscn -- menu\|misi c1\|misi c2\|misi c3\|lain` | tombol bertumpuk, teks terpotong/melebar, tombol keluar layar, target sentuh < 58 px |
| Smoke9.tscn | `godot --headless --path . res://tools/Smoke9.tscn` | hadiah, progres per kelas, profil/nama, simpan-muat, migrasi v1, save rusak, Character Creator, layar, 25 langkah seret |
| nav_check.gd | `godot --headless --path . --script res://tools/nav_check.gd` | semua scene dapat dicapai, tanpa jalan buntu, target navigasi valid |
| Shot8.tscn | `xvfb-run -a godot --path . res://tools/Shot8.tscn -- menu\|misi c3\|belajar\|mini\|hadiah` | tangkapan layar ke /tmp/shots8 |
Smoke7/Shot7 dihapus (memakai sistem aksesori yang sudah dibuang). Penggantinya Smoke9 dan Shot8.

## Hasil uji (Godot 4.5 headless di sandbox)
- Audit: 19 layar menu + 150 langkah misi (3 kelas x 4 tema x 5 misi) + 10 layar lain -> 0 temuan (setelah perbaikan).
- Smoke9: 102 pemeriksaan, 0 gagal. Smoke6: 150 langkah, 0 gagal. Sweep: 0 scene gagal. check_stage6: 0 gagal.
- nav_check: 21 scene, 46 tautan, 0 gagal.

## Belum diuji
Godot 4.7 asli, Web export, perangkat sentuh nyata, audio (sandbox tanpa perangkat suara).
Peringatan "ObjectDB instances leaked at exit" muncul saat tes headless dihentikan; sudah ada sebelum Tahap 8.
