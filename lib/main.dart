import 'package:doit_app/app/app.dart';
import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/data/preferensi.dart';
import 'package:doit_app/core/konfigurasi.dart';
import 'package:doit_app/core/tema/font.dart';
import 'package:doit_app/demo/modus_demo.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/firebase/modus_firebase.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await FontDoIt.siapkan();
  final prefs = await SharedPreferences.getInstance();

  final demo = Konfigurasi.demo ? ModusDemo.muat(prefs) : null;
  final firebase = demo == null ? await ModusFirebase.siapkan() : null;
  final wadah = ProviderContainer(
    overrides: [
      preferensiProvider.overrideWithValue(prefs),
      if (demo != null) ...[
        gudangProvider.overrideWithValue(demo.gudang),
        layananMasukProvider.overrideWithValue(demo.masuk),
        modusDemoProvider.overrideWithValue(demo),
      ],
      ...?firebase?.overrides,
    ],
  );
  firebase?.hubungkan(wadah);
  runApp(UncontrolledProviderScope(container: wadah, child: const DoItApp()));
}
