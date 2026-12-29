import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Short video shown once after the user signs in. Tap to skip.
class LoginIntroScreen extends StatefulWidget {
  const LoginIntroScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<LoginIntroScreen> createState() => _LoginIntroScreenState();
}

class _LoginIntroScreenState extends State<LoginIntroScreen> {
  VideoPlayerController? _video;
  Timer? _timeout;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // Never keep the user waiting if the video stalls.
    _timeout = Timer(const Duration(seconds: 6), _finish);
    _start();
  }

  Future<void> _start() async {
    try {
      final video =
          VideoPlayerController.asset('assets/videos/login_intro.mp4');
      _video = video;
      await video.initialize();
      if (!mounted) return;
      // Browsers block autoplay with sound.
      if (kIsWeb) await video.setVolume(0);
      video.addListener(() {
        if (video.value.isCompleted || video.value.hasError) _finish();
      });
      await video.play();
      if (mounted) setState(() {});
    } catch (_) {
      // Platforms without video support go straight to the app.
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timeout?.cancel();
    // The listener can fire while the tree is being built.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) widget.onDone();
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: video == null || !video.value.isInitialized
            ? const SizedBox.expand()
            : SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                ),
              ),
      ),
    );
  }
}
