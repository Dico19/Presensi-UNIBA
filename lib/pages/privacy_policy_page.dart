// lib/pages/privacy_policy_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../widgets/app_background.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Kebijakan Privasi'),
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
                    title: 'Ringkasan',
                    cs: cs,
                    subtitle:
                        'Dokumen ini menjelaskan cara aplikasi Presensi UNIBA mengumpulkan, menggunakan, dan melindungi data.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.verified_user_rounded,
                        title: 'Fokus utama',
                        body:
                            'Kami hanya mengumpulkan data yang diperlukan untuk presensi, autentikasi akun, dan pengelolaan izin.',
                      ),
                      _PolicyRow(
                        icon: Icons.lock_rounded,
                        title: 'Keamanan',
                        body:
                            'Data disimpan secara aman dan akses dibatasi sesuai peran (mahasiswa/dosen/admin).',
                      ),
                      _PolicyRow(
                        icon: Icons.manage_accounts_rounded,
                        title: 'Kontrol pengguna',
                        body:
                            'Kamu dapat meminta akses, koreksi, atau penghapusan data sesuai kebijakan kampus.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Data yang Kami Kumpulkan',
                    cs: cs,
                    subtitle: 'Jenis data tergantung fitur yang kamu gunakan.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.person_rounded,
                        title: 'Data akun',
                        body:
                            'Nama, email, UID pengguna, dan informasi peran (mahasiswa/dosen/admin).',
                      ),
                      _PolicyRow(
                        icon: Icons.qr_code_2_rounded,
                        title: 'Data presensi',
                        body:
                            'Status presensi (hadir/terlambat/izin), waktu presensi, serta keterkaitan dengan kelas & sesi.',
                      ),
                      _PolicyRow(
                        icon: Icons.devices_rounded,
                        title: 'Data perangkat (minimal)',
                        body:
                            'Informasi teknis dasar untuk stabilitas aplikasi (misalnya log error). Kami tidak mengambil data pribadi di luar kebutuhan aplikasi.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Cara Kami Menggunakan Data',
                    cs: cs,
                    subtitle: 'Untuk menjalankan fitur inti aplikasi.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.check_circle_rounded,
                        title: 'Autentikasi & akses',
                        body:
                            'Memverifikasi identitas pengguna dan menampilkan menu sesuai peran.',
                      ),
                      _PolicyRow(
                        icon: Icons.event_rounded,
                        title: 'Presensi & rekap',
                        body:
                            'Mencatat presensi, membuat rekap sesi, dan menampilkan riwayat presensi.',
                      ),
                      _PolicyRow(
                        icon: Icons.rule_rounded,
                        title: 'Kepatuhan & audit',
                        body:
                            'Mendukung kebutuhan administrasi kampus (misalnya validasi izin dan laporan).',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Berbagi Data',
                    cs: cs,
                    subtitle:
                        'Kami tidak menjual data. Data hanya dibagikan jika diperlukan.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.school_rounded,
                        title: 'Pihak kampus/administrator',
                        body:
                            'Akses terbatas untuk keperluan presensi, verifikasi izin, dan administrasi akademik.',
                      ),
                      _PolicyRow(
                        icon: Icons.cloud_rounded,
                        title: 'Penyedia layanan (Firebase)',
                        body:
                            'Data dapat diproses dan disimpan menggunakan layanan Google Firebase (Auth/Firestore/Storage) untuk menjalankan fitur aplikasi.',
                      ),
                      _PolicyRow(
                        icon: Icons.gavel_rounded,
                        title: 'Kewajiban hukum',
                        body:
                            'Jika diwajibkan oleh hukum/peraturan, data dapat diungkapkan sesuai ketentuan yang berlaku.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Keamanan & Penyimpanan',
                    cs: cs,
                    subtitle: 'Kami menerapkan praktik keamanan yang wajar.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.security_rounded,
                        title: 'Kontrol akses',
                        body:
                            'Pembatasan akses berdasarkan role. Data sensitif tidak ditampilkan ke pengguna yang tidak berwenang.',
                      ),
                      _PolicyRow(
                        icon: Icons.timer_rounded,
                        title: 'Retensi data',
                        body:
                            'Data disimpan selama diperlukan untuk tujuan akademik/administratif, lalu dapat dihapus sesuai kebijakan kampus.',
                      ),
                      _PolicyRow(
                        icon: Icons.shield_rounded,
                        title: 'Perlindungan',
                        body:
                            'Kami berupaya mencegah akses tidak sah, perubahan, pengungkapan, atau penghancuran data.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Perizinan Perangkat',
                    cs: cs,
                    subtitle: 'Akses perangkat hanya untuk fitur terkait.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.camera_alt_rounded,
                        title: 'Kamera',
                        body:
                            'Digunakan untuk scan QR presensi. Tidak merekam video/foto untuk tujuan lain tanpa persetujuan.',
                      ),
                      _PolicyRow(
                        icon: Icons.notifications_rounded,
                        title: 'Notifikasi (opsional)',
                        body:
                            'Digunakan untuk pengingat jadwal/presensi jika kamu mengaktifkannya.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Hak Pengguna',
                    cs: cs,
                    subtitle:
                        'Kamu dapat mengajukan permintaan terkait data pribadi.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.visibility_rounded,
                        title: 'Akses',
                        body:
                            'Meminta ringkasan data yang tersimpan terkait akun kamu.',
                      ),
                      _PolicyRow(
                        icon: Icons.edit_rounded,
                        title: 'Koreksi',
                        body:
                            'Meminta perbaikan data jika terdapat ketidaksesuaian.',
                      ),
                      _PolicyRow(
                        icon: Icons.delete_forever_rounded,
                        title: 'Penghapusan',
                        body:
                            'Meminta penghapusan data sesuai kebijakan kampus dan ketentuan yang berlaku.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Perubahan Kebijakan',
                    cs: cs,
                    subtitle:
                        'Kami dapat memperbarui kebijakan ini dari waktu ke waktu.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.update_rounded,
                        title: 'Pembaruan',
                        body:
                            'Jika ada perubahan material, kami akan menampilkan pemberitahuan di aplikasi atau pada halaman ini.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Kontak',
                    cs: cs,
                    subtitle: 'Hubungi pihak kampus/admin aplikasi.',
                  ),
                  const SizedBox(height: 10),
                  _GroupCard(
                    cs: cs,
                    isDark: isDark,
                    children: const [
                      _PolicyRow(
                        icon: Icons.support_agent_rounded,
                        title: 'Dukungan',
                        body:
                            'Silakan hubungi admin kampus/kelas untuk pertanyaan, koreksi presensi, atau permintaan data.',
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

/* =========================
   UI (STYLE SAMA SETTINGS)
   ========================= */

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
                child: Icon(Icons.privacy_tip_rounded, color: cs.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kebijakan Privasi',
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.92),
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Berlaku untuk penggunaan aplikasi Presensi UNIBA.',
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
              'Terakhir diperbarui: 26 Januari 2026\n'
              'Dengan menggunakan aplikasi ini, kamu dianggap telah membaca dan memahami kebijakan privasi ini.',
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
