import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/content/content_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  // Start Firebase but don't wait for it: the site draws at once with its
  // built-in content, and live content streams in when Firebase is ready.
  final firebaseReady = Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    ProviderScope(
      overrides: [firebaseReadyProvider.overrideWithValue(firebaseReady)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preset = ref.watch(themePresetProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'BiteBox 24/7 Vending',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(preset),
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
    );
  }
}
