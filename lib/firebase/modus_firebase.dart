import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doit_app/app/router.dart';
import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/konfigurasi.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/pembayaran/data/gerbang_pembayaran.dart';
import 'package:doit_app/firebase/gudang_firestore.dart';
import 'package:doit_app/firebase/klien_worker.dart';
import 'package:doit_app/firebase/masuk_firebase.dart';
import 'package:doit_app/firebase/notifikasi_dorong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Menghubungkan app ke Firebase dan Cloudflare Worker.
class ModusFirebase {
  const new _(this.overrides, this._dorong);

  static Future<ModusFirebase> siapkan() async {
    final kosong = {
      'FIREBASE_API_KEY': Konfigurasi.firebaseApiKey,
      'FIREBASE_APP_ID': Konfigurasi.firebaseAppId,
      'FIREBASE_SENDER_ID': Konfigurasi.firebaseSenderId,
      'FIREBASE_PROJECT_ID': Konfigurasi.firebaseProjectId,
      'DOIT_WORKER_URL': Konfigurasi.alamatWorker,
    }.entries.where((e) => e.value.isEmpty).map((e) => e.key);
    if (kosong.isNotEmpty) {
      throw StateError('Konfigurasi belum diisi: ${kosong.join(', ')}');
    }
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: Konfigurasi.firebaseApiKey,
        appId: Konfigurasi.firebaseAppId,
        messagingSenderId: Konfigurasi.firebaseSenderId,
        projectId: Konfigurasi.firebaseProjectId,
        authDomain: '${Konfigurasi.firebaseProjectId}.firebaseapp.com',
      ),
    );
    final auth = FirebaseAuth.instance;
    await auth.setLanguageCode('id');
    final gudang = GudangFirestore(FirebaseFirestore.instance);
    final dorong = NotifikasiDorong(FirebaseMessaging.instance, gudang);
    final klien = KlienWorker(
      alamat: Konfigurasi.alamatWorker,
      token: () async => await auth.currentUser?.getIdToken(),
    );
    return ModusFirebase._([
      gudangProvider.overrideWithValue(gudang),
      layananMasukProvider.overrideWithValue(
        MasukFirebase(auth, gudang, sebelumKeluar: dorong.lepaskan),
      ),
      penyimpananFotoProvider.overrideWithValue(FotoWorker(klien)),
      gerbangPembayaranProvider.overrideWithValue(GerbangMidtrans(klien)),
      pengabarProvider.overrideWithValue(PengabarWorker(klien)),
    ], dorong);
  }

  final List<Override> overrides;
  final NotifikasiDorong _dorong;

  /// Mulai menerima notifikasi begitu pengguna masuk.
  void hubungkan(ProviderContainer wadah) {
    wadah.listen(uidProvider, (lama, baru) {
      final uid = baru.value;
      if (uid != null && uid != lama?.value) unawaited(_dorong.daftarkan(uid));
    }, fireImmediately: true);
    _dorong.rute.listen((r) => wadah.read(routerProvider).push(r));
  }
}
