import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/schedule.dart';
import '../../models/session.dart';
import '../../services/session_service.dart';

class SessionQrPage extends StatefulWidget {
  final Schedule schedule;

  // WAJIB: untuk filter query open session (rules-friendly)
  final String lecturerId;
  final String lecturerName;

  const SessionQrPage({
    super.key,
    required this.schedule,
    required this.lecturerId,
    required this.lecturerName,
  });

  @override
  State<SessionQrPage> createState() => _SessionQrPageState();
}

class _SessionQrPageState extends State<SessionQrPage> {
  final _svc = SessionService();

  bool _loading = true;
  bool _opening = false;
  bool _closing = false;

  String? _sessionId;
  String? _qrPayload;
  Session? _session;

  Timer? _autoCloseTimer;

  static const int _allowBeforeMinutes = 10;

  bool _isScheduleActive(Schedule s) {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;

    // ✅ Pakai dayIndex (1..7) yang sudah normalized
    if (s.dayIndex != now.weekday) return false;

    final startWindow = (s.startMinute - _allowBeforeMinutes).clamp(0, 24 * 60);
    return nowMin >= startWindow && nowMin <= s.endMinute;
  }

  String _buildQrPayload(Session s) {
    // ✅ ScanQrPage final membaca:
    // {"scheduleId":"...","sessionId":"...","secret":"..."}
    final secret = (s.qrSecret).trim();
    return jsonEncode({
      'scheduleId': widget.schedule.id,
      'sessionId': s.id,
      'secret': secret,
    });
  }

  void _setupAutoCloseIfNeeded(Session s) {
    _autoCloseTimer?.cancel();

    final endAt = s.endAt;
    if (endAt == null) return;

    final diff = endAt.difference(DateTime.now());

    // kalau sudah lewat endAt -> langsung tutup
    if (diff.isNegative) {
      if (s.isOpen && _sessionId != null) {
        _close(auto: true);
      }
      return;
    }

    _autoCloseTimer = Timer(diff, () {
      if (!mounted) return;
      if (_sessionId != null) _close(auto: true);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadOpenSessionIfAny();
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOpenSessionIfAny() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      // ✅ filter lecturerId supaya rules aman (dan gak ambil sesi dosen lain)
      final openId = await _svc.getOpenSessionForSchedule(
        widget.schedule.id,
        lecturerId: widget.lecturerId,
      );

      if (openId == null) {
        if (!mounted) return;
        setState(() {
          _sessionId = null;
          _qrPayload = null;
          _session = null;
        });
        return;
      }

      final openSession = await _svc.getSession(
        scheduleId: widget.schedule.id,
        sessionId: openId,
      );

      // (opsional safety) kalau ternyata sudah closed (harusnya tidak, karena query isOpen true)
      final isOpen = (openSession.isOpen == true) ||
          openSession.status.toLowerCase() == 'open';
      if (!isOpen) {
        if (!mounted) return;
        setState(() {
          _sessionId = null;
          _qrPayload = null;
          _session = null;
        });
        return;
      }

      final payload = _buildQrPayload(openSession);

      if (!mounted) return;
      setState(() {
        _sessionId = openSession.id;
        _qrPayload = payload;
        _session = openSession;
      });

      _setupAutoCloseIfNeeded(openSession);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal cek sesi aktif: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open() async {
    if (_opening) return;

    // ✅ kalau sudah ada sesi open -> jangan buat baru
    if (_qrPayload != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi sudah dibuka. QR masih aktif ✅')),
      );
      return;
    }

    // ✅ hanya boleh jika jadwal aktif (dayIndex + toleransi -10 menit)
    if (!_isScheduleActive(widget.schedule)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum jam jadwal / sudah lewat.')),
      );
      return;
    }

    setState(() => _opening = true);

    try {
      final ref = await _svc.openSession(
        schedule: widget.schedule,
        lecturerId: widget.lecturerId,
        lecturerName: widget.lecturerName,
        lateAfterMinutes: 10,
        allowBeforeMinutes: 10,
        allowAfterMinutes: 0,
        enforceDayMatch: true,
      );

      final session = await _svc.getSession(
        scheduleId: widget.schedule.id,
        sessionId: ref.id,
      );

      final payload = _buildQrPayload(session);

      if (!mounted) return;
      setState(() {
        _sessionId = session.id;
        _qrPayload = payload;
        _session = session;
      });

      _setupAutoCloseIfNeeded(session);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi berhasil dibuka ✅')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal buka sesi: $e')));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _close({bool auto = false}) async {
    if (_closing) return;
    if (_sessionId == null) return;

    setState(() => _closing = true);

    try {
      await _svc.closeSession(
        scheduleId: widget.schedule.id,
        sessionId: _sessionId!,
      );

      _autoCloseTimer?.cancel();

      if (!mounted) return;
      setState(() {
        _sessionId = null;
        _qrPayload = null;
        _session = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auto ? 'Sesi otomatis ditutup ✅' : 'Sesi ditutup ✅'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal tutup sesi: $e')),
      );
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      color: cs.onPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sesi Absensi • QR',
                        style: TextStyle(
                          color: cs.onPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _loading ? null : _loadOpenSessionIfAny,
                      icon: const Icon(Icons.refresh),
                      color: cs.onPrimary.withOpacity(0.92),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: _loading
                        ? const CircularProgressIndicator()
                        : _qrPayload == null
                            ? _buildClosedState(cs)
                            : _buildOpenState(cs),
                  ),
                ),
                const SizedBox(height: 12),
                if (_session != null && _session!.endAt != null)
                  Text(
                    'Otomatis tutup: ${_session!.endAt!.hour.toString().padLeft(2, '0')}:${_session!.endAt!.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: cs.onPrimary.withOpacity(0.85),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClosedState(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.86),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.schedule.courseName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: cs.onSurface,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.schedule.day} • ${widget.schedule.startTime} - ${widget.schedule.endTime}',
            style: TextStyle(
              color: cs.onSurface.withOpacity(0.72),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _opening ? null : _open,
            icon: const Icon(Icons.qr_code_2),
            label: Text(_opening ? 'Membuka...' : 'Buka Sesi & Generate QR'),
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenState(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.86),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QR Sesi Aktif ✅',
            style: TextStyle(
              color: cs.onSurface,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 12),
          QrImageView(
            data: _qrPayload!,
            size: 230,
            backgroundColor: Colors.white,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _closing ? null : () => _close(auto: false),
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(_closing ? 'Menutup...' : 'Tutup Sesi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
