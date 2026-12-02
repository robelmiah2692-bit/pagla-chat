import 'dart:async';
import 'dart:core';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lottie/lottie.dart';
import 'package:pagla_chat/main.dart';

class DonggiBabaGameWidget extends StatefulWidget {
  final String roomId;

  const DonggiBabaGameWidget({Key? key, required this.roomId})
      : super(key: key);

  @override
  _DonggiBabaGameWidgetState createState() => _DonggiBabaGameWidgetState();
}

class _DonggiBabaGameWidgetState extends State<DonggiBabaGameWidget>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AudioPlayer _spinAudioPlayer = AudioPlayer();
  final AudioPlayer _bettingAudioPlayer = AudioPlayer();

  // বেট অপশন এবং মাল্টিপ্লায়ার
  final List betOptions = [
    {'id': 'chicken', 'name': 'Chicken', 'multiplier': 30, 'icon': '🍗'},
    {'id': 'octopus', 'name': 'Octopus', 'multiplier': 25, 'icon': '🐙'},
    {'id': 'shrimp', 'name': 'Shrimp', 'multiplier': 18, 'icon': '🦐'},
    {'id': 'fish', 'name': 'Fish', 'multiplier': 5, 'icon': '🐟'},
    {'id': 'mushroom', 'name': 'Mushroom', 'multiplier': 13, 'icon': '🍄'},
    {'id': 'watermelon', 'name': 'Watermelon', 'multiplier': 9, 'icon': '🍉'},
    {'id': 'cabbage', 'name': 'Cabbage', 'multiplier': 6, 'icon': '🥬'},
    {'id': 'carrot', 'name': 'Carrot', 'multiplier': 4, 'icon': '🥕'},
  ];

  int selectedChip = 1000;
  final List<int> chipValues = [1000, 5000, 10000, 50000];

  late AnimationController _wheelController;
  bool isSpinning = false;
  String gameState = 'waiting'; // 'waiting', 'spinning', 'result'
  int userDiamonds = 0;
  bool isSoundOn = true;
  int countdownTimer = 20;
  String lastResultIcon = '🍉';
  List<String> recentResults = ['🥬', '🥕', '🍉', '🐟', '🥕', '🥬', '🐟', '🍉'];
  int _consecutiveSmallWins = 0;
  int _lastStrategyMode = -1;
  bool _showSoloPopup = false;
  String _popupTitle = '';
  String _popupSubTitle = '';
  String _popupAmountText = '';
  bool _popupIsWin = false;

  Timer? _roundTimer;
  Map<String, int> myCurrentBets = {};
  Map<String, int> globalTotalBets = {};

  DocumentReference? _cachedUserDocRef;

  int? scanningIndex;
  String? winningOptionId;
  bool isFlashing = false;
  bool isUserExplicitlyStopped = false;
  bool isRoomMusicPlaying = false;

  int _sessionTotalBet = 0;
  int _sessionTotalWon = 0;
  int _roundsWithoutWin = 0;

  String get effectiveMyID {
    if (AppData.myID.isNotEmpty) return AppData.myID;
    return _auth.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _fetchUserData();
    _startSoloRoundLoop();
  }

  void _startSoloRoundLoop() {
    _roundTimer?.cancel();
    if (!mounted) return;

    setState(() {
      gameState = 'waiting';
      countdownTimer = 20;
      winningOptionId = null;
      scanningIndex = null;
      isFlashing = false;
      _showSoloPopup = false; // পরবর্তী রাউন্ড শুরু হলে পপ-আপ বন্ধ হবে
    });

    if (isSoundOn && _bettingAudioPlayer.state != PlayerState.playing) {
      _playBettingMusic();
    }

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (isSpinning) return;

      if (countdownTimer > 1) {
        setState(() {
          countdownTimer--;
        });
      } else {
        timer.cancel();
        setState(() {
          countdownTimer = 0;
          gameState = 'spinning';
        });
        await _bettingAudioPlayer.stop();
        String winnerId = _pickSoloWinnerId();
        await _executeSoloSpinSequence(winnerId);
      }
    });
  }

  String _pickSoloWinnerId() {
    final random = Random();

    int totalBetThisRound = 0;
    myCurrentBets.forEach((_, amount) {
      totalBetThisRound += amount;
    });

    if (totalBetThisRound <= 0 || myCurrentBets.isEmpty) {
      return betOptions[random.nextInt(betOptions.length)]['id'].toString();
    }

    String? highestBetOptionId;
    int highestBetAmount = 0;
    myCurrentBets.forEach((optId, amount) {
      if (amount > highestBetAmount) {
        highestBetAmount = amount;
        highestBetOptionId = optId;
      }
    });

    List<String> avoidedOptionIds = myCurrentBets.keys.toList();
    List<String> unbetOptions = betOptions
        .map((e) => e['id'].toString())
        .where((id) => !avoidedOptionIds.contains(id))
        .toList();

    // ইউজার যদি সবগুলো অপশনেই বেট লাগিয়ে ফেলে, তবে সবচেয়ে কম পেআউট (bet * multiplier) যেটিতে আসবে সেটি বেছে নেওয়া
    if (unbetOptions.isEmpty) {
      String safestOptionId = betOptions.last['id'].toString();
      int lowestPayout = 1 << 60;

      for (var opt in betOptions) {
        String id = opt['id'].toString();
        int betVal = myCurrentBets[id] ?? 0;
        int mult = (opt['multiplier'] as int?) ?? 4;
        int payout = betVal * mult;

        if (payout < lowestPayout) {
          lowestPayout = payout;
          safestOptionId = id;
        }
      }

      _consecutiveSmallWins = 0;
      return safestOptionId;
    }

    // নেট লাভ-ক্ষতির হিসাব (পজিটিভ হলে ইউজার লাভ করেছে, নেগেটিভ হলে অ্যাপ লাভ করেছে)
    int netUserProfit = _sessionTotalWon - _sessionTotalBet;
    bool userIsAhead = netUserProfit > 0;

    // ইউজার যদি এরই মধ্যে লাভে থাকে বা পরপর জিতে থাকে, তবে অ্যাপের ব্যালেন্স ধরে রাখতে কড়া মোড
    if (userIsAhead || _consecutiveSmallWins >= 2) {
      _consecutiveSmallWins = 0;
      List<String> safeOptions = unbetOptions
          .where((id) => !['chicken', 'octopus', 'shrimp'].contains(id))
          .toList();
      if (safeOptions.isNotEmpty) {
        return safeOptions[random.nextInt(safeOptions.length)];
      }
      return unbetOptions[random.nextInt(unbetOptions.length)];
    }

    // রাউন্ড ভেদে লজিকের ধরন বদলানো (০, ১, ২) যাতে ইউজার প্যাটার্ন না ধরে
    int mode = random.nextInt(3);
    if (mode == _lastStrategyMode) {
      mode = (mode + 1) % 3;
    }
    _lastStrategyMode = mode;

    // হুক-উইন: আগ্রহ ও লোভ ধরে রাখতে মাঝে মাঝে ছোট/নিয়ন্ত্রিত জিত দেওয়া
    bool canGiveHookWin = false;
    if (_roundsWithoutWin >= 3) {
      canGiveHookWin = random.nextInt(100) < 35;
    } else if (totalBetThisRound <= selectedChip * 2) {
      canGiveHookWin = random.nextInt(100) < 15;
    } else {
      // বেট বাড়িয়ে ফেললে জয়ের চান্স কমিয়ে ব্যালেন্স টানা হয়
      canGiveHookWin = random.nextInt(100) < 5;
    }

    if (canGiveHookWin && highestBetOptionId != null) {
      var chosenOption = betOptions.firstWhere(
        (opt) => opt['id'].toString() == highestBetOptionId,
        orElse: () => betOptions.last,
      );
      int mult = (chosenOption['multiplier'] as int?) ?? 4;
      int possibleWin = highestBetAmount * mult;

      // বড় অঙ্কের জিত আটকে রাখা যাতে অ্যাপের ব্যালেন্স নষ্ট না হয় ও ইউজার বড় অঙ্ক জমাতে না পারে
      if (possibleWin <= max(totalBetThisRound * 2, 10000)) {
        _consecutiveSmallWins++;
        return highestBetOptionId!;
      }
    }

    // মোড অনুযায়ী উইনার বাছাই
    if (mode == 0) {
      List<String> lowMidOptions = unbetOptions
          .where((id) => !['chicken', 'octopus', 'shrimp'].contains(id))
          .toList();
      if (lowMidOptions.isNotEmpty) {
        return lowMidOptions[random.nextInt(lowMidOptions.length)];
      }
    } else if (mode == 1) {
      List<String> lowMultiplierOptions = unbetOptions
          .where((id) => !['chicken', 'octopus', 'shrimp'].contains(id))
          .toList();
      if (lowMultiplierOptions.isNotEmpty) {
        return lowMultiplierOptions[random.nextInt(lowMultiplierOptions.length)];
      }
    }

    return unbetOptions[random.nextInt(unbetOptions.length)];
  }

  Future<void> _playBettingMusic() async {
    try {
      const String bettingSoundUrl =
          'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/dongi3.mp3';

      await _bettingAudioPlayer.setReleaseMode(ReleaseMode.loop);
      await _bettingAudioPlayer.play(UrlSource(bettingSoundUrl));
    } catch (e) {
      debugPrint("Error playing betting sound: $e");
    }
  }

  Future<void> _executeSoloSpinSequence(String winnerId) async {
    if (isSoundOn) {
      try {
        const String spinSoundUrl =
            'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/dongi2.mp3';

        await _spinAudioPlayer.setReleaseMode(ReleaseMode.loop);
        await _spinAudioPlayer.play(UrlSource(spinSoundUrl));
      } catch (e) {
        debugPrint("Error playing spin sound: $e");
      }
    }

    if (!mounted) return;
    setState(() {
      isSpinning = true;
      winningOptionId = null;
      _showSoloPopup = false;
    });

    _wheelController.forward(from: 0.0);

    int totalIcons = betOptions.length;
    int loops = 2;
    int currentIndex = 0;

    for (int i = 0; i < (totalIcons * loops); i++) {
      if (!mounted) return;
      setState(() {
        scanningIndex = currentIndex % totalIcons;
      });
      await Future.delayed(const Duration(milliseconds: 200));
      currentIndex++;
    }

    if (!mounted) return;
    setState(() {
      scanningIndex = null;
      winningOptionId = winnerId;
    });

    for (int f = 0; f < 3; f++) {
      if (!mounted) return;
      setState(() {
        isFlashing = true;
      });
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      setState(() {
        isFlashing = false;
      });
      await Future.delayed(const Duration(milliseconds: 300));
    }

    var winningOption = betOptions.firstWhere(
      (element) => element['id'] == winnerId,
      orElse: () => betOptions[3],
    );

    await _spinAudioPlayer.stop();

    int userBetOnWinner = myCurrentBets[winnerId] ?? 0;
    int winAmount = 0;

    if (userBetOnWinner > 0) {
      // জিতলে পপ-আপ সেট করা হচ্ছে
      winAmount = userBetOnWinner * (winningOption['multiplier'] as int);
      await _awardUserWinnings(winAmount);
      _sessionTotalWon += winAmount;
      _roundsWithoutWin = 0;
      _showSoloPopup = true;
      _popupIsWin = true;
      _popupTitle = "🎉 YOU WON! 🎉";
      _popupSubTitle =
          "${winningOption['icon']} ${winningOption['name']} (x${winningOption['multiplier']})";
      _popupAmountText = "+$winAmount 💎";
    } else if (myCurrentBets.isNotEmpty) {
      // বেট দিয়ে হারলে পপ-আপ সেট করা হচ্ছে
      _roundsWithoutWin++;
      _showSoloPopup = true;
      _popupIsWin = false;
      _popupTitle = "😔 TRY AGAIN";
      _popupSubTitle =
          "${winningOption['icon']} ${winningOption['name']} (x${winningOption['multiplier']})";
      _popupAmountText = "Better luck next round!";
    } else {
      _showSoloPopup = false;
    }

    if (!mounted) return;
    setState(() {
      isSpinning = false;
      gameState = 'result';
      lastResultIcon = winningOption['icon'];
      recentResults = [
        winningOption['icon'],
        ...recentResults.take(7),
      ];
      myCurrentBets.clear();
      globalTotalBets.clear();
    });

    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      _startSoloRoundLoop();
    }
  }
  Future<void> _awardUserWinnings(int winAmount) async {
    if (winAmount <= 0) return;
    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentReference targetRef = await _getResolvedUserRef(transaction);
        DocumentSnapshot userSnapshot = await transaction.get(targetRef);

        if (!userSnapshot.exists) return;
        int currentDiamonds = userSnapshot.get('diamonds') ?? 0;
        int updatedDiamonds = currentDiamonds + winAmount;
        transaction.update(targetRef, {'diamonds': updatedDiamonds});

        if (mounted) {
          setState(() {
            userDiamonds = updatedDiamonds;
          });
        }
      });
    } catch (e) {
      debugPrint("Award error: $e");
    }
  }

  Future<DocumentReference> _getResolvedUserRef(
      [Transaction? transaction]) async {
    if (_cachedUserDocRef != null) {
      if (transaction != null) {
        DocumentSnapshot snap = await transaction.get(_cachedUserDocRef!);
        if (snap.exists) return _cachedUserDocRef!;
      } else {
        DocumentSnapshot snap = await _cachedUserDocRef!.get();
        if (snap.exists) return _cachedUserDocRef!;
      }
    }

    String myId = effectiveMyID;
    DocumentReference userRef =
        FirebaseFirestore.instance.collection('users').doc(myId);

    DocumentSnapshot userDoc = transaction != null
        ? await transaction.get(userRef)
        : await userRef.get();

    if (userDoc.exists) {
      _cachedUserDocRef = userRef;
      return userRef;
    }

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('uID', isEqualTo: myId)
        .get();

    if (querySnapshot.docs.isEmpty) {
      querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: myId)
          .get();
    }

    if (querySnapshot.docs.isEmpty && _auth.currentUser?.email != null) {
      querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: _auth.currentUser!.email)
          .get();
    }

    if (querySnapshot.docs.isNotEmpty) {
      _cachedUserDocRef = querySnapshot.docs.first.reference;
      return _cachedUserDocRef!;
    }

    return userRef;
  }

  Future<void> _fetchUserData() async {
    String myId = effectiveMyID;
    if (myId.isEmpty) return;

    try {
      DocumentReference userRef = await _getResolvedUserRef();
      DocumentSnapshot userDoc = await userRef.get();

      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>?;
        if (mounted) {
          setState(() {
            userDiamonds = data?['diamonds'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
  }

  void placeBet(String optionId) async {
    if (gameState != 'waiting' || isSpinning) return;

    String myId = effectiveMyID;
    if (myId.isEmpty) return;

    if (userDiamonds < selectedChip) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Not enough diamonds!")),
      );
      return;
    }

    int previousDiamonds = userDiamonds;
    int previousOptionBet = myCurrentBets[optionId] ?? 0;

    setState(() {
      userDiamonds -= selectedChip;
      myCurrentBets[optionId] = previousOptionBet + selectedChip;
      globalTotalBets[optionId] =
          (globalTotalBets[optionId] ?? 0) + selectedChip;
      _sessionTotalBet += selectedChip;
    });

    try {
      DocumentReference targetUserRef = await _getResolvedUserRef(null);

      await FirebaseFirestore.instance.runTransaction((tx) async {
        DocumentSnapshot userSnap = await tx.get(targetUserRef);
        int currentDiamonds = userSnap.exists
            ? (userSnap.get('diamonds') ?? 0)
            : previousDiamonds;

        if (currentDiamonds < selectedChip) {
          throw Exception("Insufficient diamonds in DB");
        }

        int newDiamonds = currentDiamonds - selectedChip;
        tx.update(targetUserRef, {'diamonds': newDiamonds});

        if (mounted) {
          setState(() {
            userDiamonds = newDiamonds;
          });
        }
      });
    } catch (e) {
      debugPrint("Bet error: $e");
      if (mounted) {
        setState(() {
          userDiamonds = previousDiamonds;
          _sessionTotalBet = max(0, _sessionTotalBet - selectedChip);
          if (previousOptionBet > 0) {
            myCurrentBets[optionId] = previousOptionBet;
            globalTotalBets[optionId] = previousOptionBet;
          } else {
            myCurrentBets.remove(optionId);
            globalTotalBets.remove(optionId);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _spinAudioPlayer.dispose();
    _bettingAudioPlayer.dispose();
    _wheelController.dispose();
    super.dispose();
  }

  Widget _buildSoloResultPopupCard() {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF2A1B5E).withOpacity(0.95),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _popupIsWin ? Colors.amber : Colors.white38,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _popupIsWin ? Colors.amberAccent : Colors.black54,
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _popupTitle,
                style: TextStyle(
                  color: _popupIsWin ? Colors.amberAccent : Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _popupSubTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _popupAmountText,
                style: TextStyle(
                  color: _popupIsWin ? Colors.greenAccent : Colors.orangeAccent,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // এখানে আপনার ব্যাকগ্রাউন্ড ইমেজের পাথ বসান
    const String bgImageAsset = 'assets/images/dongi_baba_background.webp';

    return Stack(
      children: [
        // ১. অ্যাসেট ইমেজ ব্যাকগ্রাউন্ড
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: size.height * 0.58,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            child: Image.asset(
              bgImageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF1A103C),
              ),
            ),
          ),
        ),
        // মূল গেম কন্টেইনার (ব্যাকগ্রাউন্ড লটি পরিষ্কার দেখা যাওয়ার জন্য হালকা স্বচ্ছ রঙ)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: size.height * 0.58,
            decoration: BoxDecoration(
              color: const Color(0xFF1A103C).withOpacity(0.32),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              border: const Border(
                  top: BorderSide(color: Colors.amber, width: 2.5)),
            ),
            child: Column(
              children: [
                // টপ বার: বামে সাউন্ড বাটন, ডানে সুন্দর ডিজাইনের ডায়মন্ড ব্যাজ ও ক্লোজ বাটন
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            isSoundOn = !isSoundOn;
                            if (!isSoundOn) {
                              _bettingAudioPlayer.stop();
                              _spinAudioPlayer.stop();
                            }
                          });
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSoundOn
                                  ? Colors.amberAccent
                                  : Colors.white30,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSoundOn
                                    ? Colors.amber.withOpacity(0.35)
                                    : Colors.black38,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Icon(
                            isSoundOn ? Icons.volume_up : Icons.volume_off,
                            color:
                                isSoundOn ? Colors.amberAccent : Colors.white54,
                            size: 18,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF2B145C).withOpacity(0.88),
                                  const Color(0xFF0E2A47).withOpacity(0.88),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.cyanAccent.withOpacity(0.9),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.cyanAccent.withOpacity(0.35),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  "💎",
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "$userDiamonds",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // হুইল ও চারপাশের বড় আইকনসমূহ
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RotationTransition(
                        turns:
                            Tween(begin: 0.0, end: 3.0).animate(CurvedAnimation(
                          parent: _wheelController,
                          curve: Curves.easeInOut,
                        )),
                        child: Container(
                          width: 230,
                          height: 230,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.amber, width: 5),
                            gradient: const LinearGradient(
                              colors: [Colors.orange, Colors.deepOrangeAccent],
                            ),
                          ),
                        ),
                      ),

                      // সেন্টারে লটি অ্যানিমেশন ও টাইমার
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.amberAccent,
                          boxShadow: [
                            BoxShadow(color: Colors.black54, blurRadius: 6)
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 55,
                                height: 55,
                                child: Lottie.network(
                                  'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/Cute_Tiger.json',
                                  fit: BoxFit.contain,
                                  repeat: true,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Text("🦁",
                                        style: TextStyle(fontSize: 22));
                                  },
                                ),
                              ),
                              Text(
                                isSpinning && countdownTimer == 0
                                    ? "Spinning"
                                    : "$countdownTimer s",
                                style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // চারপাশের ৮টি অপশন আইকন ও নিজের ডায়মন্ড বেট কাউন্ট
                      ...List.generate(betOptions.length, (index) {
                        final angle = (index * 2 * pi) / betOptions.length;
                        final radius = 105.0;
                        final x = radius * cos(angle);
                        final y = radius * sin(angle);

                        final option = betOptions[index];
                        int myBetOnThis = myCurrentBets[option['id']] ?? 0;
                        bool hasMyBet = myBetOnThis > 0;
                        bool isScanning = scanningIndex == index;
                        bool isWinningItem =
                            winningOptionId == option['id'] && isFlashing;

                        return Transform.translate(
                          offset: Offset(x, y),
                          child: GestureDetector(
                            onTap: () => placeBet(option['id']),
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isWinningItem
                                        ? Colors.amber
                                        : (isScanning
                                            ? Colors.orangeAccent
                                            : (hasMyBet
                                                ? const Color(0xFF512E94)
                                                : const Color(0xFF2A1B5E))),
                                    border: Border.all(
                                      color: isWinningItem
                                          ? Colors.white
                                          : (isScanning
                                              ? Colors.yellow
                                              : (hasMyBet
                                                  ? Colors.cyanAccent
                                                  : Colors.amber)),
                                      width: isWinningItem || isScanning
                                          ? 4
                                          : (hasMyBet ? 3 : 2),
                                    ),
                                    boxShadow: [
                                      if (isWinningItem || isScanning)
                                        const BoxShadow(
                                            color: Colors.amberAccent,
                                            blurRadius: 15,
                                            spreadRadius: 4)
                                      else if (hasMyBet)
                                        const BoxShadow(
                                            color: Colors.cyanAccent,
                                            blurRadius: 10,
                                            spreadRadius: 2)
                                      else
                                        const BoxShadow(
                                            color: Colors.black45,
                                            blurRadius: 4),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(option['icon'],
                                          style: const TextStyle(fontSize: 26)),
                                      const SizedBox(height: 2),
                                      Text(
                                        "x${option['multiplier']}",
                                        style: const TextStyle(
                                            color: Colors.amberAccent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                                if (hasMyBet)
                                  Positioned(
                                    top: -2,
                                    right: -2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.cyanAccent,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: Colors.black, width: 1),
                                      ),
                                      child: Text(
                                        myBetOnThis >= 1000
                                            ? "${myBetOnThis ~/ 1000}K"
                                            : "$myBetOnThis",
                                        style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // লাস্ট রেজাল্ট বার (লোকাল recentResults থেকে)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Text("Result: ",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                      Expanded(
                        child: SizedBox(
                          height: 24,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: recentResults.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: CircleAvatar(
                                  radius: 11,
                                  backgroundColor:
                                      Colors.amber.withOpacity(0.2),
                                  child: Text(recentResults[index],
                                      style: const TextStyle(fontSize: 12)),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // বেটিং চিপস সিলেকশন
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: chipValues.map((chip) {
                      bool isSelected = selectedChip == chip;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedChip = chip;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.amber : Colors.white12,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 1.5),
                            boxShadow: isSelected
                                ? [
                                    const BoxShadow(
                                        color: Colors.amberAccent,
                                        blurRadius: 6)
                                  ]
                                : [],
                          ),
                          child: Text(
                            chip >= 1000 ? "${chip ~/ 1000}K" : "$chip",
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),

        // গেম কার্ডের ঠিক উপরের বর্ডার ঘেঁষে মাঝামাঝি লোগো (GIF) - ডানে-বামে চওড়া
        if (!_showSoloPopup)
          Positioned(
            top: size.height * 0.18,
            left: 0,
            right: 0,
            height: size.height * 0.35,
            child: IgnorePointer(
              child: Center(
                child: SizedBox(
                  width: size.width * 0.85,
                  height: size.height * 0.35,
                  child: Image.asset(
                    'assets/images/dongi_baba_logo.gif',
                    width: size.width * 0.85,
                    height: size.height * 0.35,
                    fit: BoxFit.fill,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
            ),
          ),

        // ওপরের খালি অংশে শুধু নিজের জেতা/হারার পপ-আপ
        if (_showSoloPopup)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * (1.0 - 0.58),
            child: _buildSoloResultPopupCard(),
          ),
      ],
    );
  }
}
