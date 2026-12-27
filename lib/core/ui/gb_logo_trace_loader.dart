import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';

enum _TracePhase { loop, closing, filling, done }

/// A one-shot GoBarber logo reveal. Remount to start a new loading cycle.
class GbLogoTraceLoader extends StatefulWidget {
  const GbLogoTraceLoader({
    super.key,
    this.loading = true,
    this.isComplete = false,
    this.size = 64,
    this.strokeWidth = 5,
    this.loopDuration = const Duration(milliseconds: 1400),
    this.fillFadeDuration = const Duration(milliseconds: 250),
    this.color,
    this.brandColors = true,
    this.semanticsLabel = 'GoBarber',
    this.onDone,
  });

  final bool loading, isComplete, brandColors;
  final double size, strokeWidth;
  final Duration loopDuration, fillFadeDuration;
  final Color? color;
  final String semanticsLabel;
  final VoidCallback? onDone;

  @override
  State<GbLogoTraceLoader> createState() => _GbLogoTraceLoaderState();
}

class _GbLogoTraceLoaderState extends State<GbLogoTraceLoader>
    with TickerProviderStateMixin {
  static const _closeDuration = Duration(milliseconds: 320);
  late final AnimationController _loop;
  late final AnimationController _close;
  late final AnimationController _fill;
  _TracePhase _phase = _TracePhase.loop;
  double _start = 0;
  bool _reducedMotion = false;
  bool _notified = false;
  Timer? _fallback;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: widget.loopDuration);
    _close = AnimationController(vsync: this, duration: _closeDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _beginFill();
      });
    _fill = AnimationController(vsync: this, duration: widget.fillFadeDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.maybeOf(context);
    _reducedMotion =
        (media?.disableAnimations ?? false) || (media?.reduceMotion ?? false);
    _sync();
  }

  @override
  void didUpdateWidget(covariant GbLogoTraceLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loop.duration = widget.loopDuration;
    _fill.duration = widget.fillFadeDuration;
    _sync();
  }

  void _sync() {
    if (_phase == _TracePhase.done) return;
    if (_reducedMotion) {
      _fallback?.cancel();
      _phase = _TracePhase.done;
      _loop.stop();
      _close.stop();
      _fill.value = 1;
      _scheduleDone();
    } else if (_phase == _TracePhase.loop) {
      if (!widget.loading || widget.isComplete) {
        _start = _loop.value;
        _loop.stop();
        _phase = _TracePhase.closing;
        _fallback?.cancel();
        _fallback = Timer(
            _closeDuration + const Duration(milliseconds: 50), _beginFill);
        _close.forward(from: 0);
      } else if (!_loop.isAnimating) {
        _loop.repeat();
      }
    }
  }

  void _beginFill() {
    if (!mounted || _phase != _TracePhase.closing) return;
    _fallback?.cancel();
    setState(() => _phase = _TracePhase.filling);
    _fallback = Timer(
        widget.fillFadeDuration + const Duration(milliseconds: 50), _finish);
    _fill.forward(from: 0);
  }

  void _finish() {
    if (!mounted || _phase != _TracePhase.filling) return;
    _fallback?.cancel();
    setState(() => _phase = _TracePhase.done);
    if (_fill.value < 1) _fill.value = 1;
    _scheduleDone();
  }

  void _scheduleDone() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _notified) return;
      _notified = true;
      widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _loop.dispose();
    _close.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: widget.semanticsLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_loop, _close, _fill]),
            builder: (context, _) => Stack(fit: StackFit.expand, children: [
              CustomPaint(
                painter: _LogoTracePainter(
                  phase: _phase,
                  start: _phase == _TracePhase.loop ? _loop.value : _start,
                  closing: Curves.easeOut.transform(_close.value),
                  fill: Curves.easeOut.transform(_fill.value),
                  color: color,
                  strokeWidth: widget.strokeWidth,
                  brandColors: widget.brandColors,
                ),
              ),
              if (widget.brandColors)
                Opacity(
                  opacity: _phase == _TracePhase.done ? 1 : _fill.value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? GoBarberColors.onHeroInk
                          : Colors.transparent,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.size * 0.35),
                      child: Image.asset('assets/images/gobarber_logo.png',
                          fit: BoxFit.contain, excludeFromSemantics: true),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _LogoTracePainter extends CustomPainter {
  const _LogoTracePainter({
    required this.phase,
    required this.start,
    required this.closing,
    required this.fill,
    required this.color,
    required this.strokeWidth,
    required this.brandColors,
  });

  final _TracePhase phase;
  final double start, closing, fill, strokeWidth;
  final Color color;
  final bool brandColors;

  static final Path _outline = Path()
    ..moveTo(256, 58.5)
    ..cubicTo(333, 58.5, 395, 120.4, 395, 192.9)
    ..cubicTo(395, 260.6, 314, 360.5, 256, 428.9)
    ..cubicTo(198, 360.5, 117, 260.6, 117, 192.9)
    ..cubicTo(117, 120.4, 179, 58.5, 256, 58.5)
    ..close();
  static final PathMetric _metric = _outline.computeMetrics().first;
  static final Path _mark = _buildMark();

  static Path _buildMark() {
    final path = Path()..fillType = PathFillType.evenOdd;
    // Monochrome contours derived from the bundled GoBarber logo.
    path.moveTo(242.5, 59.5);
    path.lineTo(242.5, 59.5);
    path.quadraticBezierTo(245, 59, 247.5, 59);
    path.lineTo(265.5, 59);
    path.quadraticBezierTo(268, 59, 270.5, 59.5);
    path.lineTo(296.5, 64.5);
    path.quadraticBezierTo(299, 65, 301.3, 66);
    path.lineTo(320.7, 74);
    path.quadraticBezierTo(323, 75, 325.1, 76.3);
    path.lineTo(337.7, 84.2);
    path.quadraticBezierTo(339, 85, 339.7, 86.3);
    path.lineTo(340.3, 87.7);
    path.quadraticBezierTo(341, 89, 340, 90.1);
    path.lineTo(294.7, 136.2);
    path.quadraticBezierTo(293, 138, 290.5, 137.7);
    path.lineTo(286.5, 137.3);
    path.quadraticBezierTo(284, 137, 283.5, 134.6);
    path.lineTo(282.5, 130.4);
    path.quadraticBezierTo(282, 128, 280.5, 126);
    path.lineTo(275.5, 119);
    path.quadraticBezierTo(274, 117, 271.8, 115.9);
    path.lineTo(266.2, 113.1);
    path.quadraticBezierTo(264, 112, 261.5, 111.8);
    path.lineTo(256.5, 111.2);
    path.quadraticBezierTo(254, 111, 251.6, 111.7);
    path.lineTo(245.4, 113.3);
    path.quadraticBezierTo(243, 114, 241.1, 115.7);
    path.lineTo(234.9, 121.3);
    path.quadraticBezierTo(233, 123, 232, 125.3);
    path.lineTo(229.7, 130.5);
    path.quadraticBezierTo(229, 132, 229, 133.7);
    path.lineTo(229, 135.3);
    path.quadraticBezierTo(229, 137, 227.3, 137);
    path.lineTo(223.4, 137);
    path.quadraticBezierTo(222, 137, 221, 138);
    path.lineTo(220, 139);
    path.quadraticBezierTo(219, 140, 218.8, 141.4);
    path.lineTo(218.3, 146.5);
    path.quadraticBezierTo(218, 149, 220.5, 149);
    path.lineTo(292.5, 149);
    path.quadraticBezierTo(295, 149, 295.1, 151.5);
    path.lineTo(296, 184.5);
    path.quadraticBezierTo(296, 186, 296.7, 184.7);
    path.lineTo(297.3, 183.3);
    path.quadraticBezierTo(298, 182, 299.1, 181);
    path.lineTo(364.5, 116.5);
    path.quadraticBezierTo(365, 116, 365, 115.3);
    path.lineTo(365, 114.7);
    path.quadraticBezierTo(365, 114, 365.7, 114);
    path.lineTo(366.3, 114);
    path.quadraticBezierTo(367, 114, 367.4, 114.6);
    path.lineTo(382.7, 138.9);
    path.quadraticBezierTo(384, 141, 384.8, 143.4);
    path.lineTo(390.2, 158.6);
    path.quadraticBezierTo(391, 161, 391.5, 163.5);
    path.lineTo(394.5, 179.5);
    path.quadraticBezierTo(395, 182, 395, 184.5);
    path.lineTo(395, 204.5);
    path.quadraticBezierTo(395, 207, 394.5, 209.4);
    path.lineTo(391.5, 223.6);
    path.quadraticBezierTo(391, 226, 390.1, 228.3);
    path.lineTo(381.9, 250.7);
    path.quadraticBezierTo(381, 253, 379.9, 255.2);
    path.lineTo(369.1, 276.8);
    path.quadraticBezierTo(368, 279, 366.6, 281.1);
    path.lineTo(321.4, 347.9);
    path.quadraticBezierTo(320, 350, 318.4, 352);
    path.lineTo(258.6, 427);
    path.quadraticBezierTo(257, 429, 255.4, 427.1);
    path.lineTo(217.6, 382.9);
    path.quadraticBezierTo(216, 381, 214.5, 379);
    path.lineTo(168.6, 316.8);
    path.quadraticBezierTo(168, 316, 168, 315);
    path.lineTo(168, 314);
    path.quadraticBezierTo(168, 313, 168.7, 312.3);
    path.lineTo(216.2, 264.8);
    path.quadraticBezierTo(218, 263, 218, 260.5);
    path.lineTo(218, 214.7);
    path.quadraticBezierTo(218, 214, 217.3, 214);
    path.lineTo(216.7, 214);
    path.quadraticBezierTo(216, 214, 215.5, 214.5);
    path.lineTo(149.8, 281.2);
    path.quadraticBezierTo(148, 283, 146.9, 280.8);
    path.lineTo(128.1, 243.2);
    path.quadraticBezierTo(127, 241, 126.4, 238.6);
    path.lineTo(118.6, 209.4);
    path.quadraticBezierTo(118, 207, 118, 204.5);
    path.lineTo(118, 180.5);
    path.quadraticBezierTo(118, 178, 118.5, 175.5);
    path.lineTo(121.5, 160.5);
    path.quadraticBezierTo(122, 158, 122.9, 155.7);
    path.lineTo(132.1, 133.3);
    path.quadraticBezierTo(133, 131, 134.4, 128.9);
    path.lineTo(146.6, 111.1);
    path.quadraticBezierTo(148, 109, 149.8, 107.2);
    path.lineTo(163.2, 93.8);
    path.quadraticBezierTo(165, 92, 167.1, 90.6);
    path.lineTo(187.9, 76.4);
    path.quadraticBezierTo(190, 75, 192.3, 74);
    path.lineTo(211.7, 66);
    path.quadraticBezierTo(214, 65, 216.5, 64.5);
    path.close();
    path.moveTo(340.4, 174.6);
    path.lineTo(340.4, 174.6);
    path.quadraticBezierTo(338, 174, 336.6, 176.1);
    path.lineTo(294.7, 240.9);
    path.quadraticBezierTo(294, 242, 294, 243.3);
    path.lineTo(294, 244.7);
    path.quadraticBezierTo(294, 246, 294.9, 247);
    path.lineTo(297.7, 250.5);
    path.quadraticBezierTo(299, 252, 299, 254);
    path.lineTo(299, 256);
    path.quadraticBezierTo(299, 258, 297.9, 259.7);
    path.lineTo(294.4, 264.9);
    path.quadraticBezierTo(293, 267, 291.2, 268.8);
    path.lineTo(280.8, 279.2);
    path.quadraticBezierTo(279, 281, 277, 282.4);
    path.lineTo(264, 291.6);
    path.quadraticBezierTo(262, 293, 261, 295.3);
    path.lineTo(258, 301.7);
    path.quadraticBezierTo(257, 304, 254.5, 304.1);
    path.lineTo(220.5, 304.9);
    path.quadraticBezierTo(218, 305, 218.5, 307.4);
    path.lineTo(219.7, 312.5);
    path.quadraticBezierTo(220, 314, 221.3, 314.7);
    path.lineTo(222.8, 315.4);
    path.quadraticBezierTo(224, 316, 225.3, 315.7);
    path.lineTo(226.7, 315.3);
    path.quadraticBezierTo(228, 315, 228.6, 316.2);
    path.lineTo(232.9, 324.8);
    path.quadraticBezierTo(234, 327, 235.9, 328.6);
    path.lineTo(240.1, 332.4);
    path.quadraticBezierTo(242, 334, 244.3, 334.9);
    path.lineTo(247.7, 336.1);
    path.quadraticBezierTo(250, 337, 252.5, 336.8);
    path.lineTo(263.5, 336.2);
    path.quadraticBezierTo(266, 336, 268, 334.5);
    path.lineTo(277, 327.5);
    path.quadraticBezierTo(279, 326, 280, 323.7);
    path.lineTo(283.6, 316);
    path.quadraticBezierTo(284, 315, 285, 315.3);
    path.lineTo(286, 315.7);
    path.quadraticBezierTo(287, 316, 287.9, 315.5);
    path.lineTo(291, 314);
    path.quadraticBezierTo(293, 313, 293.2, 310.8);
    path.lineTo(293.7, 306.5);
    path.quadraticBezierTo(294, 304, 291.5, 304);
    path.lineTo(275.7, 304);
    path.quadraticBezierTo(275, 304, 275, 303.3);
    path.lineTo(275, 302.7);
    path.quadraticBezierTo(275, 302, 275.4, 301.5);
    path.lineTo(301.3, 272.9);
    path.quadraticBezierTo(303, 271, 304.3, 268.9);
    path.lineTo(351.7, 194.1);
    path.quadraticBezierTo(353, 192, 352.6, 189.5);
    path.lineTo(351.4, 182.1);
    path.quadraticBezierTo(351, 180, 349.3, 178.7);
    path.lineTo(347.7, 177.3);
    path.quadraticBezierTo(346, 176, 343.9, 175.5);
    path.close();
    path.moveTo(283, 168.5);
    path.lineTo(283, 168.5);
    path.quadraticBezierTo(283, 166, 281.4, 167.9);
    path.lineTo(273.6, 177.1);
    path.quadraticBezierTo(272, 179, 269.9, 180.3);
    path.lineTo(249.1, 193.7);
    path.quadraticBezierTo(247, 195, 245.2, 196.7);
    path.lineTo(235.8, 205.3);
    path.quadraticBezierTo(234, 207, 233, 209.3);
    path.lineTo(230, 215.7);
    path.quadraticBezierTo(229, 218, 229, 220.5);
    path.lineTo(229, 236.3);
    path.quadraticBezierTo(229, 237, 229.7, 237);
    path.lineTo(230.3, 237);
    path.quadraticBezierTo(231, 237, 231.4, 236.5);
    path.lineTo(241.4, 224.9);
    path.quadraticBezierTo(243, 223, 245.1, 221.7);
    path.lineTo(264.9, 209.3);
    path.quadraticBezierTo(267, 208, 268.8, 206.2);
    path.lineTo(278.2, 196.8);
    path.quadraticBezierTo(280, 195, 281, 192.7);
    path.lineTo(282, 190.3);
    path.quadraticBezierTo(283, 188, 283, 185.5);
    path.close();
    path.moveTo(283, 222.5);
    path.lineTo(283, 222.5);
    path.quadraticBezierTo(283, 220, 281.5, 222);
    path.lineTo(276.5, 229);
    path.quadraticBezierTo(275, 231, 272.9, 232.3);
    path.lineTo(253.1, 244.7);
    path.quadraticBezierTo(251, 246, 249.1, 247.6);
    path.lineTo(236.9, 258.4);
    path.quadraticBezierTo(235, 260, 233.8, 262.2);
    path.lineTo(231.2, 266.8);
    path.quadraticBezierTo(230, 269, 229.9, 271.5);
    path.lineTo(229.1, 288.5);
    path.quadraticBezierTo(229, 291, 230.7, 289.2);
    path.lineTo(238.3, 280.8);
    path.quadraticBezierTo(240, 279, 242.1, 277.6);
    path.lineTo(263.9, 263.4);
    path.quadraticBezierTo(266, 262, 267.8, 260.2);
    path.lineTo(274.2, 253.8);
    path.quadraticBezierTo(276, 252, 277.2, 249.8);
    path.lineTo(281.8, 241.2);
    path.quadraticBezierTo(283, 239, 283, 236.5);
    path.close();
    path.moveTo(232.5, 160.1);
    path.lineTo(232.5, 160.1);
    path.quadraticBezierTo(230, 160, 229.9, 162.5);
    path.lineTo(229.1, 178.5);
    path.quadraticBezierTo(229, 181, 230.9, 179.4);
    path.lineTo(241.1, 170.6);
    path.quadraticBezierTo(243, 169, 245.2, 167.8);
    path.lineTo(254.8, 162.2);
    path.quadraticBezierTo(257, 161, 254.5, 160.9);
    path.close();
    path.moveTo(267.7, 295);
    path.lineTo(267.7, 295);
    path.quadraticBezierTo(268, 293, 270, 293.3);
    path.lineTo(272, 293.7);
    path.quadraticBezierTo(274, 294, 273.7, 296);
    path.lineTo(273.3, 298);
    path.quadraticBezierTo(273, 300, 271, 299.7);
    path.lineTo(269, 299.3);
    path.quadraticBezierTo(267, 299, 267.3, 297);
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 512);
    if (phase != _TracePhase.done) {
      final opacity = phase == _TracePhase.filling ? 1 - fill : 1.0;
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, strokeWidth)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: opacity);
      canvas.drawPath(
          _outline,
          stroke
            ..strokeWidth = math.max(1.0, strokeWidth / 2)
            ..color = color.withValues(alpha: opacity * .18));
      if (phase == _TracePhase.filling) {
        stroke
          ..strokeWidth = math.max(1.0, strokeWidth)
          ..color = color.withValues(alpha: opacity);
        canvas.drawPath(_outline, stroke);
      }
      if (phase == _TracePhase.loop || phase == _TracePhase.closing) {
        final length = _metric.length;
        final from = start * length;
        final fraction =
            phase == _TracePhase.closing ? .16 + .84 * closing : .16;
        final end = from + fraction * length;
        stroke
          ..strokeWidth = math.max(1.0, strokeWidth)
          ..color = color;
        canvas.drawPath(
            _metric.extractPath(from, math.min(end, length)), stroke);
        if (end > length) {
          canvas.drawPath(_metric.extractPath(0, end - length), stroke);
        }
      }
    }
    if (!brandColors &&
        (phase == _TracePhase.filling || phase == _TracePhase.done)) {
      canvas.drawPath(_mark, Paint()..color = color.withValues(alpha: fill));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoTracePainter oldDelegate) =>
      phase != oldDelegate.phase ||
      start != oldDelegate.start ||
      closing != oldDelegate.closing ||
      fill != oldDelegate.fill ||
      color != oldDelegate.color ||
      strokeWidth != oldDelegate.strokeWidth ||
      brandColors != oldDelegate.brandColors;
}
