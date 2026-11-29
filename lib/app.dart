import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'demo/demo.dart';
import 'ui/tokens.dart';
import 'ui/theme.dart';
import 'ui/toast.dart';

class JalonApp extends ConsumerWidget {
  const JalonApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Jalon',
      debugShowCheckedModeBanner: false,
      theme: buildJalonTheme(),
      routerConfig: router,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final contenu = JToastHost(child: child ?? const SizedBox.shrink());
        if (!modeDemo) return contenu;
        return Column(children: [const _BandeauDemo(), Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: contenu))]);
      },
    );
  }
}

class _BandeauDemo extends StatelessWidget {
  const _BandeauDemo();

  @override
  Widget build(BuildContext context) {
    final etroit = MediaQuery.sizeOf(context).width < 600;
    return Material(
      color: JColors.encre,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 26,
          child: Center(
            child: Text(
              etroit ? 'DÉMO · données fictives' : 'VERSION DE DÉMONSTRATION · données fictives, rien n\'est enregistré',
              style: JText.monoLabel.copyWith(color: Colors.white, fontSize: 10.5),
            ),
          ),
        ),
      ),
    );
  }
}
