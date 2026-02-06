// lib/pages/team/team_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../widgets/app_background.dart';
import 'team_member_detail_page.dart';

class TeamPage extends StatelessWidget {
  const TeamPage({super.key});

  static final List<TeamMember> members = [
    TeamMember(
      name: 'Kartika Cahyani',
      nim: '14022300049',
      role: 'Project Manager',
      photoAsset: 'assets/team/kartikaa.png',
      bio:
          'Mengatur timeline, membagi tugas, dan memastikan deliverable selesai tepat waktu.',
    ),
    TeamMember(
      name: 'Nabil Zulpi A',
      nim: '14022300043',
      role: 'UI/UX Designer',
      photoAsset: 'assets/team/kubil.png',
      bio:
          'Merancang tampilan aplikasi, layout, dan menjaga konsistensi desain/tema.',
    ),
    TeamMember(
      name: 'Mochammad Ridho Azzikri',
      nim: '14022300083',
      role: 'Mobile Developer',
      photoAsset: 'assets/team/ridok.png',
      bio:
          'Mengembangkan fitur Flutter, integrasi halaman, dan menjaga kualitas kode.',
    ),
    TeamMember(
      name: 'Ahmad Naim Bashiroh',
      nim: '14022300034',
      role: 'Firebase & Backend',
      photoAsset: 'assets/team/dico.png',
      bio:
          'Mengelola autentikasi, Firestore/Storage, struktur data, dan keamanan akses.',
    ),
    TeamMember(
      name: 'Indra Saputra Dewa United',
      nim: '14022300059',
      role: 'QA & Release / Deployment',
      photoAsset: 'assets/team/indraa.png',
      bio:
          'Mengelola pengujian lintas perangkat, memastikan fitur berjalan stabil, melakukan regression testing setiap update, serta menyiapkan build rilis (APK/AAB) dan catatan versi.',
    ),
    TeamMember(
      name: 'Hani Nuraeni',
      nim: '14022300040',
      role: 'Tester',
      photoAsset: 'assets/team/hani.jpeg',
      bio:
          'Melakukan pengujian fitur end-to-end, memastikan alur presensi & jadwal berjalan benar, mencatat bug/repro step dengan jelas, serta membantu validasi sebelum rilis.',
    ),
    TeamMember(
      name: 'Putri Leonita',
      nim: '14022300037',
      role: 'Documentation',
      photoAsset: 'assets/team/putri.jpeg',
      bio: 'Menulis dokumentasi penggunaan, dan memastikan stabilitas.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Tim Proyek'),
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
                    title: 'Presensi UNIBA • Tim Pengembang',
                    subtitle:
                        'Daftar anggota kelompok dan perannya dalam project.',
                  ),
                  const SizedBox(height: 14),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: members
                        .map(
                          (m) => _MemberRow(
                            cs: cs,
                            isDark: isDark,
                            member: m,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TeamMemberDetailPage(member: m),
                                ),
                              );
                            },
                          ),
                        )
                        .toList(),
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
   MODEL
   ========================= */
class TeamMember {
  final String name;
  final String nim;
  final String role;
  final String photoAsset;
  final String bio;

  const TeamMember({
    required this.name,
    required this.nim,
    required this.role,
    required this.photoAsset,
    required this.bio,
  });
}

/* =========================
   UI (KONSISTEN GLASS)
   ========================= */

class _Header extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String title;
  final String subtitle;

  const _Header({
    required this.cs,
    required this.isDark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg = cs.primary.withOpacity(isDark ? 0.22 : 0.12);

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
            child: Icon(Icons.groups_rounded, color: cs.primary),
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

class _MemberRow extends StatelessWidget {
  final TeamMember member;
  final VoidCallback onTap;
  final ColorScheme cs;
  final bool isDark;

  const _MemberRow({
    required this.member,
    required this.onTap,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fg = cs.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              _Avatar(photo: member.photoAsset, cs: cs, isDark: isDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'NIM ${member.nim} • ${member.role}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg.withOpacity(0.75),
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, color: fg.withOpacity(0.55)),
            ],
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

  const _Avatar({required this.photo, required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final border = isDark
        ? Colors.white.withOpacity(0.14)
        : Colors.white.withOpacity(0.70);

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        color: cs.secondary.withOpacity(isDark ? 0.18 : 0.10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          photo,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(Icons.person, color: cs.secondary),
        ),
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
