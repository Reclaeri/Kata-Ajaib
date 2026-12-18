# Audit Tahap 1 — Kata Ajaib (Godot 4.7, GL Compatibility)

## Struktur
- Autoload: SaveManager, AudioManager, VoiceManager, GameManager, SceneManager, UI
- 19 scene terdaftar di SceneManager.SCENES (+ CompleteConversation.tscn yang tidak terdaftar)
- Konten: resources/game_data.gd (WORDS, LEVELS 4x5 misi, MINI)
- Save: user://kata_ajaib.cfg (ConfigFile), progres GLOBAL (belum per kelas, belum ada profil karakter)

## Fitur lama yang dipertahankan
- Learning: LearningMenu/Detail/Video/Listen/Practice
- Mini game: MatchWord, ListenChoose, DetectiveWord (MiniGameMenu sudah hanya 3 kartu)
- CompleteConversation.gd/tscn masih ada tapi tidak ditampilkan di menu -> aman, jangan dihubungkan lagi

## Yang harus dibuat (belum ada)
- Character Creator, Pemilihan Kelas, progres per kelas + migrasi save, konten Kelas 1/2/3, koleksi aksesori

## Aset tambahan (sudah di-crop ke res://assets/extra/)
backgrounds: kelas, kantin, koridor | objects: kartu_perpustakaan, nampan_makan, papan_menu, kotak_pensil
accessories: topi, bando, syal, kacamata_{biru,merah,ungu,coklat}, jepit_{bunga,bintang,pita,hati}
ui: panel_inventori, papan_kelas, bingkai_level, tiang_papan, bingkai_taman
effects: ledakan_bintang, bintang_berkilau, cincin_bintang, sinar_kilau, kembang_api
Catatan: papan_kelas, bingkai_*, panel_inventori punya area kosong untuk teks dinamis (jangan ada tulisan permanen).
