# DON'T PRESS IT

Roblox v0.9 — Stability & Multiplayer Preparation.

## Instalasi manual
1. Stop testing (Shift+F5).
2. Ganti seluruh isi Script lama di ServerScriptService dengan src/Arena.server.lua terbaru. Jangan buat Script kedua.
3. Play (F5). Menangkan ronde untuk mendapat 25 Coins dan 1 Win.
4. Di lobby, dekati stand Blue Aura (50), Fire Aura (100), atau Gold Aura (150 Coins). Tekan E untuk membeli sekaligus memakai. Tekan E pada item milik sendiri untuk memakai/melepas tanpa biaya tambahan.
5. Uji saldo, penolakan saldo tidak cukup, respawn dan ronde berikutnya. Periksa Output.

HUD Coins/Wins dan leaderboard v0.4.1 dipertahankan. Jika DataStore tidak dapat diakses, hadiah dan item hanya berlaku selama sesi. Untuk menguji penyimpanan gunakan experience testing privat yang sudah dipublikasikan dan aktifkan Studio Access to API Services di Security; jangan gunakan data produksi.

V0.4.1 telah dikonfirmasi dari screenshot pengguna: 25 Coins dan 1 Win, DataStore belum diizinkan. V0.7 belum diuji di Roblox Studio, multiplayer maupun DataStore nyata. Aura berupa Highlight berwarna, tanpa keuntungan gameplay. GitHub tidak sinkron otomatis dengan Studio.


## v0.6 — Chaos Update
- Tambah Laser Sweep, Safe Zone, Ice Floor, Poison Rain, Shockwave; total 10 event.
- Event 15 detik, petunjuk HUD untuk event baru, cleanup objek sementara dan reset properti lantai.
- Shop, Coins/Wins, ronde dan DataStore fallback dipertahankan.
- V0.6 belum diuji di Studio, multiplayer atau DataStore nyata. Pengguna melaporkan selesai tahap sebelumnya; penyimpanan permanen belum diverifikasi.


## v0.7 — Visual & UI
- Tema sci-fi neon: frame arena, lampu tepi, menara sudut, pencahayaan tombol, lobby dan display shop.
- Dekorasi tidak memiliki collision, touch, atau raycast query agar tidak mengganggu event.
- HUD dengan sudut membulat, stroke, padding dan batas ukuran teks. Label tombol tidak lagi menduplikasi countdown.
- Sepuluh event, ronde, shop, hadiah dan fallback DataStore dipertahankan.
- V0.7 belum diuji di Roblox Studio; visual, mobile, multiplayer dan penyimpanan perlu pengujian.


## v0.8 — Audio Update
- SoundService cues untuk tombol, tiga detik terakhir intermission, awal ronde, event, kemenangan, kekalahan, dan transaksi kosmetik berhasil.
- Menggunakan asset Roblox 12221990 dengan variasi volume dan pitch; ketersediaan playback belum diuji.
- Musik opsional: isi MUSIC_ID dengan rbxassetid://ID dari audio Creator Store yang diizinkan untuk experience. Default kosong, musik belum aktif.
- Semua fitur v0.7 dipertahankan. V0.8 belum diuji di Studio, mobile, multiplayer atau DataStore nyata.


## v0.9 — Stability & Multiplayer Preparation
- Studio session-only secara default untuk menghindari error API; set STUDIO_PERSISTENCE = true hanya pada experience testing privat yang sudah dipublikasikan dan API diizinkan.
- HUD menandai saldo sesi, pembatas lobby, batas tinggi arena, pemain keluar tidak dapat menang, toko membatasi spam dan ditutup di server live jika load data gagal.
- Prompt mendukung keyboard, gamepad dan sentuhan; HUD lebih lebar dan teks wrap.
- Belum diuji langsung di Studio. Uji Server & Clients dengan 2 pemain: tekan tombol bersamaan, satu mati satu bertahan, respawn di lobby, pembelian dan saldo masing-masing, putus koneksi saat ronde, ulang ronde. Uji Device Emulator dan penyimpanan di experience test terpisah.
- Musik masih memerlukan aset berizin; audio, persistence dan multiplayer belum diverifikasi. Jangan rilis publik sebelum pengujian.
