import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/session.dart';
import 'dosen_session_recap_detail_page.dart';

class DosenSessionHistoryPage extends StatelessWidget {
  final AppUser user;
  const DosenSessionHistoryPage({super.key, required this.user});

  Stream<QuerySnapshot<Map<String, dynamic>>> _stream() {
    return FirebaseFirestore.instance
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: user.uid)
        .orderBy('openedAt', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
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
                    child: Text(
                      'Riwayat Sesi Dosen',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  _Pill(
                    icon: Icons.assignment_turned_in_outlined,
                    text: 'LOG',
                    tone: _PillTone.soft,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ✅ STREAMBUILDER FINAL (anti muter terus)
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream(),
                builder: (context, snap) {
                  // 1) ERROR (permission / butuh index)
                  if (snap.hasError) {
                    return _GlassCard(
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline, color: cs.error),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Tidak bisa memuat riwayat sesi.\n'
                              'Biasanya karena Firestore Rules / Index belum siap.\n'
                              'Detail: ${snap.error}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: cs.onSurface.withOpacity(0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // 2) LOADING
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // 3) DATA
                  final docs = snap.data?.docs ?? const [];

                  // 4) EMPTY
                  if (docs.isEmpty) {
                    return _GlassCard(
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: cs.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Belum ada sesi yang pernah dibuka.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface.withOpacity(0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final sessions = docs
                      .map((d) => Session.fromDoc(d))
                      .toList(growable: false);

                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: sessions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final s = sessions[i];
                      final open = s.isOpen;

                      final opened = _fmtDateTime(s.openedAt);
                      final endTxt = s.endAt == null ? '-' : _fmtTime(s.endAt!);

                      return InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DosenSessionRecapDetailPage(
                                session: s,
                              ),
                            ),
                          );
                        },
                        child: _GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.courseName} • ${s.className}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _Pill(
                                    icon: open ? Icons.verified : Icons.lock,
                                    text: open ? 'OPEN' : 'CLOSED',
                                    tone: open
                                        ? _PillTone.success
                                        : _PillTone.soft,
                                  ),
                                  _Pill(
                                    icon: Icons.schedule,
                                    text: 'Buka $opened',
                                    tone: _PillTone.soft,
                                  ),
                                  _Pill(
                                    icon: Icons.timer_outlined,
                                    text: 'End $endTxt',
                                    tone: _PillTone.soft,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _miniStat(cs, 'Hadir', s.countHadir),
                                  const SizedBox(width: 8),
                                  _miniStat(cs, 'Terlambat', s.countTerlambat),
                                  const SizedBox(width: 8),
                                  _miniStat(cs, 'Izin', s.countIzin),
                                  const Spacer(),
                                  const Icon(Icons.chevron_right),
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

  Widget _miniStat(ColorScheme cs, String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: cs.onSurface.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  String _fmtDateTime(DateTime dt) =>
      '${_fmtTime(dt)} • ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
}

// ===== UI kecil (tetap sama) =====

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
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
    );
  }
}

enum _PillTone { soft, success }

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final _PillTone tone;
  const _Pill(
      {required this.icon, required this.text, this.tone = _PillTone.soft});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final bg = switch (tone) {
      _PillTone.success => cs.secondary.withOpacity(0.16),
      _PillTone.soft => cs.surface.withOpacity(0.85),
    };

    final fg = switch (tone) {
      _PillTone.success => cs.secondary,
      _PillTone.soft => cs.onSurface,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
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
