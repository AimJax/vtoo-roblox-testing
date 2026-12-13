# Changelog

## v0.9 — Stability & Multiplayer Preparation
- Studio session-only secara default untuk menghindari error API; set STUDIO_PERSISTENCE = true hanya pada experience testing privat yang sudah dipublikasikan dan API diizinkan.
- HUD menandai saldo sesi, pembatas lobby, batas tinggi arena, pemain keluar tidak dapat menang, toko membatasi spam dan ditutup di server live jika load data gagal.
- Prompt mendukung keyboard, gamepad dan sentuhan; HUD lebih lebar dan teks wrap.
- Belum diuji langsung di Studio. Uji Server & Clients dengan 2 pemain: tekan tombol bersamaan, satu mati satu bertahan, respawn di lobby, pembelian dan saldo masing-masing, putus koneksi saat ronde, ulang ronde. Uji Device Emulator dan penyimpanan di experience test terpisah.
- Musik masih memerlukan aset berizin; audio, persistence dan multiplayer belum diverifikasi. Jangan rilis publik sebelum pengujian.

## v0.8 — Audio Update
- SoundService cues untuk tombol, tiga detik terakhir intermission, awal ronde, event, kemenangan, kekalahan, dan transaksi kosmetik berhasil.
- Menggunakan asset Roblox 12221990 dengan variasi volume dan pitch; ketersediaan playback belum diuji.
- Musik opsional: isi MUSIC_ID dengan rbxassetid://ID dari audio Creator Store yang diizinkan untuk experience. Default kosong, musik belum aktif.
- Semua fitur v0.7 dipertahankan. V0.8 belum diuji di Studio, mobile, multiplayer atau DataStore nyata.

## v0.7 — Visual & UI
- Tema sci-fi neon: frame arena, lampu tepi, menara sudut, pencahayaan tombol, lobby dan display shop.
- Dekorasi tidak memiliki collision, touch, atau raycast query agar tidak mengganggu event.
- HUD dengan sudut membulat, stroke, padding dan batas ukuran teks. Label tombol tidak lagi menduplikasi countdown.
- Sepuluh event, ronde, shop, hadiah dan fallback DataStore dipertahankan.
- V0.7 belum diuji di Roblox Studio; visual, mobile, multiplayer dan penyimpanan perlu pengujian.

## v0.6 — Chaos Update
- Tambah Laser Sweep, Safe Zone, Ice Floor, Poison Rain, Shockwave; total 10 event.
- Event 15 detik, petunjuk HUD untuk event baru, cleanup objek sementara dan reset properti lantai.
- Shop, Coins/Wins, ronde dan DataStore fallback dipertahankan.
- V0.6 belum diuji di Studio, multiplayer atau DataStore nyata. Pengguna melaporkan selesai tahap sebelumnya; penyimpanan permanen belum diverifikasi.

## v0.5 (merged onto v0.4.1)
- Shop fisik di lobby: Blue Aura 50 Coins, Fire Aura 100 Coins, Gold Aura 150 Coins.
- Beli, pakai, lepas, validasi server, cek saldo, kepemilikan dan efek respawn.
- Transaksi DataStore menggunakan UpdateAsync; fallback sesi tanpa penyimpanan permanen.
- HUD wallet dan safe initialization v0.4.1 dipertahankan. Tidak ada keuntungan gameplay dari aura.
- V0.5 belum diuji di Studio/multiplayer atau DataStore nyata.

## v0.4.1
- Perbaikan inisialisasi DataStore dan HUD Coins/Wins.
- Screenshot pengguna mengonfirmasi 25 Coins dan 1 Win setelah menang. DataStore ditolak oleh pengaturan Studio; mode sesi berfungsi.

## v0.4
- Hadiah setiap pemenang: 25 Coins dan 1 Win, server-side.
- Leaderstats bawaan Roblox, DataStore per UserId, autosave 60 detik, save saat keluar/shutdown, retry dan receipt sesi untuk menghindari duplikasi saat retry.
- Jika load gagal, mode sesi saja tanpa menimpa data permanen.
- V0.3 dilaporkan selesai pengguna; V0.4 belum diuji di Studio/multiplayer atau DataStore nyata.
- Belum ada global leaderboard atau shop.

## v0.3
- Ronde otomatis: lobby 10 detik, tombol 20 detik (auto-start saat timeout), event 15 detik, hasil 5 detik.
- Teleport ke arena dan lobby, pembatas arena transparan, eliminasi berdasarkan karakter awal ronde, daftar pemenang.
- Lima event v0.2 dipertahankan. Pengguna melaporkan v0.2 berjalan baik.
- V0.3 belum diuji di Studio/multiplayer. Hadiah dan penyimpanan kemenangan belum tersedia.

## v0.2
- Lima random events: Lava Floor, Meteor Shower, Low Gravity, Super Speed, Blackout.
- UI status dan countdown 15 detik, cooldown 2 detik, tidak mengulang event yang sama berturut-turut.
- Validasi jarak interaksi server, reset state dan penghapusan objek event.
- Testing di Roblox Studio dan multiplayer masih diperlukan.
- Batas arena belum dibuat; pemain dapat keluar dari arena.

## v0.1
- Arena otomatis, spawn, tombol merah interaktif.
- ProximityPrompt, animasi tombol, penghitung tekan dan cooldown server.
- Panduan instalasi manual untuk pemula.
- Screenshot pengguna menunjukkan arena, tombol, dan 10 interaksi berhasil tanpa error yang terlihat.
