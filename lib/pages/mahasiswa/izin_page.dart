import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../services/session_service.dart';

class IzinPage extends StatefulWidget {
  final AppUser user;
  final Schedule schedule;

  const IzinPage({
    super.key,
    required this.user,
    required this.schedule,
  });

  @override
  State<IzinPage> createState() => _IzinPageState();
}

class _IzinPageState extends State<IzinPage> {
  final _db = FirebaseFirestore.instance;
  final _reason = TextEditingController();
  final SessionService _sessionService = SessionService();

  Uint8List? _photoBytes; // compressed bytes (jpeg)
  String? _photoBase64; // base64
  bool _loading = false;

  // batas aman biar ga mepet limit 1MB (base64 membesar ~33%)
  static const int _targetMaxBytes = 200 * 1024; // 200 KB
  static const int _absoluteMaxBytes = 350 * 1024; // 350 KB (hard limit)

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool _matchDayIndex(DateTime now) {
    // support:
    // - 0..6 (Mon=0..Sun=6)
    // - 1..7 (Mon=1..Sun=7)
    final sch = widget.schedule.dayIndex;
    final idx0 = now.weekday - 1; // 0..6
    final idx1 = now.weekday; // 1..7

    if (sch >= 0 && sch <= 6) return sch == idx0;
    if (sch >= 1 && sch <= 7) return sch == idx1;

    // kalau data aneh, jangan kunci izin karena dayIndex
    return true;
  }

  bool get _isScheduleActiveNow {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;

    // izinkan izin mulai 10 menit sebelum mulai sampai selesai
    final startWindow =
        (widget.schedule.startMinute - 10).clamp(0, 24 * 60) as int;

    return _matchDayIndex(now) &&
        nowMin >= startWindow &&
        nowMin <= widget.schedule.endMinute;
  }

  Future<Uint8List> _compressToSafeSize(Uint8List raw) async {
    int quality = 75;
    int minSide = 1280;

    Uint8List current = raw;

    for (int i = 0; i < 6; i++) {
      final out = await FlutterImageCompress.compressWithList(
        current,
        minWidth: minSide,
        minHeight: minSide,
        quality: quality,
        format: CompressFormat.jpeg,
      );

      if (out.isNotEmpty) {
        current = Uint8List.fromList(out);
      }

      if (current.length <= _targetMaxBytes) break;

      // turunkan quality & ukuran bertahap
      quality = (quality - 12).clamp(35, 90);
      minSide = (minSide - 200).clamp(720, 2000);
    }

    if (current.length > _absoluteMaxBytes) {
      throw Exception(
        'Foto terlalu besar setelah kompres (${(current.length / 1024).toStringAsFixed(1)} KB). '
        'Pilih foto lain yang lebih kecil.',
      );
    }

    return current;
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (x == null) return;

      final raw = await x.readAsBytes();
      final compressed = await _compressToSafeSize(raw);

      setState(() {
        _photoBytes = compressed;
        _photoBase64 = base64Encode(compressed);
      });
    } catch (e) {
      if (!mounted) return;
      _toast('Gagal pilih foto: $e');
    }
  }

  Future<void> _submitIzin() async {
    final reason = _reason.text.trim();

    if ((widget.user.role ?? '').toLowerCase() != 'mahasiswa') {
      _toast('Fitur izin hanya untuk mahasiswa.');
      return;
    }

    if (reason.isEmpty) {
      _toast('Alasan wajib diisi.');
      return;
    }

    if (!_isScheduleActiveNow) {
      _toast('Izin hanya aktif saat jadwal sudah masuk (sesuai jam).');
      return;
    }

    // ✅ classId paling valid: dari schedule dulu, fallback ke user
    final classId = widget.schedule.classId.trim().isNotEmpty
        ? widget.schedule.classId.trim()
        : (widget.user.classId ?? '').trim();

    if (classId.isEmpty) {
      _toast('classId kosong. Tidak bisa izin.');
      return;
    }

    setState(() => _loading = true);

    try {
      // ✅ Cari sesi OPEN untuk schedule ini
      // (Rules: mahasiswa boleh read sessions subcollection jika member kelas)
      final sessionId =
          await _sessionService.getOpenSessionForSchedule(widget.schedule.id);

      if (sessionId == null) {
        throw Exception(
          'Belum ada sesi dibuka untuk jadwal ini.\n'
          'Tunggu dosen membuka sesi presensi.',
        );
      }

      // ✅ Submit izin via service (rules-friendly + counter izin)
      await _sessionService.submitIzin(
        scheduleId: widget.schedule.id,
        sessionId: sessionId,
        uid: widget.user.uid,
        name: widget.user.name,
        nim: widget.user.nim ?? '',
        reason: reason,
        photoBase64: _photoBase64,
        photoFormat: _photoBase64 == null ? null : 'jpg',
      );

      // ✅ History user (opsional)
      final historyId = '${widget.schedule.id}_$sessionId';
      final data = <String, dynamic>{
        'scheduleId': widget.schedule.id,
        'sessionId': sessionId,
        'classId': classId,
        'courseName': widget.schedule.courseName,
        'courseCode': widget.schedule.courseCode,
        'className': widget.schedule.className,
        'status': 'izin',
        'method': 'izin',
        'reason': reason,
        'photoBytes': _photoBytes?.length ?? 0,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      // jangan spam null
      if (_photoBase64 != null && _photoBase64!.trim().isNotEmpty) {
        data['photoBase64'] = _photoBase64;
      }

      await _db
          .collection('users')
          .doc(widget.user.uid)
          .collection('attendance_history')
          .doc(historyId)
          .set(data, SetOptions(merge: true));

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Berhasil'),
          content: const Text('Izin kamu berhasil dikirim dan tercatat.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      final msg = (e.code == 'permission-denied')
          ? 'Akses ditolak (permission).\n'
              'Cek Rules: mahasiswa harus bisa CREATE/UPDATE attendance saat sesi OPEN dan member kelas.'
          : (e.message ?? e.code);

      if (!mounted) return;
      _toast(msg);
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajukan Izin'),
        centerTitle: true,
      ),
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: _Glass(
            isDark: isDark,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _InfoCard(
                    cs: cs,
                    isDark: isDark,
                    title: widget.schedule.courseName,
                    subtitle:
                        '${widget.schedule.className} • ${widget.schedule.day} • ${widget.schedule.startTime} - ${widget.schedule.endTime}',
                    badge: _isScheduleActiveNow ? 'AKTIF' : 'BELUM AKTIF',
                    badgeColor:
                        _isScheduleActiveNow ? cs.secondary : cs.onSurface,
                  ),
                  const SizedBox(height: 12),
                  _FieldLabel(cs: cs, text: 'Alasan Izin'),
                  const SizedBox(height: 8),
                  _InputCard(
                    cs: cs,
                    isDark: isDark,
                    child: TextField(
                      controller: _reason,
                      minLines: 3,
                      maxLines: 6,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.92),
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Contoh: Sakit / ada keperluan mendesak...',
                        hintStyle: TextStyle(
                          color: cs.onSurface.withOpacity(0.55),
                          fontWeight: FontWeight.w700,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _FieldLabel(cs: cs, text: 'Bukti Foto (opsional)'),
                  const SizedBox(height: 8),
                  _InputCard(
                    cs: cs,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _pickPhoto,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Pilih Foto'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle:
                                const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        if (_photoBytes != null) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(
                              _photoBytes!,
                              height: 180,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ukuran setelah kompres: ${(_photoBytes!.length / 1024).toStringAsFixed(1)} KB',
                            style: TextStyle(
                              color: cs.onSurface.withOpacity(0.70),
                              fontWeight: FontWeight.w700,
                              fontSize: 12.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: _loading
                                ? null
                                : () => setState(() {
                                      _photoBytes = null;
                                      _photoBase64 = null;
                                    }),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Hapus Foto'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: (_loading || !_isScheduleActiveNow)
                          ? null
                          : _submitIzin,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(_loading ? 'Mengirim...' : 'Kirim Izin'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Catatan: Izin hanya bisa dikirim saat jam jadwal sudah masuk.\n'
                    'Jika dosen belum membuka sesi, izin belum bisa dikirim.',
                    style: TextStyle(
                      color: cs.onSurface.withOpacity(0.65),
                      fontWeight: FontWeight.w700,
                      fontSize: 12.4,
                      height: 1.25,
                    ),
                    textAlign: TextAlign.center,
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
   UI HELPERS (tetap tema kamu)
   ========================= */

class _Glass extends StatelessWidget {
  final Widget child;
  final bool isDark;
  const _Glass({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.white.withOpacity(0.55),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.10)
                  : Colors.white.withOpacity(0.65),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;

  const _InfoCard({
    required this.cs,
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white.withOpacity(0.72);
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.event_note_rounded, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: badgeColor.withOpacity(isDark ? 0.22 : 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: badgeColor.withOpacity(isDark ? 0.30 : 0.20),
                        ),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          color: badgeColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.72),
                    fontWeight: FontWeight.w700,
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

class _FieldLabel extends StatelessWidget {
  final ColorScheme cs;
  final String text;
  const _FieldLabel({required this.cs, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: cs.onSurface.withOpacity(0.88),
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final Widget child;

  const _InputCard({
    required this.cs,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white.withOpacity(0.72);
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}
