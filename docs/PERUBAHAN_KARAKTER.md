# Perubahan: hapus input nama, karakter pilihan jadi tokoh utama

- `CharacterCreator.gd`: input nama, hitung huruf, dan pesan galat dihapus. Pemain hanya memilih 1 dari 4 karakter; papan nama menampilkan nama karakter.
- `SaveManager.gd`: `set_player_profile` tidak lagi butuh nama (nama = nama karakter). Save lama dengan nama bebas otomatis memakai nama karakter terpilih.
- `MissionData.gd`: `story()` memanggil `_with_player`. Tokoh utama bawaan tiap misi ditukar dua arah dengan karakter pemain di semua teks, gambar ("@sinta:bingung"), judul, petunjuk, dan nama pembicara dialog. Berlaku untuk Kelas 1-3, semua level dan misi.
- `tools/smoke_stage9.gd`: tes disesuaikan, ditambah tes tokoh utama untuk semua 60 misi.
Belum diuji di Godot: jalankan Smoke9 dan coba satu misi per karakter.
