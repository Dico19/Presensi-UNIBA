import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // kontrol “wah” tapi tetap aman dibaca
    final dim = isDark ? 0.10 : 0.06;
    final vignette = isDark ? 0.28 : 0.18;

    return Stack(
      children: [
        // ===== BASE GRADIENT (lebih smooth, tidak “patah”) =====
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cs.primary.withOpacity(0.98),
                  cs.primary.withOpacity(0.62),
                  cs.secondary.withOpacity(0.55),
                  cs.secondary.withOpacity(0.92),
                ],
                stops: const [0.0, 0.45, 0.72, 1.0],
              ),
            ),
          ),
        ),

        // ===== RADIAL HIGHLIGHT (atas kiri) =====
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.85, -0.78),
                radius: 0.85,
                colors: [
                  Colors.white.withOpacity(isDark ? 0.10 : 0.26),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
        ),

        // ===== RADIAL HIGHLIGHT (bawah kanan) =====
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.85, 0.90),
                radius: 0.95,
                colors: [
                  cs.primary.withOpacity(isDark ? 0.20 : 0.16),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
        ),

        // ===== DECOR BLOBS (lebih premium + halus) =====
        Positioned(
          top: -140,
          left: -120,
          child: _Blob(
            size: 360,
            color: cs.secondary.withOpacity(isDark ? 0.20 : 0.26),
            soft: true,
          ),
        ),
        Positioned(
          bottom: -170,
          right: -140,
          child: _Blob(
            size: 420,
            color: cs.primary.withOpacity(isDark ? 0.22 : 0.20),
            soft: true,
          ),
        ),
        Positioned(
          top: 120,
          right: -120,
          child: _Blob(
            size: 260,
            color: Colors.white.withOpacity(isDark ? 0.06 : 0.10),
            soft: true,
          ),
        ),

        // ===== SUBTLE PATTERN (bintik halus biar “mahal”) =====
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _DotPatternPainter(
                color: Colors.white.withOpacity(isDark ? 0.045 : 0.06),
                step: 26,
                radius: 1.2,
              ),
            ),
          ),
        ),

        // ===== DIM + VIGNETTE (biar kontras konten aman) =====
        Positioned.fill(
          child: Container(color: Colors.black.withOpacity(dim)),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.05,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(vignette),
                ],
                stops: const [0.60, 1.0],
              ),
            ),
          ),
        ),

        SafeArea(child: child),
      ],
    );
  }
}

/* =========================
   Blob soft
   ========================= */

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  final bool soft;

  const _Blob({
    required this.size,
    required this.color,
    this.soft = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: soft
              ? [color, Colors.transparent]
              : [color, color.withOpacity(0.0)],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }
}

/* =========================
   Dot pattern painter
   ========================= */

class _DotPatternPainter extends CustomPainter {
  final Color color;
  final double step;
  final double radius;

  _DotPatternPainter({
    required this.color,
    required this.step,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double y = 0; y < size.height; y += step) {
      for (double x = 0; x < size.width; x += step) {
        // bikin gridnya gak terlalu “kaku”
        final dx = (y ~/ step) % 2 == 0 ? x : x + step / 2;
        if (dx >= 0 && dx <= size.width) {
          canvas.drawCircle(Offset(dx, y), radius, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotPatternPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.step != step ||
        oldDelegate.radius != radius;
  }
}
