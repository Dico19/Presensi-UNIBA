import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/session.dart';
import '../../widgets/app_background.dart';

class DosenSessionRecapDetailPage extends StatefulWidget {
  final Session session;
  const DosenSessionRecapDetailPage({super.key, required this.session});

  @override
  State<DosenSessionRecapDetailPage> createState() =>
      _DosenSessionRecapDetailPageState();
}

class _DosenSessionRecapDetailPageState
    extends State<DosenSessionRecapDetailPage> {
  final TextEditingController _search = TextEditingController();

  // ✅ Ganti setState tiap ketik -> ValueNotifier biar gak flicker
  final ValueNotifier<String> _qN = ValueNotifier<String>('');

  // ✅ dropdown filter seperti jadwal mahasiswa
  static const List<String> _filters = [
    'Semua',
    'Hadir',
    'Terlambat',
    'Izin',
    'Alpa',
  ];
  String _filter = 'Semua';

  @override
  void dispose() {
    _search.dispose();
    _qN.dispose();
    super.dispose();
  }

  Session get session => widget.session;

  // =========================================================
  // Streams
  // =========================================================
  Stream<QuerySnapshot<Map<String, dynamic>>> _attStream() {
    return FirebaseFirestore.instance
        .collection('schedules')
        .doc(session.scheduleId)
        .collection('sessions')
        .doc(session.id)
        .collection('attendance')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _membersStream() {
    final classId = (session.classId ?? '').toString().trim();
    if (classId.isEmpty) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('classes')
        .doc(classId)
        .collection('members')
        .where('role', isEqualTo: 'mahasiswa')
        .snapshots();
  }

  // =========================================================
  // Helpers
  // =========================================================
  static DateTime? _asDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  static String _fmt(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy $hh:$mi';
  }

  static DateTime? _pickTime(Map<String, dynamic> d) {
    return _asDate(d['scannedAt']) ??
        _asDate(d['eventAt']) ??
        _asDate(d['izinAt']) ??
        _asDate(d['createdAt']) ??
        _asDate(d['updatedAt']);
  }

  static String _statusUpper(Map<String, dynamic> d) {
    final raw = (d['status'] ?? '').toString().trim().toLowerCase();
    if (raw.isEmpty) return '-';
    if (raw == 'alpha' || raw == 'alpa') return 'ALPA';
    return raw.toUpperCase();
  }

  static String _pickName(Map<String, dynamic> d) {
    final name = (d['name'] ?? d['fullName'] ?? d['displayName'] ?? '')
        .toString()
        .trim();
    return name.isEmpty ? 'Mahasiswa' : name;
  }

  static String _pickNim(Map<String, dynamic> d) {
    return (d['nim'] ?? d['NIM'] ?? '').toString().trim();
  }

  static bool _matchesQueryWith(String q, String name, String nim) {
    final qq = q.trim().toLowerCase();
    if (qq.isEmpty) return true;
    return name.toLowerCase().contains(qq) || nim.toLowerCase().contains(qq);
  }

  bool _matchFilter(String statusUpper) {
    switch (_filter) {
      case 'Hadir':
        return statusUpper == 'HADIR';
      case 'Terlambat':
        return statusUpper == 'TERLAMBAT';
      case 'Izin':
        return statusUpper == 'IZIN';
      case 'Alpa':
        return statusUpper == 'ALPA';
      default:
        return true; // Semua
    }
  }

  static _BadgeStyle _badgeForStatus(ColorScheme cs, String st) {
    switch (st) {
      case 'HADIR':
        return _BadgeStyle(
          bg: cs.primary.withOpacity(0.12),
          fg: cs.primary,
          icon: Icons.check_circle,
        );
      case 'TERLAMBAT':
        return _BadgeStyle(
          bg: cs.tertiary.withOpacity(0.14),
          fg: cs.tertiary,
          icon: Icons.timer,
        );
      case 'IZIN':
        return _BadgeStyle(
          bg: cs.secondary.withOpacity(0.16),
          fg: cs.secondary,
          icon: Icons.assignment_turned_in,
        );
      case 'ALPA':
        return _BadgeStyle(
          bg: cs.error.withOpacity(0.10),
          fg: cs.error,
          icon: Icons.person_off,
        );
      default:
        return _BadgeStyle(
          bg: cs.onSurface.withOpacity(0.08),
          fg: cs.onSurface.withOpacity(0.85),
          icon: Icons.info_outline,
        );
    }
  }

  // =========================================================
  // Detail bottom sheet
  // =========================================================
  static Future<void> _showDetailSheet(
    BuildContext context, {
    required String name,
    required String nim,
    required String status,
    required DateTime? time,
    String? reason,
  }) async {
    final cs = Theme.of(context).colorScheme;
    final badge = _badgeForStatus(cs, status);
    final r = (reason ?? '').trim();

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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              nim.isEmpty ? '-' : nim,
                              style: TextStyle(
                                color: cs.onSurface.withOpacity(0.70),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (time != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _fmt(time),
                                style: TextStyle(
                                  color: cs.onSurface.withOpacity(0.55),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _statusBadge(
                        bg: badge.bg,
                        fg: badge.fg,
                        icon: badge.icon,
                        text: status,
                      ),
                    ],
                  ),
                  if (status == 'IZIN') ...[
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
                        r.isEmpty ? '-' : r,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                          color: cs.onSurface.withOpacity(0.80),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: r.isEmpty
                                ? null
                                : () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: r),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Alasan disalin.'),
                                        ),
                                      );
                                    }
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
  // Build
  // =========================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        appBar: AppBar(
          title: const Text(
            'Rekap Sesi',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _attStream(),
            builder: (context, attSnap) {
              if (attSnap.hasError) {
                return _GlassCard(
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: cs.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tidak bisa memuat presensi: ${attSnap.error}',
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

              if (attSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final rawAttDocs = attSnap.data?.docs ?? const [];

              // sort attendance by best timestamp
              final attDocs = rawAttDocs.toList()
                ..sort((a, b) {
                  final ta = _pickTime(a.data());
                  final tb = _pickTime(b.data());
                  final ma = ta?.millisecondsSinceEpoch ?? 0;
                  final mb = tb?.millisecondsSinceEpoch ?? 0;
                  return mb.compareTo(ma);
                });

              // present IDs set
              final presentIds = <String>{};
              for (final d in attDocs) {
                final m = d.data();
                final uid = (m['uid'] ?? d.id).toString().trim();
                if (uid.isNotEmpty) presentIds.add(uid);
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _membersStream(),
                builder: (context, memSnap) {
                  final membersDocs = memSnap.data?.docs ?? const [];

                  // build groups (raw)
                  final hadir = <_RowItem>[];
                  final terlambat = <_RowItem>[];
                  final izin = <_RowItem>[];
                  final lainnya = <_RowItem>[];

                  for (final d in attDocs) {
                    final m = d.data();
                    final name = _pickName(m);
                    final nim = _pickNim(m);
                    final status = _statusUpper(m);
                    final time = _pickTime(m);
                    final reason = (m['reason'] ?? '').toString();

                    final item = _RowItem.att(
                      name: name,
                      nim: nim,
                      status: status,
                      time: time,
                      reason: reason,
                      raw: m,
                    );

                    if (status == 'HADIR') {
                      hadir.add(item);
                    } else if (status == 'TERLAMBAT') {
                      terlambat.add(item);
                    } else if (status == 'IZIN') {
                      izin.add(item);
                    } else {
                      lainnya.add(item);
                    }
                  }

                  // compute ALPA list from members - present
                  final alpa = <_RowItem>[];
                  if (membersDocs.isNotEmpty) {
                    for (final m in membersDocs) {
                      final mm = m.data();
                      final uid = (mm['uid'] ?? m.id).toString().trim();
                      if (uid.isEmpty) continue;
                      if (presentIds.contains(uid)) continue;

                      final name = _pickName(mm);
                      final nim = _pickNim(mm);
                      alpa.add(_RowItem.alpa(name: name, nim: nim));
                    }
                    alpa.sort((a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                  }

                  final computedAlpa = membersDocs.isEmpty
                      ? (session.countAlpa ?? 0)
                      : alpa.length;

                  // counts (overall)
                  final cH = session.countHadir ?? hadir.length;
                  final cT = session.countTerlambat ?? terlambat.length;
                  final cI = session.countIzin ?? izin.length;

                  // ✅ Bagian yang perlu react ke search tanpa setState: ValueListenableBuilder
                  return ValueListenableBuilder<String>(
                    valueListenable: _qN,
                    builder: (context, q, _) {
                      List<_RowItem> applySearch(List<_RowItem> items) {
                        if (q.trim().isEmpty) return items;
                        return items
                            .where(
                                (it) => _matchesQueryWith(q, it.name, it.nim))
                            .toList();
                      }

                      List<_RowItem> applyFilterAndSearch(
                          List<_RowItem> items) {
                        final s = applySearch(items);
                        return s
                            .where((it) => _matchFilter(it.status))
                            .toList();
                      }

                      final fHadir = applyFilterAndSearch(hadir);
                      final fTerlambat = applyFilterAndSearch(terlambat);
                      final fIzin = applyFilterAndSearch(izin);
                      final fAlpa = applyFilterAndSearch(alpa);
                      final fLainnya = applyFilterAndSearch(lainnya);

                      // build list entries:
                      final entries = <_ListEntry>[];

                      void addSection(String title, List<_RowItem> data) {
                        if (data.isEmpty) return;
                        entries.add(_ListEntry.section(title));
                        for (final it in data) {
                          entries.add(_ListEntry.row(it));
                        }
                      }

                      if (_filter == 'Semua') {
                        // ✅ Semua: group per status
                        addSection('TERLAMBAT', applySearch(terlambat));
                        addSection('IZIN', applySearch(izin));
                        addSection('HADIR', applySearch(hadir));
                        if (applySearch(lainnya).isNotEmpty) {
                          addSection('LAINNYA', applySearch(lainnya));
                        }
                        addSection('ALPA', applySearch(alpa));
                      } else {
                        final flat = <_RowItem>[
                          ...fTerlambat,
                          ...fIzin,
                          ...fHadir,
                          ...fLainnya,
                          ...fAlpa,
                        ];
                        for (final it in flat) entries.add(_ListEntry.row(it));
                      }

                      final hasRow =
                          entries.any((e) => e.kind == _EntryKind.row);

                      return Column(
                        children: [
                          _GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${session.courseName} • ${session.className}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _pill(
                                      cs,
                                      session.isOpen ? 'OPEN' : 'CLOSED',
                                      icon: session.isOpen
                                          ? Icons.verified
                                          : Icons.lock,
                                      tone: session.isOpen
                                          ? _PillTone.good
                                          : _PillTone.soft,
                                    ),
                                    _pill(cs, 'Hadir $cH',
                                        icon: Icons.check_circle_outline),
                                    _pill(cs, 'Terlambat $cT',
                                        icon: Icons.av_timer),
                                    _pill(cs, 'Izin $cI',
                                        icon: Icons.article_outlined),
                                    _pill(cs, 'Alpa $computedAlpa',
                                        icon: Icons.person_off),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // ✅ TextField gak setState tiap ketik -> gak kedip
                          _GlassCard(
                            child: TextField(
                              controller: _search,
                              textInputAction: TextInputAction.search,
                              onChanged: (v) => _qN.value = v,
                              decoration: InputDecoration(
                                hintText: 'Cari nama / NIM...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: (q.trim().isEmpty)
                                    ? null
                                    : IconButton(
                                        onPressed: () {
                                          _search.clear();
                                          _qN.value = '';
                                        },
                                        icon: const Icon(Icons.close),
                                      ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide:
                                      BorderSide(color: cs.outlineVariant),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide:
                                      BorderSide(color: cs.outlineVariant),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide:
                                      BorderSide(color: cs.primary, width: 1.6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Dropdown filter (setState hanya saat ganti filter, aman)
                          _GlassCard(
                            child: Row(
                              children: [
                                Icon(Icons.filter_alt_rounded,
                                    color: cs.onSurface.withOpacity(0.72)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _filter,
                                      isExpanded: true,
                                      borderRadius: BorderRadius.circular(14),
                                      items: _filters
                                          .map(
                                            (v) => DropdownMenuItem<String>(
                                              value: v,
                                              child: Text(
                                                v,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (v) {
                                        if (v == null) return;
                                        setState(() => _filter = v);
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.expand_more_rounded,
                                    color: cs.onSurface.withOpacity(0.60)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          Expanded(
                            child: !hasRow
                                ? _GlassCard(
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_outline,
                                            color: cs.primary),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            q.trim().isEmpty
                                                ? 'Tidak ada data pada filter ini.'
                                                : 'Tidak ada hasil untuk pencarian "${q.trim()}".',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: cs.onSurface
                                                  .withOpacity(0.85),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    itemCount: entries.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, i) {
                                      final e = entries[i];

                                      if (e.kind == _EntryKind.section) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                              left: 2, top: 6),
                                          child: Text(
                                            e.sectionTitle ?? '',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              color: cs.onSurface
                                                  .withOpacity(0.75),
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        );
                                      }

                                      final it = e.item!;
                                      final badge =
                                          _badgeForStatus(cs, it.status);

                                      final reasonShort =
                                          (it.reason ?? '').trim().isEmpty
                                              ? ''
                                              : (it.reason ?? '')
                                                  .trim()
                                                  .replaceAll('\n', ' ');

                                      return InkWell(
                                        borderRadius: BorderRadius.circular(22),
                                        onTap: () => _showDetailSheet(
                                          context,
                                          name: it.name,
                                          nim: it.nim,
                                          status: it.status,
                                          time: it.time,
                                          reason: it.reason,
                                        ),
                                        child: _GlassCard(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          it.name,
                                                          style:
                                                              const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 4),
                                                        Text(
                                                          it.nim.isEmpty
                                                              ? '-'
                                                              : it.nim,
                                                          style: TextStyle(
                                                            color: cs.onSurface
                                                                .withOpacity(
                                                                    0.70),
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                        if (it.time !=
                                                            null) ...[
                                                          const SizedBox(
                                                              height: 6),
                                                          Text(
                                                            _fmt(it.time!),
                                                            style: TextStyle(
                                                              color: cs
                                                                  .onSurface
                                                                  .withOpacity(
                                                                      0.55),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  _statusBadge(
                                                    bg: badge.bg,
                                                    fg: badge.fg,
                                                    icon: badge.icon,
                                                    text: it.status,
                                                  ),
                                                ],
                                              ),
                                              if (it.status == 'IZIN' &&
                                                  reasonShort.isNotEmpty) ...[
                                                const SizedBox(height: 10),
                                                Container(
                                                  width: double.infinity,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: cs.onSurface
                                                        .withOpacity(0.05),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            14),
                                                    border: Border.all(
                                                      color: cs.outlineVariant,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.note_alt_outlined,
                                                        size: 18,
                                                        color: cs.onSurface
                                                            .withOpacity(0.75),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(
                                                          reasonShort,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: cs.onSurface
                                                                .withOpacity(
                                                                    0.80),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Icon(
                                                        Icons.chevron_right,
                                                        color: cs.onSurface
                                                            .withOpacity(0.60),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  // =========================================================
  // UI components
  // =========================================================
  static Widget _statusBadge({
    required Color bg,
    required Color fg,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontWeight: FontWeight.w900, color: fg),
          ),
        ],
      ),
    );
  }

  static Widget _pill(
    ColorScheme cs,
    String text, {
    required IconData icon,
    _PillTone tone = _PillTone.soft,
  }) {
    final bg = switch (tone) {
      _PillTone.good => cs.primary.withOpacity(0.12),
      _PillTone.soft => cs.surface.withOpacity(0.85),
    };

    final fg = switch (tone) {
      _PillTone.good => cs.primary,
      _PillTone.soft => cs.onSurface,
    };

    final br = switch (tone) {
      _PillTone.good => cs.primary.withOpacity(0.22),
      _PillTone.soft => cs.outlineVariant,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: br),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// Types
// =========================================================
class _BadgeStyle {
  final Color bg;
  final Color fg;
  final IconData icon;
  const _BadgeStyle({required this.bg, required this.fg, required this.icon});
}

enum _PillTone { soft, good }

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

class _RowItem {
  final String name;
  final String nim;
  final String status;
  final DateTime? time;
  final String? reason;
  final Map<String, dynamic>? raw;

  const _RowItem._({
    required this.name,
    required this.nim,
    required this.status,
    required this.time,
    required this.reason,
    required this.raw,
  });

  factory _RowItem.att({
    required String name,
    required String nim,
    required String status,
    required DateTime? time,
    required String reason,
    required Map<String, dynamic> raw,
  }) =>
      _RowItem._(
        name: name,
        nim: nim,
        status: status,
        time: time,
        reason: reason,
        raw: raw,
      );

  factory _RowItem.alpa({
    required String name,
    required String nim,
  }) =>
      _RowItem._(
        name: name,
        nim: nim,
        status: 'ALPA',
        time: null,
        reason: null,
        raw: null,
      );
}

enum _EntryKind { section, row }

class _ListEntry {
  final _EntryKind kind;
  final String? sectionTitle;
  final _RowItem? item;

  const _ListEntry._({
    required this.kind,
    this.sectionTitle,
    this.item,
  });

  factory _ListEntry.section(String t) =>
      _ListEntry._(kind: _EntryKind.section, sectionTitle: t);

  factory _ListEntry.row(_RowItem it) =>
      _ListEntry._(kind: _EntryKind.row, item: it);
}
