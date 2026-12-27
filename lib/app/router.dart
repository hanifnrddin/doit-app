import 'package:doit_app/app/kerangka.dart';
import 'package:doit_app/app/kerangka_admin.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/admin/presentation/kendali_layar.dart';
import 'package:doit_app/features/admin/presentation/pengguna_layar.dart';
import 'package:doit_app/features/admin/presentation/pesanan_admin_layar.dart';
import 'package:doit_app/features/admin/presentation/ringkasan_layar.dart';
import 'package:doit_app/features/admin/presentation/tinjau_layar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/akun/presentation/diblokir_layar.dart';
import 'package:doit_app/features/akun/presentation/masuk_layar.dart';
import 'package:doit_app/features/akun/presentation/profil_layar.dart';
import 'package:doit_app/features/akun/presentation/ubah_profil_layar.dart';
import 'package:doit_app/features/beranda/presentation/beranda_layar.dart';
import 'package:doit_app/features/lokasi/presentation/pilih_lokasi_layar.dart';
import 'package:doit_app/features/notifikasi/presentation/notifikasi_layar.dart';
import 'package:doit_app/features/obrolan/presentation/daftar_chat_layar.dart';
import 'package:doit_app/features/obrolan/presentation/obrolan_layar.dart';
import 'package:doit_app/features/pembayaran/presentation/bayar_layar.dart';
import 'package:doit_app/features/penyedia/presentation/cari_layar.dart';
import 'package:doit_app/features/penyedia/presentation/detail_penyedia_layar.dart';
import 'package:doit_app/features/penyedia/presentation/jadi_penyedia_layar.dart';
import 'package:doit_app/features/penyedia/presentation/pendapatan_layar.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/presentation/daftar_pesanan_layar.dart';
import 'package:doit_app/features/pesanan/presentation/detail_pesanan_layar.dart';
import 'package:doit_app/features/pesanan/presentation/form_pesanan_layar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _tanpaMasuk = {'/pembuka', '/masuk', '/daftar'};

/// Menentukan halaman yang boleh dibuka dari keadaan akun. `null` berarti
/// tetap di halaman yang diminta. Tujuan awal dititipkan di `ke` selama akun
/// masih dimuat, supaya tautan dari notifikasi tidak hilang.
///
/// Admin hanya bisa membuka halaman di bawah `/admin`, dan selain Admin tidak
/// bisa membukanya.
String? arahkan({
  required AsyncValue<String?> uid,
  required AsyncValue<Pengguna?> pengguna,
  required AsyncValue<bool> admin,
  required bool diblokir,
  required Uri tujuan,
}) {
  final jalur = tujuan.path;
  final titipan = tujuan.queryParameters['ke'];
  String? tunggu() => jalur == '/'
      ? null
      : Uri(path: '/', queryParameters: {'ke': '$tujuan'}).toString();

  if (!uid.hasValue) return tunggu();
  if (uid.value == null) {
    if (_tanpaMasuk.contains(jalur)) return null;
    return _tanpaMasuk.contains(titipan) ? titipan : '/pembuka';
  }
  final p = pengguna.value;
  if (p == null || !(admin.hasValue || admin.hasError)) {
    return _tanpaMasuk.contains(jalur) ? null : tunggu();
  }
  // Baru berganti akun. Tetap di sini sampai datanya siap: mampir ke layar
  // muat akan memasang kerangka utama dua kali selama animasi.
  if (p.id != uid.value || admin.isLoading) return null;

  final umum =
      jalur == '/' ||
      jalur == '/lengkapi' ||
      jalur == '/diblokir' ||
      _tanpaMasuk.contains(jalur);
  bool milikAdmin(String? x) =>
      x != null && (x == '/admin' || x.startsWith('/admin/'));

  if (admin.value ?? false) {
    if (milikAdmin(jalur) || jalur == '/ubah-profil' || jalur == '/lokasi') {
      return null;
    }
    return milikAdmin(titipan) ? titipan : '/admin';
  }
  if (diblokir) return jalur == '/diblokir' ? null : '/diblokir';
  if (!p.lengkap) {
    return jalur == '/lengkapi' || jalur == '/lokasi' ? null : '/lengkapi';
  }
  if (jalur == '/' &&
      titipan != null &&
      !_tanpaMasuk.contains(titipan) &&
      !milikAdmin(titipan)) {
    return titipan;
  }
  return umum || milikAdmin(jalur) ? '/beranda' : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final segar = ValueNotifier(0);
  ref
    ..listen(uidProvider, (_, _) => segar.value++)
    ..listen(penggunaProvider, (_, _) => segar.value++)
    ..listen(adminProvider, (_, _) => segar.value++)
    ..listen(blokirSayaProvider, (_, _) => segar.value++)
    ..onDispose(segar.dispose);
  KategoriJasa? jasa(GoRouterState s) =>
      KategoriJasa.values.asNameMap()[s.uri.queryParameters['jasa']];
  String id(GoRouterState s) => s.pathParameters['id']!;

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: segar,
    redirect: (_, s) => arahkan(
      uid: ref.read(uidProvider),
      pengguna: ref.read(penggunaProvider),
      admin: ref.read(adminProvider),
      diblokir: ref.read(blokirSayaProvider).value != null,
      tujuan: s.uri,
    ),
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _Memuat()),
      GoRoute(path: '/pembuka', builder: (_, _) => const PembukaLayar()),
      GoRoute(path: '/masuk', builder: (_, _) => const MasukLayar()),
      GoRoute(
        path: '/daftar',
        builder: (_, _) => const MasukLayar(daftar: true),
      ),
      GoRoute(
        path: '/lengkapi',
        builder: (_, _) => const UbahProfilLayar(pertama: true),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, isi) => Kerangka(isi: isi),
        branches: [
          for (final (jalur, layar) in const [
            ('/beranda', BerandaLayar()),
            ('/pesanan', DaftarPesananLayar()),
            ('/chat', DaftarChatLayar()),
            ('/profil', ProfilLayar()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: jalur, builder: (_, _) => layar)],
            ),
        ],
      ),
      GoRoute(
        path: '/cari',
        builder: (_, s) => CariLayar(
          kategori: jasa(s),
          ulangDari: s.uri.queryParameters['ulang'],
          bukaSaringan: s.uri.queryParameters.containsKey('saring'),
        ),
      ),
      GoRoute(
        path: '/penyedia/:id',
        builder: (_, s) => DetailPenyediaLayar(
          id: id(s),
          kategori: jasa(s),
          ulangDari: s.uri.queryParameters['ulang'],
          asal: s.uri.queryParameters['asal'] ?? '',
        ),
      ),
      GoRoute(
        path: '/pesan/:id',
        builder: (_, s) => FormPesananLayar(
          penyediaId: id(s),
          kategori: jasa(s),
          ulangDari: s.uri.queryParameters['ulang'],
        ),
      ),
      GoRoute(
        path: '/detail/:id',
        builder: (_, s) => DetailPesananLayar(id: id(s)),
      ),
      GoRoute(
        path: '/bayar/:id',
        builder: (_, s) => BayarLayar(id: id(s)),
      ),
      GoRoute(
        path: '/obrolan/:id',
        builder: (_, s) => ObrolanLayar(id: id(s)),
      ),
      GoRoute(path: '/notifikasi', builder: (_, _) => const NotifikasiLayar()),
      GoRoute(path: '/ubah-profil', builder: (_, _) => const UbahProfilLayar()),
      GoRoute(
        path: '/jadi-penyedia',
        builder: (_, _) => const JadiPenyediaLayar(),
      ),
      GoRoute(path: '/kelola-jasa', builder: (_, _) => const KelolaJasaLayar()),
      GoRoute(path: '/pendapatan', builder: (_, _) => const PendapatanLayar()),
      GoRoute(path: '/diblokir', builder: (_, _) => const DiblokirLayar()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, isi) => KerangkaAdmin(isi: isi),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (_, _) => const RingkasanLayar(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/pesanan',
                builder: (_, s) => PesananAdminLayar(
                  awal:
                      SaringPesanan.values
                          .asNameMap()[s.uri.queryParameters['saring']] ??
                      SaringPesanan.semua,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/pengguna',
                builder: (_, s) => PenggunaLayar(
                  awal:
                      SaringPengguna.values
                          .asNameMap()[s.uri.queryParameters['saring']] ??
                      SaringPengguna.semua,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/profil',
                builder: (_, _) => const ProfilLayar(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/pesanan/:id',
        builder: (_, s) => DetailPesananAdminLayar(id: id(s)),
      ),
      GoRoute(
        path: '/admin/pengguna/:id',
        builder: (_, s) => DetailPenggunaLayar(id: id(s)),
      ),
      GoRoute(path: '/admin/tarif', builder: (_, _) => const TarifLayar()),
      GoRoute(
        path: '/admin/pengumuman',
        builder: (_, _) => const PengumumanLayar(),
      ),
      GoRoute(path: '/admin/tinjau', builder: (_, _) => const TinjauLayar()),
      GoRoute(
        path: '/admin/tinjau/:id',
        builder: (_, s) => TinjauDetailLayar(id: id(s)),
      ),
      GoRoute(
        path: '/lokasi',
        builder: (_, s) => PilihLokasiLayar(
          permintaan: s.extra is PermintaanLokasi
              ? s.extra! as PermintaanLokasi
              : (judul: 'Pilih lokasi', awal: null),
        ),
      ),
    ],
    errorBuilder: (context, _) => LayarDoIt(
      judul: 'DoIt',
      child: KeadaanKosong(
        ikon: Icons.explore_off_outlined,
        judul: 'Halaman tidak ditemukan',
        isi: 'Tautannya mungkin sudah tidak berlaku.',
        aksi: 'Ke Beranda',
        saatAksi: () => context.go('/beranda'),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _Memuat extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) =>
      const LatarDoIt(child: Center(child: LogoDoIt(ukuran: 96)));
}
