import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'dart:async';

class _EntryPayload {
  final String userName;
  final String? userImage;
  final String? activeFrameUrl;
  final String effectUrl;

  const _EntryPayload({
    required this.userName,
    this.userImage,
    this.activeFrameUrl,
    required this.effectUrl,
  });

  bool get isVideo {
    final lower = effectUrl.toLowerCase();
    return lower.contains('.mp4') ||
        lower.contains('.webm') ||
        lower.contains('.mov');
  }
}

class EntryEffectHandler extends StatefulWidget {
  final String userName;
  final String? userImage;
  final String? activeFrameUrl;
  final String effectUrl;
  final VoidCallback onFinished;

  const EntryEffectHandler({
    super.key,
    required this.userName,
    required this.userImage,
    this.activeFrameUrl,
    required this.effectUrl,
    required this.onFinished,
  });

  @override
  State<EntryEffectHandler> createState() => _EntryEffectHandlerState();
}

class _EntryEffectHandlerState extends State<EntryEffectHandler> {
  final List<_EntryPayload> _entryQueue = [];
  _EntryPayload? _activeEntry;
  Timer? _lottieTimer;
  bool _isDisposed = false;
  bool _hasNotifiedFinished = false;
  String _lastEnqueuedKey = '';

  @override
  void initState() {
    super.initState();
    _enqueueCurrentWidgetEntry();
  }

  @override
  void didUpdateWidget(covariant EntryEffectHandler oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool changed = oldWidget.effectUrl != widget.effectUrl ||
        oldWidget.userName != widget.userName ||
        oldWidget.userImage != widget.userImage ||
        oldWidget.activeFrameUrl != widget.activeFrameUrl;
    if (changed) {
      _enqueueCurrentWidgetEntry();
    }
  }

  void _enqueueCurrentWidgetEntry() {
    if (_isDisposed) return;

    final String cleanUrl = widget.effectUrl.trim();
    if (cleanUrl.isEmpty) {
      if (_activeEntry == null && _entryQueue.isEmpty && !_hasNotifiedFinished) {
        _hasNotifiedFinished = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed && mounted) {
            widget.onFinished();
          }
        });
      }
      return;
    }

    final String key =
        '${widget.userName}_${widget.userImage ?? ''}_${widget.activeFrameUrl ?? ''}_$cleanUrl';
    if (key == _lastEnqueuedKey && _activeEntry != null) return;
    _lastEnqueuedKey = key;

    _hasNotifiedFinished = false;

    final payload = _EntryPayload(
      userName: widget.userName,
      userImage: widget.userImage,
      activeFrameUrl: widget.activeFrameUrl,
      effectUrl: cleanUrl,
    );

    if (_activeEntry == null) {
      _startEntry(payload);
    } else {
      if (_entryQueue.length >= 20) {
        _entryQueue.removeAt(0);
      }
      _entryQueue.add(payload);
    }
  }

  void _startEntry(_EntryPayload entry) {
    _lottieTimer?.cancel();

    setState(() {
      _activeEntry = entry;
    });

    if (!entry.isVideo) {
      _lottieTimer = Timer(const Duration(seconds: 6), () {
        if (!_isDisposed && mounted) {
          _advanceOrFinish();
        }
      });
    }
  }

  void _advanceOrFinish() {
    if (_isDisposed) return;
    _lottieTimer?.cancel();

    if (_entryQueue.isNotEmpty) {
      final nextEntry = _entryQueue.removeAt(0);
      _startEntry(nextEntry);
    } else {
      setState(() {
        _activeEntry = null;
      });
      if (_hasNotifiedFinished) return;
      _hasNotifiedFinished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed && mounted) {
          widget.onFinished();
        }
      });
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _hasNotifiedFinished = true;
    _lottieTimer?.cancel();
    _entryQueue.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = _activeEntry;
    if (entry == null || entry.effectUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    if (entry.isVideo) {
      return _VideoEntryPlayerWrapper(
        key: ValueKey('entry_vid_${entry.effectUrl}_${entry.userName}'),
        videoUrl: entry.effectUrl,
        onFinished: _advanceOrFinish,
      );
    }

    final size = MediaQuery.sizeOf(context);

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // ১. মূল এন্ট্রি এনিমেশন (Lottie)
            Lottie.network(
              entry.effectUrl,
              width: size.width,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox.shrink();
              },
            ),

            // ২. রয়াল ব্যানার ডিজাইন
            Positioned(
              bottom: size.height * 0.3,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                width: size.width * 0.8,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.withOpacity(0.9),
                      Colors.purple.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                      color: Colors.yellowAccent.withOpacity(0.5), width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black45, blurRadius: 10, spreadRadius: 2)
                  ],
                ),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.white,
                          child: CircleAvatar(
                            radius: 22,
                            backgroundImage: (entry.userImage != null &&
                                    entry.userImage!.isNotEmpty)
                                ? NetworkImage(entry.userImage!)
                                : null,
                            child: (entry.userImage == null ||
                                    entry.userImage!.isEmpty)
                                ? const Icon(Icons.person)
                                : null,
                          ),
                        ),
                        if (entry.activeFrameUrl != null &&
                            entry.activeFrameUrl!.isNotEmpty)
                          Positioned(
                            width: 80,
                            height: 80,
                            child: entry.activeFrameUrl!.contains('.json')
                                ? Lottie.network(entry.activeFrameUrl!,
                                    fit: BoxFit.contain)
                                : Image.network(entry.activeFrameUrl!,
                                    fit: BoxFit.contain),
                          ),
                      ],
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.userName,
                            style: const TextStyle(
                              color: Colors.yellowAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 5)
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            "is coming...",
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🔥 ভিডিও এন্ট্রি প্লেয়ার যাতে কর্নার ব্লার এবং শেষ ২ সেকেন্ডে আস্তে আস্তে মুছে যায়
class _VideoEntryPlayerWrapper extends StatefulWidget {
  final String videoUrl;
  final VoidCallback onFinished;

  const _VideoEntryPlayerWrapper({
    super.key,
    required this.videoUrl,
    required this.onFinished,
  });

  @override
  State<_VideoEntryPlayerWrapper> createState() =>
      _VideoEntryPlayerWrapperState();
}

class _VideoEntryPlayerWrapperState extends State<_VideoEntryPlayerWrapper>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _controller;
  VoidCallback? _playerListener;
  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _hasFinished = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
      value: 1.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _initializeVideo();
  }

  void _notifyFinishedOnce() {
    if (_hasFinished || _isDisposed) return;
    _hasFinished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed && mounted) {
        widget.onFinished();
      }
    });
  }

  Future<void> _initializeVideo() async {
    try {
      final fileInfo =
          await DefaultCacheManager().getFileFromCache(widget.videoUrl);
      var cachedFile = fileInfo?.file;

      if (cachedFile == null) {
        cachedFile = await DefaultCacheManager().getSingleFile(widget.videoUrl);
      }

      if (_isDisposed || !mounted) return;

      final controller = VideoPlayerController.file(cachedFile);
      _controller = controller;

      await controller.initialize();
      if (_isDisposed || !mounted) {
        await controller.dispose();
        return;
      }

      final listener = () {
        if (_isDisposed || _hasFinished) return;
        final val = controller.value;
        if (!val.isInitialized) return;

        if (val.hasError) {
          _notifyFinishedOnce();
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
            _notifyFinishedOnce();
          }
        }
      };

      _playerListener = listener;
      controller.addListener(listener);

      _fadeController.value = 1.0;
      setState(() {
        _isInitialized = true;
      });
      await controller.setVolume(1.0);
      await controller.play();
    } catch (e) {
      _notifyFinishedOnce();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _hasFinished = true;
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

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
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
      ),
    );
  }
}