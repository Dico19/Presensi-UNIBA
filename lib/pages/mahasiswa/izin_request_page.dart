import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../services/session_service.dart';

class IzinRequestPage extends StatefulWidget {
  final AppUser user;
  final Schedule schedule;

  const IzinRequestPage({
    super.key,
    required this.user,
    required this.schedule,
  });

  @override
  State<IzinRequestPage> createState() => _IzinRequestPageState();
}

class _IzinRequestPageState extends State<IzinRequestPage> {
  final _db = FirebaseFirestore.instance;
  final _reasonC = TextEditingController();
  final _sessionService = SessionService();

  bool _saving = false;

  @override
  void dispose() {
    _reasonC.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _friendlyError(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Akses ditolak. Pastikan kamu terdaftar di kelas ini.';
        case 'unavailable':
          return 'Koneksi bermasalah. Coba lagi ya.';
        case 'not-found':
          return 'Data tidak ditemukan.';
        default:
          return e.message ?? 'Terjadi kesalahan. Coba lagi.';
      }
    }
    var msg = e.toString().replaceFirst('Exception: ', '').trim();
    return msg.isEmpty ? 'Terjadi kesalahan. Coba lagi.' : msg;
  }

  /// izin hanya boleh: HARI INI & (start-10) s/d end
  bool _withinIzinWindow(Schedule s, DateTime now) {
    if (s.dayIndex != now.weekday) return false;
    final nowMin = now.hour * 60 + now.minute;
    final startWindow = (s.startMinute - 10).clamp(0, 24 * 60);
    return nowMin >= startWindow && nowMin <= s.endMinute;
  }

  Future<void> _submit() async {
    if (_saving) return;

    if ((widget.user.role ?? '').toLowerCase() != 'mahasiswa') {
      _toast('Hanya mahasiswa yang dapat mengajukan izin.');
      return;
    }

    final reason = _reasonC.text.trim();
    if (reason.length < 5) {
      _toast('Alasan minimal 5 karakter.');
      return;
    }

    setState(() => _saving = true);

    try {
      final scheduleId = widget.schedule.id.trim();
      if (scheduleId.isEmpty) throw Exception('Jadwal tidak valid.');

      final now = DateTime.now();
      if (!_withinIzinWindow(widget.schedule, now)) {
        throw Exception(
          'Izin hanya bisa diajukan saat jam jadwal berlangsung '
          '(mulai 10 menit sebelum sampai selesai).',
        );
      }

      // WAJIB: harus ada sesi OPEN (dosen sudah buka)
      final openSessionId = await _sessionService.findOpenSessionId(scheduleId);
      if (openSessionId == null) {
        throw Exception('Sesi presensi belum dibuka oleh dosen.');
      }

      // ✅ LANGSUNG IZIN (tanpa pending)
      await _sessionService.submitIzin(
        scheduleId: scheduleId,
        sessionId: openSessionId,
        uid: widget.user.uid,
        name: widget.user.name,
        nim: widget.user.nim ?? '',
        reason: reason,
      );

      // ✅ Simpan history mahasiswa (muncul di Riwayat)
      final histId = '${scheduleId}_$openSessionId';
      final safeClassId = widget.schedule.classId.isNotEmpty
          ? widget.schedule.classId
          : (widget.user.classId ?? '');

      await _db
          .collection('users')
          .doc(widget.user.uid)
          .collection('attendance_history')
          .doc(histId)
          .set({
        'scheduleId': scheduleId,
        'sessionId': openSessionId,
        'courseName': widget.schedule.courseName,
        'courseCode': widget.schedule.courseCode,
        'classId': safeClassId,
        'className': widget.schedule.className,
        'lecturerId': widget.schedule.lecturerId,
        'lecturerName': widget.schedule.lecturerName,
        'dayIndex': widget.schedule.dayIndex,
        'startMinute': widget.schedule.startMinute,
        'endMinute': widget.schedule.endMinute,
        'status': 'izin',
        'method': 'izin',
        'reason': reason,
        'eventAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      _toast('Izin berhasil dikirim ✅');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _toast(_friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true, // ✅ biar aman saat keyboard muncul
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              cs.primary.withOpacity(0.96),
              cs.primary.withOpacity(0.70),
              cs.secondary.withOpacity(0.55),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: _Glass(
              radius: 22,
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ===== Topbar (matching theme) =====
                      Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: cs.surface.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Kembali',
                              icon: Icon(Icons.arrow_back, color: cs.onSurface),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const Expanded(
                              child: Center(
                                child: Text(
                                  'Ajukan Izin',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: cs.secondary.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: const Text(
                                'UNIBA',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ===== Header info (schedule card) =====
                      _InfoCard(schedule: widget.schedule),

                      const SizedBox(height: 12),

                      // ===== Input card =====
                      _Glass(
                        radius: 18,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: cs.secondary.withOpacity(0.16),
                                    border:
                                        Border.all(color: cs.outlineVariant),
                                  ),
                                  child: Icon(Icons.article_outlined,
                                      color: cs.secondary),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Alasan izin',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Tulis alasan yang jelas dan sopan.',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurface.withOpacity(0.65),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _reasonC,
                              minLines: 4,
                              maxLines: 6,
                              textInputAction: TextInputAction.newline,
                              decoration: InputDecoration(
                                hintText:
                                    'Contoh: sakit / keperluan mendesak / dll.',
                                filled: true,
                                fillColor: Colors.transparent,
                                contentPadding: const EdgeInsets.all(12),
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
                                  borderSide: BorderSide(
                                    color: cs.primary.withOpacity(0.55),
                                    width: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: cs.onSurface.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.info_outline,
                                      size: 18,
                                      color: cs.onSurface.withOpacity(0.75)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Catatan: tombol kirim aktif hanya saat sesi presensi dibuka oleh dosen.',
                                      style: TextStyle(
                                        color: cs.onSurface.withOpacity(0.70),
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        height: 1.25,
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

                      // ===== Submit button (primary pill) =====
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _submit,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(
                            _saving ? 'Mengirim...' : 'Kirim Izin',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.secondary,
                            foregroundColor: cs.onSecondary,
                            disabledBackgroundColor:
                                cs.onSurface.withOpacity(0.10),
                            disabledForegroundColor:
                                cs.onSurface.withOpacity(0.45),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // ===== Secondary action =====
                      OutlinedButton.icon(
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text(
                          'Batal',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          side: BorderSide(color: cs.outlineVariant),
                          foregroundColor: cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Schedule schedule;
  const _InfoCard({required this.schedule});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return _Glass(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: cs.primary.withOpacity(0.12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Icon(Icons.menu_book_rounded, color: cs.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${schedule.className} • ${schedule.lecturerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.70),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                icon: Icons.calendar_today_rounded,
                text: schedule.day,
              ),
              _Pill(
                icon: Icons.schedule_rounded,
                text: '${schedule.startTime} - ${schedule.endTime}',
              ),
              if ((schedule.room ?? '').trim().isNotEmpty)
                _Pill(
                  icon: Icons.meeting_room_rounded,
                  text: (schedule.room ?? '').trim(),
                ),
              if ((schedule.location ?? '').trim().isNotEmpty)
                _Pill(
                  icon: Icons.location_on_rounded,
                  text: (schedule.location ?? '').trim(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurface.withOpacity(0.85)),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: cs.onSurface.withOpacity(0.85),
            ),
          ),
        ],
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

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0E1A30).withOpacity(0.72)
                : Colors.white.withOpacity(0.78),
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
        ),
      ),
    );
  }
}
