import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/konfigurasi.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class MasukFirebase implements LayananMasuk {
  new(this._auth, this._gudang, {this.sebelumKeluar});

  final FirebaseAuth _auth;
  final GudangData _gudang;

  /// Melepas token notifikasi selagi masih punya izin menulis.
  final Future<void> Function(String uid)? sebelumKeluar;
  Future<void>? _googleSiap;

  @override
  Stream<String?> pantauUid() => _auth.authStateChanges().map((u) => u?.uid);

  @override
  Future<void> masuk(String email, String sandi) => _jalankan(
    () =>
        _auth.signInWithEmailAndPassword(email: email.trim(), password: sandi),
  );

  @override
  Future<void> daftar({
    required String nama,
    required String email,
    required String sandi,
  }) => _jalankan(() async {
    final hasil = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: sandi,
    );
    await _siapkanProfil(hasil.user!, nama.trim());
  });

  @override
  Future<void> masukGoogle() => _jalankan(() async {
    final UserCredential hasil;
    if (kIsWeb) {
      hasil = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      await (_googleSiap ??= GoogleSignIn.instance.initialize(
        serverClientId: Konfigurasi.googleServerClientId,
      ));
      final akun = await GoogleSignIn.instance.authenticate();
      hasil = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: akun.authentication.idToken),
      );
    }
    await _siapkanProfil(hasil.user!, hasil.user!.displayName ?? '');
  });

  @override
  Future<void> kirimResetSandi(String email) =>
      _jalankan(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> keluar() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        await sebelumKeluar?.call(uid);
      } on Object catch (e) {
        debugPrint('Token notifikasi tidak terlepas: $e');
      }
    }
    await _auth.signOut();
  }

  Future<void> _siapkanProfil(User u, String nama) async {
    final jalur = 'pengguna/${u.uid}';
    if (await _gudang.baca(jalur) != null) return;
    await _gudang.tulis(
      jalur,
      Pengguna(id: u.uid, nama: nama, email: u.email ?? '').keMap(),
    );
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } on FirebaseAuthException catch (e) {
      throw GalatDoIt(switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email atau kata sandinya tidak cocok.',
        'email-already-in-use' => 'Email ini sudah terdaftar. Coba masuk.',
        'weak-password' => 'Kata sandinya terlalu mudah ditebak.',
        'invalid-email' => 'Tulis email lengkap, misalnya nama@kampus.ac.id',
        'user-disabled' => 'Akun ini dinonaktifkan. Hubungi Admin DoIt.',
        'too-many-requests' =>
          'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.',
        'network-request-failed' =>
          'Tidak ada koneksi. Periksa internetmu, lalu coba lagi.',
        _ => 'Belum bisa masuk. Coba lagi sebentar.',
      });
    } on GoogleSignInException catch (e) {
      throw GalatDoIt(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Masuk dengan Google dibatalkan.'
            : 'Masuk dengan Google belum berhasil. Coba lagi.',
      );
    }
  }
}
