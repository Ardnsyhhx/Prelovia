import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/navigation/main_nav_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../data/firebase_auth_repository.dart';
import 'login_screen.dart';

/// Resolves the signed-in application destination in real time.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          backgroundColor: Colors.transparent,
          body: SkyMeshBackground(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tidak dapat memeriksa sesi akun. Periksa koneksi lalu coba lagi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.text),
                ),
              ),
            ),
          ),
        );
      }

      return ValueListenableBuilder<bool>(
        valueListenable: FirebaseAuthRepository.registrationInProgress,
        builder: (context, isRegistering, _) {
          final user = isRegistering
              ? null
              : snapshot.data ?? FirebaseAuth.instance.currentUser;
          return user == null
              ? const LoginScreen()
              : MainNavScreen(key: ValueKey(user.uid));
        },
      );
    },
  );
}
