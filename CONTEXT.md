# DoIt

Marketplace jasa antar mahasiswa kos: mahasiswa yang butuh bantuan memesan jasa dari mahasiswa lain di sekitar kosnya.

## Language

**Pelanggan**:
Mahasiswa kos yang memesan jasa.
_Avoid_: Customer, pembeli, user

**Penyedia**:
Mahasiswa kos yang terdaftar menawarkan satu atau lebih **Kategori Jasa**.
_Avoid_: Provider, mitra, driver, pekerja

**Kategori Jasa**:
Jenis bantuan yang bisa dipesan: Antar Jemput, Laundry, atau Jasa Masak.
_Avoid_: Layanan, service, job

**Pesanan**:
Permintaan satu **Kategori Jasa** dari seorang **Pelanggan** kepada seorang **Penyedia** yang dipilihnya.
_Avoid_: Order, job, transaksi, booking

**Siap Terima Pesanan**:
Keadaan **Penyedia** yang sedang bersedia dipesan.
_Avoid_: Online, aktif, available

**Kedaluwarsa**:
Keadaan akhir **Pesanan** yang tidak direspons **Penyedia** sampai batas waktunya lewat.
_Avoid_: Timeout, hangus, batal otomatis

**Tarif Dasar**:
Biaya tetap per **Pesanan** yang ditentukan **Admin** untuk tiap **Kategori Jasa**.
_Avoid_: Ongkos, biaya admin, base fee

**Harga Satuan**:
Harga per km, kg, atau porsi yang dipilih **Penyedia** di dalam **Rentang Harga**.
_Avoid_: Tarif, unit price

**Rentang Harga**:
Batas bawah dan atas **Harga Satuan** yang ditentukan **Admin** untuk tiap **Kategori Jasa**.
_Avoid_: Limit, range

**Estimasi Biaya**:
**Tarif Dasar** ditambah **Harga Satuan** dikali jumlah yang diperkirakan **Pelanggan** sebelum memesan.
_Avoid_: Total, harga

**Koreksi Jumlah**:
Perubahan jumlah km atau kg oleh **Penyedia** setelah jumlah sebenarnya diketahui.
_Avoid_: Revisi harga, edit pesanan

**Biaya Akhir**:
Biaya yang benar-benar dibayar **Pelanggan**, dihitung dari jumlah setelah **Koreksi Jumlah** bila ada.
_Avoid_: Total, harga final

**Diserahkan**:
Keadaan **Pesanan** yang menurut **Penyedia** sudah tuntas dan menunggu konfirmasi **Pelanggan**.
_Avoid_: Selesai dikerjakan, delivered

**Selesai**:
Keadaan akhir **Pesanan** yang sudah dikonfirmasi **Pelanggan**, atau dianggap terkonfirmasi 24 jam setelah **Diserahkan**.
_Avoid_: Done, beres, completed

**Pendaftaran Penyedia**:
Pengajuan seorang mahasiswa untuk menjadi **Penyedia**, berisi data mahasiswa dan foto KTM.
_Avoid_: Registrasi, sign up, lamaran

**Admin**:
Pengelola DoIt yang meninjau **Pendaftaran Penyedia**, mengawasi semua **Pesanan** dan pengguna, serta menentukan **Tarif Dasar** dan **Rentang Harga**. Akun **Admin** bukan **Pelanggan** maupun **Penyedia**.
_Avoid_: Moderator, operator

**Diblokir**:
Keadaan akun yang dihentikan **Admin**; pemiliknya hanya bisa melihat alasannya.
_Avoid_: Banned, suspend, nonaktif

**Pengumuman**:
Satu pesan singkat dari **Admin** yang tampil di beranda semua **Pelanggan** dan **Penyedia**.
_Avoid_: Broadcast, banner

**Mahasiswa Terverifikasi**:
Tanda bahwa **Pendaftaran Penyedia** seseorang sudah disetujui **Admin**.
_Avoid_: Verified, centang biru

**Titik Lokasi**:
Posisi di peta yang dipilih pengguna sendiri atau diambil sekali dari GPS, dilengkapi detail alamat.
_Avoid_: Alamat, koordinat, live location

**Jarak Perkiraan**:
Jarak antara dua **Titik Lokasi** yang dihitung tanpa mengikuti rute jalan sebenarnya.
_Avoid_: Jarak tempuh, rute

**Pembayaran**:
Pelunasan **Biaya Akhir** sebuah **Pesanan**, lewat payment gateway atau **Tunai**.
_Avoid_: Transaksi, tagihan

**Tunai**:
Metode **Pembayaran** dengan uang fisik langsung dari **Pelanggan** ke **Penyedia**.
_Avoid_: Cash, COD

**Lunas**:
Keadaan **Pembayaran** yang uangnya sudah dipastikan diterima.
_Avoid_: Selesai, paid, settled

**Chat Pesanan**:
Percakapan teks antara **Pelanggan** dan **Penyedia** yang menempel pada satu **Pesanan**.
_Avoid_: DM, inbox, pesan (rancu dengan **Pesanan**)

## Relationships

- Seorang **Penyedia** menawarkan satu atau lebih **Kategori Jasa**
- Sebuah **Pesanan** ditujukan ke tepat satu **Penyedia**, yang dipilih oleh **Pelanggan** sebelum memesan
- Hanya **Penyedia** yang **Siap Terima Pesanan** yang bisa menerima **Pesanan** baru
- **Pesanan** yang ditolak atau **Kedaluwarsa** bisa dikirim ulang ke **Penyedia** lain sebagai **Pesanan** baru
- **Penyedia** punya satu **Harga Satuan** untuk tiap **Kategori Jasa** yang ditawarkannya
- **Tarif Dasar** dan **Harga Satuan** sebuah **Pesanan** terkunci sejak **Pesanan** dibuat
- **Harga Satuan** yang keluar dari **Rentang Harga** baru dihitung sebagai batas terdekat sampai **Penyedia** mengubahnya
- **Admin** bisa menutup sebuah **Kategori Jasa**; selama itu tidak bisa dipesan
- Sebuah **Pesanan** punya paling banyak satu **Koreksi Jumlah**, dan hanya untuk Antar Jemput dan Laundry
- **Koreksi Jumlah** yang menaikkan biaya harus disetujui **Pelanggan**; yang menurunkan biaya langsung berlaku
- **Pesanan** berjalan Menunggu → Diterima → Dikerjakan → **Diserahkan** → **Selesai**, atau berakhir sebagai Ditolak, Dibatalkan, atau **Kedaluwarsa**
- **Pesanan** menjadi **Kedaluwarsa** setelah 30 menit tanpa respons, atau saat jadwalnya tiba bila lebih dulu
- **Pelanggan** dan **Penyedia** bisa membatalkan **Pesanan** hanya sebelum Dikerjakan; **Penyedia** wajib memberi alasan
- **Admin** bisa membatalkan **Pesanan** di tahap mana pun sebelum berakhir selama belum **Lunas**, dan wajib memberi alasan
- **Admin** bisa menyatakan **Pesanan** **Selesai** sejak Dikerjakan, tapi tidak bisa menandai **Pembayaran** **Lunas**
- **Admin** tidak bisa membaca **Chat Pesanan**
- Hanya **Pesanan** yang **Selesai** yang menghasilkan pendapatan dan bisa diberi ulasan
- Seseorang menjadi **Penyedia** hanya setelah **Pendaftaran Penyedia**-nya disetujui **Admin**, dan tetap bisa menjadi **Pelanggan** kapan pun
- Foto KTM hanya bisa dilihat pemiliknya dan **Admin**, dan dihapus setelah **Pendaftaran Penyedia** ditinjau atau paling lama 30 hari
- **Titik Lokasi** kos **Penyedia** hanya ditampilkan ke **Pelanggan** sebagai **Jarak Perkiraan**, bukan posisi persisnya
- Posisi pengguna tidak pernah dilacak terus-menerus; GPS hanya dipakai saat memilih **Titik Lokasi**
- Sebuah **Pesanan** punya tepat satu **Pembayaran**, dan status keduanya terpisah
- **Pembayaran** **Tunai** ditandai **Lunas** oleh **Penyedia**; **Pembayaran** lewat payment gateway ditandai **Lunas** oleh konfirmasi gateway
- **Pembayaran** baru bisa dilakukan sejak **Pesanan** Dikerjakan, saat **Biaya Akhir** sudah pasti dan **Pesanan** tidak bisa dibatalkan lagi; karena itu tidak ada pengembalian dana
- **Pesanan** dengan **Pembayaran** lewat payment gateway hanya bisa dikonfirmasi **Pelanggan** setelah **Lunas**
- **Pesanan** bisa **Selesai** tanpa **Lunas**; selama itu **Pelanggan** tidak bisa membuat **Pesanan** baru
- Tiap **Pesanan** punya satu **Chat Pesanan** yang terbuka sejak Diterima dan hanya bisa dibaca mulai 24 jam setelah **Pesanan** berakhir

## Example dialogue

> **Dev:** "Kalau **Penyedia** menolak, apakah **Pesanan** itu dilempar ke **Penyedia** lain?"
> **Domain expert:** "Nggak otomatis. **Pelanggan** yang memilih **Penyedia** berikutnya, dan itu jadi **Pesanan** baru dengan detail yang sama."
>
> **Dev:** "Cucian ditimbang 5 kg padahal **Pelanggan** mengisi 3 kg. **Estimasi Biaya**-nya ikut berubah?"
> **Domain expert:** "Nggak, estimasi tetap 3 kg. **Penyedia** mengajukan **Koreksi Jumlah**, dan kalau **Pelanggan** setuju, 5 kg itu menjadi dasar **Biaya Akhir**."
>
> **Dev:** "Kalau **Pesanan** sudah **Selesai**, berarti sudah **Lunas**?"
> **Domain expert:** "Belum tentu. **Pelanggan** bisa lupa membayar **Tunai**, lalu **Pesanan** otomatis **Selesai** setelah 24 jam. **Pembayaran**-nya tetap belum **Lunas** sampai **Penyedia** menerima uangnya."
