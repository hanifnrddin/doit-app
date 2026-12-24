# Firebase Spark sebagai backend, dengan satu Cloudflare Worker sebagai server

DoIt memakai Firebase Auth dan Cloud Firestore di paket Spark supaya bisa berjalan tanpa akun billing. Midtrans Sandbox mewajibkan server untuk menyimpan Server Key dan menerima konfirmasi pembayaran, sedangkan Cloud Functions dan Firebase Storage butuh paket Blaze. Karena itu satu Cloudflare Worker di paket gratis menangani pembayaran, pemicu notifikasi, perubahan status berbasis waktu, dan foto (di Workers KV).

## Considered Options

- **Firebase Blaze**: Storage dan Functions dalam satu layanan, tapi butuh akun billing.
- **Cloudflare penuh**: kuota gratis lebih besar, tapi login dan sinkronisasi langsung harus dibangun sendiri.
- **Firebase Spark tanpa server**: hanya satu layanan, tapi tanpa payment gateway asli dan tanpa notifikasi saat app tertutup.

## Consequences

- Pesanan dan chat tetap langsung ke Firestore, jadi keduanya tidak bergantung pada Worker. KV tidak dipakai untuk data itu karena perubahannya bisa terlambat 60 detik atau lebih.
- Hanya Worker yang boleh menandai pembayaran Midtrans sebagai Lunas; app tidak pernah memegang Server Key.
- Worker memegang kunci akses Firebase, yang disimpan sebagai secret.
- Penyimpanan foto berada di balik satu antarmuka, supaya bisa dipindah ke Firebase Storage atau R2 tanpa mengubah layar.
- Dana sandbox tidak nyata. Mode produksi juga butuh proses pencairan dana ke tiap Penyedia.
