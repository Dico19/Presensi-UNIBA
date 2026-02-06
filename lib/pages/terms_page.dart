// lib/pages/terms_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../widgets/app_background.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Syarat & Ketentuan'),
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
                  _HeaderCard(cs: cs, isDark: isDark),
                  const SizedBox(height: 16),
                  _SectionTitle(
                    title: 'Ketentuan Umum',
                    cs: cs,
                    subtitle:
                        'Dengan menggunakan aplikasi ini, kamu setuju pada ketentuan berikut.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.rule_rounded,
                        title: 'Penggunaan wajar',
                        body:
                            'Gunakan aplikasi sesuai kebutuhan akademik dan tidak menyalahgunakan fitur presensi.',
                      ),
                      _PolicyRow(
                        icon: Icons.qr_code_2_rounded,
                        title: 'Presensi',
                        body:
                            'Presensi dilakukan sesuai aturan kampus. Segala upaya manipulasi QR atau data presensi dilarang.',
                      ),
                      _PolicyRow(
                        icon: Icons.manage_accounts_rounded,
                        title: 'Akun',
                        body:
                            'Kamu bertanggung jawab atas kerahasiaan akun dan aktivitas yang terjadi pada akunmu.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Batasan & Penegakan',
                    cs: cs,
                    subtitle:
                        'Kami dapat membatasi akses jika terdapat pelanggaran.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.block_rounded,
                        title: 'Pelanggaran',
                        body:
                            'Akun dapat dibatasi/ditinjau jika terindikasi kecurangan presensi atau penyalahgunaan sistem.',
                      ),
                      _PolicyRow(
                        icon: Icons.info_rounded,
                        title: 'Perubahan layanan',
                        body:
                            'Fitur dapat berubah untuk perbaikan sistem, keamanan, atau kebijakan kampus.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _FooterNote(cs: cs, isDark: isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ===== UI sama kayak settings/notifikasi ===== */

class _HeaderCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;

  const _HeaderCard({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white.withOpacity(0.72);

    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: cs.secondary.withOpacity(isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.description_rounded, color: cs.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Syarat & Ketentuan',
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.92),
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ketentuan penggunaan aplikasi Presensi UNIBA.',
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.68),
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final ColorScheme cs;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.cs,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: cs.onSurface.withOpacity(0.9),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: cs.onSurface.withOpacity(0.62),
            fontWeight: FontWeight.w700,
            fontSize: 12.2,
            height: 1.25,
          ),
        ),
      ],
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
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _PolicyRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final iconBg = cs.secondary.withOpacity(isDark ? 0.22 : 0.14);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.92),
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.74),
                      fontWeight: FontWeight.w600,
                      height: 1.28,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;

  const _FooterNote({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? cs.secondary.withOpacity(0.10)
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
        children: [
          Icon(Icons.info_outline_rounded, color: cs.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Terakhir diperbarui: 26 Januari 2026',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: cs.onSurface.withOpacity(0.72),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
