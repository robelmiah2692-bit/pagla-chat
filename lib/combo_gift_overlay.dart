import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';
import 'dart:math' as math;

class LuckyComboItem {
  final String comboKey;
  final String senderName;
  final String senderImage;
  final String receiverName;
  final String receiverImage;
  final String giftName;
  final String giftImage;
  final int displayCount;
  final int targetCount;
  final int batchTimes;
  final int returnCoins;
  final int pulseVersion;
  final Offset targetSeatFraction;

  const LuckyComboItem({
    required this.comboKey,
    required this.senderName,
    required this.senderImage,
    required this.receiverName,
    required this.receiverImage,
    required this.giftName,
    required this.giftImage,
    required this.displayCount,
    required this.targetCount,
    required this.batchTimes,
    required this.returnCoins,
    required this.pulseVersion,
    this.targetSeatFraction = const Offset(0.5, 0.26),
  });

  LuckyComboItem copyWith({
    int? displayCount,
    int? targetCount,
    int? batchTimes,
    int? returnCoins,
    int? pulseVersion,
    String? giftImage,
    String? giftName,
    Offset? targetSeatFraction,
  }) {
    return LuckyComboItem(
      comboKey: comboKey,
      senderName: senderName,
      senderImage: senderImage,
      receiverName: receiverName,
      receiverImage: receiverImage,
      giftName: giftName ?? this.giftName,
      giftImage: giftImage ?? this.giftImage,
      displayCount: displayCount ?? this.displayCount,
      targetCount: targetCount ?? this.targetCount,
      batchTimes: batchTimes ?? this.batchTimes,
      returnCoins: returnCoins ?? this.returnCoins,
      pulseVersion: pulseVersion ?? this.pulseVersion,
      targetSeatFraction: targetSeatFraction ?? this.targetSeatFraction,
    );
  }
}

class _FlyingSeatGift {
  final int id;
  final String giftImage;
  final Offset startPos;
  final Offset endPos;
  final double spreadOffsetX;
  final double spreadOffsetY;

  const _FlyingSeatGift({
    required this.id,
    required this.giftImage,
    required this.startPos,
    required this.endPos,
    this.spreadOffsetX = 0.0,
    this.spreadOffsetY = 0.0,
  });
}

class LuckyComboOverlayWidget extends StatefulWidget {
  final bool isLuckyGift;
  final String comboKey;
  final String giftImage;
  final String giftName;
  final int giftCount;
  final String senderName;
  final String receiverName;
  final String senderImage;
  final String receiverImage;
  final int triggerToken;
  final Map<String, Offset>? seatPositionsFraction;

  const LuckyComboOverlayWidget({
    super.key,
    required this.isLuckyGift,
    required this.comboKey,
    required this.giftImage,
    required this.giftName,
    required this.giftCount,
    required this.senderName,
    required this.receiverName,
    required this.senderImage,
    required this.receiverImage,
    required this.triggerToken,
    this.seatPositionsFraction,
  });

  @override
  State<LuckyComboOverlayWidget> createState() =>
      _LuckyComboOverlayWidgetState();
}

class _LuckyComboOverlayWidgetState extends State<LuckyComboOverlayWidget> {
  final List<LuckyComboItem> _activeItems = [];
  final List<_FlyingSeatGift> _flyingGifts = [];
  final Map<String, Timer> _expireTimers = {};
  final math.Random _rng = math.Random();

  Timer? _rollTimer;
  int _pulseCounter = 0;
  int _burstCounter = 0;
  int _lastProcessedToken = -1;

  LuckyComboItem? _topHundredBanner;
  Timer? _hundredBannerTimer;

  @override
  void initState() {
    super.initState();
    if (widget.isLuckyGift &&
        widget.giftCount > 5 &&
        widget.giftImage.isNotEmpty) {
      _lastProcessedToken = widget.triggerToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onLuckyComboReceived();
      });
    }
  }

  @override
  void didUpdateWidget(covariant LuckyComboOverlayWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.isLuckyGift ||
        widget.giftCount <= 5 ||
        widget.giftImage.isEmpty) {
      return;
    }

    if (widget.triggerToken != _lastProcessedToken) {
      _lastProcessedToken = widget.triggerToken;
      _onLuckyComboReceived();
    }
  }

  // ৫ গিফট = ৪ সেকেন্ড, ১০ গিফট = ৮ সেকেন্ড, ১০০০ গিফট = ৮০০ সেকেন্ড
  int _totalDurationMsForCount(int count) {
    return math.max(1, count) * 800;
  }

  Offset _resolveSeatFraction(String receiver) {
    final map = widget.seatPositionsFraction;
    if (map != null && receiver.isNotEmpty) {
      if (map.containsKey(receiver)) return map[receiver]!;
      final digitMatch = RegExp(r'\d+').firstMatch(receiver);
      if (digitMatch != null && map.containsKey(digitMatch.group(0))) {
        return map[digitMatch.group(0)!]!;
      }
    }

    final digitMatch = RegExp(r'\d+').firstMatch(receiver);
    if (digitMatch != null) {
      final int seatNum = int.tryParse(digitMatch.group(0)!) ?? 1;
      final int col = ((seatNum - 1) % 4);
      final int row = ((seatNum - 1) ~/ 4).clamp(0, 2);
      return Offset(
        0.18 + (col * 0.20),
        0.24 + (row * 0.10),
      );
    }

    return Offset(
      0.26 + (_rng.nextDouble() * 0.48),
      0.24 + (_rng.nextDouble() * 0.14),
    );
  }

  // একই সাইজে ৬টা গিফট উঠে গিয়ে সিটের ওপরে আতশবাজির মতো ছড়িয়ে পড়বে
  void _launchGiftToReceiverSeat(
    Size screenSize,
    String imageUrl,
    Offset seatFraction, {
    int stripIndex = 0,
    int amount = 6,
  }) {
    if (imageUrl.isEmpty) return;

    final Offset startPos = Offset(
      115,
      screenSize.height * 0.76 - (stripIndex * 54),
    );
    final Offset endPos = Offset(
      (screenSize.width * seatFraction.dx)
          .clamp(96.0, screenSize.width - 154.0),
      (screenSize.height * seatFraction.dy)
          .clamp(135.0, screenSize.height * 0.46),
    );

    const double fireworkRadius = 96.0;

    for (int i = 0; i < amount; i++) {
      if (_flyingGifts.length >= 18) {
        _flyingGifts.removeAt(0);
      }
      final int currentId = _burstCounter + i;
      final double angle = (-math.pi / 2) + (i * (2 * math.pi / amount));
      final double spreadX = math.cos(angle) * fireworkRadius;
      final double spreadY = math.sin(angle) * fireworkRadius;

      _flyingGifts.add(
        _FlyingSeatGift(
          id: currentId,
          giftImage: imageUrl,
          startPos: startPos,
          endPos: endPos,
          spreadOffsetX: spreadX,
          spreadOffsetY: spreadY,
        ),
      );
      Timer(const Duration(milliseconds: 1050), () {
        if (mounted) {
          setState(() {
            _flyingGifts.removeWhere((b) => b.id == currentId);
          });
        }
      });
    }
    _burstCounter += amount;
  }

  void _clearComboByKey(String key) {
    _expireTimers[key]?.cancel();
    _expireTimers.remove(key);
    _activeItems.removeWhere((item) => item.comboKey == key);
    if (_topHundredBanner?.comboKey == key) {
      _hundredBannerTimer?.cancel();
      _topHundredBanner = null;
    }
  }

  void _onLuckyComboReceived() {
    _pulseCounter++;
    _burstCounter++;

    final String key = widget.comboKey.isNotEmpty
        ? widget.comboKey
        : '${widget.senderName}_${widget.giftName}_${widget.giftImage}';

    final int incomingBatch =
        widget.giftCount >= 100 ? 100 : (widget.giftCount >= 10 ? 10 : 5);

    final Offset seatFraction = _resolveSeatFraction(widget.receiverName);

    setState(() {
      final int existingIndex =
          _activeItems.indexWhere((item) => item.comboKey == key);

      LuckyComboItem updatedItem;
      if (existingIndex != -1) {
        final LuckyComboItem prev = _activeItems[existingIndex];
        final int newTarget = math.max(prev.targetCount + 1, widget.giftCount);
        final int nextBatch = newTarget >= 100
            ? 100
            : (nextBatchFromCount(newTarget, incomingBatch));
        final int nextCoins = prev.returnCoins + (nextBatch * 200);

        updatedItem = prev.copyWith(
          displayCount: 1,
          targetCount: newTarget,
          batchTimes: nextBatch,
          returnCoins: nextCoins,
          pulseVersion: _pulseCounter,
          giftImage: widget.giftImage,
          giftName: widget.giftName,
          targetSeatFraction: seatFraction,
        );
        _activeItems.removeAt(existingIndex);
      } else {
        updatedItem = LuckyComboItem(
          comboKey: key,
          senderName: widget.senderName.isNotEmpty ? widget.senderName : 'User',
          senderImage: widget.senderImage,
          receiverName: widget.receiverName,
          receiverImage: widget.receiverImage,
          giftName: widget.giftName.isNotEmpty ? widget.giftName : 'Lucky Gift',
          giftImage: widget.giftImage,
          displayCount: 1,
          targetCount: widget.giftCount,
          batchTimes: incomingBatch,
          returnCoins: widget.giftCount * 200,
          pulseVersion: _pulseCounter,
          targetSeatFraction: seatFraction,
        );
      }

      _activeItems.insert(0, updatedItem);
      if (_activeItems.length > 2) {
        final removed = _activeItems.removeLast();
        _clearComboByKey(removed.comboKey);
      }

      final int totalMs = _totalDurationMsForCount(updatedItem.targetCount);

      if (updatedItem.targetCount >= 100) {
        _topHundredBanner = updatedItem;
        _hundredBannerTimer?.cancel();
        _hundredBannerTimer = Timer(Duration(milliseconds: totalMs), () {
          if (mounted) {
            setState(() => _topHundredBanner = null);
          }
        });
      }

      final screenSize = MediaQuery.sizeOf(context);
      _launchGiftToReceiverSeat(
        screenSize,
        widget.giftImage,
        seatFraction,
        stripIndex: 0,
        amount: 6,
      );

      _expireTimers[key]?.cancel();
      _expireTimers[key] = Timer(Duration(milliseconds: totalMs), () {
        if (mounted) {
          setState(() => _clearComboByKey(key));
        }
      });
    });

    _startSyncedCountTimer();
  }

  int nextBatchFromCount(int count, int fallback) {
    if (count >= 100) return 100;
    if (count >= 10) return 10;
    return fallback;
  }

  void _startSyncedCountTimer() {
    _rollTimer?.cancel();

    final int maxTarget = _activeItems.isEmpty
        ? widget.giftCount
        : _activeItems.map((e) => e.targetCount).reduce(math.max);
    final int totalMs = _totalDurationMsForCount(maxTarget);
    const int tickMs = 100;
    final int startTimeMs = DateTime.now().millisecondsSinceEpoch;
    final screenSize = MediaQuery.sizeOf(context);
    int lastLaunchMs = startTimeMs;

    _rollTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      final int elapsedMs = nowMs - startTimeMs;
      final double progress = (elapsedMs / totalMs).clamp(0.0, 1.0);

      bool anyChanged = false;
      final List<String> completedKeys = [];

      // পুরো কাউন্ট চলাকালীন নিয়মিত বিরতিতে ৬টা করে গিফট উঠে গিয়ে আতশবাজির মতো ছড়িয়ে পড়বে
      if (nowMs - lastLaunchMs >= 800 && _activeItems.isNotEmpty) {
        lastLaunchMs = nowMs;
        final lead = _activeItems.first;
        _launchGiftToReceiverSeat(
          screenSize,
          lead.giftImage,
          lead.targetSeatFraction,
          stripIndex: 0,
          amount: 6,
        );
      }

      for (int i = 0; i < _activeItems.length; i++) {
        final item = _activeItems[i];
        if (item.displayCount < item.targetCount) {
          final int expectedCount =
              (1 + ((item.targetCount - 1) * progress)).round();
          final int nextDisplay = progress >= 1.0
              ? item.targetCount
              : (expectedCount > item.displayCount
                  ? math.min(item.targetCount, expectedCount)
                  : math.min(item.targetCount, item.displayCount + 1));

          if (nextDisplay != item.displayCount) {
            _activeItems[i] = item.copyWith(
              displayCount: nextDisplay,
              pulseVersion: item.pulseVersion + 1,
            );
            anyChanged = true;
          }

          if (_activeItems[i].displayCount >= _activeItems[i].targetCount &&
              progress >= 1.0) {
            completedKeys.add(item.comboKey);
          }
        } else if (progress >= 1.0) {
          completedKeys.add(item.comboKey);
        }
      }

      if (completedKeys.isNotEmpty) {
        for (final k in completedKeys) {
          _clearComboByKey(k);
        }
        anyChanged = true;
      }

      if (anyChanged) {
        setState(() {});
      }

      if (_activeItems.isEmpty) {
        if (mounted) setState(() {});
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _rollTimer?.cancel();
    _hundredBannerTimer?.cancel();
    for (final t in _expireTimers.values) {
      t.cancel();
    }
    _expireTimers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeItems.isEmpty &&
        _flyingGifts.isEmpty &&
        _topHundredBanner == null) {
      return const SizedBox.shrink();
    }

    final size = MediaQuery.sizeOf(context);

    return IgnorePointer(
      ignoring: true,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          children: [
            // নিচ থেকে উঠে সিটের ওপরে আতশবাজির মতো ছড়িয়ে পড়া ৬টা গিফট
            ..._flyingGifts.map((fly) {
              final bool isLottie =
                  fly.giftImage.toLowerCase().endsWith('.json');
              return Positioned(
                key: ValueKey('fly_${fly.id}'),
                left: fly.startPos.dx,
                top: fly.startPos.dy,
                child: RepaintBoundary(
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    builder: (context, t, child) {
                      const double burstStart = 0.62;
                      final double riseT = (t / burstStart).clamp(0.0, 1.0);
                      final double easedRise =
                          Curves.easeInOutCubic.transform(riseT);

                      final double burstT = t <= burstStart
                          ? 0.0
                          : Curves.easeOutQuart.transform(
                              ((t - burstStart) / (1.0 - burstStart))
                                  .clamp(0.0, 1.0),
                            );

                      final double gravityDrop = 16.0 * (burstT * burstT);
                      final double dx =
                          ((fly.endPos.dx - fly.startPos.dx) * easedRise) +
                              (fly.spreadOffsetX * burstT);
                      final double dy =
                          ((fly.endPos.dy - fly.startPos.dy) * easedRise) +
                              (fly.spreadOffsetY * burstT) +
                              gravityDrop;

                      final double scale = 1.0 + (0.32 * burstT);
                      final double opacity =
                          t < 0.78 ? 1.0 : ((1.0 - t) / 0.22).clamp(0.0, 1.0);

                      return Transform.translate(
                        offset: Offset(dx, dy),
                        child: Opacity(
                          opacity: opacity,
                          child: Transform.scale(
                            scale: scale,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: isLottie
                          ? Lottie.network(
                              fly.giftImage,
                              fit: BoxFit.contain,
                              repeat: false,
                              errorBuilder: (_, __, ___) => const SizedBox(),
                            )
                          : CachedNetworkImage(
                              imageUrl: fly.giftImage,
                              fit: BoxFit.contain,
                              memCacheWidth: 140,
                              memCacheHeight: 140,
                              placeholder: (_, __) => const SizedBox(),
                              errorWidget: (_, __, ___) => const SizedBox(),
                            ),
                    ),
                  ),
                ),
              );
            }),
            if (_topHundredBanner != null)
              Positioned(
                top: size.height * 0.13,
                left: 10,
                right: 14,
                child: RepaintBoundary(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFFF6D00)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '100',
                              style: TextStyle(
                                color: Color(0xFF7B1FA2),
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              'TIMES',
                              style: TextStyle(
                                color: Color(0xFF7B1FA2),
                                fontWeight: FontWeight.w900,
                                fontSize: 9,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF6A1B9A).withOpacity(0.92),
                                const Color(0xFFAD1457).withOpacity(0.88),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.amberAccent.withOpacity(0.75),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '${_topHundredBanner!.senderName} sends Lucky gift get ${_topHundredBanner!.batchTimes} times returns ${_topHundredBanner!.returnCoins} coins',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_activeItems.isNotEmpty)
              Positioned(
                left: 8,
                bottom: size.height * 0.24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _activeItems.map(_buildComboStrip).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

 Widget _buildComboStrip(LuckyComboItem item) {
  final bool isLottie = item.giftImage.toLowerCase().endsWith('.json');
  const String bannerAsset = 'assets/images/giftcuntb.webp';

  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: RepaintBoundary(
      child: SizedBox(
        // [ডানে-বামে বড়/ছোট করতে এটি বদলান: বাড়াতে 360/380, কমাতে 310/320]
        width: 300,
        // [উপরে-নিচে ছোট করতে এটি কমান (আগে 92 ছিল, এখন 78), বড় করতে বাড়ালে বাড়বে]
        height: 110,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned.fill(
              child: Image.asset(
                bannerAsset,
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5E2A84), Color(0xFF9C27B0)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ),
            // বামের হার্ট ব্যাজের ভেতরে সেন্ডারের ছবি
            // [বামে-ডানে নিতে left, উপরে-নিচে নিতে top বদলান]
            Positioned(
              left: 12,
              top: 25,
              child: _buildAvatar(item.senderImage),
            ),
            // মাঝের রিবনের ভেতরে নাম, রিটার্ন, গিফট এবং x1, x2 কাউন্ট
            // [বামে সরাতে left কমান, ডানে জায়গা বাড়াতে right কমান, উপরে-নিচে নিতে top/bottom বদলান]
            Positioned(
              left: 92,
              right: 22,
              top: 26,
              bottom: 18,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.senderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 3),
                            ],
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${item.batchTimes}x • +${item.returnCoins}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 3),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildGiftThumb(item.giftImage, isLottie),
                  const SizedBox(width: 4),
                  TweenAnimationBuilder<double>(
                    key: ValueKey('x_${item.comboKey}_${item.pulseVersion}'),
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    tween: Tween<double>(begin: 1.24, end: 1.0),
                    builder: (context, scale, child) {
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Text(
                      'x${item.displayCount}',
                      style: const TextStyle(
                        color: Color(0xFFFFF176),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        height: 1.0,
                        shadows: [
                          Shadow(
                            color: Color(0xFF0D47A1),
                            blurRadius: 6,
                            offset: Offset(0, 1),
                          ),
                          Shadow(
                            color: Colors.black,
                            blurRadius: 4,
                            offset: Offset(1, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildAvatar(String url) {
  return Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.amberAccent, width: 1.4),
    ),
    child: ClipOval(
      child: url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              memCacheWidth: 90,
              memCacheHeight: 90,
              errorWidget: (_, __, ___) => const Icon(
                Icons.person,
                size: 18,
                color: Colors.white70,
              ),
            )
          : const Icon(Icons.person, size: 18, color: Colors.white70),
    ),
  );
}

Widget _buildGiftThumb(String url, bool isLottie) {
  return SizedBox(
    width: 30,
    height: 30,
    child: isLottie
        ? Lottie.network(
            url,
            fit: BoxFit.contain,
            repeat: true,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.card_giftcard,
              size: 18,
              color: Colors.amberAccent,
            ),
          )
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            memCacheWidth: 90,
            memCacheHeight: 90,
            errorWidget: (_, __, ___) => const Icon(
              Icons.card_giftcard,
              size: 18,
              color: Colors.amberAccent,
            ),
          ),
  );
}
}
