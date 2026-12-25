// ===== App entry point =====
// Initializes providers, wraps in ProviderScope, registers RTL + theme.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'app/theme/app_theme.dart';
import 'app/router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.hamyar.dars_dahom.channel.audio',
    androidNotificationChannelName: 'موسیقی دانش‌یار',
    androidNotificationChannelDescription: 'کنترل پخش موسیقی مطالعه',
    androidNotificationOngoing: true,
  );
  runApp(const ProviderScope(child: DaneshyarApp()));
}

class DaneshyarApp extends ConsumerWidget {
  const DaneshyarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'دانش‌یار',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: router,
      builder: (context, child) {
        // Force RTL everywhere in the app.
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
