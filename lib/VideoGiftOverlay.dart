import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class VideoGiftOverlay extends StatefulWidget {
  final String url;
  final VoidCallback onFinished;

  const VideoGiftOverlay({
    super.key,
    required this.url,
    required this.onFinished,
  });

  @override
  State<VideoGiftOverlay> createState() => _VideoGiftOverlayState();
}

class _VideoGiftOverlayState extends State<VideoGiftOverlay>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _controller;
  VoidCallback? _playerListener;
  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _hasNotifiedFinished = false;
  int _loadToken = 0;

  // একসাথে অনেক ভিডিও এলে একটার পর একটা স্মুথ চালানোর লোকাল কিউ
  final List<String> _videoQueue = [];
  String? _activeUrl;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
      value: 1.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _enqueueVideo(widget.url);
  }

  @override
  void didUpdateWidget(covariant VideoGiftOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url && widget.url.trim().isNotEmpty) {
      _enqueueVideo(widget.url);
    }
  }

  void _enqueueVideo(String url) {
    final String cleanUrl = url.trim();
    if (cleanUrl.isEmpty || _isDisposed) return;

    _hasNotifiedFinished = false;

    if (_activeUrl == null) {
      _playNextFromUrl(cleanUrl);
    } else if (_activeUrl != cleanUrl &&
        (_videoQueue.isEmpty || _videoQueue.last != cleanUrl)) {
      if (_videoQueue.length >= 25) {
        _videoQueue.removeAt(0);
      }
      _videoQueue.add(cleanUrl);
    }
  }

  void _advanceQueueOrFinish() {
    if (_isDisposed) return;

    if (_videoQueue.isNotEmpty) {
      final String nextUrl = _videoQueue.removeAt(0);
      _playNextFromUrl(nextUrl);
    } else {
      _activeUrl = null;
      if (_hasNotifiedFinished) return;
      _hasNotifiedFinished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed && mounted) {
          widget.onFinished();
        }
      });
    }
  }

  Future<void> _disposeController() async {
    final oldController = _controller;
    final oldListener = _playerListener;
    _controller = null;
    _playerListener = null;

    if (oldController != null) {
      if (oldListener != null) {
        oldController.removeListener(oldListener);
      }
      try {
        await oldController.pause();
      } catch (_) {}
      try {
        await oldController.dispose();
      } catch (_) {}
    }
  }

  Future<void> _playNextFromUrl(String url) async {
    final int currentToken = ++_loadToken;
    _activeUrl = url;

    await _disposeController();

    if (_isDisposed || !mounted || currentToken != _loadToken) return;

    _fadeController.value = 1.0;
    setState(() {
      _isInitialized = false;
    });

    try {
      final fileInfo = await DefaultCacheManager().getFileFromCache(url);
      var cachedFile = fileInfo?.file;

      if (cachedFile == null) {
        cachedFile = await DefaultCacheManager().getSingleFile(url);
      }

      if (_isDisposed || !mounted || currentToken != _loadToken) return;

      final controller = VideoPlayerController.file(cachedFile);
      _controller = controller;

      await controller.initialize();
      if (_isDisposed || !mounted || currentToken != _loadToken) {
        await controller.dispose();
        return;
      }

      bool currentVideoDone = false;

      final listener = () {
        if (_isDisposed || currentVideoDone || currentToken != _loadToken) {
          return;
        }
        final val = controller.value;
        if (!val.isInitialized) return;

        if (val.hasError) {
          currentVideoDone = true;
          _advanceQueueOrFinish();
          return;
        }

        final duration = val.duration;
        final position = val.position;

        if (duration > Duration.zero) {
          final remaining = duration - position;
          if (remaining <= const Duration(milliseconds: 2000) &&
              remaining > Duration.zero &&
              !_fadeController.isAnimating &&
              _fadeController.value > 0.0) {
            _fadeController.reverse();
          }

          if (position >= duration ||
              remaining <= const Duration(milliseconds: 80)) {
            currentVideoDone = true;
            _advanceQueueOrFinish();
          }
        }
      };

      _playerListener = listener;
      controller.addListener(listener);

      _fadeController.value = 1.0;
      setState(() {
        _isInitialized = true;
      });
      await controller.play();
    } catch (_) {
      if (currentToken == _loadToken) {
        _advanceQueueOrFinish();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _hasNotifiedFinished = true;
    _videoQueue.clear();
    _fadeController.dispose();

    final oldController = _controller;
    final oldListener = _playerListener;
    _controller = null;
    _playerListener = null;

    if (oldController != null) {
      if (oldListener != null) {
        oldController.removeListener(oldListener);
      }
      oldController.dispose();
    }

    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        color: Colors.transparent,
        child: Center(
          child: (!_isDisposed &&
                  _isInitialized &&
                  _controller != null &&
                  _controller!.value.isInitialized)
              ? FadeTransition(
                  opacity: _fadeAnimation,
                  child: AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio > 0
                        ? _controller!.value.aspectRatio
                        : 16 / 9,
                    child: ShaderMask(
                      shaderCallback: (Rect bounds) {
                        return RadialGradient(
                          center: Alignment.center,
                          radius: 0.85,
                          colors: [Colors.white, Colors.white.withOpacity(0.0)],
                          stops: const [0.75, 1.0],
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.dstIn,
                      child: VideoPlayer(_controller!),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}