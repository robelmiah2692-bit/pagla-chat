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
    final key =
        '${widget.currentGiftImage}_${widget.senderName}_${widget.receiverName}_${widget.eventSequence}';
    if (widget.isGiftAnimating && key != _lastGiftKey) {
      _lastGiftKey = key;
      _animationType = _random.nextInt(3);
    } else if (!widget.isGiftAnimating) {
      _lastGiftKey = '';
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

  @override
  void dispose() {
    _luckyLockTimer?.cancel();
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

    final bool isLuckyComboMode =
        widget.isLuckyGift && widget.giftCount > 5 && !isVideoThumbnail;

    if (isLuckyComboMode) {
      final bool isNewTrigger = _lockedLuckyToken != widget.eventSequence ||
          _lockedLuckyCount != widget.giftCount ||
          !_keepLuckyActive;

      _keepLuckyActive = true;
      _lockedLuckyKey = widget.comboKey;
      _lockedLuckyImage = widget.currentGiftImage;
      _lockedLuckyName = widget.giftName;
      _lockedSenderName = widget.senderName;
      _lockedReceiverName = widget.receiverName;
      _lockedSenderImage = widget.senderImage;
      _lockedReceiverImage = widget.receiverImage;
      _lockedLuckyCount = widget.giftCount;
      _lockedLuckyToken = widget.eventSequence;
      _lastGiftKey = '';

      if (isNewTrigger) {
        _armLuckyLockTimer(widget.giftCount);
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
        widget.currentGiftImage.isEmpty ||
        !widget.isGiftAnimating) {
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
                  _buildFullScreenSoftGift(fullWidth, fullHeight),

                  // নাম এবং প্রোফাইল ছবি
                  Positioned(
                    bottom: 120,
                    child: _buildNameBadgeWithImages(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenSoftGift(double fullWidth, double fullHeight) {
    final bool isLottie = widget.currentGiftImage.toLowerCase().endsWith('.json');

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
                widget.currentGiftImage,
                fit: BoxFit.contain,
                repeat: true,
                errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.thunderstorm,
                    size: 100,
                    color: Colors.yellow),
              )
            : CachedNetworkImage(
                imageUrl: widget.currentGiftImage,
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

  Widget _buildNameBadgeWithImages() {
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
          _buildUserAvatar(widget.senderImage),
          const SizedBox(width: 8),
          Text(
            widget.senderName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(Icons.bolt, color: Colors.yellowAccent, size: 24),
          ),
          Text(
            widget.receiverName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 8),
          _buildUserAvatar(widget.receiverImage),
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