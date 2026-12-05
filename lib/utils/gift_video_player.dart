import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class GiftVideoPlayer {
  static void show(BuildContext context, String videoUrl) {
    if (videoUrl.isEmpty) return;

    WakelockPlus.enable();

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      pageBuilder: (dialogContext, anim1, anim2) {
        return _VideoPlayerContent(url: videoUrl);
      },
    ).then((_) {
      WakelockPlus.enable();
      Future.delayed(const Duration(milliseconds: 300), () {
        WakelockPlus.enable();
      });
    });
  }
}

class _VideoPlayerContent extends StatefulWidget {
  final String url;
  const _VideoPlayerContent({required this.url});

  @override
  State<_VideoPlayerContent> createState() => _VideoPlayerContentState();
}

class _VideoPlayerContentState extends State<_VideoPlayerContent> {
  late VideoPlayerController _controller;
  bool _isReady = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();

    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller.addListener(_onControllerUpdate);

    _controller.initialize().then((_) {
      if (!mounted || _isClosing) return;
      setState(() {
        _isReady = true;
      });
      _controller.setVolume(0.2);
      _controller.play();
      WakelockPlus.enable();
    }).catchError((_) {
      _closeDialogSafely();
    });
  }

  void _onControllerUpdate() {
    if (!mounted || _isClosing) return;
    final value = _controller.value;
    if (!value.isInitialized) return;

    final duration = value.duration;
    final position = value.position;
    if (duration > Duration.zero && position >= duration) {
      _closeDialogSafely();
    }
  }

  void _closeDialogSafely() {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    try {
      _controller.removeListener(_onControllerUpdate);
      if (_controller.value.isPlaying) {
        _controller.pause();
      }
    } catch (_) {}

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _isClosing = true;
    try {
      _controller.removeListener(_onControllerUpdate);
      _controller.dispose();
    } catch (_) {}
    WakelockPlus.enable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: _isReady
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}