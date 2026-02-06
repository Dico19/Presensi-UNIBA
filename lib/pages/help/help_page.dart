// lib/pages/help/help_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';

import '../../widgets/app_background.dart';
import 'help_cara_presensi_page.dart';
import 'help_riwayat_presensi_page.dart';
import 'help_buka_sesi_qr_page.dart';
import 'help_rekap_presensi_page.dart';
import 'help_lupa_sandi_page.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Bantuan'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: _GlassPanel(
              isDark: isDark,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                children: [
                  _HintBanner(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.help_outline_rounded,
                    title: 'Panduan Singkat',
                    message:
                        'Pilih topik di bawah untuk melihat langkah penggunaan aplikasi. '
                        'Jika ada kendala, gunakan menu Kontak untuk menghubungi admin/operator presensi.',
                  ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Mahasiswa', cs: cs),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: [
                      _SettingRow(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.qr_code_scanner_rounded,
                        title: 'Cara Presensi',
                        subtitle:
                            'Scan QR dari dosen untuk mencatat kehadiran.',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpCaraPresensiPage(),
                          ),
                        ),
                      ),
                      _SettingRow(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.history_rounded,
                        title: 'Riwayat Presensi',
                        subtitle: 'Lihat rekapan presensi yang sudah tercatat.',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpRiwayatPresensiPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Dosen', cs: cs),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: [
                      _SettingRow(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.qr_code_2_rounded,
                        title: 'Buka Sesi & Generate QR',
                        subtitle:
                            'Aktifkan sesi presensi dan tampilkan QR untuk mahasiswa.',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpBukaSesiQrPage(),
                          ),
                        ),
                      ),
                      _SettingRow(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.fact_check_rounded,
                        title: 'Rekap Presensi',
                        subtitle:
                            'Lihat daftar hadir per sesi/pertemuan dan export bila perlu.',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpRekapPresensiPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Kontak', cs: cs),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: [
                      _SettingRow(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.support_agent_rounded,
                        title: 'Lupa Sandi Akun?',
                        subtitle: 'Langkah pemulihan akun & bantuan admin.',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpLupaSandiPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      '© 2026 Universitas Bina Bangsa',
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.55),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* =========================
   UI (SAMA KAYA SETTINGS)
   ========================= */

class _SectionTitle extends StatelessWidget {
  final String title;
  final ColorScheme cs;
  const _SectionTitle({required this.title, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: cs.onSurface.withOpacity(0.9),
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final List<Widget> children;
  final ColorScheme cs;
  final bool isDark;

  const _GroupCard({
    required this.children,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white.withOpacity(0.72);

    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: Column(
            children: _withDividers(
              children,
              Divider(
                height: 1,
                thickness: 1,
                color: cs.onSurface.withOpacity(isDark ? 0.10 : 0.08),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _withDividers(List<Widget> items, Widget divider) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i != items.length - 1) out.add(divider);
    }
    return out;
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final ColorScheme cs;
  final bool isDark;

  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg = cs.secondary.withOpacity(isDark ? 0.22 : 0.14);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: cs.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.78),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, color: cs.onSurface.withOpacity(0.55)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const _GlassPanel({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? const Color(0xFF0E1A30).withOpacity(0.45)
        : Colors.white.withOpacity(0.68);

    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.10),
                blurRadius: 22,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _HintBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final ColorScheme cs;
  final bool isDark;

  const _HintBanner({
    required this.icon,
    required this.title,
    required this.message,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? cs.secondary.withOpacity(0.12)
        : cs.secondary.withOpacity(0.10);

    final border = isDark
        ? cs.secondary.withOpacity(0.18)
        : cs.secondary.withOpacity(0.16);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cs.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface.withOpacity(0.90),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.70),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
