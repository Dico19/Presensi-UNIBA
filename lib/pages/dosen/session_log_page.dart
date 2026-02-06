import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../models/session.dart';
import 'dosen_session_recap_detail_page.dart';

class SessionLogPage extends StatefulWidget {
  final AppUser user;
  final bool embedded;

  const SessionLogPage({
    super.key,
    required this.user,
    this.embedded = true,
  });

  @override
  State<SessionLogPage> createState() => _SessionLogPageState();
}

class _SessionLogPageState extends State<SessionLogPage> {
  String _q = '';

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamSessions() {
    return FirebaseFirestore.instance
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: widget.user.uid)
        .orderBy('openedAt', descending: true)
        .snapshots();
  }

  bool _matchQuery(Map<String, dynamic> d) {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return true;

    final courseName = (d['courseName'] ?? '').toString().toLowerCase();
    final courseCode = (d['courseCode'] ?? '').toString().toLowerCase();
    final className = (d['className'] ?? '').toString().toLowerCase();
    final classId = (d['classId'] ?? '').toString().toLowerCase();
    final status = (d['status'] ?? '').toString().toLowerCase();

    final hay = '$courseName $courseCode $className $classId $status';
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomPad = widget.embedded ? 90.0 : 14.0;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 14, 14, bottomPad),
        child: Column(
          children: [
            _Glass(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: cs.primary.withOpacity(0.12),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Icon(Icons.history_rounded, color: cs.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Riwayat Sesi',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Log sesi yang pernah kamu buka.',
                              style: TextStyle(
                                color: cs.onSurface.withOpacity(0.65),
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _Pill(text: 'UNIBA'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: 'Cari sesi (matkul / kode / kelas)...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.transparent,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: cs.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: cs.outlineVariant),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _streamSessions(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const _EmptyState(
                      icon: Icons.lock_outline,
                      title: 'Tidak bisa memuat data.',
                      subtitle:
                          'Akses Firestore ditolak (permission).\nPastikan query sudah filter lecturerId.',
                    );
                  }

                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final all = snap.data?.docs ?? const [];
                  final docs = all.where((d) => _matchQuery(d.data())).toList();

                  if (docs.isEmpty) {
                    return const _EmptyState(
                      icon: Icons.history,
                      title: 'Belum ada riwayat sesi.',
                      subtitle:
                          'Saat kamu membuka sesi presensi, riwayatnya akan muncul di sini.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 6),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      final d = doc.data();

                      final courseName =
                          (d['courseName'] ?? 'Mata kuliah').toString();
                      final courseCode = (d['courseCode'] ?? '').toString();
                      final className = (d['className'] ?? '').toString();
                      final classId = (d['classId'] ?? '').toString();

                      final isOpen = (d['isOpen'] == true) ||
                          (d['status']?.toString().toLowerCase() == 'open');

                      final openedAt = _asDate(d['openedAt']);
                      final closedAt = _asDate(d['closedAt']);

                      final int cHadir = _asInt(d['countHadir']) ?? 0;
                      final int cTelat = _asInt(d['countTerlambat']) ?? 0;
                      final int cIzin = _asInt(d['countIzin']) ?? 0;

                      // ✅ LOGIC ALPA:
                      // - kalau field countAlpa belum ada (session lama), fallback hitung dari countMember - (hadir+telat+izin)
                      // - jika countMember juga tidak ada, fallback 0
                      final int cAlpaStored = _asInt(d['countAlpa']) ?? 0;
                      final int? countMember = _asInt(d['countMember']);
                      final int cAlpa = (countMember != null)
                          ? (countMember - (cHadir + cTelat + cIzin))
                              .clamp(0, 999999)
                          : cAlpaStored;

                      return InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          final session = Session.fromDoc(doc);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DosenSessionRecapDetailPage(
                                session: session,
                              ),
                            ),
                          );
                        },
                        child: _Glass(
                          radius: 18,
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      color: isOpen
                                          ? cs.primary.withOpacity(0.12)
                                          : cs.surfaceContainerHighest
                                              .withOpacity(0.55),
                                      border:
                                          Border.all(color: cs.outlineVariant),
                                    ),
                                    child: Icon(
                                      isOpen
                                          ? Icons.play_circle_fill
                                          : Icons.lock_outline,
                                      color: isOpen ? cs.primary : cs.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          courseName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: cs.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          [
                                            if (courseCode.isNotEmpty)
                                              courseCode,
                                            if (className.isNotEmpty)
                                              className
                                            else if (classId.isNotEmpty)
                                              'Kelas $classId',
                                          ].join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color:
                                                cs.onSurface.withOpacity(0.65),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _StatusChip(
                                    text: isOpen ? 'OPEN' : 'CLOSED',
                                    good: isOpen,
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _buildTimeLabel(openedAt, closedAt, isOpen),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface.withOpacity(0.65),
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _MiniCount(label: 'Hadir', value: cHadir),
                                  _MiniCount(label: 'Terlambat', value: cTelat),
                                  _MiniCount(label: 'Izin', value: cIzin),
                                  _MiniCount(label: 'Alpa', value: cAlpa),
                                ],
                              ),
                            ],
                          ),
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
  }

  static String _buildTimeLabel(
      DateTime? openedAt, DateTime? closedAt, bool isOpen) {
    if (openedAt == null) return 'Waktu sesi tidak tersedia';
    final openStr = DateFormat('dd/MM/yyyy HH:mm').format(openedAt);
    if (isOpen) return 'Dibuka: $openStr';
    if (closedAt == null) return 'Dibuka: $openStr\nDitutup: -';
    final closeStr = DateFormat('dd/MM/yyyy HH:mm').format(closedAt);
    return 'Dibuka: $openStr\nDitutup: $closeStr';
  }
}

DateTime? _asDate(dynamic v) {
  if (v == null) return null;
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  return null;
}

int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

class _MiniCount extends StatelessWidget {
  final String label;
  final int value;
  const _MiniCount({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: cs.surfaceContainerHighest.withOpacity(0.55),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  final bool good;
  const _StatusChip({required this.text, required this.good});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final fg = good ? cs.primary : cs.onSurface.withOpacity(0.85);
    final bg =
        good ? cs.primary.withOpacity(0.12) : cs.onSurface.withOpacity(0.08);
    final br =
        good ? cs.primary.withOpacity(0.20) : cs.onSurface.withOpacity(0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: br),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: fg),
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

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: _Glass(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: cs.primary.withOpacity(0.12),
                border: Border.all(color: cs.primary.withOpacity(0.18)),
              ),
              child: Icon(icon, color: cs.primary, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: cs.onSurface.withOpacity(0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark
        ? const Color(0xFF0E1A30).withOpacity(0.72)
        : Colors.white.withOpacity(0.78);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: cs.onSurface.withOpacity(isDark ? 0.14 : 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}
