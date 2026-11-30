import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pagla_chat/main.dart';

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

  // ৩টি প্রধান বেটিং কার্ড (ভিডিওর মতো Apple x2, 777 x8, Watermelon x2)
 final List<dynamic> _betCards = [
    {
      'id': 'Apple',
      'label': 'Apple',
      'mult': 2,
      'icon': '🍎',
      'badge': 'UP!',
      'accent': Colors.redAccent,
    },
    {
      'id': '777',
      'label': '777',
      'mult': 8,
      'icon': '7️⃣',
      'badge': null,
      'accent': Colors.amber,
    },
    {
      'id': 'Watermelon',
      'label': 'Watermelon',
      'mult': 2,
      'icon': '🍉',
      'badge': null,
      'accent': Colors.greenAccent,
    },
  ];

  // হুইলের ৮টি স্লাইস (ভিডিওর মতো Apple, 777, Watermelon, Plum/Grape মিক্স)
 final List<dynamic> _wheelSlices = [
    {'id': 'Watermelon', 'label': 'Watermelon', 'icon': '🍉', 'mult': 2},
    {'id': 'Apple', 'label': 'Apple', 'icon': '🍎', 'mult': 2},
    {'id': 'Watermelon', 'label': 'Watermelon', 'icon': '🍉', 'mult': 2},
    {'id': 'Apple', 'label': 'Apple', 'icon': '🍎', 'mult': 2},
    {'id': 'Watermelon', 'label': 'Watermelon', 'icon': '🍉', 'mult': 2},
    {'id': 'Apple', 'label': 'Apple', 'icon': '🍎', 'mult': 2},
    {'id': '777', 'label': '777', 'icon': '7️⃣', 'mult': 8},
    {'id': 'Apple', 'label': 'Apple', 'icon': '🍎', 'mult': 2},
  ];

  // প্রতিটি কার্ডে ইউজারের নিজের বেট ও লাইভ রুম বেট কাউন্টার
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

  List<String> _recentResults = ['🍉', '🍎', '🍉', '7️⃣', '🍉', '🍎', '🍉', '🍎'];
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
            _userName = data?['name']?.toString() ??
                authUser?.displayName ??
                'Player';
            _userAvatar = data?['photoUrl']?.toString() ??
                data?['avatar']?.toString();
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
        int current = int.tryParse(snap.get('diamonds')?.toString() ?? '0') ?? 0;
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

 void _startNewRound() {
    _roundTimer?.cancel();
    _roomActivityTimer?.cancel();
    if (!mounted) return;

    const String bettingSoundUrl =
        "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/slot-machine-coin.mp3";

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

    // ১৫ সেকেন্ডের বেটিং টাইম শুরুতেই প্রথমবার সাউন্ড বাজানো (৫ সেকেন্ডের ট্র্যাক)
    if (_isSoundOn) {
      _playFx(bettingSoundUrl);
    }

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

        // ৫ সেকেন্ডের সাউন্ডটি ১০s এবং ৫s-এ আবার বাজিয়ে পুরো ১৫ সেকেন্ড চালু রাখা
        if (_isSoundOn && (_countdown == 10 || _countdown == 5)) {
          _playFx(bettingSoundUrl);
        }
      } else {
        timer.cancel();
        setState(() => _countdown = 0);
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

    _playFx(
        "https://www.soundjay.com/buttons/sounds/button-3.mp3");
    await _syncDiamondsDelta(-amount);
  }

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

  /// অ্যাপের ব্যালেন্স ও লাভ ধরে রেখে ডায়নামিক মোডে উইনিং স্লাইস নির্ধারণ
  int _pickBalancedSliceIndex() {
    final rand = Random();
    int totalMyBet =
        (_myBets['Apple'] ?? 0) + (_myBets['777'] ?? 0) + (_myBets['Watermelon'] ?? 0);

    if (totalMyBet <= 0) {
      return rand.nextInt(_wheelSlices.length);
    }

    // সব কার্ডে বেট ধরলে সবচেয়ে কম পেআউট (bet * mult) যে স্লাইসে, সেটি বেছে নেওয়া
    bool betOnAllThree = (_myBets['Apple'] ?? 0) > 0 &&
        (_myBets['777'] ?? 0) > 0 &&
        (_myBets['Watermelon'] ?? 0) > 0;

    if (betOnAllThree) {
      int bestIdx = 0;
      int lowestPayout = 1 << 60;
      for (int i = 0; i < _wheelSlices.length; i++) {
        final slice = _wheelSlices[i];
        final id = slice['id'].toString();
        final mult = slice['mult'] as int? ?? 2;
        final payout = (_myBets[id] ?? 0) * mult;
        if (payout < lowestPayout) {
          lowestPayout = payout;
          bestIdx = i;
        }
      }
      _winStreak = 0;
      return bestIdx;
    }

    final int netUserProfit = _sessionWon - _sessionBet;
    final bool userIsAhead = netUserProfit > 0;

    // ইউজার লাভে থাকলে বা পরপর জিতলে অ্যাপের ব্যালেন্স সুরক্ষায় কড়া মোড
    if (userIsAhead || _winStreak >= 2) {
      _winStreak = 0;
      final zeroBetIndices = <int>[];
      for (int i = 0; i < _wheelSlices.length; i++) {
        final id = _wheelSlices[i]['id'].toString();
        if ((_myBets[id] ?? 0) == 0) {
          zeroBetIndices.add(i);
        }
      }
      if (zeroBetIndices.isNotEmpty) {
        return zeroBetIndices[rand.nextInt(zeroBetIndices.length)];
      }
    }

    // রাউন্ড ভেদে প্যাটার্ন বদলানো যাতে ইউজার ধরতে না পারে
    int mode = rand.nextInt(3);
    if (mode == _lastPatternMode) {
      mode = (mode + 1) % 3;
    }
    _lastPatternMode = mode;

    // মাঝে মাঝে নিয়ন্ত্রিত ছোট জিত দিয়ে আগ্রহ ধরে রাখা
    bool hookWin = false;
    if (_lossStreak >= 3) {
      hookWin = rand.nextInt(100) < 30;
    } else if (totalMyBet <= _selectedChip * 2) {
      hookWin = rand.nextInt(100) < 14;
    } else {
      hookWin = rand.nextInt(100) < 5;
    }

    if (hookWin) {
      String topBetCard = 'Apple';
      int maxBet = -1;
      _myBets.forEach((k, v) {
        if (v > maxBet) {
          maxBet = v;
          topBetCard = k;
        }
      });

      final matchingIndices = <int>[];
      for (int i = 0; i < _wheelSlices.length; i++) {
        if (_wheelSlices[i]['id'] == topBetCard) {
          final mult = _wheelSlices[i]['mult'] as int? ?? 2;
          final possibleWin = maxBet * mult;
          if (possibleWin <= max(totalMyBet * 2, 5000)) {
            matchingIndices.add(i);
          }
        }
      }
      if (matchingIndices.isNotEmpty) {
        _winStreak++;
        return matchingIndices[rand.nextInt(matchingIndices.length)];
      }
    }

    // কম বেট বা শূন্য বেট থাকা স্লাইস অগ্রাধিকার
    int lowestBetVal = 1 << 60;
    for (final v in _myBets.values) {
      if (v < lowestBetVal) lowestBetVal = v;
    }

    final candidates = <int>[];
    for (int i = 0; i < _wheelSlices.length; i++) {
      final id = _wheelSlices[i]['id'].toString();
      final betVal = _myBets[id] ?? 0;
      if (mode == 0 && betVal == 0) {
        candidates.add(i);
      } else if (mode == 1 && betVal == lowestBetVal) {
        candidates.add(i);
      } else if (mode == 2 && betVal <= lowestBetVal) {
        candidates.add(i);
      }
    }

    if (candidates.isNotEmpty) {
      return candidates[rand.nextInt(candidates.length)];
    }
    return rand.nextInt(_wheelSlices.length);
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
    final int myTotalBet =
        (_myBets['Apple'] ?? 0) + (_myBets['777'] ?? 0) + (_myBets['Watermelon'] ?? 0);
    int myPayout = 0;

    if (myWinBet > 0) {
      myPayout = myWinBet * mult;
      _sessionWon += myPayout;
      _lossStreak = 0;
      await _syncDiamondsDelta(myPayout);
      _playFx(
          "https://github.com/robelmiah2692-bit/vip-badges/raw/refs/heads/main/officialall/winlucy.mp3");
      setState(() {
        _liveTickerItems = ["won 💎 $myPayout", ..._liveTickerItems.take(4)];
      });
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

    setState(() {
      _recentResults = [
        winningSlice['icon'].toString(),
        ..._recentResults.take(7),
      ];
      _settlementWinners = ranking.take(3).toList();
      _showSettlementPopup = true;
    });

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

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: screenH * 0.68,
        width: double.infinity,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3E117A),
              Color(0xFF23084A),
              Color(0xFF14042B),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black87,
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Stack(
            children: [
              // স্পটলাইট / ব্যাকগ্রাউন্ড গ্লো
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 180,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.7),
                      radius: 1.1,
                      colors: [
                        Colors.purpleAccent.withOpacity(0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              Column(
                children: [
                  _buildTopBar(),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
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

              // বাম পাশে কিউট মাসকট ব্যাজ
              Positioned(
                left: 6,
                top: 135,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Colors.orangeAccent, Colors.deepOrange],
                    ),
                    border: Border.all(color: Colors.amberAccent, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Text("🐱", style: TextStyle(fontSize: 22)),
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
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ডায়মন্ড ব্যালেন্স ব্যাজ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1A0736),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber.withOpacity(0.7), width: 1.2),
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

          // টাইটেল
          const Text(
            "LUCKY WIN",
            style: TextStyle(
              color: Colors.amberAccent,
              fontWeight: FontWeight.w900,
              fontSize: 15,
              letterSpacing: 1.2,
            ),
          ),

          // সাউন্ড ও ক্লোজ বাটন
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _isSoundOn = !_isSoundOn),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber.withOpacity(0.5)),
                  ),
                  child: Icon(
                    _isSoundOn ? Icons.volume_up : Icons.volume_off,
                    color: Colors.amberAccent,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  if (widget.onClose != null) {
                    widget.onClose!();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 16,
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
    const double wheelSize = 195;

    return SizedBox(
      height: wheelSize + 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // বাইরের সোনালি রিং ও হুইল
          AnimatedBuilder(
            animation: _wheelAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _wheelAnimation.value * pi / 180,
                child: child,
              );
            },
            child: Container(
              width: wheelSize,
              height: wheelSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFD54F), width: 5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.35),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _Lucky77WheelPainter(_wheelSlices),
              ),
            ),
          ),

          // মাঝখানের গোল্ডেন কাউন্টডাউন বাটন
          Container(
            width: 56,
            height: 56,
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
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              "${_countdown}s",
              style: const TextStyle(
                color: Color(0xFF4A148C),
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),

          // ওপরের পয়েন্টার অ্যারো
          Positioned(
            top: 0,
            child: Icon(
              Icons.location_on,
              color: Colors.redAccent,
              size: 32,
              shadows: [
                Shadow(color: Colors.black.withOpacity(0.8), blurRadius: 6),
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

    final String myEffectiveName = (_fetchedUserName != null &&
            _fetchedUserName!.isNotEmpty)
        ? _fetchedUserName!
        : ((_userName.toString().isNotEmpty) ? _userName.toString() : 'Me');

    final String myEffectiveAvatar = (_fetchedProfilePic != null &&
            _fetchedProfilePic!.isNotEmpty)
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

            // ৩ জন প্লেয়ার: রিয়েল ইউজার (নিজে) আগে প্রাধান্য পাবে, না থাকলে র‍্যান্ডম ডামি
            final topPlayers = [];
            if (myBet > 0) {
              topPlayers.add({
                'name': myEffectiveName,
                'avatar': myEffectiveAvatar,
                'isReal': true,
              });
            }
            var dIdx = (id.hashCode.abs() +
                    _roundCounter * 11 +
                    cardIndex * 7) %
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
                child: Container(
                  height: 138,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF5E239D),
                        Color(0xFF33105C),
                      ],
                    ),
                    border: Border.all(
                      color: myBet > 0
                          ? Colors.amberAccent
                          : Colors.amber.withOpacity(0.55),
                      width: myBet > 0 ? 2 : 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                        errorBuilder: (_, __, ___) => Center(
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
                        poolBet > 0 ? _formatCompactNumber(poolBet) : "0",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      // মানসহ ছড়ানো-ছিটানো মিনি চিপ ভিজ্যুয়াল
                      SizedBox(
                        height: 44,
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
                                    borderRadius: BorderRadius.circular(6),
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

                      // আইকন, মাল্টিপ্লায়ার ও নিজের বেট (ফিক্সড হাইটের ভেতরে)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            card['icon'].toString(),
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            myBet > 0
                                ? "x$mult (${_formatCompactNumber(myBet)})"
                                : "x$mult",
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
                    ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text(
            "Result: ",
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_recentResults.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      children: [
                        Text(
                          _recentResults[i],
                          style: const TextStyle(fontSize: 14),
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
              Color ringColor = Colors.greenAccent;
              if (val == 100) ringColor = Colors.lightBlueAccent;
              if (val == 1000) ringColor = Colors.orangeAccent;
              if (val == 10000) ringColor = Colors.pinkAccent;
              if (val == 50000) ringColor = Colors.purpleAccent;

              return GestureDetector(
                onTap: () => setState(() => _selectedChip = val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: selected ? 42 : 36,
                  height: selected ? 42 : 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ringColor.withOpacity(0.25),
                    border: Border.all(
                      color: selected ? Colors.yellowAccent : ringColor,
                      width: selected ? 2.8 : 1.8,
                    ),
                  ),
                  child: Text(
                    _formatChipLabel(val),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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
              color: _lastRoundBets.isNotEmpty
                  ? Colors.white.withOpacity(0.2)
                  : Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: const Text(
              "Repeat",
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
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

    final String myDisplayAvatar = (_fetchedProfilePic != null &&
            _fetchedProfilePic!.isNotEmpty)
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
      if ((dItem['avatar'] ?? '').toString().isEmpty && allPoolPics.isNotEmpty) {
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

  _Lucky77WheelPainter(this.slices);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final int count = slices.length;
    final double sweep = (2 * pi) / count;

    for (int i = 0; i < count; i++) {
      final startAngle = i * sweep - pi / 2;
      final isSeventySeven = slices[i]['id'] == '777';

      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = isSeventySeven
            ? const Color(0xFFFFCA28)
            : (i % 2 == 0
                ? const Color(0xFF6A1B9A)
                : const Color(0xFF4A148C));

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

      // আইকন বা 777 লেখা
      final midAngle = startAngle + sweep / 2;
      final iconPos = Offset(
        center.dx + (radius * 0.64) * cos(midAngle),
        center.dy + (radius * 0.64) * sin(midAngle),
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: isSeventySeven ? "777" : slices[i]['icon'].toString(),
          style: TextStyle(
            fontSize: isSeventySeven ? 14 : 22,
            fontWeight: FontWeight.w900,
            color: isSeventySeven ? const Color(0xFF4A148C) : Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(iconPos.dx, iconPos.dy);
      canvas.rotate(midAngle + pi / 2);
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Lucky77WheelPainter oldDelegate) => false;
}