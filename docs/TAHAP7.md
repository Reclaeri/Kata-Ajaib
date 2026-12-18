# Tahap 7 — Reward, Koleksi, dan Animasi Hadiah

## Yang berubah
- **Aturan hadiah** (`GameManager.complete_mission`, dicatat di `GameManager.last_reward`):
  | Pencapaian | Hadiah | Diberikan |
  |---|---|---|
  | Misi 1–4 selesai | 1 bintang | sekali per misi per kelas |
  | Misi 5 (Tantangan Akhir) | 3 bintang | sekali per kelas |
  | 5 misi satu tema | Lencana tema + aksesori tema itu + tema berikutnya terbuka | sekali per kelas (aksesori sekali seumur profil) |
  | 4 tema selesai | Piala kelas | sekali per kelas |
  Mengulang misi yang sudah selesai tidak menambah bintang, lencana, maupun aksesori (diuji).
- **Hasil Misi** (`MissionGameplay._complete`): bintang muncul bergantian dengan ledakan bintang, sinar berputar,
  kembang api; teks berbeda untuk penyelesaian pertama / ulang / misi terakhir tema.
- **Layar Reward** (`RewardScreen.gd`, ditulis ulang): tahap 1 *lencana* (sinar + cincin bintang + ledakan),
  tahap 2 *Aksesori Baru* (kartu tiap aksesori). Karakter pemain **lengkap dengan aksesori** ikut merayakan.
  Tombol **Pakai Sekarang** memasang aksesori yang cocok dan menyimpannya; aksesori khusus perempuan
  tidak dipasang pada Bimo/Riko (ditandai "Untuk Sinta & Dinda").
- **Koleksi Hadiah** (`CollectionMenu.gd`, ditulis ulang): tab *Lencana & Bintang* (lencana, piala, bintang per tema,
  ringkasan misi/mini game/kata; bisa melihat Kelas 1/2/3 tanpa mengganti kelas aktif) dan tab *Aksesori*
  (12 aksesori terbuka/terkunci, petunjuk cara membuka bila diketuk, tombol **Ganti Penampilan** ke Character Creator).
- **Tanda BARU**: aksesori hadiah yang baru terbuka ditandai di Koleksi dan pada tombol Koleksi Hadiah di Menu Utama;
  hilang setelah Koleksi dibuka. Tersimpan di save, jadi tidak hilang jika game ditutup sebelum melihat reward.
- **Aset tambahan dipakai**: efek dari *Cartoon Magical Game Effects* (`assets/extra/effects`: sinar_kilau,
  cincin_bintang, ledakan_bintang, bintang_berkilau, kembang_api) lewat helper baru `scripts/ui/RewardFX.gd`.

## File
Baru: `scripts/ui/RewardFX.gd`, `tools/smoke_stage7.gd` + `Smoke7.tscn`, `tools/shot7.gd` + `Shot7.tscn`.
Diubah: `GameManager.gd`, `SaveManager.gd` (profil + `new_accessories`, otomatis termigrasi lewat `_merge`),
`MissionGameplay.gd`, `RewardScreen.gd`, `CollectionMenu.gd`, `MainMenu.gd`.

## Cara menguji
1. Logika + layar reward/koleksi (59 pemeriksaan): `godot --headless --path . res://tools/Smoke7.tscn`
2. Regresi 60 misi: `godot --headless --path . res://tools/Smoke6.tscn`
3. Semua scene (Learning, 3 mini game, menu): `godot --headless --path . res://tools/Sweep.tscn`
4. Tangkapan layar: `xvfb-run -a godot --path . res://tools/Shot7.tscn` (hasil di `/tmp/shots/s7_*.png`)
5. Manual: selesaikan 5 misi satu tema -> Ambil Lencana -> Lihat Aksesori Baru -> Pakai Sekarang;
   buka Koleksi Hadiah (tab Aksesori), ganti ke Kelas 2 dan pastikan tema yang sama memberi bintang & lencana
   sendiri tetapi tidak memberi aksesori dua kali.

## Hasil uji (Godot 4.5 headless di sandbox)
Smoke7: 59 pemeriksaan, 0 gagal. Smoke6: 150 langkah, 0 gagal. Sweep: 0 scene gagal. Tangkapan layar diperiksa manual.

## Keterbatasan
- Diuji di Godot **4.5** (proyek memakai 4.7); belum dijalankan di 4.7, Web export, maupun perangkat sentuh.
- Aksesori hanya terbuka lewat lencana tema; di Kelas 2–3 tema yang sama memberi bintang + lencana kelas itu,
  tetapi tidak ada aksesori baru karena seluruh 12 aksesori sudah terbuka di Kelas 1. Menambah aksesori baru
  untuk Kelas 2–3 butuh aset tambahan.
- `pending_reward` (layar Reward yang menunggu) tidak disimpan; bila game ditutup tepat sebelum layar Reward,
  lencana dan aksesori tetap tersimpan dan terlihat di Koleksi (tanda BARU), hanya animasinya terlewat.
- Efek suara reward memakai SFX yang sudah ada; belum ada VO khusus untuk layar "Aksesori Baru".
