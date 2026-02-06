import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme_controller.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_background.dart';

import 'dosen_dashboard.dart';
import 'active_sessions_page.dart';
import 'session_recap_page.dart';
import 'session_log_page.dart';
import '../profile_page.dart';

class DosenShell extends StatefulWidget {
  final AppUser user;
  final ThemeController? theme;
  const DosenShell({super.key, required this.user, this.theme});

  @override
  State<DosenShell> createState() => _DosenShellState();
}

class _DosenShellState extends State<DosenShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int idx = 0;

  void _go(int i) {
    setState(() => idx = i);
    _scaffoldKey.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DosenDashboard(user: widget.user), // 0: Jadwal
      ActiveSessionsPage(
        lecturerId: widget.user.uid,
        showIzinTab: true, // ✅ Bottom tab "Sesi" tampil Izin Pending
      ), // 1: Sesi (Sesi + Izin Pending)
      SessionRecapPage(user: widget.user), // 2: Rekap
      SessionLogPage(user: widget.user, embedded: true), // 3: Riwayat
      ProfilePage(user: widget.user), // 4: Profil
    ];

    final drawerItems = <DrawerItem>[
      DrawerItem(
        title: 'Jadwal Saya',
        icon: Icons.calendar_month_outlined,
        onTap: () => _go(0),
      ),
      DrawerItem(
        title: 'Sesi',
        icon: Icons.qr_code_2,
        onTap: () => _go(1),
      ),
      DrawerItem(
        title: 'Rekap',
        icon: Icons.bar_chart_rounded,
        onTap: () => _go(2),
      ),
      DrawerItem(
        title: 'Riwayat',
        icon: Icons.history,
        onTap: () => _go(3),
      ),
      DrawerItem(
        title: 'Profil',
        icon: Icons.person_outline,
        onTap: () => _go(4),
      ),
    ];

    return AppBackground(
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Colors.transparent,
        drawer: AppDrawer(
          user: widget.user,
          items: drawerItems,
          theme: widget.theme,
        ),
        extendBody: true,
        appBar: AppBar(
          title: const Text(
            'Presensi UNIBA • Dosen',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        body: IndexedStack(index: idx, children: pages),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BottomNavigationBar(
              currentIndex: idx,
              onTap: _go,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: 'Jadwal',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.qr_code_2),
                  label: 'Sesi',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.bar_chart_rounded),
                  label: 'Rekap',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.history),
                  label: 'Riwayat',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
