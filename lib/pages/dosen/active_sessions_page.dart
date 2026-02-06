import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/session.dart';
import '../../services/session_service.dart';
import 'session_qr_page.dart';

class ActiveSessionsPage extends StatefulWidget {
  final String lecturerId;

  /// tetap ada param biar tidak nge-break caller lama,
  /// tapi sekarang diabaikan (tidak ada tab izin).
  final bool showIzinTab;

  final void Function(Session session)? onOpenQr;

  const ActiveSessionsPage({
    super.key,
    required this.lecturerId,
    this.showIzinTab = false,
    this.onOpenQr,
  });

  @override
  State<ActiveSessionsPage> createState() => _ActiveSessionsPageState();
}

class _ActiveSessionsPageState extends State<ActiveSessionsPage> {
  final SessionService _service = SessionService();
  String? _closingSessionId;
  bool _didAutoClose = false;

  @override
  void initState() {
    super.initState();

    // ✅ Auto-close session yang sudah lewat jamnya (client-side)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_didAutoClose) return;
      _didAutoClose = true;

      try {
        final closed = await _service.autoCloseExpiredOpenSessions(
          lecturerId: widget.lecturerId,
        );

        if (!mounted) return;
        if (closed > 0) _toast('Menutup otomatis $closed sesi kedaluwarsa.');
      } catch (_) {
        // ignore
      }
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _handleOpenQr(Session s) async {
    if (widget.onOpenQr != null) {
      widget.onOpenQr!(s);
      return;
    }

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionQrPage(
          schedule: s.toSchedule(),
          lecturerId: widget.lecturerId,
          lecturerName: s.lecturerName,
        ),
      ),
    );

    // kalau perlu refresh UI setelah balik dari QR
    if (mounted) setState(() {});
  }

  Future<void> _handleClose(Session s) async {
    if (_closingSessionId != null) return;

    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Tutup sesi?'),
        content: Text(
          'Sesi "${s.courseName}" akan ditutup.\nMahasiswa tidak bisa presensi lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => _closingSessionId = s.id);

    try {
      await _service.closeSession(
        scheduleId: s.scheduleId,
        sessionId: s.id,
      );
      _toast('Sesi berhasil ditutup.');
    } catch (e) {
      _toast('Gagal menutup sesi: $e');
    } finally {
      if (mounted) setState(() => _closingSessionId = null);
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      color: cs.onPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Sesi Aktif',
                        style: TextStyle(
                          color: cs.onPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(child: _buildSessionsTab(cs)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionsTab(ColorScheme cs) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.streamOpenSessionsForLecturer(widget.lecturerId),
      builder: (context, snap) {
        if (snap.hasError) {
          return const _ErrorCard(
            title: 'Tidak bisa memuat sesi.',
            subtitle: 'Akses Firestore ditolak (permission) / butuh index.\n'
                'Pastikan query: lecturerId + isOpen, dan buat index jika diminta.',
          );
        }

        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? const [];
        final items = docs.map((d) => Session.fromDoc(d)).toList();

        if (items.isEmpty) {
          return const _EmptyCard(text: 'Belum ada sesi aktif.');
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final s = items[i];
            final endAt = s.endAt;
            final isClosing = _closingSessionId == s.id;

            return _GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.courseName,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.className} • ${s.courseCode}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface.withOpacity(0.70),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _pill('AKTIF', cs.secondary.withOpacity(0.16),
                          cs.secondary),
                      if (endAt != null)
                        _pill(
                          'Tutup ${endAt.hour.toString().padLeft(2, '0')}:${endAt.minute.toString().padLeft(2, '0')}',
                          cs.primary.withOpacity(0.12),
                          cs.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _handleOpenQr(s),
                          icon: const Icon(Icons.qr_code_2),
                          label: const Text('Buka QR'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: cs.primary,
                            foregroundColor: cs.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle:
                                const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cs.error,
                          foregroundColor: cs.onError,
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        onPressed: isClosing ? null : () => _handleClose(s),
                        icon: isClosing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.stop_circle_outlined),
                        label: Text(isClosing ? '...' : 'Tutup'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static Widget _pill(String t, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        t,
        style: TextStyle(fontWeight: FontWeight.w900, color: fg),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.86),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.7)),
      ),
      child: child,
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;
  const _EmptyCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.86),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String title;
  final String subtitle;
  const _ErrorCard({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.90),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, color: cs.error, size: 34),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
