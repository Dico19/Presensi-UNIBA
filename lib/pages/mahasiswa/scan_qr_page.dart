import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../models/app_user.dart';
import '../../services/session_service.dart';
import '../../services/user_service.dart';

class ScanQrPage extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onExit;

  const ScanQrPage({
    super.key,
    required this.user,
    this.onExit,
  });

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> with WidgetsBindingObserver {
  final _db = FirebaseFirestore.instance;
  final SessionService _sessionService = SessionService();

  bool _handled = false;
  bool _busy = false;
  bool _disposed = false;

  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    returnImage: false,
  );

  late final AudioPlayer _beepPlayer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _beepPlayer = AudioPlayer()
      ..setReleaseMode(ReleaseMode.stop)
      ..setVolume(1.0);

    _safeStart();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _beepPlayer.dispose();
    super.dispose();
  }

  void _setBusy(bool v) {
    if (!mounted) return;
    setState(() => _busy = v);
  }

  Future<void> _safeStart() async {
    if (_disposed) return;
    try {
      await _controller.start();
    } catch (_) {}
  }

  Future<void> _safeStop() async {
    if (_disposed) return;
    try {
      await _controller.stop();
    } catch (_) {}
  }

  void _resetForNextScan() {
    _handled = false;
    _setBusy(false);
    _safeStart();
  }

  Future<void> _beepSuccess() async {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}

    try {
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  Future<void> _showAnimatedResult({
    required bool success,
    required String title,
    required String message,
  }) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final iconColor = success ? cs.primary : cs.error;
        final iconData = success ? Icons.check_circle : Icons.error;

        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) {
                  return Transform.scale(scale: scale, child: child);
                },
                child: Icon(iconData, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  String _cleanMsg(Object e) {
    var msg = e.toString().replaceFirst('Exception: ', '').trim();
    return msg.isEmpty ? 'Terjadi kesalahan. Coba lagi.' : msg;
  }

  String _friendlyFirebaseError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Akses ditolak.\nPastikan kamu sudah login dan terdaftar di kelas ini.';
      case 'not-found':
        return 'Data sesi tidak ditemukan.\nMinta dosen menampilkan QR terbaru.';
      case 'unavailable':
        return 'Koneksi bermasalah.\nCoba lagi beberapa saat ya.';
      default:
        return e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Terjadi kesalahan. Coba lagi.';
    }
  }

  Map<String, String> _parseQrPayload(String raw) {
    final dynamic decoded = jsonDecode(raw);
    if (decoded is! Map) throw Exception('QR tidak valid. Coba scan ulang.');

    final scheduleId = decoded['scheduleId']?.toString().trim() ?? '';
    final sessionId = decoded['sessionId']?.toString().trim() ?? '';
    final secret =
        (decoded['qrSecret'] ?? decoded['secret'])?.toString().trim() ?? '';

    if (scheduleId.isEmpty || sessionId.isEmpty) {
      throw Exception(
          'QR tidak valid.\nPastikan QR berasal dari sesi presensi dosen.');
    }

    return {'scheduleId': scheduleId, 'sessionId': sessionId, 'secret': secret};
  }

  Future<Map<String, dynamic>?> _getHistory(
      String uid, String historyId) async {
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('attendance_history')
        .doc(historyId)
        .get();
    if (!snap.exists) return null;
    return snap.data();
  }

  Future<void> _handle(String raw) async {
    if (_handled || _busy) return;
    _handled = true;
    _setBusy(true);

    try {
      if ((widget.user.role ?? '').toLowerCase() != 'mahasiswa') {
        throw Exception('Fitur scan QR hanya untuk mahasiswa.');
      }

      await _safeStop();

      final payload = _parseQrPayload(raw);
      final scheduleId = payload['scheduleId']!;
      final qrSessionId = payload['sessionId']!;
      final secret = payload['secret']!;

      // =======================================================
      // ✅ Step 1: cek sesi OPEN terbaru untuk schedule ini
      // =======================================================
      final openSessionId = await _sessionService.findOpenSessionId(scheduleId);

      // ✅ kalau tidak ada OPEN session, cek QR-nya mengarah ke sesi CLOSED?
      if (openSessionId == null) {
        try {
          final qrSession = await _sessionService.getSession(
            scheduleId: scheduleId,
            sessionId: qrSessionId,
          );

          final isOpenQr = (qrSession.isOpen == true) ||
              (qrSession.status.toLowerCase().trim() == 'open');

          if (!isOpenQr) {
            await _showAnimatedResult(
              success: false,
              title: 'Sesi sudah ditutup',
              message:
                  'Sesi presensi sudah ditutup oleh dosen.\nKamu tidak bisa presensi pada sesi ini.',
            );
            _resetForNextScan();
            return;
          }

          if (qrSession.endAt != null &&
              DateTime.now().isAfter(qrSession.endAt!)) {
            await _showAnimatedResult(
              success: false,
              title: 'Sesi berakhir',
              message:
                  'Sesi presensi sudah berakhir.\nSilakan hubungi dosen jika ada kendala.',
            );
            _resetForNextScan();
            return;
          }
        } catch (_) {
          // kalau session QR tidak ditemukan -> anggap belum dibuka / QR invalid
        }

        await _showAnimatedResult(
          success: false,
          title: 'Belum bisa presensi',
          message:
              'Sesi presensi belum dibuka oleh dosen.\nSilakan tunggu dosen membuka sesi.',
        );
        _resetForNextScan();
        return;
      }

      // QR lama / bukan sesi aktif
      if (openSessionId != qrSessionId) {
        await _showAnimatedResult(
          success: false,
          title: 'QR tidak berlaku',
          message:
              'QR ini bukan untuk sesi aktif saat ini.\nMinta dosen menampilkan QR terbaru.',
        );
        _resetForNextScan();
        return;
      }

      // =======================================================
      // ✅ Step 2: ambil session model
      // =======================================================
      final session = await _sessionService.getSession(
        scheduleId: scheduleId,
        sessionId: openSessionId,
      );

      // ✅ validasi secret jika dipakai
      if (secret.isNotEmpty) {
        final serverSecret = session.qrSecret.trim();
        if (serverSecret.isEmpty) {
          await _showAnimatedResult(
            success: false,
            title: 'QR tidak valid',
            message: 'Minta dosen menampilkan QR terbaru.',
          );
          _resetForNextScan();
          return;
        }
        if (serverSecret != secret) {
          await _showAnimatedResult(
            success: false,
            title: 'QR tidak berlaku',
            message: 'QR ini sudah tidak berlaku.\nScan QR terbaru dari dosen.',
          );
          _resetForNextScan();
          return;
        }
      }

      // =======================================================
      // ✅ Step 3: cek sesi open/closed/endAt
      // =======================================================
      final isOpen = (session.isOpen == true) ||
          (session.status.toLowerCase().trim() == 'open');

      if (!isOpen) {
        await _showAnimatedResult(
          success: false,
          title: 'Sesi sudah ditutup',
          message:
              'Sesi presensi sudah ditutup oleh dosen.\nKamu tidak bisa presensi pada sesi ini.',
        );
        _resetForNextScan();
        return;
      }

      if (session.endAt != null && DateTime.now().isAfter(session.endAt!)) {
        await _showAnimatedResult(
          success: false,
          title: 'Sesi berakhir',
          message:
              'Sesi presensi sudah berakhir.\nSilakan hubungi dosen jika ada kendala.',
        );
        _resetForNextScan();
        return;
      }

      // =======================================================
      // ✅ Step 4: cek membership kelas
      // =======================================================
      final classId = session.classId.trim().isNotEmpty
          ? session.classId.trim()
          : (widget.user.classId ?? '').trim();
      if (classId.isEmpty) {
        throw Exception('Kelas untuk sesi ini tidak ditemukan.');
      }

      final okMember = await UserService().isCurrentUserMemberOfClass(
        classId: classId,
      );

      if (!okMember) {
        throw Exception(
          'Kamu tidak terdaftar di kelas ini.\n'
          'Silakan hubungi dosen/admin untuk memastikan kamu masuk kelas yang benar.',
        );
      }

      // =======================================================
      // ✅ Step 5: cek history dulu
      // =======================================================
      final historyId = '${scheduleId}_$openSessionId';
      final existingHist = await _getHistory(widget.user.uid, historyId);
      final prevStatus =
          (existingHist?['status'] ?? '').toString().toLowerCase().trim();

      if (prevStatus == 'izin') {
        await _showAnimatedResult(
          success: false,
          title: 'Scan ditolak',
          message:
              'Kamu sudah izin pada sesi ini.\nPresensi QR tidak bisa dilakukan.',
        );
        _resetForNextScan();
        return;
      }

      if (prevStatus == 'hadir' || prevStatus == 'terlambat') {
        await _showAnimatedResult(
          success: false,
          title: 'Scan ditolak',
          message: 'Kamu sudah presensi pada sesi ini.',
        );
        _resetForNextScan();
        return;
      }

      // =======================================================
      // ✅ Step 6: submit scan
      // =======================================================
      final finalStatus = await _sessionService.submitScanAttendance(
        scheduleId: scheduleId,
        sessionId: openSessionId,
        uid: widget.user.uid,
        name: widget.user.name,
        nim: widget.user.nim ?? '',
        method: 'qr',
      );

      // =======================================================
      // ✅ Step 7: update history user
      // =======================================================
      final histRef = _db
          .collection('users')
          .doc(widget.user.uid)
          .collection('attendance_history')
          .doc(historyId);

      final baseData = <String, dynamic>{
        'scheduleId': scheduleId,
        'sessionId': openSessionId,
        'classId': classId,
        'courseName': session.courseName,
        'courseCode': session.courseCode,
        'className': session.className,
        'updatedAt': FieldValue.serverTimestamp(),
        'scannedAt': FieldValue.serverTimestamp(),
      };

      if (existingHist == null) {
        await histRef.set({
          ...baseData,
          'status': finalStatus,
          'method': 'qr',
          'eventAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        await histRef.set({
          ...baseData,
          'method': (existingHist['method'] ?? 'qr'),
          'status': (existingHist['status'] ?? finalStatus),
          if (existingHist['eventAt'] == null)
            'eventAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!mounted) return;

      await _beepSuccess();
      await _showAnimatedResult(
        success: true,
        title: 'Presensi berhasil ✅',
        message: 'Status kamu: ${finalStatus.toUpperCase()}',
      );

      _resetForNextScan();
    } on FirebaseException catch (e) {
      await _showAnimatedResult(
        success: false,
        title: 'Gagal',
        message: _friendlyFirebaseError(e),
      );
      _resetForNextScan();
    } catch (e) {
      await _showAnimatedResult(
        success: false,
        title: 'Gagal',
        message: _cleanMsg(e),
      );
      _resetForNextScan();
    }
  }

  @override
  void deactivate() {
    _safeStop();
    super.deactivate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _safeStop();
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) _safeStart();
    }
  }

  Future<void> _exitPage() async {
    await _safeStop();

    if (widget.onExit != null) {
      widget.onExit!();
      return;
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return WillPopScope(
      onWillPop: () async {
        await _exitPage();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
            child: Column(
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      onPressed: _exitPage,
                      icon: const Icon(Icons.arrow_back),
                      color: cs.onPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Scan QR Presensi',
                        style: TextStyle(
                          color: cs.onPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(
                        children: [
                          MobileScanner(
                            controller: _controller,
                            onDetect: (capture) {
                              final codes = capture.barcodes;
                              if (codes.isEmpty) return;
                              final raw = codes.first.rawValue;
                              if (raw == null || raw.trim().isEmpty) return;
                              _handle(raw);
                            },
                          ),
                          if (_busy)
                            Container(
                              color: Colors.black.withOpacity(0.25),
                              child: const Center(
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 3),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: Text(
                    'Arahkan kamera ke QR sesi aktif dosen.\n'
                    'Jika sesi belum dibuka / sudah ditutup atau kamu sudah izin/presensi, scan akan ditolak.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: cs.onPrimary.withOpacity(0.92),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
