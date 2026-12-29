import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Colour of the video's first frame, shared with the native splash screens.
const introBackground = Color(0xFFCDBDAB);

/// Video laid over the app while it starts. Slides up into the app when the video has ended
/// and the app is [ready], or as soon as the user taps.
class LaunchIntro extends StatefulWidget {
  const LaunchIntro(
      {super.key,
      required this.ready,
      required this.slideIntoLogin,
      required this.onDone});
  final bool ready;

  /// Slide up into the login picture; any other screen gets a simple fade.
  final bool slideIntoLogin;
  final VoidCallback onDone;

  @override
  State<LaunchIntro> createState() => _LaunchIntroState();
}

class _LaunchIntroState extends State<LaunchIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _exit = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
  VideoPlayerController? _video;
  Timer? _timeout;
  bool _ended = false;
  bool _fading = false;

  @override
  void initState() {
    super.initState();
    // Never keep the user waiting if the video or the startup stalls.
    _timeout = Timer(const Duration(seconds: 8), _fade);
    _start();
  }

  Future<void> _start() async {
    try {
      final video = VideoPlayerController.asset('assets/videos/app_intro.mp4');
      _video = video;
      await video.initialize();
      if (!mounted) return;
      await video.setVolume(0);
      video.addListener(() {
        if (video.value.isCompleted || video.value.hasError) _onEnded();
      });
      await video.play();
      if (mounted) setState(() {});
    } catch (_) {
      // No video support: show the app as soon as it is ready.
      _onEnded();
    }
  }

  void _onEnded() {
    if (_ended || !mounted) return;
    _ended = true;
    if (widget.ready) _fade();
  }

  @override
  void didUpdateWidget(LaunchIntro old) {
    super.didUpdateWidget(old);
    if (_ended && widget.ready) _fade();
  }

  void _fade() {
    if (_fading || !mounted) return;
    _timeout?.cancel();
    // Can be called while the tree is being built.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _fading = true);
        if (!widget.slideIntoLogin) {
          _exit.duration = const Duration(milliseconds: 350);
        }
        _exit.forward();
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _video?.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final content = ColoredBox(
      color: introBackground,
      child: video == null || !video.value.isInitialized
          ? const SizedBox.expand()
          : SizedBox.expand(
              child: FittedBox(
                // A wide web window would crop most of a vertical video.
                fit: kIsWeb ? BoxFit.contain : BoxFit.cover,
                // Keeps the chair in view while the video shrinks upwards.
                alignment: const Alignment(0, -0.15),
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: video.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              ),
            ),
    );
    return IgnorePointer(
      ignoring: _fading,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _fade,
        child: LayoutBuilder(
          builder: (context, size) => AnimatedBuilder(
            animation: _exit,
            child: content,
            builder: (context, child) {
              // First shrink to the height of the login picture, then dissolve.
              final slide = widget.slideIntoLogin;
              final move = slide
                  ? const Interval(0, 0.75, curve: Curves.easeInOutCubic)
                      .transform(_exit.value)
                  : 0.0;
              final fade = Interval(slide ? 0.6 : 0, 1, curve: Curves.easeOut)
                  .transform(_exit.value);
              return Align(
                alignment: Alignment.topCenter,
                child: Opacity(
                  opacity: 1 - fade,
                  child: ClipRRect(
                    borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(48 * move)),
                    child: SizedBox(
                      width: size.maxWidth,
                      height: size.maxHeight * (1 - 0.59 * move),
                      child: child,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
