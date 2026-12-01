import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'features/splash/presentation/splash_intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const PreloviaApp());
}

class PreloviaApp extends StatelessWidget {
  const PreloviaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Prelovia',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const SplashIntroScreen(),
  );
}
