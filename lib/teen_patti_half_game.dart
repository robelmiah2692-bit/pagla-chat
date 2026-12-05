import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';

typedef _TpMap = Map<String, dynamic>;
typedef _TpLabelMap = Map<String, String>;

class TeenPattiHalfGame extends StatefulWidget {
  final String roomId;
  final String currentUserId;
  final VoidCallback? onClose;

  const TeenPattiHalfGame({
    Key? key,
    required this.roomId,
    required this.currentUserId,
    this.onClose,
  }) : super(key: key);

  @override
  State<TeenPattiHalfGame> createState() => _TeenPattiHalfGameState();
}

class _TeenPattiHalfGameState extends State<TeenPattiHalfGame>
    with TickerProviderStateMixin {
  int roundNumber = 2214;
  int remainingTime = 15;
  int startCountdownSec = 3;

  // 'about_to_start' | 'guessing' | 'revealing' | 'result'
  String phase = 'about_to_start';
  String gameStage = 'About to Start';

  Timer? _phaseTimer;
  Timer? _botBetTimer;
  Timer? _revealTimer;

  int userDiamonds = 0;
  int lastRoundWinAmount = 0;
  StreamSubscription? _userStream;
  String? _resolvedUserDocId;

  int selectedChip = 10;
  final List<int> chipValues = [2, 10, 100, 1000];

  bool isSoundOn = true;
  late AudioPlayer _audioPlayer;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  Map<int, int> lastRoundBets = {0: 0, 1: 0, 2: 0};
  int _spinCounter = 0;
  final Random _random = Random();

  final List<_TpLabelMap> _potIcons = [
    {'title': 'Pot 1', 'emoji': '🍢'},
    {'title': 'Pot 2', 'emoji': '🍲'},
    {'title': 'Pot 3', 'emoji': '🥞'},
  ];

  final List<_TpLabelMap> _recentWinners = [
    {'name': 'Oki...', 'winText': '+10.8K'},
    {'name': 'Mr....', 'winText': '+230K'},
    {'name': 'S...ex...', 'winText': '+65K'},
    {'name': 'D...L...', 'winText': '+142.5K'},
  ];

  List<_TpMap> pots = [];

// 🎵 সাউন্ড থেকে সম্পূর্ণ আলাদা ব্যাকগ্রাউন্ড মিউজিক স্টেট ও প্লেয়ার
  bool isMusicOn = true;
  late AudioPlayer _bgmPlayer;
  static const String _bgmAssetPath = 'sounds/tenpattimusic.mp3'; // এখানে আপনার মিউজিক ফাইলের নাম দিন

 int _tpLastMode = -1;
  int _tpLastWinIdx = -1;
  int _tpWinStreak = 0;
  int _tpLossStreak = 0;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _initPots();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);

    _glowAnimation =
        Tween<double>(begin: 2.0, end: 5.5).animate(_glowController);
    _bgmPlayer = AudioPlayer();
    _initAndPlayBackgroundMusic();
    _fetchUserDiamonds();
    _startAboutToStartPhase();
  }

  void _initPots() {
    pots = List.generate(3, (index) {
      return {
        'potTotal': 0,
        'userBet': 0,
        'cards': <_TpMap>[
          {'val': '?', 'suit': '', 'isFaceUp': false},
          {'val': '?', 'suit': '', 'isFaceUp': false},
          {'val': '?', 'suit': '', 'isFaceUp': false},
        ],
        'result': '',
        'isWinner': false,
      };
    });
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _botBetTimer?.cancel();
    _revealTimer?.cancel();
    _userStream?.cancel();
    _glowController.dispose();
    _audioPlayer.dispose();
    _bgmPlayer.dispose();
    super.dispose();
  }

  void _playSound(String soundFileName) async {
    if (!isSoundOn) return;
    try {
      await _audioPlayer.play(AssetSource('sounds/$soundFileName.mp3'));
    } catch (_) {}
  }

  Future<void> _fetchUserDiamonds() async {
    final String authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    String targetDocId = widget.currentUserId;

    if (authUid.isNotEmpty) {
      try {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('uid', isEqualTo: authUid)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          targetDocId = querySnapshot.docs.first.id;
        }
      } catch (_) {}
    }

    _resolvedUserDocId = targetDocId;

    if (targetDocId.isNotEmpty) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(targetDocId)
          .snapshots()
          .listen((snapshot) {
        if (snapshot.exists && mounted) {
          final data = snapshot.data();
          final rawDiamonds = data?['diamonds'] ?? 0;
          setState(() {
            userDiamonds = rawDiamonds is int
                ? rawDiamonds
                : int.tryParse(rawDiamonds.toString()) ?? 0;
          });
        }
      });
    }
  }

  void _startAboutToStartPhase() {
    _phaseTimer?.cancel();
    _botBetTimer?.cancel();
    _revealTimer?.cancel();
    if (!mounted) return;

    setState(() {
      phase = 'about_to_start';
      gameStage = 'About to Start';
      startCountdownSec = 3;
      lastRoundWinAmount = 0;
      _initPots();
    });

    _phaseTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (startCountdownSec > 1) {
        setState(() => startCountdownSec--);
      } else {
        timer.cancel();
        _startGuessingPhase();
      }
    });
  }

  void _startGuessingPhase() {
    _phaseTimer?.cancel();
    _botBetTimer?.cancel();
    if (!mounted) return;

    setState(() {
      phase = 'guessing';
      gameStage = 'Guessing Stage';
      remainingTime = 15;
    });

    // লাইভ পট বেট বাড়ার সিমুলেশন
    _botBetTimer = Timer.periodic(const Duration(milliseconds: 950), (timer) {
      if (!mounted || phase != 'guessing' || remainingTime <= 1) {
        timer.cancel();
        return;
      }
      setState(() {
        final idx = _random.nextInt(3);
        final addVal = (_random.nextInt(8) + 1) * 1000;
        pots[idx]['potTotal'] = (pots[idx]['potTotal'] as int) + addVal;
      });
    });

    _phaseTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (remainingTime > 1) {
        setState(() => remainingTime--);
      } else {
        timer.cancel();
        _startRevealAndResult();
      }
    });
  }

  int _finalizePotChoice(int idx) {
    if (pots.length > 1 && idx == _tpLastWinIdx && _random.nextInt(100) < 45) {
      idx = (idx + 1 + _random.nextInt(pots.length - 1)) % pots.length;
    }
    _tpLastWinIdx = idx;
    return idx;
  }

  /// মাস্টারমাইন্ড লজিক: পটের মোট চাপ অনুযায়ী রেন্ডম প্যাটার্ন-শিফটিং উইনিং পট নির্বাচন
  int _chooseWinningPotIndex() {
    _spinCounter++;
    if (pots.isEmpty) return 0;

    int totalUserBet = 0;
    int totalPotValue = 0;
    int activeUserPots = 0;
    int maxPotVal = 1;

    for (int i = 0; i < pots.length; i++) {
      final int uBet = (pots[i]['userBet'] as int?) ?? 0;
      final int pVal = (pots[i]['potTotal'] as int?) ?? 0;
      totalUserBet += uBet;
      totalPotValue += pVal;
      if (uBet > 0) activeUserPots++;
      if (pVal > maxPotVal) maxPotVal = pVal;
    }

    if (totalPotValue <= 0 && totalUserBet <= 0) {
      return _finalizePotChoice(_random.nextInt(pots.length));
    }

    // ইউজার সব পটে বেট করলে সবচেয়ে কম পট-চাপ বা কম ইউজার বেটের পট বেছে নেওয়া
    if (activeUserPots >= pots.length) {
      int bestIdx = 0;
      int lowestScore = 1 << 60;
      for (int i = 0; i < pots.length; i++) {
        final int uBet = (pots[i]['userBet'] as int?) ?? 0;
        final int pVal = (pots[i]['potTotal'] as int?) ?? 0;
        final int score = (uBet * 3) + pVal;
        if (score < lowestScore) {
          lowestScore = score;
          bestIdx = i;
        }
      }
      _tpWinStreak = 0;
      return _finalizePotChoice(bestIdx);
    }

    // পরপর জিতলে ইউজার বেট নেই এমন পটে রেন্ডম পিক
    if (_tpWinStreak >= 2) {
      _tpWinStreak = 0;
      final List<int> noUserBetIndices = [];
      for (int i = 0; i < pots.length; i++) {
        if (((pots[i]['userBet'] as int?) ?? 0) == 0) {
          noUserBetIndices.add(i);
        }
      }
      if (noUserBetIndices.isNotEmpty) {
        return _finalizePotChoice(
          noUserBetIndices[_random.nextInt(noUserBetIndices.length)],
        );
      }
    }

    // প্রতি রাউন্ডে মোড বদলানো যাতে ইউজার কোনো প্যাটার্ন ধরতে না পারে
    int mode = _random.nextInt(4);
    if (mode == _tpLastMode) {
      mode = (mode + 1 + _random.nextInt(3)) % 4;
    }
    _tpLastMode = mode;

    // মাঝে মাঝে নিয়ন্ত্রিত ছোট হুক উইন দিয়ে আগ্রহ ধরে রাখা
    bool allowHookWin = false;
    if (_tpLossStreak >= 3) {
      allowHookWin = _random.nextInt(100) < 22;
    } else if (totalUserBet > 0 && totalUserBet <= 5000) {
      allowHookWin = _random.nextInt(100) < 10;
    } else if (totalUserBet > 0) {
      allowHookWin = _random.nextInt(100) < 4;
    }

    if (allowHookWin) {
      int topUserBet = 0;
      final List<int> topUserPotIndices = [];
      for (int i = 0; i < pots.length; i++) {
        final int uBet = (pots[i]['userBet'] as int?) ?? 0;
        if (uBet > topUserBet) {
          topUserBet = uBet;
          topUserPotIndices
            ..clear()
            ..add(i);
        } else if (uBet > 0 && uBet == topUserBet) {
          topUserPotIndices.add(i);
        }
      }

      if (topUserPotIndices.isNotEmpty && topUserBet * 2 <= 25000) {
        return _finalizePotChoice(
          topUserPotIndices[_random.nextInt(topUserPotIndices.length)],
        );
      }
    }

    // যে পটে মোট বেট/চাপ বেশি সেখানে কম ওয়েট দিয়ে ডায়নামিক রেন্ডম পিক
    final List<int> weights = List<int>.filled(pots.length, 1);
    for (int i = 0; i < pots.length; i++) {
      final int uBet = (pots[i]['userBet'] as int?) ?? 0;
      final int pVal = (pots[i]['potTotal'] as int?) ?? 0;
      final double pressureRatio = (pVal / maxPotVal).clamp(0.0, 1.0);

      int w = ((1.0 - pressureRatio) * 80).round() + 5;

      if (uBet > 0) {
        w = (w ~/ 3).clamp(1, 20);
      }

      if (mode == 0) {
        if (uBet == 0) w += 50;
      } else if (mode == 1) {
        if (pVal >= maxPotVal) w = 1;
      } else if (mode == 2) {
        w = _random.nextInt(30) + (uBet == 0 ? 25 : 2);
      } else {
        w = pVal == 0 ? 85 : (w ~/ 2).clamp(2, 35);
      }

      weights[i] = max(1, w);
    }

    int totalWeight = 0;
    for (final w in weights) {
      totalWeight += w;
    }

    int roll = _random.nextInt(totalWeight);
    for (int i = 0; i < pots.length; i++) {
      roll -= weights[i];
      if (roll < 0) {
        return _finalizePotChoice(i);
      }
    }

    return _finalizePotChoice(_random.nextInt(pots.length));
  }

  void _startRevealAndResult() {
    _botBetTimer?.cancel();
    if (!mounted) return;

    final int winningIndex = _chooseWinningPotIndex();

    final List<_TpMap> possibleResults = [
      {
        'cards': <_TpMap>[
          {'val': 'K', 'suit': '♠', 'isFaceUp': true},
          {'val': 'Q', 'suit': '♥', 'isFaceUp': true},
          {'val': '2', 'suit': '♦', 'isFaceUp': true},
        ],
        'result': 'High card',
      },
      {
        'cards': <_TpMap>[
          {'val': 'J', 'suit': '♥', 'isFaceUp': true},
          {'val': '10', 'suit': '♣', 'isFaceUp': true},
          {'val': '3', 'suit': '♠', 'isFaceUp': true},
        ],
        'result': 'High card',
      },
      {
        'cards': <_TpMap>[
          {'val': '10', 'suit': '♦', 'isFaceUp': true},
          {'val': '10', 'suit': '♥', 'isFaceUp': true},
          {'val': '2', 'suit': '♠', 'isFaceUp': true},
        ],
        'result': 'Pair',
      },
    ];
    possibleResults.shuffle(_random);

    setState(() {
      phase = 'revealing';
      gameStage = 'Stop Guessing';
    });

    // কার্ডগুলো একটার পর একটা ফ্লিপ হওয়ার অ্যানিমেশন
    int step = 0;
    _revealTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (step < 3) {
        setState(() {
          for (int p = 0; p < pots.length; p++) {
            final List<_TpMap> cardList =
                List<_TpMap>.from(pots[p]['cards'] as List);
            final List<_TpMap> roundCards =
                List<_TpMap>.from(possibleResults[p]['cards'] as List);
            cardList[step] = _TpMap.from(roundCards[step]);
            pots[p]['cards'] = cardList;
          }
        });
        step++;
      } else {
        timer.cancel();
        _finalizeRoundResult(winningIndex, possibleResults);
      }
    });
  }

  void _finalizeRoundResult(
    int winningIndex,
    List<_TpMap> possibleResults,
  ) {
    if (!mounted) return;

    int totalWinnings = 0;
    int totalMyRoundBet = 0;

    setState(() {
      phase = 'result';
      for (int i = 0; i < pots.length; i++) {
        final bool isWin = (i == winningIndex);
        pots[i]['isWinner'] = isWin;
        pots[i]['result'] = possibleResults[i]['result'];

        final int myBet = (pots[i]['userBet'] as int?) ?? 0;
        totalMyRoundBet += myBet;
        if (isWin && myBet > 0) {
          totalWinnings += myBet * 2;
        }
      }
      lastRoundWinAmount = totalWinnings;
      if (totalWinnings > 0) {
        userDiamonds += totalWinnings;
      }
    });

    if (totalWinnings > 0) {
      _tpWinStreak++;
      _tpLossStreak = 0;
    } else if (totalMyRoundBet > 0) {
      _tpLossStreak++;
      _tpWinStreak = 0;
    }

    for (int i = 0; i < pots.length; i++) {
      lastRoundBets[i] = (pots[i]['userBet'] as int?) ?? 0;
    }

    if (totalWinnings > 0) {
      _playSound('win');
      _updateFirebaseDiamonds();
    }

    Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() {
        roundNumber++;
      });
      _startAboutToStartPhase();
    });
  }

  void _placeBet(int potIndex, int amount) {
    if (phase != 'guessing' || remainingTime <= 0) return;
    _playSound('chip');

    if (userDiamonds < amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পর্যাপ্ত ডাইমন্ড নেই!'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() {
      pots[potIndex]['userBet'] = (pots[potIndex]['userBet'] as int) + amount;
      pots[potIndex]['potTotal'] = (pots[potIndex]['potTotal'] as int) + amount;
      userDiamonds -= amount;
    });

    _updateFirebaseDiamonds();
  }

  void _repeatLastBet() {
    if (phase != 'guessing' || remainingTime <= 0) return;

    int totalRepeatAmount = 0;
    lastRoundBets.forEach((_, value) {
      totalRepeatAmount += value;
    });

    if (totalRepeatAmount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পূর্ববর্তী কোনো বেট নেই!'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    if (userDiamonds < totalRepeatAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('রিপিট করার জন্য পর্যাপ্ত ডাইমন্ড নেই!'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    _playSound('chip');
    setState(() {
      lastRoundBets.forEach((potIndex, amount) {
        if (amount > 0) {
          pots[potIndex]['userBet'] =
              (pots[potIndex]['userBet'] as int) + amount;
          pots[potIndex]['potTotal'] =
              (pots[potIndex]['potTotal'] as int) + amount;
          userDiamonds -= amount;
        }
      });
    });

    _updateFirebaseDiamonds();
  }

  Future<void> _updateFirebaseDiamonds() async {
    final String docId = _resolvedUserDocId ?? widget.currentUserId;
    if (docId.isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(docId).update({
        'diamonds': userDiamonds,
      });
    } catch (_) {}
  }

  String _formatCompact(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(2)}K';
    }
    return '$value';
  }

  Future<void> _initAndPlayBackgroundMusic() async {
    try {
      await _bgmPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );
      await _bgmPlayer.stop();
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.22); // লো ভলিয়ম
      if (isMusicOn) {
        await _bgmPlayer.play(AssetSource(_bgmAssetPath));
      }
    } catch (e) {
      debugPrint('BGM init error: $e');
    }
  }

  Future<void> _toggleBackgroundMusic() async {
    final bool nextState = !isMusicOn;
    setState(() => isMusicOn = nextState);

    try {
      if (nextState) {
        await _bgmPlayer.stop();
        await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
        await _bgmPlayer.setVolume(0.22);
        await _bgmPlayer.play(AssetSource(_bgmAssetPath));
      } else {
        await _bgmPlayer.pause();
      }
    } catch (e) {
      debugPrint('BGM toggle error: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    final double screenH = MediaQuery.of(context).size.height;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: screenH * 0.78,
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                border: Border(
                  top: BorderSide(color: Color(0xFFFFD54F), width: 2),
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
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // ১. ফুল স্ক্রিন ব্যাকগ্রাউন্ড ডিজাইন
                    Image.asset(
                      'assets/images/tenpattibg.webp',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Column(
                        children: [
                          Expanded(
                            flex: 42,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF4FC3F7),
                                    Color(0xFFFFB74D),
                                    Color(0xFF81C784),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            height: 14,
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFFD7A86E),
                                  Color(0xFF8D5524),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 58,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFC62828),
                                    Color(0xFF8E1616),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ২. ব্যাকগ্রাউন্ডের ওপর গেম লেআউট (ফুল ট্রান্সপারেন্ট)
                    Column(
                      children: [
                        // উপরের ডিলার/ব্যাকগ্রাউন্ড এরিয়া + NO. রাউন্ড ও Close বাটন
                        Expanded(
                          flex: 40,
                          child: Stack(
                            children: [
                              Positioned(
                                top: 8,
                                right: 10,
                                child: GestureDetector(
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
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white38),
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 10,
                                bottom: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black45,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'NO.$roundNumber',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // নিচের এরিয়ায় উইনার স্ট্রিপ ৩ পটের কাছাকাছি, নিচে ৩ পট ও চিপ বার
                        Expanded(
                          flex: 60,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _buildTopWinnerStrip(),
                                const SizedBox(height: 6),
                                _buildThreePotsBoard(),
                                const SizedBox(height: 8),
                                _buildBottomChipBar(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // বড় WIN সেটেলমেন্ট ব্যানার
            if (phase == 'result' && lastRoundWinAmount > 0)
              _buildWinCelebrationOverlay(),
          ],
        ),
      ),
    );
  }

 Widget _buildTopWinnerStrip() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.amberAccent.withOpacity(0.5)),
          ),
          child: const Text(
            'NEW',
            style: TextStyle(
              color: Colors.amberAccent,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Row(
            children: _recentWinners.map((w) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      w['winText'] ?? '',
                      style: const TextStyle(
                        color: Color(0xFFFFF59D),
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: Colors.brown.shade900,
                      child: const Icon(
                        Icons.person,
                        size: 13,
                        color: Colors.amberAccent,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),

        // 🎵 আলাদা ব্যাকগ্রাউন্ড মিউজিক অন/অফ বাটন (ভলিউম বাটনের সামনে)
        GestureDetector(
          onTap: _toggleBackgroundMusic,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isMusicOn
                  ? Colors.amber.withOpacity(0.25)
                  : Colors.black38,
              shape: BoxShape.circle,
              border: Border.all(
                color: isMusicOn ? Colors.amberAccent : Colors.white24,
                width: 0.9,
              ),
            ),
            child: Icon(
              isMusicOn ? Icons.music_note : Icons.music_off,
              color: isMusicOn ? Colors.amberAccent : Colors.white54,
              size: 13,
            ),
          ),
        ),
        const SizedBox(width: 5),

        // 🔊 সাউন্ড ইফেক্ট অন/অফ বাটন (সম্পূর্ণ আলাদা কাজ)
        GestureDetector(
          onTap: () => setState(() => isSoundOn = !isSoundOn),
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.black38,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSoundOn ? Icons.volume_up : Icons.volume_off,
              color: Colors.white,
              size: 13,
            ),
          ),
        ),
        const SizedBox(width: 5),

        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Colors.black38,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              '?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
 Widget _buildThreePotsBoard() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: 158,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(3, (index) {
                final pot = pots[index];
                final bool isWinner = pot['isWinner'] == true;
                final int potTotal = (pot['potTotal'] as int?) ?? 0;
                final int userBet = (pot['userBet'] as int?) ?? 0;
                final String resultLabel = (pot['result'] ?? '').toString();
                final List cards = (pot['cards'] as List?) ?? [];

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: AnimatedBuilder(
                      animation: _glowController,
                      builder: (context, _) {
                        return GestureDetector(
                          onTap: () => _placeBet(index, selectedChip),
                          child: Container(
                            height: 158,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: isWinner
                                    ? [
                                        const Color(0xFFFFD54F),
                                        const Color(0xFFEF6C00),
                                      ]
                                    : [
                                        const Color(0xFF9E5B2B),
                                        const Color(0xFF7A4119),
                                      ],
                              ),
                              border: Border.all(
                                color: isWinner
                                    ? Colors.white
                                    : Colors.amber.withOpacity(0.55),
                                width: isWinner ? _glowAnimation.value : 1.4,
                              ),
                              boxShadow: isWinner
                                  ? [
                                      BoxShadow(
                                        color:
                                            Colors.amberAccent.withOpacity(0.85),
                                        blurRadius:
                                            12 + _glowAnimation.value * 2,
                                        spreadRadius: 1.5,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Text(
                                  _potIcons[index]['emoji'] ?? '🃏',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'POT: ${_formatCompact(potTotal)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'You: $userBet',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFFFE082),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: cards.map<Widget>((cardMap) {
                                    final bool isFaceUp =
                                        cardMap['isFaceUp'] == true;
                                    final String val =
                                        (cardMap['val'] ?? '?').toString();
                                    final String suit =
                                        (cardMap['suit'] ?? '').toString();
                                    final bool isRed =
                                        suit == '♥' || suit == '♦';

                                    return Container(
                                      width: 25,
                                      height: 34,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 1),
                                      decoration: BoxDecoration(
                                        color: isFaceUp
                                            ? Colors.white
                                            : const Color(0xFFC62828),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: isFaceUp
                                              ? Colors.black26
                                              : Colors.white70,
                                          width: 0.9,
                                        ),
                                      ),
                                      child: isFaceUp
                                          ? Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  val,
                                                  style: TextStyle(
                                                    color: isRed
                                                        ? Colors.red
                                                        : Colors.black87,
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w900,
                                                    height: 1.0,
                                                  ),
                                                ),
                                                Text(
                                                  suit,
                                                  style: TextStyle(
                                                    color: isRed
                                                        ? Colors.red
                                                        : Colors.black87,
                                                    fontSize: 10.5,
                                                    height: 1.05,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Center(
                                              child: Container(
                                                width: 17,
                                                height: 24,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(2),
                                                  border: Border.all(
                                                      color: Colors.white38),
                                                ),
                                              ),
                                            ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  width: double.infinity,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  decoration: BoxDecoration(
                                    color: resultLabel.isEmpty
                                        ? Colors.black26
                                        : (isWinner
                                            ? Colors.red.shade700
                                            : Colors.black45),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    resultLabel.isEmpty
                                        ? 'Tap to Bet'
                                        : resultLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isWinner
                                          ? Colors.amberAccent
                                          : Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }),
            ),
          ),
        ),

        // সেন্টার কাউন্টডাউন ব্যাজ (About to Start / Guessing Stage)
        if (phase == 'about_to_start' || phase == 'guessing')
          Positioned(
            bottom: 58,
            child: IgnorePointer(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.amberAccent, width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phase == 'about_to_start'
                          ? 'About to Start'
                          : 'Guessing Stage',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: const Color(0xFFFF8F00),
                      child: Text(
                        phase == 'about_to_start'
                            ? '$startCountdownSec'
                            : '$remainingTime',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
  Widget _buildBottomChipBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF4E2A12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.amber.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💎', style: TextStyle(fontSize: 11)),
                const SizedBox(width: 4),
                Text(
                  '$userDiamonds',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: chipValues.map((chip) {
                final bool active = selectedChip == chip;
                return GestureDetector(
                  onTap: () => setState(() => selectedChip = chip),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: active ? 34 : 30,
                    height: active ? 34 : 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: active
                            ? [const Color(0xFFFFE082), const Color(0xFFFF8F00)]
                            : [const Color(0xFF546E7A), const Color(0xFF37474F)],
                      ),
                      border: Border.all(
                        color: active ? Colors.white : Colors.amberAccent,
                        width: active ? 2 : 1.2,
                      ),
                    ),
                    child: Text(
                      chip >= 1000 ? '${chip ~/ 1000}K' : '$chip',
                      style: TextStyle(
                        color: active ? const Color(0xFF2B1206) : Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _repeatLastBet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFCA28), Color(0xFFF57C00)],
                ),
              ),
              child: const Text(
                'Repeat',
                style: TextStyle(
                  color: Color(0xFF2B1206),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinCelebrationOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('👑', style: TextStyle(fontSize: 34)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF5252), Color(0xFFD50000)],
                  ),
                  border: Border.all(color: Colors.amberAccent, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 10),
                  ],
                ),
                child: const Text(
                  'WIN',
                  style: TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amberAccent),
                ),
                child: Text(
                  '💎 +$lastRoundWinAmount',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}