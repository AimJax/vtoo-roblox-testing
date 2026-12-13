# DON'T PRESS IT

Roblox v0.4 — Coins, Wins dan Leaderboard.

## Instalasi manual
1. Stop testing (Shift+F5).
2. Ganti seluruh isi Script lama di ServerScriptService dengan src/Arena.server.lua terbaru. Jangan buat Script kedua. Hapus SpawnLocation bawaan jika masih ada.
3. Play (F5). Tunggu ronde, tekan E, bertahan hidup.
4. Setiap pemenang menerima 25 Coins dan 1 Win. Periksa daftar pemain. Jika kalah, tidak mendapat hadiah.
5. Untuk menguji penyimpanan, gunakan experience testing yang sudah dipublikasikan secara privat dan aktifkan Enable Studio Access to API Services di Game Settings > Security. Jangan menggunakan data produksi untuk testing.
6. Menangkan ronde, tunggu autosave (60 detik), Stop, Play lagi dan periksa saldo.
7. Jika DataStore gagal dibuka, hadiah hanya berlaku selama sesi; data lama tidak ditimpa. Periksa Output untuk peringatan load/save.

V0.3 dilaporkan selesai oleh pengguna. V0.4 belum diuji di Studio atau multiplayer. Leaderboard hanya untuk server aktif, bukan global. Penyimpanan menggunakan UpdateAsync, percobaan ulang, autosave, saat keluar dan shutdown; tidak menjamin penyimpanan saat layanan gagal. GitHub tidak sinkron otomatis dengan Studio.
