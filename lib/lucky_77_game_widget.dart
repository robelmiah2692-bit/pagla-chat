import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pagla_chat/lucky77_top_winners_sheet.dart';
import 'package:pagla_chat/main.dart';
import 'package:flutter/services.dart';

class Lucky77GameWidget extends StatefulWidget {
  final String roomId;
  final VoidCallback? onClose;

  const Lucky77GameWidget({
    super.key,
    required this.roomId,
    this.onClose,
  });

  @override
  State<Lucky77GameWidget> createState() => _Lucky77GameWidgetState();
}

class _Lucky77GameWidgetState extends State<Lucky77GameWidget>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AudioPlayer _spinPlayer = AudioPlayer();
  final AudioPlayer _fxPlayer = AudioPlayer();

  late AnimationController _wheelController;
  late Animation<double> _wheelAnimation;
  late AnimationController _bannerController;

  double _currentAngle = 0;
  int _countdown = 15;
  bool _isSpinning = false;
  bool _showGuessingBanner = false;
  bool _showSettlementPopup = false;
  bool _isSoundOn = true;

  int _roundCounter = 1129000050;
  int _userDiamonds = 0;
  String _userName = "User";
  String? _userAvatar;

  int _selectedChip = 100;
  final List<int> _chipValues = [10, 100, 1000, 10000, 50000];
  List<dynamic> _lastRoundBets = [];

  // ৩টি প্রধান বেটিং কার্ড (নিজের ডিজাইন করা ছবি সহ)
  final List<dynamic> _betCards = [
    {
      'id': 'Apple',
      'label': 'Apple',
      'mult': 2,
      'asset': 'assets/images/apple.webp',
      'badge': 'UP!',
      'accent': Colors.redAccent,
    },
    {
      'id': '777',
      'label': '777',
      'mult': 8,
      'asset': 'assets/images/777.webp',
      'badge': null,
      'accent': Colors.amber,
    },
    {
      'id': 'Watermelon',
      'label': 'Watermelon',
      'mult': 2,
      'asset': 'assets/images/watermelon.webp',
      'badge': null,
      'accent': Colors.greenAccent,
    },
  ];

  // হুইলের ৮টি স্লাইস (নিজের ডিজাইন করা ছবি সহ)
  final List<dynamic> _wheelSlices = [
    {
      'id': 'Watermelon',
      'label': 'Watermelon',
      'asset': 'assets/images/watermelon.webp',
      'mult': 2
    },
    {
      'id': 'Apple',
      'label': 'Apple',
      'asset': 'assets/images/apple.webp',
      'mult': 2
    },
    {
      'id': 'Watermelon',
      'label': 'Watermelon',
      'asset': 'assets/images/watermelon.webp',
      'mult': 2
    },
    {
      'id': 'Apple',
      'label': 'Apple',
      'asset': 'assets/images/apple.webp',
      'mult': 2
    },
    {
      'id': 'Watermelon',
      'label': 'Watermelon',
      'asset': 'assets/images/watermelon.webp',
      'mult': 2
    },
    {
      'id': 'Apple',
      'label': 'Apple',
      'asset': 'assets/images/apple.webp',
      'mult': 2
    },
    {'id': '777', 'label': '777', 'asset': 'assets/images/777.webp', 'mult': 8},
    {
      'id': 'Apple',
      'label': 'Apple',
      'asset': 'assets/images/apple.webp',
      'mult': 2
    },
  ];

  // প্রতিটি কার্ডে ইউজারের নিজের বেট ও লাইভ রুম বেট কাউন্টার (যেমন আছে তেমনই থাকবে)
  final Map<String, int> _myBets = {
    'Apple': 0,
    '777': 0,
    'Watermelon': 0,
  };
  final Map<String, int> _roomPoolBets = {
    'Apple': 0,
    '777': 0,
    'Watermelon': 0,
  };

  // রিসেন্ট রেজাল্টেও নিজের ছবিগুলো রাখা
  List<String> _recentResults = [
    'assets/images/watermelon.webp',
    'assets/images/apple.webp',
    'assets/images/watermelon.webp',
    'assets/images/777.webp',
    'assets/images/watermelon.webp',
    'assets/images/apple.webp',
    'assets/images/watermelon.webp',
    'assets/images/apple.webp',
  ];
  List<String> _liveTickerItems = [
    "won 💎 240000",
    "won 💎 100000",
    "won 💎 500000",
  ];
  List<dynamic> _settlementWinners = [];

  // হাউস ব্যালেন্স ও ডায়নামিক লজিক ট্র্যাকার
  int _sessionBet = 0;
  int _sessionWon = 0;
  int _lossStreak = 0;
  int _winStreak = 0;
  int _lastPatternMode = -1;
  DocumentReference? _cachedUserDocRef;

  Timer? _roundTimer;
  Timer? _roomActivityTimer;

  String get _effectiveUserId {
    if (AppData.myID.isNotEmpty) return AppData.myID;
    return _auth.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _wheelAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _wheelController, curve: Curves.easeOutCubic),
    );

    _bannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _loadLucky77Images();
    _loadUserProfile();
    _startNewRound();
  }

  Future<void> _loadUserProfile() async {
    final uid = _effectiveUserId;
    final authUser = _auth.currentUser;
    if (uid.isEmpty && authUser == null) return;

    try {
      DocumentReference? ref;
      final usersCol = FirebaseFirestore.instance.collection('users');

      if (uid.isNotEmpty) {
        final directDoc = await usersCol.doc(uid).get();
        if (directDoc.exists) {
          ref = directDoc.reference;
        } else {
          var q = await usersCol.where('uID', isEqualTo: uid).limit(1).get();
          if (q.docs.isEmpty) {
            q = await usersCol.where('authUID', isEqualTo: uid).limit(1).get();
          }
          if (q.docs.isNotEmpty) ref = q.docs.first.reference;
        }
      }

      if (ref == null && authUser?.email != null) {
        final q = await usersCol
            .where('email', isEqualTo: authUser!.email)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty) ref = q.docs.first.reference;
      }

      if (ref != null) {
        _cachedUserDocRef = ref;
        final snap = await ref.get();
        if (snap.exists && mounted) {
          final data = snap.data() as Map<String, dynamic>?;
          setState(() {
            _userDiamonds =
                int.tryParse(data?['diamonds']?.toString() ?? '0') ?? 0;
            _userName =
                data?['name']?.toString() ?? authUser?.displayName ?? 'Player';
            _userAvatar =
                data?['photoUrl']?.toString() ?? data?['avatar']?.toString();
          });
        }
      }
    } catch (e) {
      debugPrint("Lucky77 profile load error: $e");
    }
  }

  Future<void> _syncDiamondsDelta(int delta) async {
    if (delta == 0) return;
    final uid = _effectiveUserId;
    if (uid.isEmpty && _cachedUserDocRef == null) return;

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        DocumentReference ref = _cachedUserDocRef ??
            FirebaseFirestore.instance.collection('users').doc(uid);
        DocumentSnapshot snap = await tx.get(ref);

        if (!snap.exists) return;
        int current =
            int.tryParse(snap.get('diamonds')?.toString() ?? '0') ?? 0;
        int updated = max(0, current + delta);
        tx.update(ref, {'diamonds': updated});

        if (mounted) {
          setState(() {
            _userDiamonds = updated;
          });
        }
      });
    } catch (e) {
      debugPrint("Lucky77 diamond sync error: $e");
    }
  }

  ui.Image? _watermelonImg;
  ui.Image? _appleImg;
  ui.Image? _lucky777Img;
  bool _wheelImagesLoaded = false;

  Future<void> _loadLucky77Images() async {
    try {
      final wm = await _decodeUiImage('assets/images/watermelon.webp', 120);
      final ap = await _decodeUiImage('assets/images/apple.webp', 120);
      final s7 = await _decodeUiImage('assets/images/777.webp', 140);
      if (!mounted) return;
      setState(() {
        _watermelonImg = wm;
        _appleImg = ap;
        _lucky777Img = s7;
        _wheelImagesLoaded = true;
      });
    } catch (e) {
      debugPrint('Wheel image load error: $e');
    }
  }

  Future<ui.Image> _decodeUiImage(String path, int targetWidth) async {
    final ByteData bytes = await rootBundle.load(path);
    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(),
      targetWidth: targetWidth,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    return frame.image;
  }

// State ক্লাসে লাস্ট রাউন্ডের টপ উইনার লিস্ট (স্পিন/সেটেলমেন্ট শেষে আপডেট করবেন)
  List<Lucky77TopWinnerItem> _lastRoundTopWinners = [];

  void _openLastTopWinnersSheet() {
    final List<String> poolAvatars = [...maleAvatars, ...femaleAvatars];

    // রিয়েল লাস্ট উইনার থাকলে সেগুলো আগে নেওয়া; না থাকলে ডামি/রাউন্ড ডেমো ডাটা বড় থেকে ছোট সাজিয়ে ১০ জন তৈরি করা
    final List<Lucky77TopWinnerItem> source = _lastRoundTopWinners.isNotEmpty
        ? _lastRoundTopWinners
        : List.generate(10, (i) {
            final List<int> sampleWins = [
              1000000,
              450000,
              250000,
              150000,
              100000,
              80000,
              60000,
              50000,
              30000,
              20000,
            ];
            return Lucky77TopWinnerItem(
              name: 'Winner ${i + 1}',
              userId: '${100240 + i * 17 + (_roundCounter % 9)}',
              avatarUrl: poolAvatars.isNotEmpty
                  ? poolAvatars[(i + _roundCounter) % poolAvatars.length]
                  : '',
              winAmount: sampleWins[i],
            );
          });

    showLucky77TopWinnersSheet(
      context: context,
      roundNumber: _roundCounter,
      winners: source,
      fallbackAvatars: poolAvatars,
      formatAmount: _formatCompactNumber,
    );
  }

  Future<void> _playClockSound() async {
    if (!_isSoundOn) return;
    try {
      await _fxPlayer.stop();
      await _fxPlayer.setReleaseMode(ReleaseMode.stop);
      await _fxPlayer.play(AssetSource('sounds/clocksound.mp3'));
    } catch (e) {
      debugPrint("Clock sound error: $e");
    }
  }

  void _startNewRound() {
    _roundTimer?.cancel();
    _roomActivityTimer?.cancel();
    if (!mounted) return;

    setState(() {
      _roundCounter++;
      _countdown = 15;
      _isSpinning = false;
      _showSettlementPopup = false;
      _showGuessingBanner = true;
      _settlementWinners.clear();
      _myBets['Apple'] = 0;
      _myBets['777'] = 0;
      _myBets['Watermelon'] = 0;
      _roomPoolBets['Apple'] = 0;
      _roomPoolBets['777'] = 0;
      _roomPoolBets['Watermelon'] = 0;
    });

    // ১৫ সেকেন্ডের শুরুতেই (15s) ৭ সেকেন্ডের ঘড়ির সাউন্ড চালু
    _playClockSound();

    _bannerController.forward(from: 0.0);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() => _showGuessingBanner = false);
      }
    });

    // ভিডিওর মতো কাউন্টডাউন চলাকালীন রুমের বেট পুল ও লাইভ উইন টিকার আপডেট
    final rand = Random();
    _roomActivityTimer =
        Timer.periodic(const Duration(milliseconds: 900), (timer) {
      if (!mounted || _isSpinning || _countdown <= 1) {
        timer.cancel();
        return;
      }
      setState(() {
        _roomPoolBets['Apple'] =
            (_roomPoolBets['Apple'] ?? 0) + (rand.nextInt(18) + 2) * 1000;
        _roomPoolBets['777'] =
            (_roomPoolBets['777'] ?? 0) + (rand.nextInt(9) + 1) * 800;
        _roomPoolBets['Watermelon'] =
            (_roomPoolBets['Watermelon'] ?? 0) + (rand.nextInt(22) + 3) * 1200;

        if (rand.nextInt(100) < 45) {
          final sampleWins = [10000, 20000, 40000, 100000, 240000];
          int w = sampleWins[rand.nextInt(sampleWins.length)];
          _liveTickerItems = ["won 💎 $w", ..._liveTickerItems.take(4)];
        }
      });
    });

    // হুইল ঘোরার আগের ১৫ সেকেন্ডের কাউন্টডাউন টাইমার
    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_isSpinning) return;

      if (_countdown > 1) {
        setState(() => _countdown--);

        // 15s-এ শুরু হওয়া ৭s সাউন্ডের পর 8s ও 2s-এর বদলে 8s ও 1s-এ মিলিয়ে চালানো
        if (_countdown == 8 || _countdown == 1) {
          _playClockSound();
        }
      } else {
        timer.cancel();
        setState(() => _countdown = 0);
        _fxPlayer.stop();
        _executeSpinRound();
      }
    });
  }

  Future<void> _placeBet(String cardId, {int? customAmount}) async {
    if (_isSpinning || _countdown <= 1) return;
    final amount = customAmount ?? _selectedChip;
    if (amount <= 0) return;

    if (_userDiamonds < amount) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Not enough diamonds!"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    setState(() {
      _userDiamonds -= amount;
      _myBets[cardId] = (_myBets[cardId] ?? 0) + amount;
      _roomPoolBets[cardId] = (_roomPoolBets[cardId] ?? 0) + amount;
      _sessionBet += amount;
    });

    if (_isSoundOn) {
      await _fxPlayer.play(AssetSource('sounds/clicksound.mp3'));
    }

    await _syncDiamondsDelta(-amount);
  }

  int _lastWinningSliceIndex = -1;

  Future<void> _repeatLastBets() async {
    if (_isSpinning || _countdown <= 1 || _lastRoundBets.isEmpty) return;
    int totalNeeded = 0;
    for (final item in _lastRoundBets) {
      totalNeeded += (item['amount'] as int? ?? 0);
    }
    if (totalNeeded <= 0 || _userDiamonds < totalNeeded) return;

    for (final item in _lastRoundBets) {
      final slot = item['slot']?.toString() ?? '';
      final amt = item['amount'] as int? ?? 0;
      if (_myBets.containsKey(slot) && amt > 0) {
        await _placeBet(slot, customAmount: amt);
      }
    }
  }

  /// স্লট অনুযায়ী মোট বেট ও সম্ভাব্য পেআউট হিসাব করার হেল্পার (মাল্টি-ইউজার + নিজের বেট)
  int _getSlotExposureAmount(String slotId, int mult) {
    int slotBet = (_myBets[slotId] ?? 0);

    // যদি আপনার ক্লাসে স্লটভিত্তিক মোট বেটের ম্যাপ থাকে (যেমন _allSlotBets / _slotTotalBets), তবে তা যোগ হবে
    try {
      final dynamic self = this;
      final dynamic externalMap =
          self._allSlotBets ?? self._slotTotalBets ?? self._totalSlotBets;
      if (externalMap is Map) {
        final extVal = externalMap[slotId];
        if (extVal is num && extVal.toInt() > slotBet) {
          slotBet = extVal.toInt();
        }
      }
    } catch (_) {
      // এক্সটার্নাল ম্যাপ না থাকলে _myBets দিয়েই চলবে
    }

    return slotBet * mult;
  }

  int _getSlotBetAmount(String slotId) {
    int bet = (_myBets[slotId] ?? 0);
    try {
      final dynamic self = this;
      final dynamic externalMap =
          self._allSlotBets ?? self._slotTotalBets ?? self._totalSlotBets;
      if (externalMap is Map) {
        final extVal = externalMap[slotId];
        if (extVal is num && extVal.toInt() > bet) {
          bet = extVal.toInt();
        }
      }
    } catch (_) {}
    return bet;
  }

  int _finalizeSlicePick(int pickedIndex, Random rand) {
    if (_wheelSlices.length > 1 && pickedIndex == _lastWinningSliceIndex) {
      // পরপর একই স্লাইস এড়াতে রেন্ডমভাবে অন্য একটি স্লাইসে শিফট করা (৪০% চান্সে)
      if (rand.nextInt(100) < 40) {
        pickedIndex = (pickedIndex + 1 + rand.nextInt(_wheelSlices.length - 1)) %
            _wheelSlices.length;
      }
    }
    _lastWinningSliceIndex = pickedIndex;
    return pickedIndex;
  }

  /// অ্যাপের ব্যালেন্স ও লাভ ধরে রেখে ডায়নামিক মাস্টারমাইন্ড মোডে উইনিং স্লাইস নির্ধারণ
  int _pickBalancedSliceIndex() {
    if (_wheelSlices.isEmpty) return 0;

    final rand = Random();
    final int appleBet = _getSlotBetAmount('Apple');
    final int sevenBet = _getSlotBetAmount('777');
    final int melonBet = _getSlotBetAmount('Watermelon');
    final int totalTrackedBet = appleBet + sevenBet + melonBet;

    final int myTotalBet = (_myBets['Apple'] ?? 0) +
        (_myBets['777'] ?? 0) +
        (_myBets['Watermelon'] ?? 0);

    if (totalTrackedBet <= 0) {
      return _finalizeSlicePick(rand.nextInt(_wheelSlices.length), rand);
    }

    // সব স্লটে বেট ধরলে সবচেয়ে কম পেআউট (exposure) যে স্লাইসে, সেটি বেছে নেওয়া
    final bool betOnAllThree = appleBet > 0 && sevenBet > 0 && melonBet > 0;
    if (betOnAllThree) {
      int bestIdx = 0;
      int lowestExposure = 1 << 60;
      for (int i = 0; i < _wheelSlices.length; i++) {
        final slice = _wheelSlices[i];
        final String id = slice['id'].toString();
        final int mult = (slice['mult'] as int?) ?? 2;
        final int exposure = _getSlotExposureAmount(id, mult);
        if (exposure < lowestExposure) {
          lowestExposure = exposure;
          bestIdx = i;
        }
      }
      _winStreak = 0;
      return _finalizeSlicePick(bestIdx, rand);
    }

    final int netUserProfit = _sessionWon - _sessionBet;
    final bool userIsAhead = netUserProfit > 0;

    // ইউজার নেট লাভে থাকলে বা পরপর জিতলে শূন্য বা কম বেটের স্লাইসে রেন্ডম পিক
    if (userIsAhead || _winStreak >= 2) {
      _winStreak = 0;
      final zeroBetIndices = <int>[];
      for (int i = 0; i < _wheelSlices.length; i++) {
        final String id = _wheelSlices[i]['id'].toString();
        if (_getSlotBetAmount(id) == 0) {
          zeroBetIndices.add(i);
        }
      }
      if (zeroBetIndices.isNotEmpty) {
        return _finalizeSlicePick(
          zeroBetIndices[rand.nextInt(zeroBetIndices.length)],
          rand,
        );
      }
    }

    // ৪টি ভিন্ন মাস্টারমাইন্ড স্ট্র্যাটেজি মোড — প্রতি রাউন্ডে পরিবর্তনশীল যাতে ইউজার ধরতে না পারে
    int strategyMode = rand.nextInt(4);
    if (strategyMode == _lastPatternMode) {
      strategyMode = (strategyMode + 1 + rand.nextInt(3)) % 4;
    }
    _lastPatternMode = strategyMode;

    // মাঝে মাঝে নিয়ন্ত্রিত ছোট জিত দিয়ে ইউজারের আগ্রহ ধরে রাখা
    bool hookWin = false;
    if (_lossStreak >= 3) {
      hookWin = rand.nextInt(100) < 28;
    } else if (myTotalBet > 0 && myTotalBet <= _selectedChip * 2) {
      hookWin = rand.nextInt(100) < 12;
    } else {
      hookWin = rand.nextInt(100) < 4;
    }

    if (hookWin && myTotalBet > 0) {
      String topMyCard = 'Apple';
      int maxMyBet = -1;
      _myBets.forEach((k, v) {
        if (v > maxMyBet) {
          maxMyBet = v;
          topMyCard = k;
        }
      });

      final matchingIndices = <int>[];
      for (int i = 0; i < _wheelSlices.length; i++) {
        if (_wheelSlices[i]['id'] == topMyCard) {
          final int mult = (_wheelSlices[i]['mult'] as int?) ?? 2;
          final int possibleWin = maxMyBet * mult;
          final int totalSlotExposure = _getSlotExposureAmount(topMyCard, mult);
          if (possibleWin <= max(myTotalBet * 2, 5000) &&
              totalSlotExposure <= max(totalTrackedBet * 2, 10000)) {
            matchingIndices.add(i);
          }
        }
      }
      if (matchingIndices.isNotEmpty) {
        _winStreak++;
        return _finalizeSlicePick(
          matchingIndices[rand.nextInt(matchingIndices.length)],
          rand,
        );
      }
    }

    // স্লাইসগুলোর মধ্যে যে স্লটে বেট/পেআউট বেশি সেখানে নেগেটিভ ওয়েট দিয়ে রেন্ডম সিলেকশন
    int maxExposure = 1;
    for (int i = 0; i < _wheelSlices.length; i++) {
      final slice = _wheelSlices[i];
      final String id = slice['id'].toString();
      final int mult = (slice['mult'] as int?) ?? 2;
      final int exp = _getSlotExposureAmount(id, mult);
      if (exp > maxExposure) maxExposure = exp;
    }

    final List<int> weights = List<int>.filled(_wheelSlices.length, 1);
    for (int i = 0; i < _wheelSlices.length; i++) {
      final slice = _wheelSlices[i];
      final String id = slice['id'].toString();
      final int mult = (slice['mult'] as int?) ?? 2;
      final int exp = _getSlotExposureAmount(id, mult);
      final int betAmt = _getSlotBetAmount(id);

      // যত বেশি বেট/পেআউট, তত কম চান্স
      final double pressureRatio = (exp / maxExposure).clamp(0.0, 1.0);
      int w = ((1.0 - pressureRatio) * 80).round() + 5;

      if (strategyMode == 0) {
        // মোড ০: শূন্য বা একদম কম বেটের স্লাইসে বাড়তি ওয়েট
        if (betAmt == 0) w += 60;
      } else if (strategyMode == 1) {
        // মোড ১: হাই-মাল্টিপ্লায়ার ওভার-এক্সপোজড স্লাইসকে কঠোরভাবে এড়িয়ে চলা
        if (exp > (totalTrackedBet * 1.2)) w = 1;
      } else if (strategyMode == 2) {
        // মোড ২: সেমি-র‍্যান্ডম ডিসপার্সড পিক (প্যাটার্ন ভাঙার জন্য)
        w = rand.nextInt(35) + (betAmt == 0 ? 35 : 3);
      } else {
        // মোড ৩: লিস্ট-এক্সপোজার স্লাইসকে প্রাধান্য দেওয়া
        w = exp == 0 ? 90 : (w ~/ 2).clamp(2, 40);
      }

      weights[i] = max(1, w);
    }

    int totalWeight = 0;
    for (final w in weights) {
      totalWeight += w;
    }

    int roll = rand.nextInt(totalWeight);
    for (int i = 0; i < _wheelSlices.length; i++) {
      roll -= weights[i];
      if (roll < 0) {
        return _finalizeSlicePick(i, rand);
      }
    }

    return _finalizeSlicePick(rand.nextInt(_wheelSlices.length), rand);
  }
  Future<void> _executeSpinRound() async {
    if (_isSpinning) return;
    _roomActivityTimer?.cancel();

    setState(() {
      _isSpinning = true;
      _countdown = 3;
    });

    _playSpinSound(
        "https://github.com/robelmiah2692-bit/vip-badges/raw/refs/heads/main/officialall/spin_sound.mp3.mp3");

    final int winIdx = _pickBalancedSliceIndex();
    final winningSlice = _wheelSlices[winIdx];
    final String winningId = winningSlice['id'].toString();
    final int mult = winningSlice['mult'] as int? ?? 2;

    final int sliceCount = _wheelSlices.length;
    final double degPerSlice = 360.0 / sliceCount;
    final double targetModAngle =
        (360.0 - (winIdx * degPerSlice) - (degPerSlice / 2)) % 360.0;
    final double currentMod = _currentAngle % 360.0;
    final double deltaToTarget = (targetModAngle - currentMod + 360.0) % 360.0;
    final double endAngle = _currentAngle + (360.0 * 7) + deltaToTarget;

    _wheelAnimation = Tween<double>(begin: _currentAngle, end: endAngle)
        .animate(CurvedAnimation(
      parent: _wheelController,
      curve: Curves.easeOutCubic,
    ));

    // ৩ সেকেন্ড কাউন্টডাউন + হুইল স্পিন
    final spinCountTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() => _countdown--);
      }
    });

    _wheelController.reset();
    await _wheelController.forward();
    spinCountTimer.cancel();
    _currentAngle = endAngle;

    try {
      await _spinPlayer.stop();
    } catch (_) {}

    if (!mounted) return;

    // বর্তমান রাউন্ডের বেট পরবর্তী রাউন্ডে Repeat করার জন্য সংরক্ষণ
    final recordedBets = [];
    _myBets.forEach((slot, amt) {
      if (amt > 0) {
        recordedBets.add({'slot': slot, 'amount': amt});
      }
    });
    if (recordedBets.isNotEmpty) {
      _lastRoundBets = recordedBets;
    }

    final int myWinBet = _myBets[winningId] ?? 0;
    final int myTotalBet = (_myBets['Apple'] ?? 0) +
        (_myBets['777'] ?? 0) +
        (_myBets['Watermelon'] ?? 0);
    int myPayout = 0;

    if (myWinBet > 0) {
      myPayout = myWinBet * mult;
      _sessionWon += myPayout;
      _lossStreak = 0;
      await _syncDiamondsDelta(myPayout);
      _playFx(
          "https://github.com/robelmiah2692-bit/vip-badges/raw/refs/heads/main/officialall/winlucy.mp3");
    } else {
      if (myTotalBet > 0) {
        _lossStreak++;
      }
      _winStreak = 0;
      _playFx(
          "https://github.com/robelmiah2692-bit/vip-badges/raw/refs/heads/main/officialall/lose.mp3");
    }

    // Settlement পপ-আপের টপ ৩ র‍্যাঙ্কিং প্রস্তুত করা
    final List<dynamic> ranking = [
      {
        'name': _userName,
        'avatar': _userAvatar,
        'invest': myTotalBet,
        'win': myPayout,
        'isMe': true,
      },
      {
        'name': 'CrownKing',
        'avatar': null,
        'invest': 350000,
        'win': winningId == '777' ? 2800000 : 700000,
        'isMe': false,
      },
      {
        'name': 'LuckyStar',
        'avatar': null,
        'invest': 120000,
        'win': winningId == '777' ? 960000 : 240000,
        'isMe': false,
      },
    ];
    ranking.sort((a, b) => (b['win'] as int).compareTo(a['win'] as int));

    final String winAssetPath = (winningSlice['asset'] != null &&
            winningSlice['asset'].toString().isNotEmpty)
        ? winningSlice['asset'].toString()
        : (winningId == 'Watermelon'
            ? 'assets/images/watermelon.webp'
            : (winningId == '777'
                ? 'assets/images/777.webp'
                : 'assets/images/apple.webp'));

    // ১. হুইল থামার পর ইউজার যেন স্লাইস দেখতে পারে, তাই একটু ডিলে
    await Future.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;

    // ২. এবার রেজাল্ট স্ট্রিপ, টিকার ও সেটেলমেন্ট পপ-আপ দেখানো
    setState(() {
      _recentResults = [
        winAssetPath,
        ..._recentResults.take(9),
      ];
      if (myWinBet > 0) {
        _liveTickerItems = ["won 💎 $myPayout", ..._liveTickerItems.take(4)];
      }
      _settlementWinners = ranking.take(3).toList();
      _showSettlementPopup = true;
    });

    // ৩. পপ-আপ দেখার সময় দিয়ে নতুন রাউন্ড শুরু
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;

    _startNewRound();
  }

  Future<void> _playSpinSound(String url) async {
    if (!_isSoundOn) return;
    try {
      await _spinPlayer.setReleaseMode(ReleaseMode.loop);
      await _spinPlayer.play(UrlSource(url));
    } catch (_) {}
  }

  Future<void> _playFx(String url) async {
    if (!_isSoundOn) return;
    try {
      await _fxPlayer.play(UrlSource(url));
    } catch (_) {}
  }

  String _formatCompactNumber(int n) {
    if (n >= 1000000) {
      return "${(n / 1000000).toStringAsFixed(1)}M";
    }
    if (n >= 1000) {
      return "${(n / 1000).toStringAsFixed(1)}K";
    }
    return "$n";
  }

  String _formatChipLabel(int val) {
    if (val >= 1000) {
      return "${val ~/ 1000}K";
    }
    return "$val";
  }

  // ২০টি রিয়েল অবতার লিস্ট
  final List<String> maleAvatars = [
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(1).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(2).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(3).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(4).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(5).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(6).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(7).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(8).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(9).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(10).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(11).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(12).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(13).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(14).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(15).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(16).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(17).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(18).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(19).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(20).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(21).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(22).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(23).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(24).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(25).jpg",
    "https://images.pexels.com/photos/2379004/pexels-photo-2379004.jpeg?auto=compress&cs=tinysrgb&w=200&v=1",
    "https://images.pexels.com/photos/2182970/pexels-photo-2182970.jpeg?auto=compress&cs=tinysrgb&w=200&v=2",
    "https://images.pexels.com/photos/1043474/pexels-photo-1043474.jpeg?auto=compress&cs=tinysrgb&w=200&v=3",
    "https://images.pexels.com/photos/91227/pexels-photo-91227.jpeg?auto=compress&cs=tinysrgb&w=200&v=5",
    "https://images.pexels.com/photos/1681010/pexels-photo-1681010.jpeg?auto=compress&cs=tinysrgb&w=200&v=6",
    "https://images.pexels.com/photos/837358/pexels-photo-837358.jpeg?auto=compress&cs=tinysrgb&w=200&v=7",
    "https://images.pexels.com/photos/775358/pexels-photo-775358.jpeg?auto=compress&cs=tinysrgb&w=200&v=8",
    "https://images.pexels.com/photos/1516680/pexels-photo-1516680.jpeg?auto=compress&cs=tinysrgb&w=200&v=9",
    "https://images.pexels.com/photos/1431282/pexels-photo-1431282.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1043471/pexels-photo-1043471.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1559486/pexels-photo-1559486.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1680172/pexels-photo-1680172.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1212984/pexels-photo-1212984.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1516680/pexels-photo-1516680.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1080213/pexels-photo-1080213.jpeg?auto=compress&cs=tinysrgb&w=200",
  ];
  final List<String> femaleAvatars = [
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(1).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(2).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(3).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(4).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(5).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(6).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(7).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(8).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(9).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(10).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(11).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(12).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(13).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(14).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(15).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(16).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(17).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(18).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(19).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(20).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(21).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(22).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(23).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(24).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(25).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(26).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(27).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(28).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(29).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(30).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(31).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(32).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(33).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(34).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(35).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(36).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(37).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(38).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(39).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(40).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(41).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(42).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(43).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(44).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(45).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(46).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(47).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(48).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(49).jpg",
    "https://images.pexels.com/photos/1181686/pexels-photo-1181686.jpeg?auto=compress&cs=tinysrgb&w=200&v=11",
    "https://images.pexels.com/photos/1239291/pexels-photo-1239291.jpeg?auto=compress&cs=tinysrgb&w=200&v=12",
    "https://images.pexels.com/photos/712513/pexels-photo-712513.jpeg?auto=compress&cs=tinysrgb&w=200&v=13",
    "https://images.pexels.com/photos/1181519/pexels-photo-1181519.jpeg?auto=compress&cs=tinysrgb&w=200&v=14",
    "https://images.pexels.com/photos/1130626/pexels-photo-1130626.jpeg?auto=compress&cs=tinysrgb&w=200&v=15",
    "https://images.pexels.com/photos/1587009/pexels-photo-1587009.jpeg?auto=compress&cs=tinysrgb&w=200&v=16",
    "https://images.pexels.com/photos/764529/pexels-photo-764529.jpeg?auto=compress&cs=tinysrgb&w=200&v=17",
    "https://images.pexels.com/photos/1852300/pexels-photo-1852300.jpeg?auto=compress&cs=tinysrgb&w=200&v=18",
    "https://images.pexels.com/photos/718978/pexels-photo-718978.jpeg?auto=compress&cs=tinysrgb&w=200&v=19",
    "https://images.pexels.com/photos/1036622/pexels-photo-1036622.jpeg?auto=compress&cs=tinysrgb&w=200&v=16",
    "https://images.pexels.com/photos/1310522/pexels-photo-1310522.jpeg?auto=compress&cs=tinysrgb&w=200&v=20",
  ];
 @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    const String luckyWinAsset = 'assets/images/lucky_win.webp';
    // নিজের মেইন কার্ড ব্যাকগ্রাউন্ড ইমেজের পাথ এখানে বসান
    const String mainCardBgAsset = 'assets/images/lgame_bg.webp';
    final double mainCardHeight = screenH * 0.80;
    const double bannerHeight = 36;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: mainCardHeight + (bannerHeight / 2),
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // ১. মেইন বটম কার্ড
            SizedBox(
              height: mainCardHeight,
              width: double.infinity,
              child: Container(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 20,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Stack(
                    children: [
                      // অ্যাসেটে থাকা ব্যাকগ্রাউন্ড ইমেজ
                      Positioned.fill(
                        child: Image.asset(
                          mainCardBgAsset,
                          fit: BoxFit.fill,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFF1A0736),
                          ),
                        ),
                      ),

                      Column(
                        children: [
                          _buildTopBar(),
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Column(
                                children: [
                                  _buildWheelStage(),
                                  const SizedBox(height: 0),
                                  _buildRoundCounter(),
                                  const SizedBox(height: 0),
                                  _buildBettingCardsRow(),
                                  const SizedBox(height: 8),
                                  _buildRecentResultsStrip(),
                                  const SizedBox(height: 8),
                                  _buildBottomChipBar(),
                                  const SizedBox(height: 10),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // বাম পাশে টপ উইনার লিস্ট বাটন (ক্লিক করলে লাস্ট টপ ১০ উইনার লিস্ট খুলবে)
                      Positioned(
                        left: 6,
                        top: 135,
                        child: GestureDetector(
                          onTap: _openLastTopWinnersSheet,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFFE082),
                                      Color(0xFFFFB300),
                                      Color(0xFFE65100),
                                    ],
                                  ),
                                  border: Border.all(
                                      color: Colors.white, width: 1.6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.amber.withOpacity(0.55),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Text("👑",
                                    style: TextStyle(fontSize: 20)),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF230647),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: Colors.amberAccent, width: 0.9),
                                ),
                                child: const Text(
                                  "TOP 10",
                                  style: TextStyle(
                                    color: Colors.amberAccent,
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // "The Guessing Begins" ব্যানার
                      if (_showGuessingBanner) _buildGuessingBanner(),

                      // রাউন্ড শেষে "Settlement" র‍্যাঙ্কিং পপ-আপ
                      if (_showSettlementPopup) _buildSettlementModal(),
                    ],
                  ),
                ),
              ),
            ),

            // ২. মেইন কার্ডের বাইরের ওপরে মাঝামাঝি ব্যানার/টাইটেল ইমেজ
            Positioned(
              top: 0,
              child: IgnorePointer(
                child: Image.asset(
                  luckyWinAsset,
                  height: bannerHeight,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ডায়মন্ড ব্যালেন্স ব্যাজ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1A0736),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: Colors.amber.withOpacity(0.7), width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.diamond, color: Colors.purpleAccent, size: 16),
                const SizedBox(width: 5),
                Text(
                  "$_userDiamonds",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // সাউন্ড ও ক্লোজ (X) বাটন — মিক্স কালার ৩ডি লুক
          Row(
            children: [
              // সাউন্ড বাটন (গোল্ডেন + পার্পল মিক্স ৩ডি)
              GestureDetector(
                onTap: () => setState(() => _isSoundOn = !_isSoundOn),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _isSoundOn
                          ? [
                              const Color(0xFFFFE082),
                              const Color(0xFFFF9800),
                              const Color(0xFF7B1FA2),
                            ]
                          : [
                              const Color(0xFF7E57C2),
                              const Color(0xFF311B92),
                            ],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFFD54F),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.75),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                      if (_isSoundOn)
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.45),
                          blurRadius: 8,
                          spreadRadius: 0.5,
                        ),
                    ],
                  ),
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1A0736).withOpacity(0.55),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 0.9,
                      ),
                    ),
                    child: Icon(
                      _isSoundOn ? Icons.volume_up : Icons.volume_off,
                      color: _isSoundOn
                          ? const Color(0xFFFFE082)
                          : Colors.white70,
                      size: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // ক্লোজ (X) বাটন (ক্রিমসন/পিঙ্ক + গোল্ডেন মিক্স ৩ডি)
              GestureDetector(
                onTap: () {
                  if (widget.onClose != null) {
                    widget.onClose!();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFF5252),
                        Color(0xFFC2185B),
                        Color(0xFF4A148C),
                      ],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFFD54F),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.75),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                      BoxShadow(
                        color: Colors.pinkAccent.withOpacity(0.35),
                        blurRadius: 8,
                        spreadRadius: 0.5,
                      ),
                    ],
                  ),
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1A0736).withOpacity(0.55),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 0.9,
                      ),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildWheelStage() {
    final double screenW = MediaQuery.of(context).size.width;
    // ছবির অনুপাত অনুযায়ী বড় হুইল সাইজ (ছোট-বড় সব স্ক্রিনে ব্যালেন্সড থাকবে)
    final double wheelSize = (screenW * 0.70).clamp(225.0, 275.0);
    // রিংয়ের পুরুত্ব/বাইরের ফ্রেম অনুযায়ী সামান্য বড় সাইজ
    final double ringSize = wheelSize + 26;
    const String wheelRingAsset = 'assets/images/wheel_outer_ring.webp';

    return SizedBox(
      height: ringSize + 10,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // ১. ঘূর্ণায়মান হুইল
          AnimatedBuilder(
            animation: _wheelAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _wheelAnimation.value * pi / 180,
                child: child,
              );
            },
            child: SizedBox(
              width: wheelSize,
              height: wheelSize,
              child: CustomPaint(
                painter: _Lucky77WheelPainter(
                  _wheelSlices,
                  watermelonImg: _watermelonImg,
                  appleImg: _appleImg,
                  lucky777Img: _lucky777Img,
                  imagesLoaded: _wheelImagesLoaded,
                ),
              ),
            ),
          ),

          // ২. হুইলের চারপাশের কাস্টম চাকা রিং ডিজাইন (স্থির ফ্রেম হিসেবে)
          IgnorePointer(
            child: Image.asset(
              wheelRingAsset,
              width: ringSize,
              height: ringSize,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: wheelSize,
                height: wheelSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFD54F), width: 6),
                ),
              ),
            ),
          ),

          // ৩. মাঝখানের গোল্ডেন কাউন্টডাউন বাটন
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFE082),
                  Color(0xFFFFB300),
                  Color(0xFFE65100),
                ],
              ),
              border: Border.all(color: Colors.white, width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              "${_countdown}s",
              style: const TextStyle(
                color: Color(0xFF4A148C),
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
          ),

          // ৪. ওপরের পয়েন্টার অ্যারো
          Positioned(
            top: 0,
            child: Icon(
              Icons.location_on,
              color: Colors.redAccent,
              size: 34,
              shadows: [
                Shadow(color: Colors.black.withOpacity(0.85), blurRadius: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildRoundCounter() {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Text(
        "Round $_roundCounter",
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Firebase `users` কালেকশন থেকে নিজের `profilePic` আনার হেল্পার (যদি `_userAvatar` খালি থাকে)
  String? _fetchedProfilePic;
  String? _fetchedUserName;
  bool _isFetchingMyProfile = false;

  void _ensureMyProfileFromFirestore() {
    if (_isFetchingMyProfile || _fetchedProfilePic != null) return;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    _isFetchingMyProfile = true;
    final collection = FirebaseFirestore.instance.collection('users');

    () async {
      try {
        DocumentSnapshot? userDoc;

        var q1 = await collection
            .where('uID', isEqualTo: currentUser.uid)
            .limit(1)
            .get();
        if (q1.docs.isNotEmpty) userDoc = q1.docs.first;

        if (userDoc == null || !userDoc.exists) {
          var q2 = await collection
              .where('authUID', isEqualTo: currentUser.uid)
              .limit(1)
              .get();
          if (q2.docs.isNotEmpty) userDoc = q2.docs.first;
        }

        if (userDoc == null || !userDoc.exists) {
          var q3 = await collection
              .where('uid', isEqualTo: currentUser.uid)
              .limit(1)
              .get();
          if (q3.docs.isNotEmpty) userDoc = q3.docs.first;
        }

        if ((userDoc == null || !userDoc.exists) && currentUser.email != null) {
          var q4 = await collection
              .where('email', isEqualTo: currentUser.email)
              .limit(1)
              .get();
          if (q4.docs.isNotEmpty) userDoc = q4.docs.first;
        }

        if (userDoc != null && userDoc.exists && mounted) {
          final data = userDoc.data() as Map<String, dynamic>;
          final pic = (data['profilePic'] ?? '').toString();
          final name =
              (data['name'] ?? data['userName'] ?? 'Pagla User').toString();
          setState(() {
            _fetchedProfilePic = pic;
            _fetchedUserName = name;
          });
        }
      } catch (_) {
        // সাইলেন্টলি হ্যান্ডেল করা হয়েছে
      } finally {
        _isFetchingMyProfile = false;
      }
    }();
  }

 Widget _buildBettingCardsRow() {
    _ensureMyProfileFromFirestore();

    // নিজের বেটিং কার্ডের ডিজাইন ইমেজের পাথ এখানে বসান
    const String betCardBgAsset = 'assets/images/bet_card_bg.webp';

    final String myEffectiveName =
        (_fetchedUserName != null && _fetchedUserName!.isNotEmpty)
            ? _fetchedUserName!
            : ((_userName.toString().isNotEmpty) ? _userName.toString() : 'Me');

    final String myEffectiveAvatar =
        (_fetchedProfilePic != null && _fetchedProfilePic!.isNotEmpty)
            ? _fetchedProfilePic!
            : ((_userAvatar ?? '').toString().isNotEmpty
                ? _userAvatar.toString()
                : (FirebaseAuth.instance.currentUser?.photoURL ?? ''));

    final List<String> allDummyAvatars = [
      ...maleAvatars,
      ...femaleAvatars,
    ];

    final dummyUsers = List.generate(allDummyAvatars.length, (i) {
      return {
        'name': 'Player${i + 1}',
        'avatar': allDummyAvatars[i],
        'isReal': false,
      };
    });

    return Column(
      children: [
        // লাইভ উইন টিকার ব্যাজ
        if (_liveTickerItems.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 5),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events,
                    color: Colors.amberAccent, size: 13),
                const SizedBox(width: 4),
                Text(
                  _liveTickerItems.first,
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

        Row(
          children: _betCards.asMap().entries.map((entry) {
            final int cardIndex = entry.key;
            final card = entry.value;
            final String id = card['id'].toString();
            final int mult = card['mult'] as int;
            final int myBet = _myBets[id] ?? 0;
            final int poolBet = _roomPoolBets[id] ?? 0;
            final String? badge = card['badge']?.toString();
            final String assetPath = card['asset'].toString();

            // ৩ জন প্লেয়ার: রিয়েল ইউজার (নিজে) আগে প্রাধান্য পাবে, না থাকলে র‍্যান্ডম ডামি
            final topPlayers = [];
            if (myBet > 0) {
              topPlayers.add({
                'name': myEffectiveName,
                'avatar': myEffectiveAvatar,
                'isReal': true,
              });
            }
            var dIdx =
                (id.hashCode.abs() + _roundCounter * 11 + cardIndex * 7) %
                    dummyUsers.length;
            while (topPlayers.length < 3) {
              topPlayers.add(dummyUsers[dIdx % dummyUsers.length]);
              dIdx += 5;
            }

            // স্লটে কতজন বেট লাগিয়েছে তার কাউন্ট (+17, +12, +15 ধাঁচে)
            final int baseDummyCount = 12 +
                ((id.hashCode.abs() + _roundCounter * 5 + cardIndex * 3) % 8);
            final int extraCount =
                baseDummyCount + (poolBet ~/ 25000) + (myBet > 0 ? 1 : 0);

            return Expanded(
              child: GestureDetector(
                onTap: () => _placeBet(id),
                child: SizedBox(
                  height: 138,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // আলাদা কোনো বর্ডার বা ব্যাকগ্রাউন্ড কালার ছাড়া শুধু নিজের কার্ড ডিজাইন
                        Positioned.fill(
                          child: Image.asset(
                            betCardBgAsset,
                            fit: BoxFit.fill,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),

                        // কার্ডের কনটেন্ট
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // ওপরের ৩টি প্রোফাইল পিক + কাউন্ট (+17, +12, +15)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ...topPlayers.map((p) {
                                    final String? av = p['avatar']?.toString();
                                    final bool hasNetAv =
                                        av != null && av.startsWith('http');
                                    return Container(
                                      width: 17,
                                      height: 17,
                                      margin: const EdgeInsets.only(right: 2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFF280B4D),
                                        border: Border.all(
                                          color: p['isReal'] == true
                                              ? Colors.amberAccent
                                              : Colors.white60,
                                          width: 1.1,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: hasNetAv
                                            ? Image.network(
                                                av,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    Center(
                                                  child: Text(
                                                    (p['name'] ?? 'U')
                                                        .toString()[0]
                                                        .toUpperCase(),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 8,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : Center(
                                                child: Text(
                                                  (p['name'] ?? 'U')
                                                      .toString()[0]
                                                      .toUpperCase(),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    );
                                  }),
                                  const SizedBox(width: 2),
                                  Text(
                                    "+$extraCount",
                                    style: const TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),

                              // লাইভ পুল অ্যামাউন্ট
                              Text(
                                poolBet > 0
                                    ? _formatCompactNumber(poolBet)
                                    : "0",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),

                              // মানসহ ছড়ানো-ছিটানো মিনি চিপ ভিজ্যুয়াল
                              SizedBox(
                                height: 26,
                                width: double.infinity,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _buildChipsVisual(poolBet + myBet),
                                    if (badge != null)
                                      Positioned(
                                        top: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: Colors.orangeAccent,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            badge,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 8,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              // চিপসের কাছাকাছি ইমেজ + গুণ এবং ঠিক নিচে নিজের বেট অ্যামাউন্ট (কাটবে না)
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        assetPath,
                                        width: id == '777' ? 32 : 24,
                                        height: 24,
                                        fit: BoxFit.contain,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        "x$mult",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.amberAccent,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (myBet > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 1),
                                      child: Text(
                                        _formatCompactNumber(myBet),
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.visible,
                                        style: const TextStyle(
                                          color: Colors.cyanAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10.5,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  Widget _buildChipsVisual(int totalAmount) {
    // রিয়েল ইউজারের চিপ মানগুলো আগে রাখা
    final List<int> chipList = [];
    if (_selectedChip > 0) {
      chipList.add(_selectedChip);
    }

    // ছড়ানো-ছিটানো কয়েনের মতো দেখাতে বাকি চিপগুলো (মানসহ: 10, 100, 1K, 10K, 50K)
    final List<int> poolChips = [10, 100, 1000, 10000, 50000];
    int seed = totalAmount + _roundCounter * 11;
    final int targetCount = totalAmount > 0 ? 15 : 11;
    while (chipList.length < targetCount) {
      chipList.add(poolChips[seed % poolChips.length]);
      seed = (seed * 29 + 13) % 991;
    }

    return Stack(
      alignment: Alignment.center,
      children: List.generate(chipList.length, (idx) {
        final int val = chipList[idx];
        final int h = (idx * 73 + _roundCounter * 19 + totalAmount % 37);

        final double dx = (((h % 100) / 100.0) - 0.5) * 62;
        final double dy = ((((h ~/ 100) % 100) / 100.0) - 0.5) * 22;
        final double angle = (((h % 50) - 25) * pi) / 180;

        Color ringColor = Colors.greenAccent;
        if (val == 100) ringColor = Colors.lightBlueAccent;
        if (val == 1000) ringColor = Colors.orangeAccent;
        if (val == 10000) ringColor = Colors.pinkAccent;
        if (val == 50000) ringColor = Colors.purpleAccent;

        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: 21,
              height: 21,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1A0736),
                border: Border.all(color: ringColor, width: 1.7),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                _formatChipLabel(val),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRecentResultsStrip() {
    // নিজের রেজাল্ট স্ট্রিপ ব্যাকগ্রাউন্ড ইমেজের পাথ এখানে বসান
    const String resultBgAsset = 'assets/images/result_bg.webp';
    final List<String> recentItems = _recentResults.take(9).toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(12),
        image: const DecorationImage(
          image: AssetImage(resultBgAsset),
          fit: BoxFit.fill, // পুরো বক্সের প্রস্থ ও উচ্চতা জুড়ে ইমেজ বসবে
          onError: null,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          color: Colors.black.withOpacity(0.15), // ইমেজ স্পষ্ট রাখতে হালকা ওভারলে
          child: Row(
            children: [
              const SizedBox(width: 28), // "Result: " লেখা ভেতর থেকে শুরু করতে
              const Text(
                "Result: ",
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(recentItems.length, (i) {
                      final String assetPath = recentItems[i];
                      final bool is777 = assetPath.endsWith('777.webp');
                      final bool isWatermelon =
                          assetPath.endsWith('watermelon.webp');

                      // বক্স সাইজ সেইম রেখে 777 ও তরমুজ আরেকটু বড়
                      final double itemWidth = is777
                          ? 34
                          : (isWatermelon ? 26 : 20);
                      final double itemHeight =
                          (is777 || isWatermelon) ? 25 : 20;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              assetPath,
                              width: itemWidth,
                              height: itemHeight,
                              fit: BoxFit.contain,
                            ),
                            if (i == 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 3, vertical: 0.5),
                                decoration: BoxDecoration(
                                  color: Colors.cyan,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  "New",
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildBottomChipBar() {
    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _chipValues.map((val) {
              final bool selected = _selectedChip == val;

              // প্রতিটি ভ্যালুর জন্য মাল্টি-কালার থ্রি-ডি চিপ প্যালেট
              List<Color> gradColors = [
                const Color(0xFF00E676),
                const Color(0xFF1B5E20),
              ];
              Color accentColor = const Color(0xFF69F0AE);
              Color glowColor = const Color(0xFF00E676);

              if (val == 100) {
                gradColors = [
                  const Color(0xFF40C4FF),
                  const Color(0xFF01579B),
                ];
                accentColor = const Color(0xFF80D8FF);
                glowColor = const Color(0xFF00B0FF);
              } else if (val == 1000) {
                gradColors = [
                  const Color(0xFFFFAB40),
                  const Color(0xFFE65100),
                ];
                accentColor = const Color(0xFFFFD180);
                glowColor = const Color(0xFFFF9100);
              } else if (val == 10000) {
                gradColors = [
                  const Color(0xFFFF4081),
                  const Color(0xFF880E4F),
                ];
                accentColor = const Color(0xFFFF80AB);
                glowColor = const Color(0xFFFF4081);
              } else if (val == 50000) {
                gradColors = [
                  const Color(0xFFE040FB),
                  const Color(0xFF4A148C),
                ];
                accentColor = const Color(0xFFEA80FC);
                glowColor = const Color(0xFFD500F9);
              }

              final double chipSize = selected ? 44 : 38;

              return GestureDetector(
                onTap: () => setState(() => _selectedChip = val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: chipSize,
                  height: chipSize,
                  transform: Matrix4.translationValues(0, selected ? -3 : 0, 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: gradColors,
                    ),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFFFFE082)
                          : const Color(0xFFFFCA28).withOpacity(0.85),
                      width: selected ? 2.4 : 1.6,
                    ),
                    boxShadow: [
                      // নিচের দিকে ৩ডি থিকনেস শ্যাডো
                      BoxShadow(
                        color: Colors.black.withOpacity(0.75),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                      // সিলেক্ট হলে সোনালি ও নিজস্ব রঙের গ্লো
                      if (selected)
                        BoxShadow(
                          color: glowColor.withOpacity(0.65),
                          blurRadius: 12,
                          spreadRadius: 1.5,
                        ),
                    ],
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(3.5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1A0736).withOpacity(0.62),
                      border: Border.all(
                        color: accentColor.withOpacity(0.85),
                        width: 1.1,
                      ),
                    ),
                    child: Text(
                      _formatChipLabel(val),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: _repeatLastBets,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _lastRoundBets.isNotEmpty
                    ? [const Color(0xFFFFD54F), const Color(0xFFF57C00)]
                    : [const Color(0xFF4A148C), const Color(0xFF230647)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _lastRoundBets.isNotEmpty
                    ? const Color(0xFFFFE082)
                    : Colors.amber.withOpacity(0.45),
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              "Repeat",
              style: TextStyle(
                color: _lastRoundBets.isNotEmpty
                    ? const Color(0xFF230647)
                    : Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildGuessingBanner() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B1FA2), Color(0xFF4A148C)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.amberAccent, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black87, blurRadius: 12),
          ],
        ),
        child: const Text(
          "The Guessing Begins",
          style: TextStyle(
            color: Colors.amberAccent,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _buildSettlementModal() {
    // নিজের নাম ও প্রোফাইল পিক (Firestore থেকে আনা বা বিদ্যমান ভেরিয়েবল থেকে)
    final String myDisplayName = (_fetchedUserName != null &&
            _fetchedUserName!.isNotEmpty)
        ? _fetchedUserName!
        : ((_userName.toString().isNotEmpty) ? _userName.toString() : 'Hridoy');

    final String myDisplayAvatar =
        (_fetchedProfilePic != null && _fetchedProfilePic!.isNotEmpty)
            ? _fetchedProfilePic!
            : ((_userAvatar ?? '').toString().isNotEmpty
                ? _userAvatar.toString()
                : (FirebaseAuth.instance.currentUser?.photoURL ?? ''));

    // শুধু এই রাউন্ডের নতুন Invest ও এই রাউন্ডের নতুন Win
    final int myTotalInvest = _myBets.values.fold<int>(0, (sum, v) => sum + v);
    int myTotalWin = 0;

    // ডামি পিক লিস্ট (maleAvatars + femaleAvatars)
    final List<String> allPoolPics = [
      ...maleAvatars,
      ...femaleAvatars,
    ];

    // রিয়েল উইনার লিস্ট (শুধু বর্তমান রাউন্ডের)
    final realWinners = [];
    for (final w in _settlementWinners) {
      final int wAmount = (w['win'] is int)
          ? (w['win'] as int)
          : (int.tryParse((w['win'] ?? '0').toString()) ?? 0);
      final int wInvest = (w['invest'] is int)
          ? (w['invest'] as int)
          : (int.tryParse((w['invest'] ?? '0').toString()) ?? 0);
      final String wName = (w['name'] ?? 'Winner').toString();

      if (wName == myDisplayName) {
        myTotalWin = wAmount;
      }

      if (wAmount > 0) {
        final String av = (w['avatar'] ?? '').toString();
        realWinners.add({
          'name': wName,
          'avatar': av.isNotEmpty
              ? av
              : (allPoolPics.isNotEmpty
                  ? allPoolPics[realWinners.length % allPoolPics.length]
                  : ''),
          'invest': wInvest,
          'win': wAmount,
          'isReal': true,
        });
      }
    }

    // আপনি নিজে এই রাউন্ডে জিতে থাকলে টপ তালিকায় রাখুন
    if (myTotalWin > 0) {
      final bool alreadyIncluded =
          realWinners.any((item) => item['name'] == myDisplayName);
      if (!alreadyIncluded) {
        realWinners.insert(0, {
          'name': myDisplayName,
          'avatar': myDisplayAvatar,
          'invest': myTotalInvest,
          'win': myTotalWin,
          'isReal': true,
        });
      }
    }

    // প্রতি রাউন্ডের জন্য নতুন ডামি টপ উইনার ডাটা (রাউন্ড অনুযায়ী পরিবর্তন হবে)
    final int seedA = (_roundCounter * 17 + 3) % 45 + 15;
    final int seedB = (_roundCounter * 29 + 9) % 85 + 45;
    final int seedC = (_roundCounter * 13 + 7) % 40 + 12;

    final dummyTopWinners = [
      {
        'name': 'Arif',
        'avatar': allPoolPics.isNotEmpty
            ? allPoolPics[(_roundCounter * 3 + 1) % allPoolPics.length]
            : '',
        'invest': seedA * 1000,
        'win': seedA * 2000,
        'isReal': false,
      },
      {
        'name': 'Maya',
        'avatar': allPoolPics.isNotEmpty
            ? allPoolPics[(_roundCounter * 7 + 5) % allPoolPics.length]
            : '',
        'invest': seedB * 1000,
        'win': seedB * 2000,
        'isReal': false,
      },
      {
        'name': 'Rafi',
        'avatar': allPoolPics.isNotEmpty
            ? allPoolPics[(_roundCounter * 11 + 9) % allPoolPics.length]
            : '',
        'invest': seedC * 1000,
        'win': seedC * 2000,
        'isReal': false,
      },
    ];

    // ৩ জনের কম হলে বাকি জায়গায় ডামি উইনার দিয়ে পূর্ণ করা
    final topThree = [...realWinners];
    var dPointer = 0;
    while (topThree.length < 3) {
      final dItem =
          Map.from(dummyTopWinners[dPointer % dummyTopWinners.length]);
      if ((dItem['avatar'] ?? '').toString().isEmpty &&
          allPoolPics.isNotEmpty) {
        dItem['avatar'] =
            allPoolPics[(_roundCounter + dPointer * 4) % allPoolPics.length];
      }
      topThree.add(dItem);
      dPointer++;
    }

    // পডিয়াম অর্ডার: বামে #2, মাঝখানে #1 (সবচেয়ে বড়), ডানে #3
    final podiumOrder = [
      topThree[1],
      topThree[0],
      topThree[2],
    ];

    Widget buildPodiumItem(player, int podiumSlot) {
      final bool isCenterChampion = podiumSlot == 1;
      final double avatarRadius = isCenterChampion ? 26 : 21;
      final String avUrl = (player['avatar'] ?? '').toString();
      final bool hasPic = avUrl.startsWith('http');
      final int inv = (player['invest'] as int?) ?? 0;
      final int wn = (player['win'] as int?) ?? 0;
      final String pName = (player['name'] ?? 'Player').toString();

      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ক্রাউন ও প্রোফাইল ছবি
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: isCenterChampion ? 14 : 10),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCenterChampion
                            ? const Color(0xFFFFD54F)
                            : const Color(0xFFE0E0E0),
                        width: isCenterChampion ? 2.5 : 1.8,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: avatarRadius,
                      backgroundColor: const Color(0xFF280B4D),
                      backgroundImage: hasPic ? NetworkImage(avUrl) : null,
                      child: !hasPic
                          ? Text(
                              pName.isNotEmpty ? pName[0].toUpperCase() : 'P',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  child: Text(
                    isCenterChampion ? "👑" : "🏅",
                    style: TextStyle(fontSize: isCenterChampion ? 20 : 16),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 3),

            // রিবন ব্যাজে নাম
            Container(
              constraints: const BoxConstraints(maxWidth: 82),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  colors: isCenterChampion
                      ? [const Color(0xFFFFCA28), const Color(0xFFFF8F00)]
                      : [const Color(0xFFECEFF1), const Color(0xFFB0BEC5)],
                ),
              ),
              child: Text(
                pName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF23084A),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            const SizedBox(height: 5),

            // Invest বক্স
            Container(
              margin: const EdgeInsets.symmetric(vertical: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF230647),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                "Invest: ${_formatCompactNumber(inv)}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Win বক্স
            Container(
              margin: const EdgeInsets.symmetric(vertical: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF230647),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                "Win: ${_formatCompactNumber(wn)}",
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bool hasMyPic = myDisplayAvatar.startsWith('http');
    final int myNetLoss =
        (myTotalInvest > myTotalWin) ? (myTotalInvest - myTotalWin) : 0;

    return Container(
      color: Colors.black.withOpacity(0.65),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF7B1FA2),
              Color(0xFF4A148C),
              Color(0xFF2B0859),
            ],
          ),
          border: Border.all(color: Colors.amberAccent, width: 2.2),
          boxShadow: const [
            BoxShadow(
              color: Colors.black87,
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Settlement হেডার ব্যাজ
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white70, width: 1),
              ),
              child: const Text(
                "Settlement",
                style: TextStyle(
                  color: Color(0xFF311B92),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              "Round:$_roundCounter",
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),

            const SizedBox(height: 4),

            const Text(
              "Winners ranking in this round",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 8),

            // টপ ৩ উইনার পডিয়াম
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                buildPodiumItem(podiumOrder[0], 0),
                buildPodiumItem(podiumOrder[1], 1),
                buildPodiumItem(podiumOrder[2], 2),
              ],
            ),

            const SizedBox(height: 12),

            // নিচে নিজের প্রোফাইল, নাম, Invest ও Win (হারলে/জিতলে উভয়ই দেখাবে)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF8E24AA).withOpacity(0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amberAccent.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.amberAccent, width: 1.5),
                    ),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF230647),
                      backgroundImage:
                          hasMyPic ? NetworkImage(myDisplayAvatar) : null,
                      child: !hasMyPic
                          ? Text(
                              myDisplayName.isNotEmpty
                                  ? myDisplayName[0].toUpperCase()
                                  : 'H',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          myDisplayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        if (myNetLoss > 0)
                          Text(
                            "Loss: -${_formatCompactNumber(myNetLoss)}",
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 3),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF230647),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          "Invest: ${_formatCompactNumber(myTotalInvest)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF230647),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          "Win: ${_formatCompactNumber(myTotalWin)}",
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _roomActivityTimer?.cancel();
    _wheelController.dispose();
    _bannerController.dispose();
    _spinPlayer.dispose();
    _fxPlayer.dispose();
    super.dispose();
  }
}

class _Lucky77WheelPainter extends CustomPainter {
  final List<dynamic> slices;
  final ui.Image? watermelonImg;
  final ui.Image? appleImg;
  final ui.Image? lucky777Img;
  final bool imagesLoaded;

  _Lucky77WheelPainter(
    this.slices, {
    this.watermelonImg,
    this.appleImg,
    this.lucky777Img,
    this.imagesLoaded = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final int count = slices.length;
    final double sweep = (2 * pi) / count;

    for (int i = 0; i < count; i++) {
      final startAngle = i * sweep - pi / 2;
      final String sliceId = slices[i]['id'].toString();
      final bool isSeventySeven = sliceId == '777';

      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = isSeventySeven
            ? const Color(0xFFFFCA28)
            : (i % 2 == 0 ? const Color(0xFF6A1B9A) : const Color(0xFF4A148C));

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        paint,
      );

      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.amberAccent.withOpacity(0.45)
        ..strokeWidth = 1.2;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        borderPaint,
      );

      // স্লাইসের ভেতরে ছবিগুলো আরেকটু বড় ও স্পষ্ট মাপে আঁকা হয়েছে
      final midAngle = startAngle + sweep / 2;
      final iconPos = Offset(
        center.dx + (radius * 0.66) * cos(midAngle),
        center.dy + (radius * 0.66) * sin(midAngle),
      );

      final ui.Image? img = sliceId == 'Watermelon'
          ? watermelonImg
          : (isSeventySeven ? lucky777Img : appleImg);

      canvas.save();
      canvas.translate(iconPos.dx, iconPos.dy);
      canvas.rotate(midAngle + pi / 2);

      if (img != null) {
        final double imgW = isSeventySeven ? 56 : 42;
        final double imgH = 42;
        final Rect srcRect = Rect.fromLTWH(
          0,
          0,
          img.width.toDouble(),
          img.height.toDouble(),
        );
        final Rect dstRect = Rect.fromCenter(
          center: Offset.zero,
          width: imgW,
          height: imgH,
        );
        canvas.drawImageRect(img, srcRect, dstRect, Paint());
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Lucky77WheelPainter oldDelegate) {
    return oldDelegate.imagesLoaded != imagesLoaded ||
        oldDelegate.watermelonImg != watermelonImg ||
        oldDelegate.appleImg != appleImg ||
        oldDelegate.lucky777Img != lucky777Img ||
        oldDelegate.slices != slices;
  }
}
