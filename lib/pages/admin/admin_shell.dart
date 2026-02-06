import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_drawer.dart';
import '../profile_page.dart';
import '../settings_page.dart';
import 'admin_dashboard.dart';

class AdminShell extends StatefulWidget {
  final AppUser user;
  const AdminShell({super.key, required this.user});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      AdminDashboard(user: widget.user),
      const _Placeholder(
          title: 'Master Data',
          subtitle: 'Kelola Dosen/Mahasiswa/Kelas/Matkul (UI placeholder)'),
      const _Placeholder(
          title: 'Jadwal',
          subtitle: 'Kelola Jadwal & Bentrok (UI placeholder)'),
      ProfilePage(user: widget.user),
      const SettingsPage(),
    ];

    final items = <DrawerItem>[
      DrawerItem(
          title: 'Dashboard',
          icon: Icons.dashboard,
          onTap: () => setState(() => _index = 0)),
      DrawerItem(
          title: 'Master Data',
          icon: Icons.storage,
          onTap: () => setState(() => _index = 1)),
      DrawerItem(
          title: 'Jadwal',
          icon: Icons.calendar_month,
          onTap: () => setState(() => _index = 2)),
      DrawerItem(
          title: 'Profil',
          icon: Icons.person,
          onTap: () => setState(() => _index = 3)),
      DrawerItem(
          title: 'Pengaturan',
          icon: Icons.settings,
          onTap: () => setState(() => _index = 4)),
    ];

    return AppShell(
      user: widget.user,
      title: 'Presensi UNIBA • Admin',
      drawerItems: items,
      body: pages[_index],
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String title;
  final String subtitle;
  const _Placeholder({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(subtitle),
          ]),
        ),
      ),
    );
  }
}
