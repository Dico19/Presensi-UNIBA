import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../theme_controller.dart';
import '../pages/team/team_page.dart';

class DrawerItem {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  const DrawerItem({
    required this.title,
    required this.icon,
    required this.onTap,
  });
}

class AppDrawer extends StatelessWidget {
  final AppUser user;
  final List<DrawerItem> items;
  final ThemeController? theme;

  const AppDrawer({
    super.key,
    required this.user,
    required this.items,
    this.theme,
  });

  // ✅ fallback role label (biar gak butuh user.roleLabel)
  String _roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'dosen':
        return 'Dosen';
      case 'mahasiswa':
        return 'Mahasiswa';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          _Header(
            user: user,
            roleLabel: _roleLabel(user.role),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              children: [
                ...items.map(
                  (it) => _Tile(
                    icon: it.icon,
                    title: it.title,
                    onTap: () {
                      Navigator.pop(context);
                      it.onTap();
                    },
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(
                    'Lainnya',
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.7),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),

                // ✅ Settings
                _SettingTile(
                  icon: Icons.settings,
                  title: 'Settings',
                  subtitle: 'Akun, keamanan & tentang aplikasi',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/settings');
                  },
                ),

                // ✅ Bantuan (dipindah ke bagian Pengaturan)
                _SettingTile(
                  icon: Icons.help_outline,
                  title: 'Bantuan',
                  subtitle: 'Panduan penggunaan & kontak',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/help');
                  },
                ),

                // ...di dalam children pengaturan:
                _SettingTile(
                  icon: Icons.groups_rounded,
                  title: 'Tim Project',
                  subtitle: 'Anggota & peran di project',
                  onTap: () {
                    Navigator.pop(context); // tutup drawer dulu
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TeamPage()),
                    );
                  },
                ),

                // ✅ Dark Mode
                if (theme != null)
                  _SwitchTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark Mode',
                    subtitle: theme!.isDark ? 'Aktif' : 'Nonaktif',
                    value: theme!.isDark,
                    onChanged: (v) => theme!.setDark(v),
                  ),

                const SizedBox(height: 12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                onPressed: () async {
                  await AuthService().signOut();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final AppUser user;
  final String roleLabel;

  const _Header({
    required this.user,
    required this.roleLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final idText = (user.nim != null && user.nim!.trim().isNotEmpty)
        ? 'NIM: ${user.nim}'
        : (user.nidn != null && user.nidn!.trim().isNotEmpty)
            ? 'NIDN: ${user.nidn}'
            : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 34, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary,
            cs.primary.withOpacity(0.86),
            cs.secondary.withOpacity(0.70),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/uniba_logok.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.school, color: cs.primary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  roleLabel,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (idText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    idText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: cs.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: cs.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: SwitchListTile(
        secondary: Icon(icon, color: cs.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
