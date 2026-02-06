// lib/pages/help_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../widgets/app_background.dart';

// ✅ import halaman detail (buat file-file ini)
import 'help/help_cara_presensi_page.dart';
import 'help/help_riwayat_presensi_page.dart';
import 'help/help_buka_sesi_qr_page.dart';
import 'help/help_rekap_presensi_page.dart';
import 'help/help_lupa_sandi_page.dart';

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
                  _TopInfo(cs: cs, isDark: isDark),
                  const SizedBox(height: 14),
                  _SectionTitle(title: 'Mahasiswa', cs: cs),
                  const SizedBox(height: 10),
                  _HelpTile(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'Cara Presensi',
                    subtitle:
                        'Buka menu Scan → arahkan kamera ke QR dari dosen.',
                    cs: cs,
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpCaraPresensiPage(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HelpTile(
                    icon: Icons.history_rounded,
                    title: 'Riwayat Presensi',
                    subtitle: 'Cek riwayat presensi kamu di menu Riwayat.',
                    cs: cs,
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpRiwayatPresensiPage(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Dosen', cs: cs),
                  const SizedBox(height: 10),
                  _HelpTile(
                    icon: Icons.qr_code_2_rounded,
                    title: 'Buka Sesi & QR',
                    subtitle: 'Buka Jadwal → pilih matkul aktif → Generate QR.',
                    cs: cs,
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpBukaSesiQrPage(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HelpTile(
                    icon: Icons.bar_chart_rounded,
                    title: 'Rekap Presensi',
                    subtitle: 'Lihat rekap kehadiran per sesi/matkul.',
                    cs: cs,
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpRekapPresensiPage(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: 'Kontak', cs: cs),
                  const SizedBox(height: 10),
                  _HelpTile(
                    icon: Icons.support_agent_rounded,
                    title: 'Lupa Sandi Akun?',
                    subtitle: 'Hubungi admin kampus / operator presensi.',
                    cs: cs,
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpLupaSandiPage(),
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

class _TopInfo extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  const _TopInfo({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      cs: cs,
      isDark: isDark,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.help_outline_rounded, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Presensi UNIBA • Campus Edition',
                  style: TextStyle(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Panduan singkat penggunaan aplikasi.',
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.78),
                    fontWeight: FontWeight.w600,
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

class _HelpTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final ColorScheme cs;
  final bool isDark;
  final VoidCallback? onTap;

  const _HelpTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.cs,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // ✅ biar "klik" kerasa tapi UI tetap sama
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: _GlassCard(
          cs: cs,
          isDark: isDark,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cs.secondary.withOpacity(isDark ? 0.22 : 0.14),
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
    // ✅ panel besar: bikin mode terang lebih “jelas”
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
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final ColorScheme cs;
  final bool isDark;

  const _GlassCard({
    required this.child,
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
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: child,
        ),
      ),
    );
  }
}
