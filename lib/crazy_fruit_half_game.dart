import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

typedef _FruitMap = Map<String, dynamic>;

class CrazyFruitGameV2 extends StatefulWidget {
  final int userBalance;
  final Function(int) onUpdateBalance;
  final VoidCallback? onClose;

  const CrazyFruitGameV2({
    super.key,
    required this.userBalance,
    required this.onUpdateBalance,
    this.onClose,
  });

  @override
  State<CrazyFruitGameV2> createState() => _CrazyFruitGameV2State();
}

class _FruitRingItem {
  final String id;
  final String label;
  final String emoji;
  final String assetPath;
  final int mult;

  const _FruitRingItem({
    required this.id,
    required this.label,
    required this.emoji,
    required this.assetPath,
    required this.mult,
  });
}

class _CrazyFruitGameV2State extends State<CrazyFruitGameV2> {
  // ভিডিওর ৮টি ফ্রুট স্লট (ঘড়ির কাঁটার ক্রমে: 0..7)
  static const List<_FruitRingItem> _slots = [
    _FruitRingItem(
      id: 'Strawberry',
      label: 'Strawberry',
      emoji: '🍓',
      assetPath: 'assets/images/strawberry.webp',
      mult: 3,
    ),
    _FruitRingItem(
      id: 'Lemon',
      label: 'Lemon',
      emoji: '🍋',
      assetPath: 'assets/images/lemon.webp',
      mult: 5,
    ),
    _FruitRingItem(
      id: 'Cherry',
      label: 'Cherry',
      emoji: '🍒',
      assetPath: 'assets/images/cherry.webp',
      mult: 5,
    ),
    _FruitRingItem(
      id: 'Mango',
      label: 'Mango',
      emoji: '🥭',
      assetPath: 'assets/images/mango.webp',
      mult: 5,
    ),
    _FruitRingItem(
      id: 'Watermelon',
      label: 'Watermelon',
      emoji: '🍉',
      assetPath: 'assets/images/watermelon.webp',
      mult: 10,
    ),
    _FruitRingItem(
      id: 'Orange',
      label: 'Orange',
      emoji: '🍊',
      assetPath: 'assets/images/orange.webp',
      mult: 17,
    ),
    _FruitRingItem(
      id: 'Grape',
      label: 'Grape',
      emoji: '🍇',
      assetPath: 'assets/images/grape.webp',
      mult: 25,
    ),
    _FruitRingItem(
      id: 'Apple',
      label: 'Apple',
      emoji: '🍎',
      assetPath: 'assets/images/apple.webp',
      mult: 45,
    ),
  ];

  // ভিডিওর চিপ ভ্যালুগুলো: 5, 20, 100, 1K, 10K
  static const List<int> _chips = [5, 20, 100, 1000, 10000];

  final Random _rng = Random();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  int _roundNo = 2343;
  int _selectSec = 20;
  int _drawSec = 4;
  int _popupSec = 5;

  bool _isDrawing = false;
  bool _showResultPopup = false;
  int? _highlightIdx;
  _FruitRingItem? _winItem;
  int _lastWinAmount = 0;

  int _selectedChip = 20;
  late int _balance;
  int _todayWinnings = 0;
  int _spinCount = 0;
  bool _isSoundOn = true;
  final AudioPlayer _bgPlayer =
      AudioPlayer(); // 👈 ১. এখানে প্লেয়ার ডিক্লেয়ার করুন
  final Map<String, int> _myBets = {};
  final Map<String, int> _poolBets = {};

  List<_FruitMap> _resultsStrip = [];
  List<_FruitMap> _tickerList = [];
  List<_FruitMap> _topWinners = [];

  Timer? _roundTimer;
  Timer? _tickerTimer;
  Timer? _popupTimer;
  StreamSubscription? _rtdbSub;
  DocumentReference? _userDocRef;
  String _myName = 'Player';
  String _myAvatar = '';

  @override
  void initState() {
    super.initState();
    _balance = widget.userBalance;

    for (final s in _slots) {
      _myBets[s.id] = 0;
      _poolBets[s.id] = 0;
    }

    _resultsStrip = [
      {'slot': _slots[4], 'isNew': true},
      {'slot': _slots[7], 'isNew': false},
      {'slot': _slots[1], 'isNew': false},
      {'slot': _slots[2], 'isNew': false},
      {'slot': _slots[0], 'isNew': false},
      {'slot': _slots[5], 'isNew': false},
    ];

    _tickerList = [
      {'amount': 50000},
      {'amount': 20000},
      {'amount': 100000},
    ];

    _topWinners = [
      {'name': 'NIKHIL', 'avatar': '', 'win': 250000},
      {'name': 'Mr. ★ ★', 'avatar': '', 'win': 50000},
      {'name': 'MR. 👑', 'avatar': '', 'win': 20000},
    ];

    _loadUserProfile();
    _listenWinnersFromRtdb();
    _initBackgroundMusic();
    _startSelectPhase();
  }

  Future<void> _initBackgroundMusic() async {
    try {
      await _bgPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgPlayer.setVolume(_isSoundOn ? 0.35 : 0.0);
      await _bgPlayer.play(AssetSource('audio/crazy_fruit_bgm.mp3'));
    } catch (e) {
      debugPrint('CrazyFruitV2 BGM error: $e');
    }
  }

  Future<void> _setSoundEnabled(bool enabled) async {
    setState(() => _isSoundOn = enabled);
    try {
      await _bgPlayer.setVolume(enabled ? 0.35 : 0.0);
    } catch (e) {
      debugPrint('CrazyFruitV2 volume error: $e');
    }
  }

  Future<void> _loadUserProfile() async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    try {
      final col = FirebaseFirestore.instance.collection('users');
      DocumentReference? ref;

      final direct = await col.doc(uid).get();
      if (direct.exists) {
        ref = direct.reference;
      } else {
        final q = await col.where('uid', isEqualTo: uid).limit(1).get();
        if (q.docs.isNotEmpty) ref = q.docs.first.reference;
      }

      if (ref != null) {
        _userDocRef = ref;
        final snap = await ref.get();
        if (snap.exists && mounted) {
          final data = snap.data() as _FruitMap?;
          final d = int.tryParse(data?['diamonds']?.toString() ?? '');
          setState(() {
            if (d != null) {
              _balance = d;
              widget.onUpdateBalance(_balance);
            }
            _myName = data?['name']?.toString() ??
                _auth.currentUser?.displayName ??
                'Player';
            _myAvatar = data?['profilepic']?.toString() ??
                data?['photoUrl']?.toString() ??
                '';
          });
        }
      }
    } catch (e) {
      debugPrint('CrazyFruitV2 profile error: $e');
    }
  }

  Future<void> _syncDiamonds(int delta) async {
    if (delta == 0) return;
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty && _userDocRef == null) return;

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final ref = _userDocRef ??
            FirebaseFirestore.instance.collection('users').doc(uid);
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final cur = int.tryParse(snap.get('diamonds')?.toString() ?? '0') ?? 0;
        final next = max(0, cur + delta);
        tx.update(ref, {'diamonds': next});
        if (mounted) {
          setState(() => _balance = next);
          widget.onUpdateBalance(next);
        }
      });
    } catch (e) {
      debugPrint('CrazyFruitV2 diamond sync error: $e');
    }
  }

  int _lastFruitMode = -1;
  int _lastTargetIndex = -1;
  int _fruitWinStreak = 0;
  int _fruitLossStreak = 0;

  void _listenWinnersFromRtdb() {
    final ref = FirebaseDatabase.instance.ref('games/crazy_fruit_v2/winners');
    _rtdbSub?.cancel();
    _rtdbSub = ref.onValue.listen((event) {
      final raw = event.snapshot.value;
      if (raw == null || !mounted || raw is! Map) return;

      final List<_FruitMap> parsed = [];
      raw.forEach((_, val) {
        if (val is Map) {
          parsed.add({
            'name': val['name']?.toString() ?? 'Winner',
            'avatar': val['avatar']?.toString() ?? '',
            'win': int.tryParse(val['amount']?.toString() ?? '0') ?? 0,
          });
        }
      });
      parsed.sort((a, b) => (b['win'] as int).compareTo(a['win'] as int));

      if (mounted && parsed.isNotEmpty) {
        setState(() {
          _topWinners = parsed.take(3).toList();
        });
      }
    });
  }

  void _startSelectPhase() {
    _clearTimers();
    if (!mounted) return;

    setState(() {
      _selectSec = 20;
      _isDrawing = false;
      _showResultPopup = false;
      _highlightIdx = null;
      _winItem = null;
      _lastWinAmount = 0;
      for (final s in _slots) {
        _myBets[s.id] = 0;
        _poolBets[s.id] = 0;
      }
    });

    _tickerTimer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      if (!mounted || _isDrawing || _selectSec <= 1) {
        timer.cancel();
        return;
      }
      setState(() {
        final s = _slots[_rng.nextInt(_slots.length)];
        _poolBets[s.id] =
            (_poolBets[s.id] ?? 0) + (_rng.nextInt(12) + 2) * 5000;

        if (_rng.nextInt(100) < 55) {
          const wins = [5000, 20000, 50000, 100000, 250000];
          _tickerList = [
            {'amount': wins[_rng.nextInt(wins.length)]},
            ..._tickerList.take(4),
          ];
        }
      });
    });

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_selectSec > 1) {
        setState(() => _selectSec--);
      } else {
        timer.cancel();
        setState(() => _selectSec = 0);
        _startDrawingPhase();
      }
    });
  }

  Future<void> _onSlotTap(String slotId) async {
    if (_isDrawing || _selectSec <= 1) return;
    if (_balance < _selectedChip) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Not enough diamonds!'),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 1),
          ),
        );
      }
      return;
    }

    setState(() {
      _balance -= _selectedChip;
      _myBets[slotId] = (_myBets[slotId] ?? 0) + _selectedChip;
      _poolBets[slotId] = (_poolBets[slotId] ?? 0) + _selectedChip;
    });

    widget.onUpdateBalance(_balance);
    await _syncDiamonds(-_selectedChip);
  }

  int _getSlotPressure(String slotId, int mult) {
    final int myBet = _myBets[slotId] ?? 0;
    final int poolBet = _poolBets[slotId] ?? 0;
    final int effectiveBet = poolBet > myBet ? poolBet : myBet;
    return effectiveBet * mult;
  }

  int _finalizeFruitTarget(int idx) {
    if (_slots.length > 1 &&
        idx == _lastTargetIndex &&
        _rng.nextInt(100) < 45) {
      idx = (idx + 1 + _rng.nextInt(_slots.length - 1)) % _slots.length;
    }
    _lastTargetIndex = idx;
    return idx;
  }

  /// মাস্টারমাইন্ড লজিক: মাল্টি-ইউজার বেট ও পেআউট চাপ অনুযায়ী রেন্ডম প্যাটার্ন-শিফটিং টার্গেট নির্বাচন
  int _chooseTargetIndex() {
    _spinCount++;
    if (_slots.isEmpty) return 0;

    int totalMyBet = 0;
    int totalPoolBet = 0;
    int activeBetSlots = 0;

    for (final s in _slots) {
      final int mBet = _myBets[s.id] ?? 0;
      final int pBet = _poolBets[s.id] ?? 0;
      totalMyBet += mBet;
      totalPoolBet += (pBet > mBet ? pBet : mBet);
      if (mBet > 0) activeBetSlots++;
    }

    if (totalMyBet <= 0 && totalPoolBet <= 0) {
      return _finalizeFruitTarget(_rng.nextInt(_slots.length));
    }

    // সব স্লটে ইউজার বেট করলে সবচেয়ে কম পেআউট ঝুঁকির স্লট বেছে নেওয়া
    if (activeBetSlots >= _slots.length) {
      int bestIdx = 0;
      int lowestPressure = 1 << 60;
      for (int i = 0; i < _slots.length; i++) {
        final s = _slots[i];
        final int pressure = _getSlotPressure(s.id, s.mult);
        if (pressure < lowestPressure) {
          lowestPressure = pressure;
          bestIdx = i;
        }
      }
      _fruitWinStreak = 0;
      return _finalizeFruitTarget(bestIdx);
    }

    // পরপর জিতলে ইউজারকে থামাতে শূন্য বা কম বেটের স্লটে রেন্ডম পিক
    if (_fruitWinStreak >= 2) {
      _fruitWinStreak = 0;
      final zeroBetIndices = <int>[];
      for (int i = 0; i < _slots.length; i++) {
        if ((_myBets[_slots[i].id] ?? 0) == 0) {
          zeroBetIndices.add(i);
        }
      }
      if (zeroBetIndices.isNotEmpty) {
        return _finalizeFruitTarget(
          zeroBetIndices[_rng.nextInt(zeroBetIndices.length)],
        );
      }
    }

    // প্রতি রাউন্ডে মোড বদলানো যাতে ইউজার কোনো প্যাটার্ন ধরতে না পারে
    int mode = _rng.nextInt(4);
    if (mode == _lastFruitMode) {
      mode = (mode + 1 + _rng.nextInt(3)) % 4;
    }
    _lastFruitMode = mode;

    // মাঝে মাঝে ছোট/নিয়ন্ত্রিত হুক উইন দিয়ে আগ্রহ ধরে রাখা
    bool allowHookWin = false;
    if (_fruitLossStreak >= 3) {
      allowHookWin = _rng.nextInt(100) < 24;
    } else if (totalMyBet > 0 && totalMyBet <= _selectedChip * 2) {
      allowHookWin = _rng.nextInt(100) < 11;
    } else if (totalMyBet > 0) {
      allowHookWin = _rng.nextInt(100) < 4;
    }

    if (allowHookWin) {
      String topMySlot = '';
      int maxMyBet = 0;
      for (final s in _slots) {
        final int b = _myBets[s.id] ?? 0;
        if (b > maxMyBet) {
          maxMyBet = b;
          topMySlot = s.id;
        }
      }

      if (topMySlot.isNotEmpty) {
        final safeCandidates = <int>[];
        for (int i = 0; i < _slots.length; i++) {
          final s = _slots[i];
          if (s.id == topMySlot) {
            final int possibleMyWin = maxMyBet * s.mult;
            final int slotPressure = _getSlotPressure(s.id, s.mult);
            if (possibleMyWin <= max(totalMyBet * 2, 10000) &&
                slotPressure <= max(totalPoolBet * 2, 25000)) {
              safeCandidates.add(i);
            }
          }
        }
        if (safeCandidates.isNotEmpty) {
          return _finalizeFruitTarget(
            safeCandidates[_rng.nextInt(safeCandidates.length)],
          );
        }
      }
    }

    // স্লটগুলোর মোট চাপ (pressure) হিসাব করে উল্টো ওয়েটে রেন্ডম নির্বাচন
    int maxPressure = 1;
    for (final s in _slots) {
      final int p = _getSlotPressure(s.id, s.mult);
      if (p > maxPressure) maxPressure = p;
    }

    final List<int> weights = List<int>.filled(_slots.length, 1);
    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];
      final int myBet = _myBets[s.id] ?? 0;
      final int pressure = _getSlotPressure(s.id, s.mult);

      final double ratio = (pressure / maxPressure).clamp(0.0, 1.0);
      int w = ((1.0 - ratio) * 80).round() + 5;

      if (mode == 0) {
        if (myBet == 0) w += 55;
      } else if (mode == 1) {
        if (pressure > max(totalPoolBet, 1)) w = 1;
      } else if (mode == 2) {
        w = _rng.nextInt(35) + (myBet == 0 ? 30 : 3);
      } else {
        w = pressure == 0 ? 85 : (w ~/ 2).clamp(2, 35);
      }

      weights[i] = max(1, w);
    }

    int totalWeight = 0;
    for (final w in weights) {
      totalWeight += w;
    }

    int roll = _rng.nextInt(totalWeight);
    for (int i = 0; i < _slots.length; i++) {
      roll -= weights[i];
      if (roll < 0) {
        return _finalizeFruitTarget(i);
      }
    }

    return _finalizeFruitTarget(_rng.nextInt(_slots.length));
  }

  Future<void> _startDrawingPhase() async {
    if (_isDrawing || !mounted) return;
    _tickerTimer?.cancel();

    final int targetIndex = _chooseTargetIndex();
    final _FruitRingItem chosen = _slots[targetIndex];

    setState(() {
      _isDrawing = true;
      _drawSec = 4;
      _highlightIdx = 0;
    });

    final secTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_drawSec > 1) {
        setState(() => _drawSec--);
      } else {
        t.cancel();
        setState(() => _drawSec = 0);
      }
    });

    const int steps = 36;
    for (int step = 0; step < steps; step++) {
      if (!mounted) break;
      final int delay = step < 22
          ? 70
          : step < 30
              ? 125
              : 195;
      await Future.delayed(Duration(milliseconds: delay));
      if (!mounted) break;

      final int nextIdx =
          (step == steps - 1) ? targetIndex : (step % _slots.length);

      setState(() {
        _highlightIdx = nextIdx;
      });
    }

    secTimer.cancel();
    if (!mounted) return;

    // ইউজার যেন থামা স্লটটি পরিষ্কার দেখতে পায় তাই ১.১ সেকেন্ড ডিলে
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;

    final int myBetOnWin = _myBets[chosen.id] ?? 0;
    final int payout = myBetOnWin > 0 ? myBetOnWin * chosen.mult : 0;

    if (payout > 0) {
      _fruitWinStreak++;
      _fruitLossStreak = 0;
      _todayWinnings += payout;
      await _syncDiamonds(payout);
    } else if (myBetOnWin > 0) {
      _fruitLossStreak++;
      _fruitWinStreak = 0;
    }

    final List<_FruitMap> nextStrip = [
      {'slot': chosen, 'isNew': true},
      ..._resultsStrip.take(8).map((e) => {'slot': e['slot'], 'isNew': false}),
    ];

    final List<_FruitMap> winners = [
      if (payout > 0)
        {
          'name': _myName,
          'avatar': _myAvatar,
          'win': payout,
        },
      ..._topWinners,
    ];

    winners.sort((a, b) => (b['win'] as int).compareTo(a['win'] as int));

    setState(() {
      _winItem = chosen;
      _lastWinAmount = payout;
      _resultsStrip = nextStrip;
      _topWinners = winners.take(3).toList();
      _popupSec = 5;
      _showResultPopup = true;
    });

    _popupTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_popupSec > 1) {
        setState(() => _popupSec--);
      } else {
        t.cancel();
        setState(() {
          _popupSec = 0;
          _showResultPopup = false;
          _roundNo++;
        });
        _startSelectPhase();
      }
    });
  }

  void _openRankingSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFF281207),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: Color(0xFFFFD54F), width: 1.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '🏆 Top Winners',
              style: TextStyle(
                color: Color(0xFFFFD54F),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._topWinners.asMap().entries.map((e) {
              final idx = e.key + 1;
              final w = e.value;
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: Colors.amber.withOpacity(0.25),
                  child: Text(
                    '$idx',
                    style: const TextStyle(
                        color: Colors.amberAccent, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  w['name'].toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                trailing: Text(
                  '💎 ${w['win']}',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _clearTimers() {
    _roundTimer?.cancel();
    _tickerTimer?.cancel();
    _popupTimer?.cancel();
  }

  @override
  void dispose() {
    _clearTimers();
    _rtdbSub?.cancel();
    _bgPlayer.dispose();
    super.dispose();
  }

  String _chipText(int v) => v >= 1000 ? '${v ~/ 1000}K' : '$v';

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: screenH * 0.78,
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // মূল গেম কার্ড (০.৭৮ হাইটে ব্যালেন্সড)
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF5D2A11),
                    Color(0xFF391708),
                    Color(0xFF210C04),
                  ],
                ),
                border: Border(
                  top: BorderSide(color: Color(0xFFFFD54F), width: 2.2),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black87,
                    blurRadius: 18,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(22)),
                child: Column(
                  children: [
                    _buildTopHeader(),
                    _buildBalanceRow(),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 22),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildBoardWithRanking(),
                            _buildTickerBar(),
                            const Text(
                              'Select the quantity of diamonds > Select items',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            _buildResultsRow(),
                            _buildChipBar(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ডান পাশে ফ্লোটিং EVENT NOW ব্যাজ
            Positioned(
              right: 4,
              top: 132,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6D00), Color(0xFFD50000)],
                    ),
                    border: Border.all(color: Colors.amberAccent, width: 1.2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 6),
                    ],
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'EVENT',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'NOW',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // রাউন্ড শেষে রেজাল্ট ও টপ-৩ উইনার সেটেলমেন্ট পপ-আপ
            if (_showResultPopup && _winItem != null) _buildSettlementPopup(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF7B3F1D), Color(0xFF4D220C)],
        ),
      ),
      child: Row(
        children: [
          const Spacer(),
          Text(
            'Round $_roundNo of Today',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              if (widget.onClose != null) {
                widget.onClose!();
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: Colors.black38,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
              child: const Icon(Icons.close, color: Colors.white70, size: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _setSoundEnabled(!_isSoundOn),
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: Colors.black38,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.amber.withOpacity(0.45)),
              ),
              child: Icon(
                _isSoundOn ? Icons.volume_up : Icons.volume_off,
                color: Colors.amberAccent,
                size: 15,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amber.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('💎', style: TextStyle(fontSize: 11)),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      '$_balance',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: Colors.white54, size: 14),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Today's Winnings ",
                    style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                Text(
                  '$_todayWinnings',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Icon(Icons.chevron_right,
                    color: Colors.white54, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoardWithRanking() {
    return Column(
      children: [
        // Ranking বাটন (ভিডিওর মতো বোর্ডের ওপর ডানদিকে)
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: _openRankingSheet,
            child: Container(
              margin: const EdgeInsets.only(bottom: 5, right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF4A2511),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amberAccent.withOpacity(0.7)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events,
                      color: Colors.amberAccent, size: 12.5),
                  SizedBox(width: 3),
                  Text(
                    'Ranking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ৮ স্লট + সেন্টার টাইমার বোর্ড (লম্বায় বড় বক্স)
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFD54F), Color(0xFFB26A00)],
            ),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black54, blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFF2A1106),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildSlotCard(0)),
                    const SizedBox(width: 7),
                    Expanded(child: _buildSlotCard(1)),
                    const SizedBox(width: 7),
                    Expanded(child: _buildSlotCard(2)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildSlotCard(7)),
                    const SizedBox(width: 7),
                    Expanded(child: _buildCenterTimer()),
                    const SizedBox(width: 7),
                    Expanded(child: _buildSlotCard(3)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildSlotCard(6)),
                    const SizedBox(width: 7),
                    Expanded(child: _buildSlotCard(5)),
                    const SizedBox(width: 7),
                    Expanded(child: _buildSlotCard(4)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotCard(int idx) {
    final item = _slots[idx];
    final int myBet = _myBets[item.id] ?? 0;
    final bool active = _highlightIdx == idx;

    return GestureDetector(
      onTap: () => _onSlotTap(item.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 75),
        height: 96,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active
                ? [const Color(0xFFFFF176), const Color(0xFFFF8F00)]
                : [const Color(0xFF5A331C), const Color(0xFF391D0D)],
          ),
          border: Border.all(
            color: active
                ? Colors.white
                : (myBet > 0
                    ? Colors.amberAccent
                    : const Color(0xFF8E5B36).withOpacity(0.55)),
            width: active ? 2.4 : (myBet > 0 ? 1.8 : 1.0),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.amberAccent.withOpacity(0.8),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  item.assetPath,
                  width: 46,
                  height: 46,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      Text(item.emoji, style: const TextStyle(fontSize: 34)),
                ),
                const SizedBox(height: 1),
                Text(
                  '${item.mult} times',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color:
                        active ? const Color(0xFF2B1206) : Colors.amberAccent,
                    fontSize: 11.5,
                    height: 1.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (myBet > 0)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$myBet',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterTimer() {
    final String status = _isDrawing ? 'Drawing' : 'Select Time';
    final int sec = _isDrawing ? _drawSec : _selectSec;
    final String twoDigit = sec.toString().padLeft(2, '0');

    return Container(
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A2511), Color(0xFF281207)],
        ),
        border: Border.all(color: const Color(0xFFFFCA28), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            status,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(
              color: Color(0xFFFFE082),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.amberAccent.withOpacity(0.5)),
            ),
            child: Text(
              twoDigit,
              style: const TextStyle(
                color: Color(0xFFFFD54F),
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ২. এই মেথডটি _CrazyFruitGameV2State ক্লাসের ভেতরে থাকবে:
  Widget _buildTickerBar() {
    if (_tickerList.isEmpty) return const SizedBox.shrink();
    return _ScrollingHeadlineTicker(items: _tickerList);
  }

  Widget _buildChipBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.amber.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _chips.map((val) {
          final bool active = _selectedChip == val;
          return GestureDetector(
            onTap: () => setState(() => _selectedChip = val),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: active
                    ? const LinearGradient(
                        colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
                      )
                    : null,
                color: active ? null : Colors.white10,
                border: Border.all(
                  color: active ? Colors.white : Colors.amber.withOpacity(0.4),
                  width: active ? 1.5 : 1,
                ),
              ),
              child: Text(
                _chipText(val),
                style: TextStyle(
                  color: active ? const Color(0xFF2B1206) : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResultsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text(
            'Results:',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 28,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _resultsStrip.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final row = _resultsStrip[i];
                  final _FruitRingItem s = row['slot'];
                  final bool isNew = row['isNew'] == true;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Colors.white10,
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          s.assetPath,
                          width: 20,
                          height: 20,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(s.emoji,
                              style: const TextStyle(fontSize: 15)),
                        ),
                      ),
                      if (isNew)
                        Positioned(
                          top: -5,
                          left: -2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 3, vertical: 0.5),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'New',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 7,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettlementPopup() {
    final item = _winItem!;
    final bool won = _lastWinAmount > 0;

    return Positioned.fill(
      child: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B1354), Color(0xFF170830)],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // টপ রাউন্ড ও কাউন্টডাউন
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 26),
                Text(
                  'Round $_roundNo of Today',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_popupSec}s',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),

            // গোল বর্ডার ছাড়া ফ্রুট আইকন + পেছন থেকে ঘুরন্ত লাইটিং অ্যানিমেশন
            SizedBox(
              width: 104,
              height: 104,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 3600),
                    builder: (context, value, child) {
                      return Transform.rotate(
                        angle: value * pi * 2,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            Colors.amberAccent.withOpacity(0.0),
                            Colors.amberAccent.withOpacity(0.45),
                            Colors.purpleAccent.withOpacity(0.55),
                            Colors.amberAccent.withOpacity(0.0),
                            Colors.cyanAccent.withOpacity(0.35),
                            Colors.amberAccent.withOpacity(0.0),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amberAccent.withOpacity(0.35),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Image.asset(
                    item.assetPath,
                    width: 56,
                    height: 56,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        Text(item.emoji, style: const TextStyle(fontSize: 44)),
                  ),
                ],
              ),
            ),

            // জেতা বা হারার বার্তা
            if (won)
              Column(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
                      ),
                    ),
                    child: Text(
                      'YOU WIN $_lastWinAmount',
                      style: const TextStyle(
                        color: Color(0xFF2B1206),
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Congrats! You won $_lastWinAmount diamonds in this round.',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              )
            else
              const Text(
                "Sorry, you didn't win in this round.",
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),

            // লাস্ট উইনারদের প্রফাইল পিক, নাম ও ক্রাউন ব্যাজ
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Text(
                    'Biggest winners of this round',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(3, (idx) {
                      final w = _topWinners.length > idx
                          ? _topWinners[idx]
                          : {'name': 'Player', 'avatar': '', 'win': 0};
                      final String avatarUrl = (w['avatar'] ?? '').toString();
                      final Color crownColor = idx == 0
                          ? const Color(0xFFFFD700) // গোল্ড ক্রাউন
                          : idx == 1
                              ? const Color(0xFFE0E0E0) // সিলভার ক্রাউন
                              : const Color(0xFFCD7F32); // ব্রোঞ্জ ক্রাউন

                      return Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: crownColor.withOpacity(0.25),
                                backgroundImage: avatarUrl.isNotEmpty
                                    ? NetworkImage(avatarUrl)
                                    : null,
                                child: avatarUrl.isEmpty
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.white70,
                                        size: 18,
                                      )
                                    : null,
                              ),
                              Positioned(
                                top: -9,
                                child: Icon(
                                  Icons.workspace_premium,
                                  color: crownColor,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            w['name'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('💎', style: TextStyle(fontSize: 10)),
                              Text(
                                ' ${w['win']}',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ১. এই ক্লাসটি ফাইলের টপ-লেভেলে (অন্য কোনো ক্লাসের বাইরে) থাকবে:
class _ScrollingHeadlineTicker extends StatefulWidget {
  final List<_FruitMap> items;

  const _ScrollingHeadlineTicker({required this.items});

  @override
  State<_ScrollingHeadlineTicker> createState() =>
      _ScrollingHeadlineTickerState();
}

class _ScrollingHeadlineTickerState extends State<_ScrollingHeadlineTicker> {
  final ScrollController _scrollController = ScrollController();
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startAutoScroll());
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= 0) return;

      final nextOffset = _scrollController.offset + 1.2;
      if (nextOffset >= maxExtent) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.jumpTo(nextOffset);
      }
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repeatedItems = [...widget.items, ...widget.items];

    return SizedBox(
      height: 22,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: repeatedItems.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final item = repeatedItems[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person, color: Colors.amberAccent, size: 11),
                const SizedBox(width: 3),
                const Text('won ',
                    style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                const Text('💎', style: TextStyle(fontSize: 10.5)),
                Text(
                  ' ${item['amount']}',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
