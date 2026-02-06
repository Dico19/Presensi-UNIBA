import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../theme_controller.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_background.dart';

import 'mahasiswa_dashboard.dart';
import 'riwayat_page.dart';
import 'scan_qr_page.dart';
import 'jadwal_page.dart';
import '../profile_page.dart';

class MahasiswaShell extends StatefulWidget {
  final AppUser user;
  final ThemeController? theme;
  const MahasiswaShell({super.key, required this.user, this.theme});

  @override
  State<MahasiswaShell> createState() => _MahasiswaShellState();
}

class _MahasiswaShellState extends State<MahasiswaShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int idx = 0;

  void _go(int i) {
    setState(() => idx = i);
    _scaffoldKey.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ ScanQrPage hanya hidup saat tab Scan aktif
    // kalau pindah tab, ScanQrPage disposed -> kamera berhenti bersih
    Widget scanTab() {
      if (idx == 2) {
        return ScanQrPage(
          key: const ValueKey('scan_active'),
          user: widget.user,

          // ✅ back di Scan -> balik ke Riwayat (SEKARANG idx=3)
          onExit: () => _go(3),
          // kalau mau balik ke Beranda, ganti jadi: onExit: () => _go(0),
        );
      }
      return const SizedBox.shrink();
    }

    // ✅ URUTAN PAGES DISESUAIKAN DENGAN URUTAN BOTTOM NAV BARU
    final pages = <Widget>[
      MahasiswaDashboard(user: widget.user), // 0
      JadwalPage(user: widget.user), // 1  (tukar ke sini)
      scanTab(), // 2
      RiwayatPage(user: widget.user, embedded: true), // 3 (tukar ke sini)
      ProfilePage(user: widget.user), // 4
    ];

    // ✅ Drawer juga disesuaikan biar konsisten
    final drawerItems = <DrawerItem>[
      DrawerItem(
        title: 'Beranda',
        icon: Icons.home_rounded,
        onTap: () => _go(0),
      ),
      DrawerItem(
        title: 'Jadwal / Sesi',
        icon: Icons.calendar_month_outlined,
        onTap: () => _go(1),
      ),
      DrawerItem(
        title: 'Scan QR',
        icon: Icons.qr_code_scanner,
        onTap: () => _go(2),
      ),
      DrawerItem(
        title: 'Riwayat Presensi',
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
            'Presensi UNIBA • Mahasiswa',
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
                  icon: Icon(Icons.home_rounded),
                  label: 'Beranda',
                ),
                // ✅ Jadwal jadi index 1
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: 'Jadwal',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.qr_code_scanner),
                  label: 'Scan',
                ),
                // ✅ Riwayat jadi index 3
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
