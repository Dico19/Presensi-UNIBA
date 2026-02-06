import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/app_user.dart';
import '../models/session.dart';

class RecapPdfService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ====== ASSET PATH (sesuaikan kalau nama file beda) ======
  static const String _logoKampusPath = 'assets/uniba_logo.png';
  static const String _logoAppPath = 'assets/uniba_logok.png';

  // =========================================================
  // Helpers
  // =========================================================
  static String _ddmmyyyy(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y';
  }

  static String _hhmm(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String _ddmmyyyyHHmm(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $hh:$mm';
  }

  static DateTime _pickClosedOrOpened(Session s) => s.closedAt ?? s.openedAt;

  static DateTime? _asDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  static String _upperStatus(dynamic v) {
    final s = (v ?? '').toString().trim().toLowerCase();
    if (s.isEmpty) return '';
    return s.toUpperCase();
  }

  static Future<Uint8List?> _loadAssetBytes(String path) async {
    try {
      final data = await rootBundle.load(path);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static String _safe(String? v, {String fallback = '-'}) {
    final s = (v ?? '').trim();
    return s.isEmpty ? fallback : s;
  }

  // =========================================================
  // Fetch detail mahasiswa per sesi (H/T/I/A)
  // =========================================================
  static Future<_SessionPeople> _fetchPeopleForSession(Session s) async {
    final scheduleId = s.scheduleId.trim();
    final sessionId = s.id.trim();
    final classId = s.classId.trim();

    // 1) attendance docs
    final attSnap = await _db
        .collection('schedules')
        .doc(scheduleId)
        .collection('sessions')
        .doc(sessionId)
        .collection('attendance')
        .get();

    final attByUid = <String, _Person>{};

    for (final d in attSnap.docs) {
      final data = d.data();
      final uid = (data['uid'] ?? d.id).toString().trim();
      if (uid.isEmpty) continue;

      final name = _safe(data['name']?.toString(), fallback: 'Mahasiswa');
      final nim = _safe(data['nim']?.toString(), fallback: '-');

      final status = _upperStatus(data['status']);
      final reason = _safe(data['reason']?.toString(), fallback: '');

      final t = _asDate(data['scannedAt']) ??
          _asDate(data['eventAt']) ??
          _asDate(data['izinAt']) ??
          _asDate(data['createdAt']);

      attByUid[uid] = _Person(
        uid: uid,
        name: name,
        nim: nim,
        status: status,
        time: t,
        reason: reason,
      );
    }

    // 2) class members (role mahasiswa) -> for ALPA & also to fill missing info
    final membersSnap = await _db
        .collection('classes')
        .doc(classId)
        .collection('members')
        .where('role', isEqualTo: 'mahasiswa')
        .get();

    final members = <String, _Person>{};
    for (final m in membersSnap.docs) {
      final data = m.data();
      final uid = m.id.trim();
      final name = _safe(data['name']?.toString(), fallback: 'Mahasiswa');
      final nim = _safe(data['nim']?.toString(), fallback: '-');
      members[uid] = _Person(
        uid: uid,
        name: name,
        nim: nim,
        status: '',
        time: null,
        reason: '',
      );
    }

    // 3) build lists
    final hadir = <_Person>[];
    final terlambat = <_Person>[];
    final izin = <_Person>[];
    final alpa = <_Person>[];

    // attendance categorized
    for (final p in attByUid.values) {
      // isi nama/nim dari members kalau attendance kosong/kurang
      final mp = members[p.uid];
      final fixed = _Person(
        uid: p.uid,
        name: (p.name.trim().isEmpty || p.name == 'Mahasiswa')
            ? (mp?.name ?? p.name)
            : p.name,
        nim:
            (p.nim.trim().isEmpty || p.nim == '-') ? (mp?.nim ?? p.nim) : p.nim,
        status: p.status,
        time: p.time,
        reason: p.reason,
      );

      switch (fixed.status) {
        case 'HADIR':
          hadir.add(fixed);
          break;
        case 'TERLAMBAT':
          terlambat.add(fixed);
          break;
        case 'IZIN':
          izin.add(fixed);
          break;
        default:
          // kalau ada status lain, biarkan masuk HADIR? enggak. skip.
          break;
      }
    }

    // ALPA = members - attendance(uid)
    for (final uid in members.keys) {
      if (!attByUid.containsKey(uid)) {
        final mp = members[uid]!;
        alpa.add(_Person(
          uid: uid,
          name: mp.name,
          nim: mp.nim,
          status: 'ALPA',
          time: null,
          reason: '',
        ));
      }
    }

    // sort by name biar rapi
    int cmp(_Person a, _Person b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());

    hadir.sort(cmp);
    terlambat.sort(cmp);
    izin.sort(cmp);
    alpa.sort(cmp);

    return _SessionPeople(
      hadir: hadir,
      terlambat: terlambat,
      izin: izin,
      alpa: alpa,
    );
  }

  // =========================================================
  // PUBLIC: Export PDF Rekap + Detail Mahasiswa
  // =========================================================
  static Future<void> exportRecapPdf({
    required BuildContext context,
    required AppUser lecturer,
    required DateTime start,
    required DateTime end,
    required List<Session> sessions,
  }) async {
    final sorted = [...sessions]..sort((a, b) {
        final ta = _pickClosedOrOpened(a).millisecondsSinceEpoch;
        final tb = _pickClosedOrOpened(b).millisecondsSinceEpoch;
        return tb.compareTo(ta);
      });

    final totalHadir = sorted.fold<int>(0, (p, s) => p + (s.countHadir));
    final totalTelat = sorted.fold<int>(0, (p, s) => p + (s.countTerlambat));
    final totalIzin = sorted.fold<int>(0, (p, s) => p + (s.countIzin));
    final totalAlpa = sorted.fold<int>(0, (p, s) => p + (s.countAlpa));

    // load logos
    final kampusBytes = await _loadAssetBytes(_logoKampusPath);
    final appBytes = await _loadAssetBytes(_logoAppPath);

    final kampusImg = kampusBytes == null ? null : pw.MemoryImage(kampusBytes);
    final appImg = appBytes == null ? null : pw.MemoryImage(appBytes);

    // prefetch details per session (biar PDF konsisten)
    final details = <String, _SessionPeople>{};
    for (final s in sorted) {
      try {
        details[s.id] = await _fetchPeopleForSession(s);
      } catch (_) {
        details[s.id] = const _SessionPeople(
          hadir: [],
          terlambat: [],
          izin: [],
          alpa: [],
        );
      }
    }

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        build: (ctx) {
          return [
            // ===== HEADER: 2 logos + title =====
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.SizedBox(
                  width: 60,
                  height: 60,
                  child: kampusImg == null
                      ? pw.Container()
                      : pw.Image(kampusImg, fit: pw.BoxFit.contain),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'REKAP PRESENSI DOSEN',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Periode ${_ddmmyyyy(start)} - ${_ddmmyyyy(end)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.SizedBox(
                  width: 60,
                  height: 60,
                  child: appImg == null
                      ? pw.Container()
                      : pw.Image(appImg, fit: pw.BoxFit.contain),
                ),
              ],
            ),

            pw.SizedBox(height: 10),

            // ===== META + TOTAL BOX =====
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey400),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Dosen: ${lecturer.name}',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10.5,
                            )),
                        pw.SizedBox(height: 4),
                        pw.Text('Diekspor: ${_ddmmyyyyHHmm(DateTime.now())}',
                            style: const pw.TextStyle(fontSize: 9.5)),
                        pw.SizedBox(height: 3),
                        pw.Text(
                            'Catatan: Detail mahasiswa berada di lampiran per sesi.',
                            style: const pw.TextStyle(fontSize: 9.2)),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Container(
                  width: 170,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(8),
                    color: PdfColors.grey100,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Ringkasan',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
                      pw.SizedBox(height: 6),
                      pw.Text('Total sesi: ${sorted.length}',
                          style: const pw.TextStyle(fontSize: 9.5)),
                      pw.SizedBox(height: 2),
                      pw.Text('Hadir: $totalHadir',
                          style: const pw.TextStyle(fontSize: 9.5)),
                      pw.Text('Terlambat: $totalTelat',
                          style: const pw.TextStyle(fontSize: 9.5)),
                      pw.Text('Izin: $totalIzin',
                          style: const pw.TextStyle(fontSize: 9.5)),
                      pw.Text('Alpa: $totalAlpa',
                          style: const pw.TextStyle(fontSize: 9.5)),
                    ],
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 8),

            // ===== REKAP TABLE =====
            pw.Text('Rekap Sesi (CLOSED)',
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.SizedBox(height: 8),

            if (sorted.isEmpty)
              pw.Text('Tidak ada sesi CLOSED pada rentang tanggal ini.',
                  style: const pw.TextStyle(fontSize: 10)),
            if (sorted.isNotEmpty)
              pw.Table.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 9.5,
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellAlignment: pw.Alignment.centerLeft,
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.2), // tanggal
                  1: const pw.FlexColumnWidth(2.2), // matkul
                  2: const pw.FlexColumnWidth(1.5), // kelas
                  3: const pw.FlexColumnWidth(1.6), // dibuka
                  4: const pw.FlexColumnWidth(1.6), // ditutup
                  5: const pw.FlexColumnWidth(0.8), // H
                  6: const pw.FlexColumnWidth(0.9), // T
                  7: const pw.FlexColumnWidth(0.8), // I
                  8: const pw.FlexColumnWidth(0.9), // A
                },
                headers: const [
                  'Tanggal',
                  'Mata Kuliah',
                  'Kelas',
                  'Dibuka',
                  'Ditutup',
                  'H',
                  'T',
                  'I',
                  'A'
                ],
                data: sorted.map((s) {
                  final opened = s.openedAt;
                  final closed = s.closedAt;
                  return [
                    _ddmmyyyy(_pickClosedOrOpened(s)),
                    s.courseName,
                    s.className,
                    _ddmmyyyyHHmm(opened),
                    closed == null ? '-' : _ddmmyyyyHHmm(closed),
                    '${s.countHadir}',
                    '${s.countTerlambat}',
                    '${s.countIzin}',
                    '${s.countAlpa}',
                  ];
                }).toList(),
              ),

            pw.SizedBox(height: 14),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 10),

            // ===== DETAIL PER SESSION =====
            pw.Text('Lampiran Detail Mahasiswa per Sesi',
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.SizedBox(height: 10),

            ...sorted.expand((s) {
              final d = details[s.id] ??
                  const _SessionPeople(
                    hadir: [],
                    terlambat: [],
                    izin: [],
                    alpa: [],
                  );

              final opened = s.openedAt;
              final closed = s.closedAt;

              pw.Widget sectionTitle(String text) => pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: PdfColors.grey400),
                    ),
                    child: pw.Text(
                      text,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10.5,
                      ),
                    ),
                  );

              pw.Widget listTable(String title, List<_Person> people,
                  {bool showReason = false}) {
                final headers = <String>[
                  'No',
                  'Nama',
                  'NIM',
                  if (!showReason) 'Jam',
                  if (showReason) 'Keterangan',
                ];

                final rows = <List<String>>[];
                for (int i = 0; i < people.length; i++) {
                  final p = people[i];
                  final jam = p.time == null ? '-' : _hhmm(p.time!);
                  rows.add([
                    '${i + 1}',
                    p.name,
                    p.nim,
                    if (!showReason) jam,
                    if (showReason) (p.reason.trim().isEmpty ? '-' : p.reason),
                  ]);
                }

                return pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(title,
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 10)),
                          pw.Text('Total: ${people.length}',
                              style: const pw.TextStyle(fontSize: 9)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      if (people.isEmpty)
                        pw.Text('Tidak ada data.',
                            style: const pw.TextStyle(fontSize: 9)),
                      if (people.isNotEmpty)
                        pw.Table.fromTextArray(
                          headerStyle: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                          cellStyle: const pw.TextStyle(fontSize: 8.8),
                          headerDecoration:
                              const pw.BoxDecoration(color: PdfColors.grey200),
                          cellAlignment: pw.Alignment.centerLeft,
                          columnWidths: showReason
                              ? {
                                  0: const pw.FixedColumnWidth(22),
                                  1: const pw.FlexColumnWidth(2.2),
                                  2: const pw.FlexColumnWidth(1.2),
                                  3: const pw.FlexColumnWidth(2.6),
                                }
                              : {
                                  0: const pw.FixedColumnWidth(22),
                                  1: const pw.FlexColumnWidth(2.2),
                                  2: const pw.FlexColumnWidth(1.2),
                                  3: const pw.FixedColumnWidth(46),
                                },
                          headers: headers,
                          data: rows,
                        ),
                    ],
                  ),
                );
              }

              final headerInfo =
                  '${s.courseName} • ${s.className}  |  Dibuka: ${_ddmmyyyyHHmm(opened)}  |  Ditutup: ${closed == null ? '-' : _ddmmyyyyHHmm(closed)}';

              return <pw.Widget>[
                sectionTitle(headerInfo),
                pw.SizedBox(height: 10),

                // Dua kolom biar rapi
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: listTable('HADIR', d.hadir),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: listTable('TERLAMBAT', d.terlambat),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: listTable('IZIN', d.izin, showReason: true),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: listTable('ALPA', d.alpa),
                    ),
                  ],
                ),

                pw.SizedBox(height: 14),
                pw.Divider(color: PdfColors.grey400),
                pw.SizedBox(height: 8),
              ];
            }).toList(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => doc.save(),
      name:
          'Rekap Presensi - ${lecturer.name} - ${_ddmmyyyy(start)}_${_ddmmyyyy(end)}.pdf',
    );
  }
}

// =========================================================
// Internal models for PDF data
// =========================================================
class _Person {
  final String uid;
  final String name;
  final String nim;
  final String status;
  final DateTime? time;
  final String reason;

  const _Person({
    required this.uid,
    required this.name,
    required this.nim,
    required this.status,
    required this.time,
    required this.reason,
  });
}

class _SessionPeople {
  final List<_Person> hadir;
  final List<_Person> terlambat;
  final List<_Person> izin;
  final List<_Person> alpa;

  const _SessionPeople({
    required this.hadir,
    required this.terlambat,
    required this.izin,
    required this.alpa,
  });
}
