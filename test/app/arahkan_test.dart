import 'package:doit_app/app/router.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const lengkap = Pengguna(
    id: 'a',
    nama: 'Laras',
    email: 'l@x.id',
    wa: '62812',
    kos: TitikLokasi(lat: 0, lng: 0, label: 'Kos'),
  );
  const kosong = Pengguna(id: 'a', nama: 'Laras', email: 'l@x.id');

  String? ke(
    String tujuan, {
    AsyncValue<String?> uid = const AsyncData('a'),
    Pengguna? pengguna = lengkap,
    AsyncValue<bool> admin = const AsyncData(false),
    bool diblokir = false,
  }) => arahkan(
    uid: uid,
    pengguna: AsyncData(pengguna),
    admin: admin,
    diblokir: diblokir,
    tujuan: Uri.parse(tujuan),
  );

  test('tautan dari notifikasi dititipkan selama akun dimuat', () {
    final tunggu = ke('/detail/x', uid: const AsyncLoading());
    expect(tunggu, '/?ke=%2Fdetail%2Fx');
    expect(ke(tunggu!), '/detail/x');
  });

  test('tanpa akun selalu ke pembuka', () {
    expect(ke('/beranda', uid: const AsyncData(null)), '/pembuka');
    expect(ke('/masuk', uid: const AsyncData(null)), isNull);
  });

  test('profil yang belum lengkap diarahkan untuk melengkapi', () {
    expect(ke('/beranda', pengguna: kosong), '/lengkapi');
    expect(ke('/lokasi', pengguna: kosong), isNull);
  });

  test('berganti akun tidak berpindah layar sebelum datanya siap', () {
    expect(ke('/profil', uid: const AsyncData('b')), isNull);
  });

  test('Admin hanya punya layar Admin', () {
    const admin = AsyncData(true);
    expect(ke('/masuk', admin: admin), '/admin');
    expect(ke('/beranda', admin: admin), '/admin');
    expect(ke('/pesan/x', admin: admin), '/admin');
    expect(ke('/admin/tarif', admin: admin), isNull);
    expect(ke('/ubah-profil', admin: admin), isNull);
    expect(ke('/', admin: admin, pengguna: kosong), '/admin');
  });

  test('selain Admin tidak bisa membuka layar Admin', () {
    expect(ke('/admin'), '/beranda');
    expect(ke('/admin/pengguna/x'), '/beranda');
    expect(ke('/?ke=%2Fadmin'), '/beranda');
    expect(ke('/admin', admin: const AsyncLoading()), '/?ke=%2Fadmin');
  });

  test('akun yang diblokir hanya melihat alasannya', () {
    expect(ke('/beranda', diblokir: true), '/diblokir');
    expect(ke('/diblokir', diblokir: true), isNull);
    expect(ke('/diblokir'), '/beranda');
  });

  test('setelah masuk, layar masuk diganti beranda', () {
    expect(ke('/masuk'), '/beranda');
    expect(ke('/detail/x'), isNull);
  });
}
