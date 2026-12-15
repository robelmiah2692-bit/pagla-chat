import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';
import 'package:pagla_chat/combo_gift_overlay.dart';
import 'dart:async';
import 'dart:math' as math;

class GiftOverlayHandler extends StatefulWidget {
  final bool isGiftAnimating;
  final String currentGiftImage;
  final bool isFullScreenBinding;
  final String senderName;
  final String receiverName;
  final String senderImage;
  final String receiverImage;
  final int giftCount;
  final bool isLuckyGift;
  final String comboKey;
  final String giftName;
  final int eventSequence;

  const GiftOverlayHandler({
    super.key,
    required this.isGiftAnimating,
    required this.currentGiftImage,
    required this.isFullScreenBinding,
    required this.senderName,
    required this.receiverName,
    this.senderImage = '',
    this.receiverImage = '',
    this.giftCount = 1,
    this.isLuckyGift = false,
    this.comboKey = '',
    this.giftName = '',
    this.eventSequence = 0,
  });

  @override
  State<GiftOverlayHandler> createState() => _GiftOverlayHandlerState();
}

class _GiftOverlayHandlerState extends State<GiftOverlayHandler> {
  final math.Random _random = math.Random();
  int _animationType = 0;
  String _lastGiftKey = '';
  Timer? _luckyLockTimer;
  Timer? _queueTimer;

  // ২০ জন একসাথে গিফট পাঠালে একটার পর একটা স্মুথ প্লে করার কিউ
  final List _giftQueue = [];
  Map<String, dynamic>? _activeGift;
  String _lastEnqueuedKey = '';

  // বাইরে স্টেট রিসেট হলেও কম্বো কাউন্ট (1x -> 100x / 1000x) যাতে মাঝপথে না কাটে
  bool _keepLuckyActive = false;
  String _lockedLuckyKey = '';
  String _lockedLuckyImage = '';
  String _lockedLuckyName = '';
  String _lockedSenderName = '';
  String _lockedReceiverName = '';
  String _lockedSenderImage = '';
  String _lockedReceiverImage = '';
  int _lockedLuckyCount = 0;
  int _lockedLuckyToken = 0;

  void _syncAnimationTypeIfNeeded() {
    final String img = (_activeGift?['image'] ?? widget.currentGiftImage).toString();
    final String sender = (_activeGift?['senderName'] ?? widget.senderName).toString();
    final String receiver = (_activeGift?['receiverName'] ?? widget.receiverName).toString();
    final int seq = (_activeGift?['seq'] as int?) ?? widget.eventSequence;

    final key = '${img}_${sender}_${receiver}_$seq';
    if (key != _lastGiftKey) {
      _lastGiftKey = key;
      _animationType = _random.nextInt(3);
    }
  }

  void _armLuckyLockTimer(int count) {
    _luckyLockTimer?.cancel();
    final int totalMs = (math.max(1, count) * 800) + 4000;
    _luckyLockTimer = Timer(Duration(milliseconds: totalMs), () {
      if (mounted) {
        setState(() {
          _keepLuckyActive = false;
        });
      }
    });
  }

  void _enqueueIfNeeded(bool isVideoThumbnail) {
    if (!widget.isGiftAnimating ||
        widget.currentGiftImage.isEmpty ||
        isVideoThumbnail) {
      return;
    }

    final String key =
        '${widget.eventSequence}_${widget.comboKey}_${widget.currentGiftImage}_${widget.giftCount}_${widget.senderName}_${widget.receiverName}';
    if (key == _lastEnqueuedKey) return;
    _lastEnqueuedKey = key;

    final Map<String, dynamic> item = {
      'image': widget.currentGiftImage,
      'senderName': widget.senderName,
      'receiverName': widget.receiverName,
      'senderImage': widget.senderImage,
      'receiverImage': widget.receiverImage,
      'count': widget.giftCount,
      'isLucky': widget.isLuckyGift,
      'comboKey': widget.comboKey,
      'giftName': widget.giftName,
      'seq': widget.eventSequence,
    };

    if (_activeGift == null) {
      _playQueuedGift(item);
    } else {
      if (widget.isLuckyGift) {
        _giftQueue.insert(0, item);
      } else {
        _giftQueue.add(item);
      }
    }
  }

  void _playQueuedGift(Map<String, dynamic> item) {
    _queueTimer?.cancel();
    final int count = (item['count'] as int?) ?? 1;
    final bool isLucky = (item['isLucky'] as bool?) ?? false;

    final int durationMs = (isLucky && count > 5)
        ? ((count * 800) + 2500).clamp(4000, 120000)
        : 2200;

    setState(() {
      _activeGift = item;
      _animationType = _random.nextInt(3);
    });

    _queueTimer = Timer(Duration(milliseconds: durationMs), () {
      if (!mounted) return;
      if (_giftQueue.isNotEmpty) {
        final nextItem = _giftQueue.removeAt(0);
        _playQueuedGift(nextItem);
      } else {
        setState(() {
          _activeGift = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _luckyLockTimer?.cancel();
    _queueTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final double fullHeight = size.height;
    final double fullWidth = size.width;

    // ==========================================================
    // ভিডিও গিফটের থাম্বনেইল ইমেজ ফিল্টার চেক:
    // যদি লিংকটিতে 'tumbail', 'videogift' অথবা 'Th.' থাকে, তবে এটি ইমেজ ওভারলে হিসেবে দেখাবে না।
    // কারণ এটি ভিডিও গিফট এবং এর জন্য আলাদা ভিডিও প্লেয়ার কাজ করবে।
    // ==========================================================
    final lowerUrl = widget.currentGiftImage.toLowerCase();
    final bool isVideoThumbnail = widget.currentGiftImage.contains('/tumbail/') ||
        lowerUrl.contains('th.') ||
        lowerUrl.contains('videogift');

    _enqueueIfNeeded(isVideoThumbnail);

    final Map<String, dynamic>? currentItem = _activeGift;
    final String activeImage =
        (currentItem?['image'] ?? widget.currentGiftImage).toString();
    final String activeSenderName =
        (currentItem?['senderName'] ?? widget.senderName).toString();
    final String activeReceiverName =
        (currentItem?['receiverName'] ?? widget.receiverName).toString();
    final String activeSenderImage =
        (currentItem?['senderImage'] ?? widget.senderImage).toString();
    final String activeReceiverImage =
        (currentItem?['receiverImage'] ?? widget.receiverImage).toString();
    final int activeCount = (currentItem?['count'] as int?) ?? widget.giftCount;
    final bool activeIsLucky =
        (currentItem?['isLucky'] as bool?) ?? widget.isLuckyGift;
    final String activeComboKey =
        (currentItem?['comboKey'] ?? widget.comboKey).toString();
    final String activeGiftName =
        (currentItem?['giftName'] ?? widget.giftName).toString();
    final int activeSeq = (currentItem?['seq'] as int?) ?? widget.eventSequence;

    final bool isLuckyComboMode =
        activeIsLucky && activeCount > 5 && !isVideoThumbnail;

    if (isLuckyComboMode) {
      final bool isNewTrigger = _lockedLuckyToken != activeSeq ||
          _lockedLuckyCount != activeCount ||
          !_keepLuckyActive;

      _keepLuckyActive = true;
      _lockedLuckyKey = activeComboKey;
      _lockedLuckyImage = activeImage;
      _lockedLuckyName = activeGiftName;
      _lockedSenderName = activeSenderName;
      _lockedReceiverName = activeReceiverName;
      _lockedSenderImage = activeSenderImage;
      _lockedReceiverImage = activeReceiverImage;
      _lockedLuckyCount = activeCount;
      _lockedLuckyToken = activeSeq;
      _lastGiftKey = '';

      if (isNewTrigger) {
        _armLuckyLockTimer(activeCount);
      }
    }

    if (_keepLuckyActive) {
      return IgnorePointer(
        ignoring: true,
        child: SizedBox(
          width: fullWidth,
          height: fullHeight,
          child: LuckyComboOverlayWidget(
            isLuckyGift: true,
            comboKey: _lockedLuckyKey,
            giftImage: _lockedLuckyImage,
            giftName: _lockedLuckyName,
            giftCount: _lockedLuckyCount,
            senderName: _lockedSenderName,
            receiverName: _lockedReceiverName,
            senderImage: _lockedSenderImage,
            receiverImage: _lockedReceiverImage,
            triggerToken: _lockedLuckyToken,
          ),
        ),
      );
    }

    if (isVideoThumbnail ||
        activeImage.isEmpty ||
        (!widget.isGiftAnimating && currentItem == null)) {
      _lastGiftKey = '';
      return const SizedBox.shrink();
    }

    _syncAnimationTypeIfNeeded();
    final int animationType = _animationType;

    return IgnorePointer(
      ignoring: true,
      child: SizedBox(
        width: fullWidth,
        height: fullHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // ফুল স্ক্রিন গিফট এবং নাম/ছবি
            TweenAnimationBuilder<double>(
              key: ValueKey(_lastGiftKey),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.fastOutSlowIn,
              tween: Tween<double>(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return _applyRandomAnimation(
                    animationType, value, fullWidth, fullHeight, child!);
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // মেইন গিফট যা চারপাশ থেকে মিশে যাবে
                  _buildFullScreenSoftGift(activeImage, fullWidth, fullHeight),

                  // নাম এবং প্রোফাইল ছবি
                  Positioned(
                    bottom: 120,
                    child: _buildNameBadgeWithImages(
                      senderName: activeSenderName,
                      receiverName: activeReceiverName,
                      senderImage: activeSenderImage,
                      receiverImage: activeReceiverImage,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenSoftGift(
      String imageUrl, double fullWidth, double fullHeight) {
    final bool isLottie = imageUrl.toLowerCase().endsWith('.json');

    return ShaderMask(
      shaderCallback: (rect) {
        return RadialGradient(
          center: Alignment.center,
          radius: 0.65,
          colors: [
            Colors.black,
            Colors.black.withOpacity(0.8),
            Colors.transparent
          ],
          stops: const [0.0, 0.88, 1.0],
        ).createShader(rect);
      },
      blendMode: BlendMode.dstIn,
      child: SizedBox(
        width: fullWidth,
        height: fullHeight,
        child: isLottie
            ? Lottie.network(
                imageUrl,
                fit: BoxFit.contain,
                repeat: true,
                errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.thunderstorm,
                    size: 100,
                    color: Colors.yellow),
              )
            : CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                placeholder: (context, url) => const SizedBox.shrink(),
                errorWidget: (context, url, error) => const Icon(
                    Icons.thunderstorm,
                    size: 100,
                    color: Colors.yellow),
              ),
      ),
    );
  }

  Widget _buildNameBadgeWithImages({
    required String senderName,
    required String receiverName,
    required String senderImage,
    required String receiverImage,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white24, width: 1.5),
          boxShadow: [
            BoxShadow(
                color: Colors.blueAccent.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 2)
          ]),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildUserAvatar(senderImage),
          const SizedBox(width: 8),
          Text(
            senderName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(Icons.bolt, color: Colors.yellowAccent, size: 24),
          ),
          Text(
            receiverName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 8),
          _buildUserAvatar(receiverImage),
        ],
      ),
    );
  }

  Widget _buildUserAvatar(String imageUrl) {
    return Container(
      width: 35,
      height: 35,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                memCacheWidth: 105,
                memCacheHeight: 105,
              )
            : Container(
                color: Colors.grey,
                child: const Icon(Icons.person, size: 20, color: Colors.white)),
      ),
    );
  }

  Widget _applyRandomAnimation(
      int type, double value, double width, double height, Widget child) {
    if (type == 0) {
      return Transform.translate(
        offset: Offset(0, (1.0 - value) * 400),
        child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
      );
    } else if (type == 1) {
      return Transform.scale(
        scale: 0.3 + (value * 0.7),
        child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
      );
    } else {
      return Transform.rotate(
        angle: (1.0 - value) * 0.4,
        child: Transform.scale(
          scale: value,
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        ),
      );
    }
  }
}