import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

// 🔥 এখানে আপনার ৩টা গিটহাব ভিডিও লিংক বসাবেন (রেন্ডমভাবে ১টি করে চলবে)
const List<String> kTopSupporterVideoUrls = [
  'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/topsapurtvedio/1795922589558.mp4',
  'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/topsapurtvedio/1795923492044.mp4',
  'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/topsapurtvedio/1795924194988.mp4',
];

class PaglaChatTopSupporterController {
  final String roomId;
  final Duration interval;
  final Duration showDuration;
  final void Function()? onTriggerShow;

  Timer? _periodicTimer;
  bool _disposed = false;

  PaglaChatTopSupporterController({
    required this.roomId,
    this.interval = const Duration(minutes: 5),
    this.showDuration = const Duration(seconds: 4),
    this.onTriggerShow,
  });

  void start() {
    stop();
    if (_disposed) return;
    _periodicTimer = Timer.periodic(interval, (_) {
      if (_disposed) return;
      onTriggerShow?.call();
    });
  }

  void triggerNow() {
    if (_disposed) return;
    onTriggerShow?.call();
  }

  void stop() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}

class PaglaChatTopSupporterOverlay extends StatefulWidget {
  final String roomId;
  final List<String> videoUrls;
  final Duration displayDuration;
  final VoidCallback onDismiss;

  const PaglaChatTopSupporterOverlay({
    super.key,
    required this.roomId,
    this.videoUrls = kTopSupporterVideoUrls,
    this.displayDuration = const Duration(seconds: 4),
    required this.onDismiss,
  });

  @override
  State<PaglaChatTopSupporterOverlay> createState() =>
      _PaglaChatTopSupporterOverlayState();
}

class _PaglaChatTopSupporterOverlayState
    extends State<PaglaChatTopSupporterOverlay>
    with SingleTickerProviderStateMixin {
  static final Map<String, Set<String>> _shownUidsByRoom = {};
  static String? _lastVideoUrl;

  VideoPlayerController? _videoController;
  late final AnimationController _rippleController;

  Timer? _countdownTimer;
  int _elapsedSeconds = 0;
  int _totalSeconds = 4;
  bool _isLoadingData = true;
  bool _isClosed = false;

  Map<String, dynamic>? _selectedSupporter;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.displayDuration.inSeconds > 0
        ? widget.displayDuration.inSeconds
        : 4;

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _initSupporterShowcase();
  }

  Future<void> _initSupporterShowcase() async {
    try {
      final docSnap = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('top_supporters')
          .get()
          .timeout(const Duration(seconds: 6));

      if (!mounted || _isClosed) return;

      final dynamic rawData = docSnap.exists ? docSnap.data() : null;
      final Map<String, dynamic> settingsData = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      final bool isEnabled = settingsData['enabled'] != false;
      if (!isEnabled) {
        _safeDismiss();
        return;
      }

      final List<String> uidList = _extractUidList(settingsData['userIds']);
      if (uidList.isEmpty) {
        _safeDismiss();
        return;
      }

      final String nextUid = _pickNextUnshownUid(widget.roomId, uidList);
      if (nextUid.isEmpty) {
        _safeDismiss();
        return;
      }

      final Map<String, dynamic>? userMap = await _fetchUserByUid(nextUid);
      if (!mounted || _isClosed) return;

      if (userMap == null) {
        _safeDismiss();
        return;
      }

      final String targetVideo = _pickRandomVideoUrl();
      final int videoSec = await _initVideoPlayer(targetVideo);
      if (!mounted || _isClosed) return;

      setState(() {
        _selectedSupporter = userMap;
        _totalSeconds = videoSec > 0
            ? videoSec
            : (widget.displayDuration.inSeconds > 0
                ? widget.displayDuration.inSeconds
                : 4);
        _isLoadingData = false;
      });

      _startSecondsCounter();
    } catch (e) {
      debugPrint('⚠️ [TOP_SUPPORTER] Safe fallback exit: $e');
      _safeDismiss();
    }
  }

  String _pickRandomVideoUrl() {
    final List<String> candidates = <String>[];
    for (final String u in widget.videoUrls) {
      final String clean = u.trim();
      if (clean.isNotEmpty && !candidates.contains(clean)) {
        candidates.add(clean);
      }
    }
    if (candidates.isEmpty) {
      for (final String u in kTopSupporterVideoUrls) {
        final String clean = u.trim();
        if (clean.isNotEmpty && !candidates.contains(clean)) {
          candidates.add(clean);
        }
      }
    }
    if (candidates.isEmpty) return '';
    if (candidates.length == 1) return candidates.first;

    final List<String> pool =
        candidates.where((String u) => u != _lastVideoUrl).toList();
    final List<String> choiceList = pool.isNotEmpty ? pool : candidates;
    final String picked = choiceList[math.Random().nextInt(choiceList.length)];
    _lastVideoUrl = picked;
    return picked;
  }

  List<String> _extractUidList(dynamic raw) {
    if (raw is! List) return const <String>[];
    final Set<String> unique = <String>{};
    for (final dynamic item in raw) {
      final String val = (item ?? '').toString().trim();
      if (val.isNotEmpty) {
        unique.add(val);
      }
    }
    return unique.toList();
  }

  String _pickNextUnshownUid(String roomKey, List<String> availableUids) {
    if (availableUids.isEmpty) return '';

    final Set<String> shownSet =
        _shownUidsByRoom.putIfAbsent(roomKey, () => <String>{});

    shownSet.removeWhere((String id) => !availableUids.contains(id));

    List<String> unshown =
        availableUids.where((String id) => !shownSet.contains(id)).toList();

    if (unshown.isEmpty) {
      shownSet.clear();
      unshown = List<String>.from(availableUids);
    }

    final int randomIdx = math.Random().nextInt(unshown.length);
    final String chosenUid = unshown[randomIdx];
    shownSet.add(chosenUid);
    return chosenUid;
  }

  Future? _fetchUserByUid(String targetUid) async {
    try {
      final querySnap = await FirebaseFirestore.instance
          .collection('users')
          .where('uID', isEqualTo: targetUid)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (querySnap.docs.isEmpty) return null;

      final dynamic rawUser = querySnap.docs.first.data();
      final Map<String, dynamic> data = rawUser is Map
          ? Map<String, dynamic>.from(rawUser)
          : <String, dynamic>{};

      return <String, dynamic>{
        'name': (data['name'] ?? 'Top Supporter').toString(),
        'profilePic': (data['profilePic'] ?? data['image'] ?? '').toString(),
        'uID': (data['uID'] ?? targetUid).toString(),
      };
    } catch (e) {
      debugPrint('⚠️ [TOP_SUPPORTER_USER_ERR] $e');
      return null;
    }
  }

  Future<int> _initVideoPlayer(String url) async {
    if (url.isEmpty) return 0;
    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _videoController = controller;
      await controller.initialize().timeout(const Duration(seconds: 6));
      if (!mounted || _isClosed) return 0;

      final Duration duration = controller.value.duration;
      final int seconds = duration.inMilliseconds > 0
          ? (duration.inMilliseconds / 1000).ceil()
          : 0;

      await controller.setLooping(false);
      await controller.setVolume(1.0);
      await controller.play();
      return seconds > 0 ? seconds : 0;
    } catch (e) {
      debugPrint('⚠️ [TOP_SUPPORTER_VIDEO_ERR] $e');
      return 0;
    }
  }

  void _startSecondsCounter() {
    _countdownTimer?.cancel();
    final int maxSec = _totalSeconds > 0 ? _totalSeconds : 4;

    setState(() {
      _elapsedSeconds = 1;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isClosed) {
        timer.cancel();
        return;
      }
      if (_elapsedSeconds >= maxSec) {
        timer.cancel();
        _safeDismiss();
      } else {
        setState(() {
          _elapsedSeconds += 1;
        });
      }
    });
  }

  void _safeDismiss() {
    if (_isClosed) return;
    _isClosed = true;
    _countdownTimer?.cancel();
    if (mounted) {
      widget.onDismiss();
    }
  }

  @override
  void dispose() {
    _isClosed = true;
    _countdownTimer?.cancel();
    _rippleController.dispose();
    final vc = _videoController;
    _videoController = null;
    if (vc != null) {
      vc.pause();
      vc.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData || _selectedSupporter == null) {
      return const SizedBox.shrink();
    }

    final String name =
        (_selectedSupporter!['name'] ?? 'Top Supporter').toString();
    final String pic = (_selectedSupporter!['profilePic'] ?? '').toString();
    final String uid = (_selectedSupporter!['uID'] ?? '').toString();
    final int maxSec = _totalSeconds > 0 ? _totalSeconds : 4;

    final bool isVideoReady =
        _videoController != null && _videoController!.value.isInitialized;

    return Material(
      color: Colors.black.withOpacity(0.88),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isVideoReady)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _videoController!.value.size.width,
                height: _videoController!.value.size.height,
                child: VideoPlayer(_videoController!),
              ),
            )
          else
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A0836),
                    Color(0xFF0B1222),
                    Color(0xFF2B0A28),
                  ],
                ),
              ),
            ),
          Container(
            color: Colors.black.withOpacity(0.38),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 14,
            right: 16,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber.withOpacity(0.75)),
                  ),
                  child: Text(
                    '${_elapsedSeconds}s / ${maxSec}s',
                    style: const TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _safeDismiss,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF4081), Color(0xFFFF9100)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.pinkAccent.withOpacity(0.45),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.close, color: Colors.white, size: 14),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TopSupporter3DTitle(
                  controller: _rippleController,
                ),
                const SizedBox(height: 18),
                _CrownWaterRippleAvatar(
                  imageUrl: pic,
                  controller: _rippleController,
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 10),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.cyanAccent.withOpacity(0.6),
                    ),
                  ),
                  child: Text(
                    'ID: $uid',
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CrownWaterRippleAvatar extends StatelessWidget {
  final String imageUrl;
  final AnimationController controller;

  const _CrownWaterRippleAvatar({
    required this.imageUrl,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    const double avatarSize = 112;
    const double maxWaveSize = 190;

    return SizedBox(
      width: maxWaveSize,
      height: maxWaveSize + 28,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final double t = controller.value;

          return Stack(
            alignment: Alignment.center,
            children: [
              for (int i = 0; i < 3; i++) ...[
                Builder(
                  builder: (context) {
                    final double phase = (t + (i / 3.0)) % 1.0;
                    final double size =
                        avatarSize + (phase * (maxWaveSize - avatarSize));
                    final double opacity =
                        ((1.0 - phase) * 0.65).clamp(0.0, 1.0);

                    return Container(
                      width: size,
                      height: size,
                      margin: const EdgeInsets.only(top: 24),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i.isEven
                              ? Colors.cyanAccent.withOpacity(opacity)
                              : Colors.amberAccent.withOpacity(opacity),
                          width: 2.0,
                        ),
                      ),
                    );
                  },
                ),
              ],
              Container(
                width: avatarSize,
                height: avatarSize,
                margin: const EdgeInsets.only(top: 24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.amber, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.45),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: imageUrl.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.black45,
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.amber,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.black54,
                            child: const Icon(
                              Icons.person,
                              size: 46,
                              color: Colors.white70,
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.black54,
                          child: const Icon(
                            Icons.person,
                            size: 46,
                            color: Colors.white70,
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 2,
                child: Transform.translate(
                  offset: Offset(0, math.sin(t * 2 * math.pi) * 2.5),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.65),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.75),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: Color(0xFFFFD700),
                      size: 30,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
class _TopSupporter3DTitle extends StatelessWidget {
  final AnimationController controller;

  const _TopSupporter3DTitle({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final double wave = math.sin(controller.value * 2 * math.pi);
        final double glowBlur = 14 + (wave.abs() * 8);

        return Transform.translate(
          offset: Offset(0, wave * 2.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF3B1500).withOpacity(0.75),
                  const Color(0xFF140724).withOpacity(0.85),
                ],
              ),
              border: Border.all(
                color: const Color(0xFFFFD700).withOpacity(0.65),
                width: 1.4,
              ),
              boxShadow: [
                // নিচের 3D সলিড ডেপথ লেয়ার
                const BoxShadow(
                  color: Color(0xFF5C2800),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
                // চারপাশের গোল্ডেন গ্লো
                BoxShadow(
                  color: const Color(0xFFFFB300).withOpacity(0.45),
                  offset: const Offset(0, 6),
                  blurRadius: glowBlur,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PAGLACHAT',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.2,
                    color: Colors.cyanAccent.withOpacity(0.95),
                    shadows: const [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFF59D),
                      Color(0xFFFFD700),
                      Color(0xFFFF8F00),
                    ],
                  ).createShader(bounds),
                  child: const Text(
                    'TOP SUPPORTER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                      shadows: [
                        Shadow(
                          color: Color(0xFF4A1C00),
                          offset: Offset(0, 2.5),
                          blurRadius: 2,
                        ),
                        Shadow(
                          color: Colors.black,
                          offset: Offset(0, 5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}