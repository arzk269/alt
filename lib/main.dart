import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/bootstrap.dart';
import 'demo/demo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (modeDemo) {
    await preparerLocale();
    await preparerDemo();
    runApp(ProviderScope(overrides: overridesDemo(), child: const JalonApp()));
    return;
  }
  await bootstrap();
  runApp(const ProviderScope(child: JalonApp()));
}
