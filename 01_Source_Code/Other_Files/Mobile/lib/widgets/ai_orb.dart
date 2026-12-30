import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AiOrbStyle { mascot, voiceAura, mini }

enum VoiceOrbState { idle, listening, thinking, speaking }

class AiOrbWidget extends StatefulWidget {
  final double size;
  final AiOrbStyle style;
  final VoiceOrbState voiceState;
  final bool showShadow;

  const AiOrbWidget({
    super.key,
    this.size = 170,
    this.style = AiOrbStyle.mascot,
    this.voiceState = VoiceOrbState.idle,
    this.showShadow = true,
  });

  @override
  State<AiOrbWidget> createState() => _AiOrbWidgetState();
}

class _AiOrbWidgetState extends State<AiOrbWidget> with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _spinCtrl;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _spinCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.style == AiOrbStyle.mini) {
      return _buildMiniOrb(widget.size);
    }
    if (widget.style == AiOrbStyle.voiceAura) {
      return _buildVoiceAuraOrb();
    }
    return _buildMascotOrb();
  }

  Widget _buildMiniOrb(double s) {
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: widget.showShadow
            ? [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.25),
                  blurRadius: s * 0.45,
                  offset: Offset(0, s * 0.14),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        size: Size(s, s),
        painter: _IridescentOrbPainter(
          phase: 0.25,
          showEyes: true,
          eyeScale: 0.85,
        ),
      ),
    );
  }

  Widget _buildMascotOrb() {
    return AnimatedBuilder(
      animation: Listenable.merge([_floatCtrl, _spinCtrl, _pulseCtrl]),
      builder: (context, _) {
        final floatOffset = math.sin(_floatCtrl.value * math.pi) * -10;
        final blinkWave = math.sin(_floatCtrl.value * math.pi * 2);
        final eyeScaleY = blinkWave > 0.96 ? 0.2 : 1.0;

        return SizedBox(
          width: widget.size * 1.25,
          height: widget.size * 1.38,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ambient soft colored floor shadow (matching Images 1 & 2)
              if (widget.showShadow)
                Positioned(
                  bottom: widget.size * 0.05,
                  child: Container(
                    width: widget.size * (0.72 - _floatCtrl.value * 0.08),
                    height: widget.size * 0.2,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.lavenderGlow.withValues(alpha: 0.52),
                          blurRadius: 34,
                          spreadRadius: 8,
                        ),
                        BoxShadow(
                          color: AppColors.magenta.withValues(alpha: 0.22),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              // Floating glossy 3D orb
              Transform.translate(
                offset: Offset(0, floatOffset - widget.size * 0.07),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.violet.withValues(alpha: 0.26),
                        blurRadius: 38,
                        offset: const Offset(0, 14),
                      ),
                      BoxShadow(
                        color: AppColors.coral.withValues(alpha: 0.24),
                        blurRadius: 30,
                        offset: const Offset(-10, 18),
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _IridescentOrbPainter(
                      phase: _spinCtrl.value,
                      showEyes: true,
                      eyeScale: eyeScaleY,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVoiceAuraOrb() {
    return AnimatedBuilder(
      animation: Listenable.merge([_spinCtrl, _pulseCtrl]),
      builder: (context, _) {
        final isActive = widget.voiceState == VoiceOrbState.listening ||
            widget.voiceState == VoiceOrbState.speaking;
        final isThinking = widget.voiceState == VoiceOrbState.thinking;
        final pulse = _pulseCtrl.value;
        final scale = isActive
            ? 1.0 + pulse * 0.11
            : (isThinking ? 0.96 + pulse * 0.08 : 0.97 + pulse * 0.04);

        return SizedBox(
          width: widget.size * 1.45,
          height: widget.size * 1.45,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer translucent ripple rings (matching Image 3)
              for (int i = 0; i < 3; i++)
                Transform.scale(
                  scale: 0.95 + i * 0.16 + (isActive ? pulse * 0.12 : pulse * 0.04),
                  child: Container(
                    width: widget.size * 1.02,
                    height: widget.size * 1.02,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.magenta.withValues(alpha: isActive ? 0.09 - i * 0.025 : 0.05 - i * 0.012),
                          AppColors.violet.withValues(alpha: isActive ? 0.08 - i * 0.02 : 0.04 - i * 0.01),
                          Colors.transparent,
                        ],
                      ),
                      border: Border.all(
                        color: (i == 0 ? AppColors.magenta : AppColors.violet)
                            .withValues(alpha: isActive ? 0.16 - i * 0.04 : 0.07 - i * 0.015),
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              // Rotating translucent petal core (dreamy Chatia-style orb!)
              Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CustomPaint(
                    painter: _VoicePetalOrbPainter(
                      phase: _spinCtrl.value * (isThinking ? 2.4 : (isActive ? 1.6 : 0.8)),
                      pulse: pulse,
                      state: widget.voiceState,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _IridescentOrbPainter extends CustomPainter {
  final double phase;
  final bool showEyes;
  final double eyeScale;

  _IridescentOrbPainter({
    required this.phase,
    required this.showEyes,
    required this.eyeScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Clip to smooth sphere
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    // Base soft lavender-pink sphere
    final basePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.25, -0.35),
        radius: 1.15,
        colors: [
          Color(0xFFEEE8FF),
          Color(0xFFC084FC),
          Color(0xFF9D348B),
          Color(0xFFFF7A5C),
        ],
        stops: [0.0, 0.36, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, basePaint);

    // Animated swirling violet lobe
    final angle = phase * math.pi * 2;
    final lobe1Center = Offset(
      center.dx + math.cos(angle) * radius * 0.28,
      center.dy + math.sin(angle) * radius * 0.22 - radius * 0.15,
    );
    canvas.drawCircle(
      lobe1Center,
      radius * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF7C3AED).withValues(alpha: 0.72),
            const Color(0xFF6366F1).withValues(alpha: 0.15),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: lobe1Center, radius: radius * 0.72)),
    );

    // Warm coral-peach bottom glow lobe
    final lobe2Center = Offset(
      center.dx - math.sin(angle) * radius * 0.25 - radius * 0.16,
      center.dy + radius * 0.38,
    );
    canvas.drawCircle(
      lobe2Center,
      radius * 0.68,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF7B54).withValues(alpha: 0.92),
            const Color(0xFFEC4899).withValues(alpha: 0.38),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: lobe2Center, radius: radius * 0.68)),
    );

    // Soft rose-pink mid swirl
    final lobe3Center = Offset(
      center.dx + math.sin(angle) * radius * 0.2 + radius * 0.25,
      center.dy + radius * 0.18,
    );
    canvas.drawCircle(
      lobe3Center,
      radius * 0.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF472B6).withValues(alpha: 0.66),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: lobe3Center, radius: radius * 0.6)),
    );

    // Specular glossy top-left highlight for real 3D glass look
    final highlightCenter = Offset(center.dx - radius * 0.32, center.dy - radius * 0.38);
    canvas.drawOval(
      Rect.fromCenter(
        center: highlightCenter,
        width: radius * 0.85,
        height: radius * 0.45,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.75),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCenter(center: highlightCenter, width: radius * 0.85, height: radius * 0.45),
        ),
    );

    // Cute subtle white inner rim
    canvas.drawCircle(
      center,
      radius - 1.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.65),
            Colors.white.withValues(alpha: 0.12),
            const Color(0xFFFFD6C9).withValues(alpha: 0.5),
          ],
        ).createShader(rect),
    );

    // Expressive glowing cute eyes (like Images 1 & 2 mascot!)
    if (showEyes) {
      final eyeOffsetX = radius * 0.24;
      final eyeY = center.dy - radius * 0.08;
      final eyeW = radius * 0.16;
      final eyeH = radius * 0.26 * eyeScale.clamp(0.18, 1.0);

      for (final side in [-1.0, 1.0]) {
        final ex = center.dx + side * eyeOffsetX;
        final path = Path()
          ..moveTo(ex, eyeY - eyeH * 0.58)
          ..quadraticBezierTo(ex + eyeW * 0.68, eyeY + eyeH * 0.15, ex + eyeW * 0.52, eyeY + eyeH * 0.55)
          ..quadraticBezierTo(ex, eyeY + eyeH * 0.25, ex - eyeW * 0.52, eyeY + eyeH * 0.55)
          ..quadraticBezierTo(ex - eyeW * 0.68, eyeY + eyeH * 0.15, ex, eyeY - eyeH * 0.58)
          ..close();

        // Eye outer glow
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.45)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.09),
        );
        // Crisp bright eye
        canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.96));
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IridescentOrbPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.eyeScale != eyeScale;
  }
}

class _VoicePetalOrbPainter extends CustomPainter {
  final double phase;
  final double pulse;
  final VoiceOrbState state;

  _VoicePetalOrbPainter({
    required this.phase,
    required this.pulse,
    required this.state,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Outer dreamy pink-violet glowing disc
    canvas.drawCircle(
      center,
      radius * 0.96,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.95),
            const Color(0xFFFCE7F3).withValues(alpha: 0.92),
            const Color(0xFFF472B6).withValues(alpha: 0.45),
            const Color(0xFFC4B5FD).withValues(alpha: 0.22),
          ],
          stops: const [0.0, 0.52, 0.84, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: radius * 0.88)));

    // 4 overlapping softly rotated petal blobs (matching Image 3!)
    final petalColors = [
      const Color(0xFF9333EA).withValues(alpha: 0.28),
      const Color(0xFFEC4899).withValues(alpha: 0.30),
      const Color(0xFF6366F1).withValues(alpha: 0.24),
      const Color(0xFFFF8C69).withValues(alpha: 0.32),
    ];

    for (int i = 0; i < 4; i++) {
      final a = phase * math.pi * 2 + (i * math.pi / 2);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(a);
      final ovalRect = Rect.fromCenter(
        center: Offset(radius * 0.16, 0),
        width: radius * 1.15,
        height: radius * 0.72,
      );
      canvas.drawOval(
        ovalRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              petalColors[i],
              petalColors[i].withValues(alpha: 0.06),
            ],
          ).createShader(ovalRect),
      );
      canvas.restore();
    }

    // Warm radiant center spark
    final coreR = radius * (0.28 + pulse * 0.08);
    final coreColor = state == VoiceOrbState.listening
        ? const Color(0xFFFFB454)
        : (state == VoiceOrbState.thinking ? const Color(0xFF8B5CF6) : const Color(0xFFFFC58F));
    canvas.drawCircle(
      center,
      coreR * 1.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.96),
            coreColor.withValues(alpha: 0.78),
            const Color(0xFFEC4899).withValues(alpha: 0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: coreR * 1.6)),
    );

    canvas.restore();

    // Soft glass rim
    canvas.drawCircle(
      center,
      radius * 0.94,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _VoicePetalOrbPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.pulse != pulse ||
        oldDelegate.state != state;
  }
}
