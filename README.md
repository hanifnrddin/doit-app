# DoIt

Marketplace jasa antar mahasiswa kos. Pelanggan memilih teman kos terdekat untuk
**Antar Jemput**, **Laundry**, atau **Jasa Masak**. Penyedia menentukan sendiri
harga dan kapan mereka siap.

![Layar pembuka, beranda terang, dan beranda gelap](docs/desain/beranda.png)

## Mencoba di komputermu

Butuh [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 atau lebih
baru.

```bash
git clone https://github.com/hanifnrddin/doit-app.git
cd doit-app
./tool/unduh_font.sh   # opsional: tanpa ini app memakai Poppins
flutter pub get
flutter run
```

App berjalan dalam **mode demo**: semua data ada di perangkat, tanpa Firebase dan
tanpa akun. Di layar Masuk ada tiga akun contoh.

| Akun | Peran | Yang bisa dicoba |
|---|---|---|
| Laras Putri | Pelanggan | Memesan, menyetujui koreksi, membayar, chat, mengulas |
| Salsa Maharani | Penyedia | Menerima pesanan, mengoreksi jumlah, melihat pendapatan |
| Admin DoIt | Admin | Ringkasan, semua pesanan, pengguna dan blokir, tarif, pengumuman, tinjau pendaftaran |

Ganti akun kapan saja lewat **Profil → Ganti akun contoh**.

## Susunan

```
lib/
  app/        kerangka navigasi dan router
  core/       tema, widget bersama, dan antarmuka penyimpanan
  demo/       data contoh dan login tiruan
  firebase/   Firestore, Firebase Auth, FCM, dan klien Worker
  features/   satu folder per fitur: domain, data, presentation
worker/       Cloudflare Worker: Midtrans, notifikasi, jadwal, foto
firebase/     Security Rules dan pengujiannya
docs/adr/     keputusan arsitektur
CONTEXT.md    arti setiap istilah, misalnya beda Selesai dan Lunas
```

Aturan bisnis ada di `lib/features/pesanan/domain/aturan_pesanan.dart` dan dijaga
lagi oleh `firebase/firestore.rules`. Kalau salah satunya berubah, ubah keduanya.
`test/data/kontrak_server_test.dart` merekam tulisan app, lalu
`firebase/test/rekaman.test.js` memastikan rules menerimanya.

## Pengujian

```bash
flutter test                    # domain, repository, dan semua layar
(cd worker && npm ci && npm test)
(cd firebase && npm ci && npm test)   # butuh Java 25
```

Alur lengkap di Chrome, dengan
[ChromeDriver](https://googlechromelabs.github.io/chrome-for-testing/) yang
versinya sama:

```bash
chromedriver --port=4444 &
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/alur_lengkap_test.dart \
  -d web-server --browser-name=chrome --headless
```

Setelah sengaja mengubah bentuk data, perbarui rekamannya:

```bash
REKAM=1 flutter test test/data
```

## Menyambungkan Firebase, Worker, dan Midtrans

Langkah lengkapnya ada di [docs/pemasangan.md](docs/pemasangan.md).

## Batasan yang disengaja

- Pembayaran online memakai **Midtrans Sandbox**, jadi uangnya tidak nyata. Versi
  produksi juga butuh pencairan dana ke tiap Penyedia.
- Jarak dihitung dari garis lurus dikali 1,3, tidak mengikuti rute jalan.
- Peta memakai server publik OpenStreetMap yang hanya untuk pemakaian wajar. Ganti
  lewat `DOIT_PETA_URL` sebelum penggunanya banyak.
- Larangan memesan saat masih ada tagihan diperiksa oleh app, tidak oleh server.
- Target utamanya Android. Kode iOS sudah disiapkan tapi belum pernah dijalankan.

## Lisensi pihak ketiga

Poppins memakai SIL Open Font License (`assets/fonts/poppins/OFL.txt`). Satoshi milik
Indian Type Foundry dan tidak disertakan di repo ini. Data peta milik kontributor
OpenStreetMap.
