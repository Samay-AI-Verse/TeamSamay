import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Interactive voice waveform bubble matching Images 1 & 2.
class VoiceMessageWaveform extends StatefulWidget {
  final Duration duration;
  final bool darkTheme;

  const VoiceMessageWaveform({
    super.key,
    required this.duration,
    this.darkTheme = false,
  });

  @override
  State<VoiceMessageWaveform> createState() => _VoiceMessageWaveformState();
}

class _VoiceMessageWaveformState extends State<VoiceMessageWaveform> {
  bool _playing = false;
  double _progress = 0.25;
  Timer? _timer;

  static const List<double> _bars = [
    0.22, 0.48, 0.85, 0.40, 0.65, 0.98, 0.72, 0.34,
    0.58, 0.92, 0.76, 0.46, 0.82, 1.0, 0.62, 0.30,
    0.66, 0.88, 0.54, 0.72, 0.40, 0.26, 0.60, 0.38,
  ];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    setState(() {
      _playing = true;
      if (_progress >= 0.98) _progress = 0.0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 90), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _progress += 0.04;
        if (_progress >= 1.0) {
          _progress = 1.0;
          _playing = false;
          t.cancel();
        }
      });
    });
  }

  String _formatDuration(Duration d) {
    final secs = d.inSeconds.clamp(1, 599);
    final m = (secs ~/ 60).toString();
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.darkTheme ? Colors.white : AppColors.violet;
    final idleColor = widget.darkTheme
        ? Colors.white.withValues(alpha: 0.32)
        : AppColors.violet.withValues(alpha: 0.24);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _togglePlay,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.darkTheme
                  ? Colors.white.withValues(alpha: 0.22)
                  : AppColors.violetSoft,
            ),
            child: Icon(
              _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 20,
              color: widget.darkTheme ? Colors.white : AppColors.violet,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 28,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(_bars.length, (i) {
              final ratio = i / _bars.length;
              final filled = ratio <= _progress;
              return Container(
                width: 3,
                height: 6 + _bars[i] * 22,
                margin: const EdgeInsets.symmetric(horizontal: 1.4),
                decoration: BoxDecoration(
                  color: filled ? activeColor : idleColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          _formatDuration(widget.duration),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: widget.darkTheme ? Colors.white70 : AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}

/// Live animated equalizer bars used in the full-screen Voice Assistant screen.
class LiveVoiceBars extends StatefulWidget {
  final bool active;
  final int count;

  const LiveVoiceBars({
    super.key,
    required this.active,
    this.count = 19,
  });

  @override
  State<LiveVoiceBars> createState() => _LiveVoiceBarsState();
}

class _LiveVoiceBarsState extends State<LiveVoiceBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return SizedBox(
          height: 36,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.count, (i) {
              final centerBias = 1.0 - ((i - widget.count / 2).abs() / (widget.count / 2));
              final wave = widget.active
                  ? (math.sin((_ctrl.value * math.pi * 2) + i * 0.65).abs() * 0.8 + 0.2) * centerBias
                  : 0.14 + centerBias * 0.08;
              final h = 5.0 + wave * 30.0;
              final color = Color.lerp(AppColors.violet, AppColors.magenta, i / widget.count)!;
              return Container(
                width: 3.5,
                height: h,
                margin: const EdgeInsets.symmetric(horizontal: 2.2),
                decoration: BoxDecoration(
                  color: widget.active ? color.withValues(alpha: 0.85) : AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
