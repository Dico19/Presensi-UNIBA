import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'app_theme.dart';
import 'theme_controller.dart';
import 'pages/home_gate.dart';
import 'pages/settings_page.dart';
import 'pages/help_page.dart';
import 'pages/security_page.dart';

// ✅ notif
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // ✅ init notif service
  await NotificationService.I.init();

  runApp(const PresensiUnibaApp());
}

class PresensiUnibaApp extends StatefulWidget {
  const PresensiUnibaApp({super.key});

  @override
  State<PresensiUnibaApp> createState() => _PresensiUnibaAppState();
}

class _PresensiUnibaAppState extends State<PresensiUnibaApp> {
  final theme = ThemeController();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: theme,
      builder: (_, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Presensi UNIBA',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: theme.mode,
          routes: {
            '/settings': (_) => const SettingsPage(),
            '/help': (_) => const HelpPage(),
            '/security': (_) => const SecurityPage(),
          },
          home: HomeGate(theme: theme),
        );
      },
    );
  }
}
