import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import 'scan_qr_page.dart';
import 'riwayat_page.dart';

class MahasiswaDashboard extends StatefulWidget {
  final AppUser user;
  const MahasiswaDashboard({super.key, required this.user});

  @override
  State<MahasiswaDashboard> createState() => _MahasiswaDashboardState();
}

class _MahasiswaDashboardState extends State<MahasiswaDashboard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _fade = CurvedAnimation(
      parent: _ac,
      curve: Curves.easeOutCubic,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _ac,
        curve: Curves.easeOutCubic,
      ),
    );

    _ac.forward();
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  String _safe(String? v, {String fallback = '-'}) {
    final s = (v ?? '').trim();
    return s.isEmpty ? fallback : s;
  }

  _GreetingMeta _greetingMeta() {
    final h = DateTime.now().hour;
    if (h < 11) {
      return const _GreetingMeta(
        text: 'Selamat pagi',
        icon: Icons.wb_sunny_rounded,
      );
    }
    if (h < 15) {
      return const _GreetingMeta(
        text: 'Selamat siang',
        icon: Icons.wb_sunny_outlined,
      );
    }
    if (h < 19) {
      return const _GreetingMeta(
        text: 'Selamat sore',
        icon: Icons.wb_twilight_rounded,
      );
    }
    return const _GreetingMeta(
      text: 'Selamat malam',
      icon: Icons.nights_stay_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final gm = _greetingMeta();

    return SafeArea(
      bottom: false,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ===== HERO (topi sejajar dengan greeting) =====
                _HeroCard(
                  cs: cs,
                  isDark: isDark,
                  greeting: gm.text,
                  greetingIcon: gm.icon,
                  name: _safe(widget.user.name, fallback: 'Mahasiswa'),
                  nim: _safe(widget.user.nim, fallback: ''),
                ),

                const SizedBox(height: 14),

                // ===== STATUS STRIP =====
                _StatusStrip(
                  cs: cs,
                  isDark: isDark,
                  leftTitle: 'Status',
                  leftValue: 'Siap Presensi',
                  rightTitle: 'Akun',
                  rightValue: 'Mahasiswa',
                ),

                const SizedBox(height: 14),

                // ===== HEADER CARD: AKSI CEPAT =====
                _HeaderCard(
                  cs: cs,
                  isDark: isDark,
                  child: _SectionHeader(
                    cs: cs,
                    isDark: isDark,
                    title: 'Aksi Cepat',
                    subtitle: 'Akses cepat fitur utama presensi',
                    trailing: _PillMini(
                      cs: cs,
                      isDark: isDark,
                      icon: Icons.bolt_rounded,
                      text: 'Cepat',
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _QuickActionCard(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.qr_code_scanner_rounded,
                        title: 'Scan QR',
                        subtitle: 'Presensi cepat',
                        accent: cs.secondary,
                        badge: 'Utama',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ScanQrPage(user: widget.user),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionCard(
                        cs: cs,
                        isDark: isDark,
                        icon: Icons.history_rounded,
                        title: 'Riwayat',
                        subtitle: 'Cek presensi',
                        accent: cs.primary,
                        badge: 'Cek',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RiwayatPage(user: widget.user),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // ===== CTA =====
                _ReadableCard(
                  cs: cs,
                  isDark: isDark,
                  tint: cs.primary,
                  solidOnWarmBackground: true,
                  header: _CardHeader(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.flash_on_rounded,
                    title: 'Aksi Cepat Presensi',
                    subtitle: 'Langsung mulai presensi sekarang',
                    accent: cs.primary,
                  ),
                  child: _CtaStripContent(
                    cs: cs,
                    isDark: isDark,
                    title: 'Siap presensi sekarang?',
                    subtitle: 'Buka Scan untuk melakukan presensi.',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScanQrPage(user: widget.user),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // ===== TIPS =====
                _ReadableCard(
                  cs: cs,
                  isDark: isDark,
                  tint: cs.secondary,
                  solidOnWarmBackground: true,
                  header: _CardHeader(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.lightbulb_outline_rounded,
                    title: 'Tips Presensi',
                    subtitle: 'Agar presensi tercatat dengan benar',
                    accent: cs.secondary,
                  ),
                  child: _TipsList(
                    cs: cs,
                    isDark: isDark,
                    accent: cs.secondary,
                    bullets: const [
                      'Pastikan dosen sudah membuka sesi presensi.',
                      'Scan QR sebelum sesi berakhir agar tercatat.',
                      'Gunakan kamera dengan fokus yang jelas (hindari blur).',
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ===== HEADER CARD: PANDUAN =====
                _HeaderCard(
                  cs: cs,
                  isDark: isDark,
                  child: _SectionHeader(
                    cs: cs,
                    isDark: isDark,
                    title: 'Panduan Singkat',
                    subtitle: 'Langkah cepat melakukan presensi',
                    trailing: _PillMini(
                      cs: cs,
                      isDark: isDark,
                      icon: Icons.school_rounded,
                      text: 'UNIBA',
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                _ReadableCard(
                  cs: cs,
                  isDark: isDark,
                  tint: cs.surfaceContainerHighest,
                  solidOnWarmBackground: true,
                  header: _CardHeader(
                    cs: cs,
                    isDark: isDark,
                    icon: Icons.map_outlined,
                    title: 'Langkah Presensi',
                    subtitle: 'Ikuti urutan berikut',
                    accent: cs.primary,
                  ),
                  child: Column(
                    children: const [
                      _MiniStep(
                        number: '1',
                        title: 'Buka menu Scan',
                        subtitle:
                            'Masuk tab Scan atau tombol Scan QR di beranda.',
                      ),
                      SizedBox(height: 12),
                      _MiniStep(
                        number: '2',
                        title: 'Arahkan kamera ke QR',
                        subtitle: 'Pastikan QR terlihat jelas & tidak blur.',
                      ),
                      SizedBox(height: 12),
                      _MiniStep(
                        number: '3',
                        title: 'Cek hasil presensi',
                        subtitle:
                            'Buka Riwayat untuk memastikan presensi tercatat.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Center(
                  child: Text(
                    '© 2026 Universitas Bina Bangsa',
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.62),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* =========================
   GREETING META
   ========================= */
class _GreetingMeta {
  final String text;
  final IconData icon;
  const _GreetingMeta({required this.text, required this.icon});
}

/* =========================
   HEADER CARD (Aksi Cepat & Panduan Singkat)
   ========================= */
class _HeaderCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final Widget child;

  const _HeaderCard({
    required this.cs,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final border = _glassBorder(cs, isDark);
    final bg = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.92);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

/* =========================
   HERO CARD (topi sejajar greeting)
   ========================= */
class _HeroCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String greeting;
  final IconData greetingIcon;
  final String name;
  final String nim;

  const _HeroCard({
    required this.cs,
    required this.isDark,
    required this.greeting,
    required this.greetingIcon,
    required this.name,
    required this.nim,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      cs: cs,
      isDark: isDark,
      strong: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      cs.primary.withOpacity(isDark ? 0.26 : 0.16),
                      cs.secondary.withOpacity(isDark ? 0.20 : 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -42,
              right: -42,
              child: _CircleDeco(
                size: 140,
                color: Colors.white.withOpacity(isDark ? 0.07 : 0.20),
              ),
            ),
            Positioned(
              bottom: -58,
              left: -58,
              child: _CircleDeco(
                size: 170,
                color: Colors.white.withOpacity(isDark ? 0.06 : 0.16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ===== ROW: Topi + greeting chip (sejajar) =====
                  Center(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: cs.primary.withOpacity(isDark ? 0.20 : 0.12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _glassBorder(cs, isDark)),
                          ),
                          child: Icon(Icons.school_rounded, color: cs.primary),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest
                                .withOpacity(isDark ? 0.22 : 0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _glassBorder(cs, isDark)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                greetingIcon,
                                size: 18,
                                color: cs.onSurface.withOpacity(0.85),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                greeting,
                                style: TextStyle(
                                  color: cs.onSurface.withOpacity(0.78),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ===== Nama (center, tidak kepotong) =====
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    maxLines: 2,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: cs.onSurface.withOpacity(0.96),
                      letterSpacing: 0.1,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ===== Chips =====
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Pill(
                          cs: cs,
                          isDark: isDark,
                          icon: Icons.verified_user_outlined,
                          text: 'Mahasiswa',
                          tone: _PillTone.primary,
                        ),
                        if (nim.trim().isNotEmpty)
                          _Pill(
                            cs: cs,
                            isDark: isDark,
                            icon: Icons.badge_outlined,
                            text: 'NIM $nim',
                            tone: _PillTone.soft,
                          ),
                        _Pill(
                          cs: cs,
                          isDark: isDark,
                          icon: Icons.privacy_tip_outlined,
                          text: 'Aman',
                          tone: _PillTone.soft,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'Kelola presensi dengan cepat dan aman.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.76),
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleDeco extends StatelessWidget {
  final double size;
  final Color color;
  const _CircleDeco({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size / 2),
      ),
    );
  }
}

/* =========================
   STATUS STRIP
   ========================= */
class _StatusStrip extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String leftTitle;
  final String leftValue;
  final String rightTitle;
  final String rightValue;

  const _StatusStrip({
    required this.cs,
    required this.isDark,
    required this.leftTitle,
    required this.leftValue,
    required this.rightTitle,
    required this.rightValue,
  });

  @override
  Widget build(BuildContext context) {
    final bg = _glassSurface(cs, isDark, strong: false);
    final border = _glassBorder(cs, isDark);

    Widget item(String title, String value, IconData icon, Color accent) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accent.withOpacity(isDark ? 0.10 : 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(isDark ? 0.20 : 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.70),
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.92),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          item(leftTitle, leftValue, Icons.check_circle_rounded, cs.secondary),
          const SizedBox(width: 10),
          item(rightTitle, rightValue, Icons.person_rounded, cs.primary),
        ],
      ),
    );
  }
}

/* =========================
   SECTION HEADER
   ========================= */
class _SectionHeader extends StatelessWidget {
  final ColorScheme cs;
  final String title;
  final String subtitle;
  final bool isDark;
  final Widget? trailing;

  const _SectionHeader({
    required this.cs,
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 28,
          decoration: BoxDecoration(
            color: cs.primary.withOpacity(isDark ? 0.55 : 0.65),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: cs.onSurface.withOpacity(0.92),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: cs.onSurface.withOpacity(0.70),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.4,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

/* =========================
   READABLE CARD
   ========================= */
class _ReadableCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final Widget child;
  final Widget? header;
  final Color tint;
  final bool solidOnWarmBackground;

  const _ReadableCard({
    required this.cs,
    required this.isDark,
    required this.child,
    required this.tint,
    this.header,
    this.solidOnWarmBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final border = _glassBorder(cs, isDark);

    final baseOpacityLight = solidOnWarmBackground ? 0.96 : 0.92;
    final baseOpacityDark = solidOnWarmBackground ? 0.14 : 0.10;

    final base = isDark
        ? Colors.white.withOpacity(baseOpacityDark)
        : Colors.white.withOpacity(baseOpacityLight);

    final tintOpacity = isDark ? 0.14 : 0.10;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.26 : 0.12),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(child: Container(color: base)),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tint.withOpacity(tintOpacity),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(isDark ? 0.06 : 0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (header != null) ...[
                    header!,
                    const SizedBox(height: 12),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: cs.onSurface.withOpacity(isDark ? 0.10 : 0.08),
                    ),
                    const SizedBox(height: 12),
                  ],
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  const _CardHeader({
    required this.cs,
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final chipBg = accent.withOpacity(isDark ? 0.18 : 0.12);
    final chipBorder = accent.withOpacity(isDark ? 0.30 : 0.22);

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: chipBorder),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                chipBg,
                accent.withOpacity(isDark ? 0.10 : 0.08),
              ],
            ),
          ),
          child: Icon(icon, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface.withOpacity(0.92),
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface.withOpacity(0.72),
                  fontSize: 12.2,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 10,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accent.withOpacity(isDark ? 0.55 : 0.55),
                accent.withOpacity(isDark ? 0.15 : 0.20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TipsList extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final Color accent;
  final List<String> bullets;

  const _TipsList({
    required this.cs,
    required this.isDark,
    required this.accent,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: bullets
          .map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded, size: 18, color: accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface.withOpacity(0.84),
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

/* =========================
   CTA STRIP
   ========================= */
class _CtaStripContent extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CtaStripContent({
    required this.cs,
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = _glassBorder(cs, isDark);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
          color: Colors.transparent,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(isDark ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Icon(Icons.qr_code_scanner_rounded, color: cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface.withOpacity(0.95),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface.withOpacity(0.76),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: cs.onSurface.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }
}

/* =========================
   QUICK ACTION
   ========================= */
class _QuickActionCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final String badge;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.cs,
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = _glassBorder(cs, isDark);
    final bg = _glassSurface(cs, isDark, strong: false);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.22 : 0.10),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(isDark ? 0.24 : 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Icon(icon, color: accent),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(isDark ? 0.18 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: cs.onSurface.withOpacity(0.95),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.74),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Buka',
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.62),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right,
                    size: 18, color: cs.onSurface.withOpacity(0.55)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

/* =========================
   MINI STEPS
   ========================= */
class _MiniStep extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;

  const _MiniStep({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg = cs.secondary.withOpacity(isDark ? 0.24 : 0.18);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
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
                  color: cs.onSurface.withOpacity(0.92),
                  fontWeight: FontWeight.w900,
                  fontSize: 14.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: cs.onSurface.withOpacity(0.80),
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================
   GLASS HELPERS
   ========================= */
class _GlassCard extends StatelessWidget {
  final Widget child;
  final ColorScheme cs;
  final bool isDark;
  final bool strong;
  final EdgeInsets padding;

  const _GlassCard({
    required this.child,
    required this.cs,
    required this.isDark,
    required this.strong,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final bg = _glassSurface(cs, isDark, strong: strong);
    final border = _glassBorder(cs, isDark);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.10),
            blurRadius: strong ? 22 : 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

Color _glassSurface(ColorScheme cs, bool isDark, {required bool strong}) {
  if (isDark) return Colors.white.withOpacity(strong ? 0.10 : 0.08);
  return cs.surface.withOpacity(strong ? 0.95 : 0.88);
}

Color _glassBorder(ColorScheme cs, bool isDark) {
  if (isDark) return Colors.white.withOpacity(0.12);
  return cs.outlineVariant.withOpacity(0.95);
}

/* =========================
   PILL MINI
   ========================= */
class _PillMini extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final IconData icon;
  final String text;

  const _PillMini({
    required this.cs,
    required this.isDark,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: cs.surfaceContainerHighest.withOpacity(isDark ? 0.22 : 0.62),
        border: Border.all(color: _glassBorder(cs, isDark)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurface.withOpacity(0.85)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/* =========================
   PILL CHIP
   ========================= */
enum _PillTone { soft, primary }

class _Pill extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final IconData icon;
  final String text;
  final _PillTone tone;

  const _Pill({
    required this.cs,
    required this.isDark,
    required this.icon,
    required this.text,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final bg = (tone == _PillTone.primary)
        ? cs.primary.withOpacity(isDark ? 0.22 : 0.16)
        : cs.surfaceContainerHighest.withOpacity(isDark ? 0.20 : 0.60);

    final fg = (tone == _PillTone.primary) ? cs.primary : cs.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: _glassBorder(cs, isDark)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: fg.withOpacity(0.95),
            ),
          ),
        ],
      ),
    );
  }
}
