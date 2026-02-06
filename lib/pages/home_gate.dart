import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../widgets/loading_view.dart';
import '../theme_controller.dart';

import 'login_page.dart';

import 'admin/admin_shell.dart';
import 'dosen/dosen_shell.dart';
import 'mahasiswa/mahasiswa_shell.dart';

class HomeGate extends StatelessWidget {
  final ThemeController theme;

  const HomeGate({
    super.key,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final userSvc = UserService();

    return StreamBuilder(
      stream: auth.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }

        final fbUser = snap.data;
        if (fbUser == null) return const LoginPage();

        return FutureBuilder(
          future: userSvc.getUser(fbUser.uid),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (userSnap.hasError) {
              return Scaffold(
                body: Center(child: Text('Gagal load user: ${userSnap.error}')),
              );
            }

            final u = userSnap.data!;
            if (u.role == 'admin')
              return AdminShell(user: u); // admin belum pakai theme
            if (u.role == 'dosen') return DosenShell(user: u, theme: theme);
            return MahasiswaShell(user: u, theme: theme);
          },
        );
      },
    );
  }
}
