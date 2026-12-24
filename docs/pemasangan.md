# Menyambungkan DoIt ke Firebase, Cloudflare, dan Midtrans

Lakukan berurutan. Semuanya memakai paket gratis. Jangan pernah menaruh kunci di
repo atau di chat.

## 1. Firebase

1. Buat proyek di [Firebase Console](https://console.firebase.google.com). Paket
   **Spark** sudah cukup.
2. **Authentication → Sign-in method**: aktifkan **Email/Password** dan **Google**.
3. **Firestore Database**: buat database, pilih lokasi `asia-southeast2` (Jakarta).
   Lokasi tidak bisa diganti lagi.
4. **Project settings → Your apps**: tambah app **Android** dengan nama paket
   `id.doit.doit_app`, dan masukkan SHA-1 dari kunci penanda tanganmu. Tanpa SHA-1,
   masuk dengan Google akan gagal.

   ```bash
   cd android && ./gradlew signingReport
   ```

5. Pasang Security Rules:

   ```bash
   cd firebase
   npm ci
   npx firebase login
   npm run deploy -- --project ID_PROYEK
   ```

6. Setelah kamu mendaftar lewat app, jadikan akunmu Admin: di Firestore buat
   koleksi `admin` dengan satu dokumen yang id-nya sama dengan UID-mu
   (**Authentication → Users**). Isinya bebas, misalnya `sejak`.

## 2. Midtrans Sandbox

1. Daftar di [Midtrans](https://dashboard.midtrans.com) dan pindah ke lingkungan
   **Sandbox**.
2. Buka halaman **Access Keys** dan siapkan **Server Key** serta **Signature Secret
   Key**. Sejak 28 Oktober 2026 keduanya bisa berbeda.

## 3. Cloudflare Worker

1. Buat kunci akun layanan: **Firebase → Project settings → Service accounts →
   Generate new private key**. Simpan di luar folder repo.
2. Isi `worker/wrangler.jsonc`: `FIREBASE_PROJECT_ID`, dan `id` dari perintah
   pertama di bawah.

   ```bash
   cd worker
   npm ci
   npx wrangler login
   npx wrangler kv namespace create FOTO
   npx wrangler secret put FIREBASE_SERVICE_ACCOUNT < /jalur/ke/kunci.json
   npx wrangler secret put MIDTRANS_SERVER_KEY
   npx wrangler secret put MIDTRANS_SIGNATURE_KEY
   npm run deploy
   ```

3. Hapus berkas kunci akun layanan dari komputermu.
4. Di dashboard Midtrans, isi **Payment Notification URL** dengan
   `https://ALAMAT-WORKER/midtrans/notifikasi`.

## 4. App

Salin `konfig/firebase.contoh.json` menjadi `konfig/firebase.json`, lalu isi. Nilai
Firebase ada di `google-services.json` dari langkah 1:

| Kolom | Asal |
|---|---|
| `FIREBASE_API_KEY` | `api_key.current_key` |
| `FIREBASE_APP_ID` | `mobilesdk_app_id` |
| `FIREBASE_SENDER_ID` | `project_number` |
| `FIREBASE_PROJECT_ID` | `project_id` |
| `DOIT_GOOGLE_SERVER_CLIENT_ID` | client ID jenis **Web** di `oauth_client` |

```bash
flutter run --dart-define-from-file=konfig/firebase.json
```

## Memeriksa hasilnya

- Buat dua akun di dua HP, lalu selesaikan satu pesanan.
- Bayar dengan [simulator Midtrans](https://simulator.sandbox.midtrans.com). Status
  Lunas harus muncul tanpa menekan apa pun di app.
- Tutup app Penyedia, lalu buat pesanan. Notifikasinya harus masuk.
- Kalau ada yang gagal, lihat lognya dengan `npx wrangler tail` di folder `worker`.
