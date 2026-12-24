import 'package:doit_app/app/router.dart';
import 'package:doit_app/core/tema/tampilan.dart';
import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DoItApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'DoIt',
    debugShowCheckedModeBanner: false,
    scrollBehavior: const GulirHalus(),
    theme: temaDoIt(Brightness.light),
    darkTheme: temaDoIt(Brightness.dark),
    themeMode: ref.watch(tampilanProvider.select((t) => t.mode)),
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: ref.watch(routerProvider),
  );
}
