import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../widgets/app_background.dart';

class RiwayatPage extends StatefulWidget {
  final AppUser user;

  /// ✅ kalau dipakai di BottomNav/IndexedStack (Shell), set true
  final bool embedded;

  const RiwayatPage({
    super.key,
    required this.user,
    this.embedded = false,
  });

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  Future<List<Map<String, dynamic>>>? _alpaFuture;

  @override
  void initState() {
    super.initState();
    _alpaFuture = _fetchAlpaHistory();
  }

  Future<void> _refreshAlpa() async {
    setState(() {
      _alpaFuture = _fetchAlpaHistory();
    });
    await _alpaFuture;
  }

  // =========================================================
  // ✅ Ambil ALPA secara "virtual"
  // - ambil sesi CLOSED untuk classId mahasiswa
  // - cek attendance/{uid} ada atau tidak
  // - kalau TIDAK ADA => ALPA
  //
  // FIX:
  // - scheduleId & sessionId ambil dari PATH reference biar pasti benar
  // =========================================================
  Future<List<Map<String, dynamic>>> _fetchAlpaHistory(
      {int limit = 200}) async {
    final classId = (widget.user.classId).toString().trim();
    final uid = widget.user.uid.toString().trim();

    if (classId.isEmpty || uid.isEmpty) return const [];

    final db = FirebaseFirestore.instance;

    try {
      final q = db
          .collectionGroup('sessions')
          .where('classId', isEqualTo: classId)
          .where('isOpen', isEqualTo: false)
          .orderBy('closedAt', descending: true)
          .limit(limit);

      final snap = await q.get();
      final out = <Map<String, dynamic>>[];

      for (final doc in snap.docs) {
        final s = doc.data();

        // ✅ ambil dari PATH, bukan dari field (biar gak ke-skip)
        final sessionId = doc.id.trim();
        final parentSchedule = doc.reference.parent.parent;
        final scheduleId = (parentSchedule?.id ?? '').trim();

        if (scheduleId.isEmpty || sessionId.isEmpty) continue;

        final attRef = db
            .collection('schedules')
            .doc(scheduleId)
            .collection('sessions')
            .doc(sessionId)
            .collection('attendance')
            .doc(uid);

        final attSnap = await attRef.get();
        if (attSnap.exists) continue; // ada presensi => bukan alpa

        final closedTs = s['closedAt'];
        final closedAt = closedTs is Timestamp ? closedTs : null;

        out.add({
          'status': 'alpa',
          'courseName': (s['courseName'] ?? '-').toString(),
          'courseCode': (s['courseCode'] ?? '').toString(),
          'className': (s['className'] ?? '').toString(),
          'lecturerName': (s['lecturerName'] ?? '').toString(),
          'scheduleId': scheduleId,
          'sessionId': sessionId,

          // untuk sorting/tampil
          'closedAt': closedAt,
          'eventAt': closedAt,
          'updatedAt': closedAt,
        });
      }

      out.sort((a, b) {
        DateTime da = DateTime.fromMillisecondsSinceEpoch(0);
        DateTime dbb = DateTime.fromMillisecondsSinceEpoch(0);

        final ta = a['updatedAt'] ?? a['eventAt'] ?? a['closedAt'];
        final tb = b['updatedAt'] ?? b['eventAt'] ?? b['closedAt'];

        if (ta is Timestamp) da = ta.toDate();
        if (tb is Timestamp) dbb = tb.toDate();

        return dbb.compareTo(da);
      });

      return out;
    } catch (_) {
      // kalau query/index bermasalah, jangan bikin halaman blank
      return const [];
    }
  }

  // =========================================================
  // Detail bottom sheet
  // =========================================================
  Future<void> _showHistoryDetail(
    BuildContext context,
    Map<String, dynamic> d,
  ) async {
    final cs = Theme.of(context).colorScheme;

    final statusRaw = (d['status'] ?? '').toString().trim();
    final status = statusRaw.isEmpty ? '-' : statusRaw.toUpperCase();

    final courseName = (d['courseName'] ?? '-').toString().trim();
    final courseCode = (d['courseCode'] ?? '').toString().trim();
    final className = (d['className'] ?? '').toString().trim();
    final lecturerName = (d['lecturerName'] ?? '').toString().trim();

    final reason = (d['reason'] ?? '').toString().trim();

    final ts = d['updatedAt'] ??
        d['scannedAt'] ??
        d['eventAt'] ??
        d['izinAt'] ??
        d['closedAt'];
    final dt = ts is Timestamp ? ts.toDate() : null;

    final style = _StatusStyle.fromStatus(context, statusRaw);

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: _GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: style.badgeBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Icon(style.icon, color: style.badgeFg),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              courseName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (courseCode.isNotEmpty) courseCode,
                                if (className.isNotEmpty) className,
                              ].join(' • ').trim().isEmpty
                                  ? '-'
                                  : [
                                      if (courseCode.isNotEmpty) courseCode,
                                      if (className.isNotEmpty) className,
                                    ].join(' • '),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface.withOpacity(0.70),
                              ),
                            ),
                            if (lecturerName.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Dosen: $lecturerName',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface.withOpacity(0.65),
                                ),
                              ),
                            ],
                            if (dt != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('dd/MM/yyyy HH:mm').format(dt),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: cs.onSurface.withOpacity(0.70),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _StatusChip(
                        text: status,
                        fg: style.chipFg,
                        bg: style.chipBg,
                      ),
                    ],
                  ),
                  if (status.toLowerCase() == 'izin') ...[
                    const SizedBox(height: 14),
                    Text(
                      'Alasan Izin',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.onSurface.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Text(
                        reason.isEmpty ? '-' : reason,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                          color: cs.onSurface.withOpacity(0.82),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: reason.isEmpty
                                ? null
                                : () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: reason),
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Alasan disalin.')),
                                    );
                                  },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.check),
                            label: const Text('Tutup'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.check),
                        label: const Text('Tutup'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================================================
  // UI
  // =========================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // ✅ FIX: jangan orderBy scannedAt (izin bisa gak punya scannedAt)
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .collection('attendance_history')
        .orderBy('updatedAt', descending: true);

    final content = SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 12, 14, widget.embedded ? 0 : 14),
        child: Column(
          children: [
            _GlassCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Icon(Icons.history, color: cs.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat Presensi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap kartu untuk melihat detail.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: cs.onSurface.withOpacity(0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _refreshAlpa,
                    icon: Icon(Icons.refresh, color: cs.onSurface),
                  ),
                  const SizedBox(width: 4),
                  const _Pill(text: 'UNIBA'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _GlassCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child:
                        Icon(Icons.info_outline, color: cs.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Riwayat menampilkan status: HADIR, TERLAMBAT, IZIN, dan ALPA.\n'
                      'ALPA akan muncul otomatis setelah sesi ditutup jika kamu tidak melakukan presensi.',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: cs.onSurface.withOpacity(0.82),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _alpaFuture,
                builder: (context, alpaSnap) {
                  final alpaList = alpaSnap.data ?? const [];

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: ref.snapshots(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: _EmptyCard(
                            icon: Icons.lock_outline,
                            title: 'Tidak bisa memuat riwayat',
                            subtitle:
                                'Cek login & Firestore Rules (permission).',
                          ),
                        );
                      }

                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data?.docs ?? const [];

                      final combined = <Map<String, dynamic>>[];
                      for (final d in docs) {
                        combined.add(d.data());
                      }
                      combined.addAll(alpaList);

                      if (combined.isEmpty) {
                        return Center(
                          child: _EmptyCard(
                            icon: Icons.schedule,
                            title: 'Belum ada riwayat presensi',
                            subtitle: 'Coba scan QR atau ajukan izin dulu ya.',
                          ),
                        );
                      }

                      combined.sort((a, b) {
                        DateTime da = DateTime.fromMillisecondsSinceEpoch(0);
                        DateTime dbb = DateTime.fromMillisecondsSinceEpoch(0);

                        final ta = a['updatedAt'] ??
                            a['scannedAt'] ??
                            a['eventAt'] ??
                            a['izinAt'] ??
                            a['closedAt'];
                        final tb = b['updatedAt'] ??
                            b['scannedAt'] ??
                            b['eventAt'] ??
                            b['izinAt'] ??
                            b['closedAt'];

                        if (ta is Timestamp) da = ta.toDate();
                        if (tb is Timestamp) dbb = tb.toDate();

                        return dbb.compareTo(da);
                      });

                      return RefreshIndicator(
                        onRefresh: _refreshAlpa,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding:
                              EdgeInsets.only(bottom: widget.embedded ? 90 : 8),
                          itemCount: combined.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final d = combined[i];

                            final statusRaw = (d['status'] ?? '').toString();
                            final course = (d['courseName'] ?? '-').toString();

                            final ts = d['updatedAt'] ??
                                d['scannedAt'] ??
                                d['eventAt'] ??
                                d['izinAt'] ??
                                d['closedAt'];
                            final dt = ts is Timestamp ? ts.toDate() : null;

                            final style =
                                _StatusStyle.fromStatus(context, statusRaw);

                            return InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => _showHistoryDetail(context, d),
                              child: _GlassCard(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: style.badgeBg,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: cs.outlineVariant),
                                      ),
                                      child: Icon(style.icon,
                                          color: style.badgeFg),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            course,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 14.5,
                                              color: cs.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            dt == null
                                                ? '-'
                                                : DateFormat('dd/MM/yyyy HH:mm')
                                                    .format(dt),
                                            style: TextStyle(
                                              color: cs.onSurface
                                                  .withOpacity(0.65),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    _StatusChip(
                                      text: statusRaw,
                                      fg: style.chipFg,
                                      bg: style.chipBg,
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(Icons.chevron_right,
                                        color: cs.onSurface.withOpacity(0.55)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.embedded) return content;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'Riwayat Presensi',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        body: content,
      ),
    );
  }
}

/// =========================
/// UI Helpers
/// =========================

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surface.withOpacity(0.78),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return _GlassCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Icon(icon, color: cs.primary),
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
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.65),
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

class _Pill extends StatelessWidget {
  final String text;
  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: cs.secondary.withOpacity(0.25),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;

  const _StatusChip({
    required this.text,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = text.trim().isEmpty ? '-' : text.toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        t,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 12,
          color: fg,
        ),
      ),
    );
  }
}

class _StatusStyle {
  final IconData icon;
  final Color badgeBg;
  final Color badgeFg;
  final Color chipBg;
  final Color chipFg;

  _StatusStyle({
    required this.icon,
    required this.badgeBg,
    required this.badgeFg,
    required this.chipBg,
    required this.chipFg,
  });

  factory _StatusStyle.fromStatus(BuildContext context, String status) {
    final cs = Theme.of(context).colorScheme;
    final st = status.trim().toLowerCase();

    if (st == 'hadir') {
      return _StatusStyle(
        icon: Icons.verified_rounded,
        badgeBg: cs.primary.withOpacity(0.14),
        badgeFg: cs.primary,
        chipBg: cs.primary.withOpacity(0.12),
        chipFg: cs.primary,
      );
    }

    if (st == 'izin') {
      return _StatusStyle(
        icon: Icons.assignment_turned_in_rounded,
        badgeBg: cs.secondary.withOpacity(0.18),
        badgeFg: cs.onSurface,
        chipBg: cs.secondary.withOpacity(0.18),
        chipFg: cs.onSurface.withOpacity(0.90),
      );
    }

    if (st == 'terlambat') {
      return _StatusStyle(
        icon: Icons.schedule_rounded,
        badgeBg: cs.tertiary.withOpacity(0.14),
        badgeFg: cs.tertiary,
        chipBg: cs.tertiary.withOpacity(0.12),
        chipFg: cs.tertiary,
      );
    }

    if (st == 'alpa' || st == 'alpha') {
      return _StatusStyle(
        icon: Icons.person_off_rounded,
        badgeBg: cs.error.withOpacity(0.12),
        badgeFg: cs.error,
        chipBg: cs.error.withOpacity(0.10),
        chipFg: cs.error,
      );
    }

    return _StatusStyle(
      icon: Icons.cancel_rounded,
      badgeBg: cs.surfaceContainerHighest.withOpacity(0.8),
      badgeFg: cs.onSurface,
      chipBg: cs.surfaceContainerHighest.withOpacity(0.65),
      chipFg: cs.onSurface.withOpacity(0.90),
    );
  }
}
