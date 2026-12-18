# Kata Ajaib – Petualangan Mengenal Kata Sopan (Godot 4.x)

Buka folder ini lewat Godot 4.x (Project Manager > Import > `project.godot`), lalu tekan F5.
Resolusi desain 1920x1080 (stretch `canvas_items`, aspect `keep`); mouse dan touchscreen didukung.

## Struktur
- `scenes/` – satu `.tscn` per halaman (main, loading, menu, learning, mission, minigame, reward, ending)
- `scripts/managers/` – Autoload: `SaveManager` (ConfigFile), `AudioManager`, `GameManager`, `SceneManager`; `Assets.gd` = peta lokasi aset
- `scripts/ui/UI.gd` – Autoload helper UI/animasi (koordinat desain 1280x720 otomatis diskalakan 1.5x)
- `resources/game_data.gd` – semua kata, 20 misi, bank soal mini game (edit di sini)

## Mengganti aset (tanpa mengubah kode)
| Aset | Lokasi |
|---|---|
| Karakter | `assets/characters/{bimo,sinta,riko,dinda}.png` |
| Latar | `assets/backgrounds/{sekolah,taman}.png` (rumah & kota masih digambar kode di `scripts/ui/ProcBackground.gd`; simpan `rumah.png`/`kota.png` lalu ubah kondisi di `UI.bg_node`) |
| Ikon, benda situasi, bintang | `assets/icons/` (`obj_<nama>.svg` untuk benda tiap misi) |
| Lencana | `assets/badges/` |
| Musik/efek | `assets/audio/` : `bgm_menu`, `bgm_gameplay`, `click`, `correct`, `wrong`, `reward`, `level_complete` (mp3/ogg/wav) – saat ini nada placeholder |
| Voice over | `assets/voice/<kunci>.mp3` : `tolong`, `terima_kasih`, `maaf`, `permisi`, `misi_<level>_<no>` (mis. `misi_1_1`). Tanpa file, dipakai TTS bahasa Indonesia sistem bila ada |
| Video fitur Lihat | `assets/video/<id kata>.ogv` (tolong, terima_kasih, maaf, permisi). Godot 4 hanya memutar Ogg Theora; konversi: `ffmpeg -i in.mp4 -c:v libtheora -q:v 7 -c:a libvorbis -q:a 4 out.ogv`. Tanpa video, dipakai animasi cerita |
| Font | `assets/fonts/rounded.ttf` (Fredoka, lisensi OFL) |

## Aturan progres
1 bintang per misi (sekali saja), lencana saat 5 misi satu level selesai, level berikutnya terbuka,
Piala saat 20 misi selesai. Latihan *Coba* dan tiap mini game memberi 1 bintang bonus pada penyelesaian pertama.
Jawaban salah tidak mengurangi bintang. Progres tersimpan di `user://kata_ajaib.cfg`.

## Percantik tampilan (bertahap)
- **Tahap 1 (selesai):** komponen UI bersama (`UI.gd`: bayangan karakter, pita judul berkilau, `ambient` kilau melayang, `pop_in`/`slide_in`, `speech_bubble`, `progress_dots`, `option_card`, `say`), Loading, Menu Utama (karakter bisa diketuk untuk menyapa), dan layar Misi (kartu jawaban 2x2 berikon, gelembung cerita, titik progres).
- Berikutnya: Belajar Kata, Peta Misi & Pilih Level, Mini Game, Koleksi/Hadiah/Ending/Pengaturan.

- **Tahap 7 (selesai):** reward bertingkat (bintang, lencana, aksesori, piala), layar Reward 2 tahap, Koleksi Hadiah (lencana per kelas + aksesori), tanda BARU. Lihat `docs/TAHAP7.md`.

- **Tahap 8 (putaran 1, selesai):** perbaikan tata letak & keterbacaan di banyak halaman. Lihat `docs/TAHAP8.md`.
