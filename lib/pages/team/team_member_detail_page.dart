// lib/pages/team/team_member_detail_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';
import 'team_page.dart';

class TeamMemberDetailPage extends StatelessWidget {
  final TeamMember member;
  const TeamMemberDetailPage({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Profil Anggota'),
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
                  _Card(
                    cs: cs,
                    isDark: isDark,
                    child: Row(
                      children: [
                        _Avatar(
                            photo: member.photoAsset,
                            cs: cs,
                            isDark: isDark,
                            size: 64),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.name,
                                style: TextStyle(
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'NIM ${member.nim}',
                                style: TextStyle(
                                  color: cs.onSurface.withOpacity(0.75),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: cs.secondary
                                      .withOpacity(isDark ? 0.14 : 0.10),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: cs.onSurface
                                        .withOpacity(isDark ? 0.12 : 0.08),
                                  ),
                                ),
                                child: Text(
                                  member.role,
                                  style: TextStyle(
                                    color: cs.secondary,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Card(
                    cs: cs,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tugas & Kontribusi',
                          style: TextStyle(
                            color: cs.onSurface.withOpacity(0.9),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          member.bio,
                          style: TextStyle(
                            color: cs.onSurface.withOpacity(0.75),
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ],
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

class _Avatar extends StatelessWidget {
  final String photo;
  final ColorScheme cs;
  final bool isDark;
  final double size;

  const _Avatar({
    required this.photo,
    required this.cs,
    required this.isDark,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final border = isDark
        ? Colors.white.withOpacity(0.14)
        : Colors.white.withOpacity(0.70);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        color: cs.secondary.withOpacity(isDark ? 0.18 : 0.10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          photo,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, color: cs.secondary, size: size * 0.5),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final ColorScheme cs;
  final bool isDark;

  const _Card({required this.child, required this.cs, required this.isDark});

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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: child,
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
