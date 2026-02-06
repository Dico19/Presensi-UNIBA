// lib/pages/help/help_rekap_presensi_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';

class HelpRekapPresensiPage extends StatelessWidget {
  const HelpRekapPresensiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Rekap Presensi'),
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
                  _Header(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.fact_check_rounded,
                    title: 'Melihat Rekap Presensi',
                    subtitle:
                        'Rekap presensi membantu dosen memonitor kehadiran per sesi/pertemuan dan meninjau status hadir/terlambat/izin.',
                  ),
                  const SizedBox(height: 14),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: [
                      _StepTile(
                        cs: cs,
                        isDark: isDark,
                        number: '1',
                        title: 'Buka Menu Rekap',
                        subtitle:
                            'Masuk ke Rekap → pilih mata kuliah yang ingin ditinjau.',
                      ),
                      _StepTile(
                        cs: cs,
                        isDark: isDark,
                        number: '2',
                        title: 'Pilih Sesi/Pertemuan',
                        subtitle:
                            'Pilih sesi tertentu untuk melihat daftar mahasiswa beserta statusnya.',
                      ),
                      _StepTile(
                        cs: cs,
                        isDark: isDark,
                        number: '3',
                        title: 'Validasi Data',
                        subtitle:
                            'Cek mahasiswa yang terlambat/izin dan pastikan bukti izin sesuai (jika fitur izin digunakan).',
                      ),
                      _StepTile(
                        cs: cs,
                        isDark: isDark,
                        number: '4',
                        title: 'Tindak Lanjut',
                        subtitle:
                            'Jika ada kasus khusus, catat dan koordinasikan dengan admin/operator presensi.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _HintBanner(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.analytics_rounded,
                    title: 'Tips Dosen',
                    message:
                        'Lakukan pengecekan rekap di akhir pertemuan agar koreksi data bisa segera dilakukan saat kelas masih berlangsung.',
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

class _Header extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;

  const _Header({
    required this.cs,
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg = cs.secondary.withOpacity(isDark ? 0.22 : 0.14);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.10)
              : Colors.white.withOpacity(0.55),
        ),
      ),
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
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.72),
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    fontSize: 12.4,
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

class _StepTile extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String number;
  final String title;
  final String subtitle;

  const _StepTile({
    required this.cs,
    required this.isDark,
    required this.number,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = cs.secondary.withOpacity(isDark ? 0.24 : 0.16);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: TextStyle(
                color: cs.secondary,
                fontWeight: FontWeight.w900,
              ),
            ),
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
                    fontSize: 14.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.75),
                    fontWeight: FontWeight.w600,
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
