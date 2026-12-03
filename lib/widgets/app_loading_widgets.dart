import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ১. স্প্ল্যাশ স্ক্রিনের জন্য ১% থেকে ১০০% প্রগ্রেস বার লোডার
class SplashPercentBarLoader extends StatelessWidget {
  final int percentage; // 0 থেকে 100
  final String label;

  const SplashPercentBarLoader({
    super.key,
    required this.percentage,
    this.label = 'LOADING...',
  });

  @override
  Widget build(BuildContext context) {
    final int clampedPercent = percentage.clamp(0, 100);
    final double progress = clampedPercent / 100.0;

    return SizedBox(
      width: 220,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              Text(
                '$clampedPercent%',
                style: const TextStyle(
                  color: Color(0xFF4FC3F7),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            height: 16,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1628).withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white70, width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double maxFillW = constraints.maxWidth;
                final double fillW = maxFillW * progress;

                return Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    width: fillW,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF00E5FF),
                          Color(0xFF1976D2),
                          Color(0xFF0D47A1),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// ২. অন্যান্য লোডিংয়ের জন্য গোল গ্লোয়িং ডটস রিং লোডার (যেকোনো জায়গায় কল করার জন্য)
class GlowRingLoader extends StatefulWidget {
  final double size;
  final String text;
  final Color activeColor;

  const GlowRingLoader({
    super.key,
    this.size = 110,
    this.text = 'LOADING',
    this.activeColor = const Color(0xFF00B0FF),
  });

  /// ডায়ালগ হিসেবে যেকোনো জায়গা থেকে সহজে দেখানোর হেল্পার
  static Future<void> show(
    BuildContext context, {
    String text = 'LOADING',
    double size = 110,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (_) => Center(
        child: GlowRingLoader(text: text, size: size),
      ),
    );
  }

  /// ডায়ালগ বন্ধ করার হেল্পার
  static void hide(BuildContext context) {
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  State<GlowRingLoader> createState() => _GlowRingLoaderState();
}

class _GlowRingLoaderState extends State<GlowRingLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (_, __) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _GlowDotsPainter(
                  progress: _controller.value,
                  color: widget.activeColor,
                ),
              );
            },
          ),
          Text(
            widget.text,
            style: TextStyle(
              color: widget.activeColor.withOpacity(0.92),
              fontSize: widget.size * 0.11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              shadows: [
                Shadow(
                  color: widget.activeColor.withOpacity(0.7),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowDotsPainter extends CustomPainter {
  final double progress;
  final Color color;

  _GlowDotsPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const int dotCount = 28;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) / 2) - 8;

    for (int i = 0; i < dotCount; i++) {
      // ঘড়ির কাঁটার বিপরীতে বা অনুকূলে ট্রেইল তৈরি করা হচ্ছে
      final double fraction = i / dotCount;
      final double angle = -math.pi / 2 + (fraction * 2 * math.pi);

      // progress অনুযায়ী উজ্জ্বলতার ধাপ
      double tail = (progress - fraction) % 1.0;
      if (tail < 0) tail += 1.0;

      // শেষের দিকের ডটগুলো সবচেয়ে উজ্জ্বল (দ্বিতীয় ছবির মতো গ্লো)
      final double intensity = math.pow(1.0 - tail, 2.2).toDouble();
      final double dotRadius = 1.6 + (intensity * 2.5);

      final Offset dotPos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );

      if (intensity > 0.25) {
        final Paint glowPaint = Paint()
          ..color = color.withOpacity((intensity * 0.55).clamp(0.0, 0.7))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
        canvas.drawCircle(dotPos, dotRadius * 2.2, glowPaint);
      }

      final Paint dotPaint = Paint()
        ..color = color.withOpacity((0.18 + intensity * 0.82).clamp(0.18, 1.0));
      canvas.drawCircle(dotPos, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlowDotsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}