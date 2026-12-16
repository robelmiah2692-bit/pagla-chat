import 'dart:ui';
import 'dart:io';
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
// Firebase & Agora
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';

// Third Party Packages
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:lottie/lottie.dart';
import 'package:pagla_chat/RoomLevelHelper.dart';

import 'package:pagla_chat/VideoGiftOverlay.dart';
import 'package:pagla_chat/chat_screen.dart';
import 'package:pagla_chat/crazy_fruit_half_game.dart';
import 'package:pagla_chat/donggi_baba_game.dart';
import 'package:pagla_chat/full_screen_image_viewer.dart';
import 'package:pagla_chat/level_image_config.dart';
import 'package:pagla_chat/lucky_77_game_widget.dart';
import 'package:pagla_chat/moving_banner_widget.dart';
import 'package:pagla_chat/pk_battle_feature.dart';

import 'package:pagla_chat/pk_manager.dart';
import 'package:pagla_chat/profile_page.dart';
import 'package:pagla_chat/room_exit_handler.dart';
import 'package:pagla_chat/room_floating_box.dart';
import 'package:pagla_chat/room_lobby_menu_sheet.dart';
import 'package:pagla_chat/room_manager.dart';
import 'package:pagla_chat/services/floating_bubble_service.dart';
import 'package:pagla_chat/services/floating_music_player.dart';
import 'package:pagla_chat/services/gift_logic_helper.dart';
import 'package:pagla_chat/services/gift_service.dart';
import 'package:pagla_chat/services/marriage_service.dart';
import 'package:pagla_chat/services/room_active_manager.dart';
import 'package:pagla_chat/services/room_image_picker_service.dart';
import 'package:pagla_chat/services/room_invite_service.dart';
import 'package:pagla_chat/services/soulmate_xp_service.dart';
import 'package:pagla_chat/teen_patti_half_game.dart';
import 'package:pagla_chat/user_badges_row.dart';
import 'package:pagla_chat/viewer_ranking_widget.dart';
import 'package:pagla_chat/widgets/app_loading_widgets.dart';

import 'package:pagla_chat/widgets/entry_effect_handler.dart';
import 'package:pagla_chat/widgets/pagla_chat_top_supporter.dart';
import 'package:pagla_chat/widgets/sound_effect_bottom_sheet.dart';
import 'package:pagla_chat/widgets/youtube_player_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:image_picker/image_picker.dart';

// Your Project Files (Paths simplified, ensure they match your project)
import 'package:pagla_chat/room_follower_sheet.dart';
import 'package:pagla_chat/inbox_page.dart';
import 'package:pagla_chat/widgets/voice_ripple.dart';

import '../services/room_service.dart';
import 'package:pagla_chat/room_sync_service.dart';
import 'package:pagla_chat/services/database_service.dart';
import 'package:pagla_chat/services/soulmate_animation_service.dart';
import 'package:pagla_chat/widgets/live_viewers_list.dart';
import '../pk_winner_dialog.dart';
import '../vs_pk_manager.dart';
import '../floating_room_tools.dart';
import '../gift_rank_dialog.dart';
import 'package:pagla_chat/services/agora_manager.dart';
import '../widgets/emoji_handler.dart';
import '../widgets/gift_overlay_handler.dart';
import '../widgets/gift_system.dart';
import '../widgets/music_player_widget.dart';
import '../widgets/room_settings_handler.dart';

// আপনার ফাইলের লোকেশন অনুযায়ী পাথটি চেক করুন
class VoiceRoom extends StatefulWidget {
  final String roomId;
  final String ownerId;

  const VoiceRoom({
    super.key,
    required this.roomId,
    this.ownerId = "",
  });

  @override
  State<VoiceRoom> createState() => _VoiceRoomState();
}

class _VoiceRoomState extends State<VoiceRoom>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Services
  final RoomActiveManager _activeManager = RoomActiveManager();
  final RoomService _roomService = RoomService();
  final RoomSyncService _syncService = RoomSyncService();
  final DatabaseService _dbService = DatabaseService();
  final AgoraManager _agoraManager = AgoraManager();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _messageController = TextEditingController();
  Offset bannerPosition = Offset(20, 120); // শুরুতে ব্যানারটি কোথায় থাকবে

  // এগুলো স্টেট ক্লাসের শুরুতে রাখুন
  List<Map<String, dynamic>> gameJoinedUsers = [];
  bool isGameStarted = false;
  // Room States
  bool isRoomMuted = false;
  bool isCalculatorActive = false;
  String activityTheme = "";
  Map<String, dynamic> roomData = {};
  Map<String, int> roomScores = {};
  Map<int, String> activeEmojis = {};
  Offset pkBannerOffset = const Offset(20, 150);
  Map<String, int> scores =
      {}; // এই লাইনটি ক্লাসের একদম উপরে অন্যান্য ভেরিয়েবলের সাথে লিখুন
  List<Offset> seatPositions = List.generate(20, (index) => Offset.zero);
  List<GlobalKey> seatKeys = List.generate(20, (index) => GlobalKey());
  bool isAdmin = false; // এটি যোগ করুন
  String currentReceiverImage = "";
  String currentSenderImage = "";
  // User & Owner Info
  bool isGiftCounting = false;
  String uID = "";
  String ownerName = "";
  String userProfilePic = "";
  String ownerPic = "";
  String myFixeduID = "";
  String ownerAuthId = "";
  String ownerId = "";
  List<dynamic> adminList = [];
  String userRole = "Guest";
  String myPersonalAvatar = "";
  bool isOwner = false;
  String displayUserID = "Hridoy";
  String roomName = "paglachat_room";
  int followerCount = 0;
  String roomProfileImage = '';
  bool isFollowing = false;
  int activeEmojiSeatIndex = -1;
  bool isRoomLocked = false;
  String roomWallpaperPath = '';
  String? entryUserName;
  String? entryUserImage;
  String? currentEntryEffect;
  bool showEntryEffect = false;
  String? entryUserFrame; // 🔥 ফ্রেমের জন্য এই নতুন লাইনটি যোগ করুন
  // PK Battle Info
  int blueTeamPoints = 0;
  int redTeamPoints = 0;
  bool isPKActive = false; // পিকে চলছে কি না
  bool _lastPKStatus = false;
  Map<String, dynamic>? currentPKData; // পিকের ডাটা
  int pkDuration = 0;
  late VSPKManager pkManager;
  int pkSeconds = 300;
  int currentGiftCount = 0;
  String myuID = "";
  // Music Feature
  bool isMusicBarVisible = false;
  bool isFloatingPlayerVisible = false;
  String currentPlayingMusicName = "";
  List<Map<String, dynamic>> userAddedMusicList = [];
  bool isMusicLoading = false;
  String currentMusicUrl = "";
  Offset playerPosition = const Offset(150, 400);
  bool isRoomMusicPlaying = false;
  bool isPKEnding = false; // এটি এন্ড লজিক লক করার জন্য
  // Realtime States
  Map<String, dynamic> currentUserData = {};
  int currentSeatIndex = -1;
  bool isMicOn = false;
  List<Map<String, String>> chatMessages = [];
  bool isGiftAnimating = false;
  String currentGiftImage = "";
  // late বাদ দিয়ে দিন
  List<Map<String, dynamic>> seats = [];
  bool _isMeTalkingNow = false; // এটি লাল দাগ দূর করবে
  // Timer & Gift Logic
  bool isCountingGifts = false;
  int remainingSeconds = 900;
  Timer? giftTimer;
  String targetType = "";
  String currentSenderName = "";
  String currentReceiverName = "";
  StreamSubscription<DocumentSnapshot>? _marriageListener;
  StreamSubscription? _soulmateListener;
  StreamSubscription? _seatSubscription;
  StreamSubscription? _volumeSubscription;
  StreamSubscription? _emojiSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _roomSnapshotSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _entrySnapshotSubscription;

// ক্লাসের শুরুতে এগুলো যোগ করুন:
// ক্লাসের অন্যান্য ভেরিয়েবলের সাথে এটি যোগ করুন (লাল দাগ দূর করার জন্য)
  late Stream<DatabaseEvent> roomDatabaseStream;
  StreamSubscription? _roomEndedSub;
  StreamSubscription? _roomDataSnapshotSub;
  String lastProcessedEntryId =
      ""; // এটি চেক করবে কোন আইডিটা লাস্ট প্রসেস হয়েছে
  String? activeGlobalVideoUrl;
  StreamSubscription? _videoGiftSubscription;
  late ScrollController _roomNameScrollController;
  Timer? _scrollTimer;
  late AnimationController _marqueeController;
  final YouTubePlayerManager _youtubeManager = YouTubePlayerManager();

  int currentMusicIndex = 0;
  List<String> savedMusicNames = [];
  List<String> savedMusicPaths = [];
  DateTime? _roomEntryTime;
  bool _isTrackingTime = false;
  String? _currentPlayingSoundName;
  bool isLucky77Open = false;
  bool isCrazyFruitOpen = false;
  int myDiamonds =
      0; // আপনার রুমে ডায়মন্ড ব্যালেন্সের ভ্যারিয়েবল থাকলে সেটির মান এখানে রাখবেন
  bool isTeenPattiOpen = false;
  double? _fixedWallpaperWidth;
  double? _fixedWallpaperHeight;
  bool isCurrentGiftLucky = false;
  PaglaChatTopSupporterController? _topSupporterController;
  bool _showTopSupporterAd = false;
  String currentGiftComboKey = '';

  String currentGiftName = '';

  int giftEventSequence = 0;

  final PkBattleController _pkController = PkBattleController();
  StreamSubscription<DocumentSnapshot>? _pkInviteSub;

  StreamSubscription<DocumentSnapshot>? _pkSentInviteSub;

  StreamSubscription<DocumentSnapshot>? _pkScoreSub;
  String _activePkRivalRoomId = '';
  String _lastProcessedGiftEventId = '';
  Timer? _giftAnimResetTimer;

  bool _isRoomEndedDialogOpen = false;
  String? _lastMarriageUserKey;

  // --- অতিরিক্ত লিসেনার ও ডুপ্লিকেট কল প্রতিরোধের গার্ড ---
  StreamSubscription<DatabaseEvent>? _kickSignalSubscription;
  String _watchedKickRoomId = '';
  String _watchedKickUserId = '';
  int _watchedMicSeatIndex = -1;
  String _lastRoomSnapshotSig = '';
  String _lastSoulmateReqSig = '';
  String _lastMarriageReqSig = '';
  Timer? _talkingOnTimer;
  Timer? _talkingOffTimer;
  bool _hasStartedRoomBoot = false;
  bool _isLeavingOrDisposed = false;

  String _buildRoomSyncSignature(Map<String, dynamic> rData) {
    final adminsRaw =
        rData['admins'] is List ? rData['admins'] as List : const [];
    final adminsKey = adminsRaw.map((e) => e.toString()).join(',');
    final giftRaw = rData['last_gift'];
    final giftKey = giftRaw is Map
        ? '${giftRaw['timestamp'] ?? ''}_${giftRaw['count'] ?? ''}_${giftRaw['name'] ?? ''}'
        : '';
    final entryRaw = rData['lastEntry'];
    final entryKey = entryRaw is Map
        ? '${entryRaw['entryId'] ?? ''}_${entryRaw['timestamp'] ?? ''}'
        : '';
    final pkRaw = rData['pkData'];
    final pkKey = pkRaw is Map
        ? '${rData['isPKActive'] ?? false}_${pkRaw['score1'] ?? ''}_${pkRaw['score2'] ?? ''}'
        : '${rData['isPKActive'] ?? false}';

    return [
      rData['roomName'] ?? '',
      rData['roomImage'] ?? '',
      rData['followerCount'] ?? 0,
      rData['ownerId'] ?? rData['uID'] ?? '',
      rData['ownerName'] ?? '',
      rData['ownerPic'] ?? '',
      rData['ownerAuthId'] ?? '',
      rData['currentWallpaper'] ?? '',
      rData['seatLayoutCount'] ?? '',
      rData['showBanner'] ?? true,
      rData['isActive'] ?? true,
      adminsKey,
      giftKey,
      entryKey,
      pkKey,
    ].join('|');
  }

  @override
  void initState() {
    super.initState();
    _isLeavingOrDisposed = false;
    debugPrint('🟢 [VR_INIT] initState start | roomId=${widget.roomId}');
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    _startDutyTimeTracking();

    // ১. নতুন রুমে প্রবেশের আগেই পুরাতন রুমের আইডি মিল না থাকলে ফোর্স এক্সিট কল করা
    if (RoomManager().activeRoomId != null &&
        RoomManager().activeRoomId != widget.roomId) {
      debugPrint(
          '🔄 [VR_INIT] Forcing exit from old room=${RoomManager().activeRoomId}');
      RoomManager().forceExitOldRoom();
    }

    final String currentRoomIdForCleanup = widget.roomId;

    // ২. ক্লিনআপ লজিক সেট করা
    RoomManager().onForceExit = () {
      debugPrint(
          '🛑 [VR_FORCE_EXIT] roomId=$currentRoomIdForCleanup | mounted=$mounted');
      if (mounted) {
        _stopAndSaveDutyTime();
        _removeUserFromViewers();
        _clearUserLiveStatus();

        if (currentSeatIndex != -1) {
          _roomService.updateSeatData(
            roomId: currentRoomIdForCleanup,
            seatIndex: currentSeatIndex,
            uName: "",
            uImage: "",
            isOccupied: false,
          );

          FirebaseFirestore.instance
              .collection('rooms')
              .doc(currentRoomIdForCleanup)
              .collection('seats')
              .doc(currentSeatIndex.toString())
              .update({
            'isOccupied': false,
            'userName': '',
            'userImage': '',
            'status': 'empty',
            'isMicOn': false,
          });
        }
        _activeManager.stopTimer();
      }
    };

    // ৩. বর্তমান নতুন রুম আইডি সেট করা
    RoomManager().activeRoomId = widget.roomId;

    _roomNameScrollController = ScrollController();

    // স্মুথ ইনফিনিট মারকিউ অ্যানিমেশন কন্ট্রোলার
    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    debugPrint(
        '🎞️ [VR_CTRL_ON] _marqueeController & _roomNameScrollController ready');

    // সিটের প্রাথমিক অ্যারে তৈরি করা
    seats = List.generate(
      20,
      (index) => {
        "isOccupied": false,
        "userName": "",
        "userImage": "",
        "userFrame": "",
        "status": "empty",
        "giftCount": 0,
        "isMicOn": false,
        "isTalking": false,
        "userId": "",
        "uID": "",
        "agorauID": "",
        "vip_xp": 0,
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isLeavingOrDisposed || _hasStartedRoomBoot) return;
      _hasStartedRoomBoot = true;
      _initRoomResourcesSmoothly();
    });
  }

  Future<void> _initRoomResourcesSmoothly() async {
    if (!mounted || _isLeavingOrDisposed) return;
    debugPrint(
        '⚙️ [VR_SMOOTH] _initRoomResourcesSmoothly start | roomId=${widget.roomId}');

    // ধাপ ১: শুরুতে শুধু প্রয়োজনীয় ডাটা স্ট্রিম ও সিট/রুম লিসেনার চালু করা
    try {
      roomDatabaseStream = FirebaseDatabase.instance
          .ref('rooms/${widget.roomId}')
          .onValue
          .asBroadcastStream();
      debugPrint(
          '📡 [VR_DB_STREAM] roomDatabaseStream initialized | roomId=${widget.roomId}');
    } catch (e) {
      debugPrint('❌ [VR_DB_STREAM] Failed to init roomDatabaseStream: $e');
    }

    _setupSeatListener();
    _setupRoomGiftAndEndListeners();

    // মিনিমাইজড ডাটা রিকভারি লজিক
    final bool isComingFromBubble = FloatingBubbleService.isMinimized;
    debugPrint('🫧 [VR_BUBBLE] isComingFromBubble=$isComingFromBubble');

    if (FloatingBubbleService.isMinimized) {
      currentSeatIndex = RoomManager().currentSeatIndex;
      FloatingBubbleService.clearOverlayOnly();

      Future.delayed(const Duration(milliseconds: 500), () {
        FloatingBubbleService.isMinimized = false;
      });
    } else {
      RoomManager().reset();
      RoomManager().activeRoomId = widget.roomId;
    }

    // ধাপ ২: সামান্য বিলম্বে PK invite, Soulmate ও VideoGift লিসেনার চালু করা
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted || _isLeavingOrDisposed) return;

    _pkInviteSub?.cancel();
    _pkInviteSub = PkFirestoreInviteService.listenForInvite(
      currentRoomId: widget.roomId,
      controller: _pkController,
    );
    debugPrint('📡 [VR_SUB_ON] _pkInviteSub started | roomId=${widget.roomId}');

    listenForSoulmateRequests();
    _initGlobalVideoGiftListener();

    if (!isComingFromBubble) {
      Future.delayed(const Duration(milliseconds: 140), () {
        if (!mounted || _isLeavingOrDisposed) return;
        _addUserToViewers();
        showMyOwnEntry();

        FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .update({
          'userCount': FieldValue.increment(1),
        }).catchError(
          (e) => debugPrint("❌ রুমে ঢোকার সময় কাউন্ট বাড়াতে সমস্যা: $e"),
        );
      });
    }

    FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/latestVideoGift')
        .remove();

    // ধাপ ৩: মিউজিক ও ইউজার আইডি/রুম ডাটা লোড করা
    _loadSavedMusicOnStart();
    _fetchMyuID().then((_) {
      if (!mounted || _isLeavingOrDisposed) return;
      debugPrint(
          '👤 [VR_USER] Loaded user | uID=$uID | authUid=${FirebaseAuth.instance.currentUser?.uid}');

      _ensureMarriageListenerOnce();

      bool isUserValidForXp =
          uID.isNotEmpty && FirebaseAuth.instance.currentUser != null;

      if (isUserValidForXp) {
        _activeManager.startTimer(
          uID: uID,
          authUID: FirebaseAuth.instance.currentUser?.uid ?? "",
          email: FirebaseAuth.instance.currentUser?.email ?? "",
          minutesInterval: 20,
          xpAmount: 1,
        );
      }

      if (!FloatingBubbleService.isMinimized) {
        _updateUserLiveStatus(widget.roomId);
        _fetchRoomData();
        _checkIfFollowing();
      }

      if (uID.isNotEmpty || FirebaseAuth.instance.currentUser != null) {
        RoomInviteService.listenForInvites(
          context: context,
          roomId: widget.roomId,
          currentUserId: uID,
          currentAuthUid: FirebaseAuth.instance.currentUser?.uid ?? "",
          onJoinSeat: (seatIndex) {
            sitOnSeat(seatIndex);
          },
        );
        debugPrint('📩 [VR_INVITE] listenForInvites attached');
      }
    });

    // ধাপ ৪: পেজ ট্রানজিশন শেষ হওয়ার পর Agora ইনিশিয়ালাইজ করা
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted || _isLeavingOrDisposed) return;
    _setupAgoraAndRipple();
// 🔥 এখানে (একদম শেষে) রাখবেন
    _topSupporterController?.dispose();
    _topSupporterController = PaglaChatTopSupporterController(
      roomId: widget.roomId,
      interval: const Duration(minutes: 5),
      showDuration: const Duration(seconds: 4),
      onTriggerShow: () {
        if (!mounted || _isLeavingOrDisposed || _showTopSupporterAd) return;
        setState(() {
          _showTopSupporterAd = true;
        });
      },
    )..start();
  }

  void _ensureMarriageListenerOnce() {
    final String userKey = myuID.isNotEmpty
        ? myuID
        : (FirebaseAuth.instance.currentUser?.uid ?? '');

    if (userKey.isEmpty) {
      debugPrint('💍 [VR_MARRIAGE] Waiting for user id...');
      return;
    }

    if (_lastMarriageUserKey == userKey && _marriageListener != null) {
      debugPrint('💍 [VR_MARRIAGE] Already subscribed for userKey=$userKey');
      return;
    }

    _marriageListener?.cancel();
    _lastMarriageUserKey = userKey;
    debugPrint('💍 [VR_MARRIAGE] Subscribing once for userKey=$userKey');
    listenForMarriageRequests();
  }

  void _setupSeatListener() {
    _seatSubscription?.cancel();
    debugPrint(
        '📡 [VR_SUB_ON] _seatSubscription started | roomId=${widget.roomId}');

    _seatSubscription = FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/seats')
        .onValue
        .listen((event) async {
      if (!mounted || _isLeavingOrDisposed) return;

      final data = event.snapshot.value;

      if (data == null && seats.any((s) => s["isOccupied"] == true)) {
        debugPrint(
            "⚠️ [SafetyGuard] Ignored null seat snapshot to prevent sudden clearing.");
        return;
      }

      final updatedSeats = List.generate(
        20,
        (index) => <String, dynamic>{
          "isOccupied": false,
          "userName": "",
          "userImage": "",
          "userFrame": "",
          "status": "empty",
          "giftCount": 0,
          "isMicOn": false,
          "isTalking": false,
          "userId": "",
          "uID": "",
          "agorauID": "",
          "vip_xp": 0,
        },
      );

      if (data != null) {
        Map<dynamic, dynamic> dataMap;
        try {
          dataMap = (data is Map) ? data : (data as List).asMap();
        } catch (_) {
          return;
        }

        dataMap.forEach((key, value) {
          int? index = int.tryParse(key.toString());
          if (index != null && index >= 0 && index < 20 && value != null) {
            final seatMap = Map<dynamic, dynamic>.from(value as Map);

            if (seatMap["isOccupied"] == true &&
                (seatMap["authUID"] != null ||
                    seatMap["userId"] != null ||
                    seatMap["uID"] != null)) {
              updatedSeats[index]["isOccupied"] = true;
              updatedSeats[index]["userName"] =
                  seatMap["name"] ?? seatMap["userName"] ?? "";
              updatedSeats[index]["userImage"] =
                  seatMap["profilePic"] ?? seatMap["userImage"] ?? "";
              updatedSeats[index]["userFrame"] =
                  seatMap["activeFrameUrl"] ?? seatMap["userFrame"] ?? "";
              updatedSeats[index]["isMicOn"] = seatMap["isMicOn"] ?? false;
              updatedSeats[index]["isTalking"] = seatMap["isTalking"] ?? false;
              updatedSeats[index]["userId"] =
                  seatMap["authUID"] ?? seatMap["userId"] ?? "";
              updatedSeats[index]["uID"] = seatMap["uID"] ?? "";
              updatedSeats[index]["agorauID"] =
                  seatMap["agorauID"]?.toString() ?? "";
              updatedSeats[index]["giftCount"] =
                  int.tryParse(seatMap["giftCount"]?.toString() ?? "0") ?? 0;
              updatedSeats[index]["vip_xp"] = int.tryParse(
                      seatMap["vip_xp"]?.toString() ??
                          seatMap["xp"]?.toString() ??
                          "0") ??
                  0;
            }
          }
        });
      }

      int foundSeatIndex = -1;
      String currentAuthUid = FirebaseAuth.instance.currentUser?.uid ?? "";

      for (int i = 0; i < updatedSeats.length; i++) {
        bool isThisMe = (updatedSeats[i]["userId"] == currentAuthUid) ||
            (myuID.isNotEmpty &&
                updatedSeats[i]["uID"].toString() == myuID.toString());

        if (isThisMe && updatedSeats[i]["isOccupied"] == true) {
          foundSeatIndex = i;
          break;
        }
      }

      if (currentSeatIndex != -1 && foundSeatIndex == -1) {
        debugPrint("🚨 [VR_SEAT] Seat cleared from server -> Audience mode");
        await _agoraManager.switchToAudienceMode();

        if (mounted && !_isLeavingOrDisposed) {
          setState(() {
            currentSeatIndex = -1;
            isMicOn = false;
          });
        }
      } else {
        currentSeatIndex = foundSeatIndex;
      }

      final bool isSeatDataChanged = _hasSeatChanged(seats, updatedSeats);

      if (isSeatDataChanged) {
        gameJoinedUsers = updatedSeats
            .where((s) => s["isOccupied"] == true)
            .map((s) => {"name": s["userName"], "avatar": s["userImage"]})
            .toList();
      }

      if (mounted && !_isLeavingOrDisposed && isSeatDataChanged) {
        debugPrint('💺 [VR_SEAT] Seats updated | mySeat=$currentSeatIndex');
        setState(() {
          seats = updatedSeats;
        });
      }
    });
  }

  bool _hasSeatChanged(
    List oldSeats,
    List newSeats,
  ) {
    if (oldSeats.length != newSeats.length) return true;
    for (int i = 0; i < newSeats.length; i++) {
      final a = oldSeats[i];
      final b = newSeats[i];
      if (a["isOccupied"] != b["isOccupied"] ||
          a["userName"] != b["userName"] ||
          a["userImage"] != b["userImage"] ||
          a["userFrame"] != b["userFrame"] ||
          a["giftCount"] != b["giftCount"] ||
          a["isMicOn"] != b["isMicOn"] ||
          a["isTalking"] != b["isTalking"] ||
          a["userId"] != b["userId"] ||
          a["uID"] != b["uID"] ||
          a["agorauID"] != b["agorauID"] ||
          a["vip_xp"] != b["vip_xp"]) {
        return true;
      }
    }
    return false;
  }

  void _setupRoomGiftAndEndListeners() {
    _roomSnapshotSubscription?.cancel();
    _roomEndedSub?.cancel();
    _roomEndedSub = null;

    debugPrint(
        '📡 [VR_SUB_ON] Single _roomSnapshotSubscription started | roomId=${widget.roomId}');

    _roomSnapshotSubscription = FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _isLeavingOrDisposed || !snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>?;
      if (data == null) return;

      // ১. last_gift count আপডেট (শুধুমাত্র সংখ্যা বদলালে)
      if (data.containsKey('last_gift') && data['last_gift'] != null) {
        final giftData = Map<String, dynamic>.from(data['last_gift'] as Map);
        int currentCount =
            int.tryParse(giftData['count']?.toString() ?? "0") ?? 0;

        if (scores['global_room_gift'] != currentCount) {
          debugPrint('🎁 [VR_GIFT] global_room_gift=$currentCount');
          setState(() {
            scores['global_room_gift'] = currentCount;
          });
        }
      }

      // ২. isActive চেক (শুধুমাত্র non-owner/non-admin এর জন্য একবার ডায়ালগ দেখানো)
      final bool isActive = data['isActive'] ?? true;
      if (isActive) {
        _isRoomEndedDialogOpen = false;
        return;
      }

      if (myuID.isEmpty) return;

      String dbOwnerId = data['ownerId']?.toString() ?? "";
      List<dynamic> adminListFromDb = data['admins'] ?? [];
      List<String> adminIds = adminListFromDb.map((e) => e.toString()).toList();

      bool isOwnerOrAdmin = (myuID == dbOwnerId || adminIds.contains(myuID));

      if (!isActive && !isOwnerOrAdmin && !_isRoomEndedDialogOpen) {
        _isRoomEndedDialogOpen = true;
        debugPrint('🚫 [VR_ROOM_ENDED] Showing dialog once for user=$myuID');
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            title: const Text(
              "Room Ended",
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              "The owner has closed the room.",
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _isRoomEndedDialogOpen = false;
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text(
                  "OK",
                  style: TextStyle(color: Colors.blueAccent),
                ),
              ),
            ],
          ),
        );
      }
    });
  }

  /// মিনিমাইজ হোক বা রিয়েল এক্সিট—সব সাবস্ক্রিপশন ও কন্ট্রোলার নিরাপদে বন্ধ করা
  void _cancelRouteSubscriptionsAndControllers() {
    _isLeavingOrDisposed = true;
    debugPrint(
        '🧹 [VR_CLEANUP] Cancelling route subscriptions & controllers | roomId=${widget.roomId}');

    _talkingOnTimer?.cancel();
    _talkingOnTimer = null;

    _talkingOffTimer?.cancel();
    _talkingOffTimer = null;

    _seatSubscription?.cancel();
    _seatSubscription = null;

    _emojiSubscription?.cancel();
    _emojiSubscription = null;

    giftTimer?.cancel();
    giftTimer = null;

    _soulmateListener?.cancel();
    _soulmateListener = null;
    _lastSoulmateReqSig = '';

    _marriageListener?.cancel();
    _marriageListener = null;
    _lastMarriageUserKey = null;
    _lastMarriageReqSig = '';

    _videoGiftSubscription?.cancel();
    _videoGiftSubscription = null;

    _volumeSubscription?.cancel();
    _volumeSubscription = null;

    _micStatusSubscription?.cancel();
    _micStatusSubscription = null;
    _watchedMicSeatIndex = -1;

    _kickSignalSubscription?.cancel();
    _kickSignalSubscription = null;
    _watchedKickRoomId = '';
    _watchedKickUserId = '';

    _roomSnapshotSubscription?.cancel();
    _roomSnapshotSubscription = null;

    _entrySnapshotSubscription?.cancel();
    _entrySnapshotSubscription = null;

    _roomEndedSub?.cancel();
    _roomEndedSub = null;

    _roomDataSnapshotSub?.cancel();
    _roomDataSnapshotSub = null;
    _lastRoomSnapshotSig = '';

    _pkInviteSub?.cancel();
    _pkInviteSub = null;

    _pkSentInviteSub?.cancel();
    _pkSentInviteSub = null;

    _pkScoreSub?.cancel();
    _pkScoreSub = null;

    _giftAnimResetTimer?.cancel();
    _giftAnimResetTimer = null;

    _scrollTimer?.cancel();
    _scrollTimer = null;

    _youtubeManager.dispose();
    _audioPlayer.dispose();
    _soundEffectPlayer.dispose();
    _messageController.dispose();
    _roomNameScrollController.dispose();
    if (_marqueeController.isAnimating) {
      _marqueeController.stop();
    }
    _marqueeController.dispose();
    debugPrint(
        '🛑 [VR_CLEANUP_DONE] Subscriptions, timers & controllers disposed');
  }

  Future<void> _checkIfFollowing() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      var userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        String myuID = userQuery.docs.first.id;

        var roomDoc = await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .get();

        if (roomDoc.exists && mounted && !_isLeavingOrDisposed) {
          var data = roomDoc.data();
          List followersList = data?['followers'] ?? [];
          int countFromDb = data?['followerCount'] ?? 0;

          setState(() {
            isFollowing = followersList.contains(myuID);
            followerCount = countFromDb;
          });
        }
      }
    } catch (_) {}
  }

  void _startDutyTimeTracking() {
    if (_isTrackingTime) return;

    _roomEntryTime = DateTime.now();
    _isTrackingTime = true;
    debugPrint('⏱️ [VR_DUTY] Tracking started at $_roomEntryTime');
  }

  Future<void> _stopAndSaveDutyTime() async {
    if (!_isTrackingTime || _roomEntryTime == null) {
      return;
    }

    String currentAuthUid = FirebaseAuth.instance.currentUser?.uid ?? "";
    if (currentAuthUid.isEmpty) {
      return;
    }

    try {
      String resolvedUID = "";
      var userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: currentAuthUid)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        resolvedUID = userQuery.docs.first.data()['uID']?.toString() ?? "";
      }

      if (resolvedUID.isEmpty) {
        resolvedUID = userQuery.docs.isNotEmpty
            ? userQuery.docs.first.id
            : currentAuthUid;
      }

      final DateTime exitTime = DateTime.now();
      Duration spentDuration = exitTime.difference(_roomEntryTime!);
      int spentSeconds = spentDuration.inSeconds;

      _isTrackingTime = false;
      _roomEntryTime = null;

      if (spentSeconds < 5) {
        return;
      }

      int minutesToAdd = (spentSeconds / 60).clamp(1, 99999).toInt();

      DocumentReference userDocRef = FirebaseFirestore.instance
          .collection('users')
          .doc(resolvedUID.toString());

      DocumentSnapshot snapshot = await userDocRef.get();
      int existingMinutes = 0;
      int existingCurrentMonthMinutes = 0;
      Map<String, int> existingDailyMap = {};
      String storedMonthKey = "";

      final String todayMonthKey =
          "${exitTime.year}-${exitTime.month.toString().padLeft(2, '0')}";
      final String todayDateKey =
          "${exitTime.year}-${exitTime.month.toString().padLeft(2, '0')}-${exitTime.day.toString().padLeft(2, '0')}";

      if (snapshot.exists && snapshot.data() != null) {
        var data = snapshot.data() as Map<String, dynamic>;
        final rawTotal = data['totalRoomMinutes'];
        existingMinutes = rawTotal is int
            ? rawTotal
            : int.tryParse(rawTotal?.toString() ?? '0') ?? 0;

        final rawMonthMin = data['currentMonthMinutes'];
        existingCurrentMonthMinutes = rawMonthMin is int
            ? rawMonthMin
            : int.tryParse(rawMonthMin?.toString() ?? '0') ?? 0;

        storedMonthKey = (data['dutyCycleMonthKey'] ?? '').toString();

        final rawDaily = data['dailyDutyMinutes'];
        if (rawDaily is Map) {
          rawDaily.forEach((k, v) {
            final keyStr = k.toString();
            final valInt =
                v is int ? v : int.tryParse(v?.toString() ?? '0') ?? 0;
            if (keyStr.isNotEmpty && valInt > 0) {
              existingDailyMap[keyStr] = valInt;
            }
          });
        }
      }

      int totalMinutes = existingMinutes + minutesToAdd;
      double totalHours = totalMinutes / 60.0;

      int updatedCurrentMonthMinutes =
          (storedMonthKey.isNotEmpty && storedMonthKey != todayMonthKey)
              ? minutesToAdd
              : existingCurrentMonthMinutes + minutesToAdd;

      existingDailyMap[todayDateKey] =
          (existingDailyMap[todayDateKey] ?? 0) + minutesToAdd;

      await userDocRef.set({
        'totalRoomMinutes': totalMinutes,
        'totalRoomHours': double.parse(totalHours.toStringAsFixed(2)),
        'currentMonthMinutes': updatedCurrentMonthMinutes,
        'currentMonthHours': double.parse(
            (updatedCurrentMonthMinutes / 60.0).toStringAsFixed(2)),
        'dailyDutyMinutes': existingDailyMap,
        'lastActiveRoom': widget.roomId,
        'lastActiveTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('⏱️ [VR_DUTY] Saved +$minutesToAdd min for user=$resolvedUID');
    } catch (_) {}
  }

  dynamic _sanitizeForJson(dynamic value) {
    if (value == null || value is num || value is bool || value is String) {
      return value;
    }
    if (value is Timestamp) {
      return value.millisecondsSinceEpoch;
    }
    if (value is DateTime) {
      return value.toIso8601String();
    }
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), _sanitizeForJson(v)),
      );
    }
    if (value is Iterable) {
      return value.map((item) => _sanitizeForJson(item)).toList();
    }
    return value.toString();
  }

  void _fetchRoomData() {
    _roomDataSnapshotSub?.cancel();
    _lastRoomSnapshotSig = '';
    debugPrint('📡 [VR_ROOM_DATA] Subscribing once to rooms/${widget.roomId}');

    _roomDataSnapshotSub = FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .snapshots()
        .listen((doc) {
      if (!doc.exists || !mounted || _isLeavingOrDisposed) return;

      final rData = doc.data() as Map<String, dynamic>;
      final String nextSig = _buildRoomSyncSignature(rData);
      if (nextSig == _lastRoomSnapshotSig) return;
      _lastRoomSnapshotSig = nextSig;

      List newAdminList = (rData['admins'] as List?) ?? [];

      String newRoomName = rData['roomName'] ?? 'Love Line';
      String newRoomImage = rData['roomImage'] ?? '';
      int newFollowerCount = rData['followerCount'] ?? 0;
      String newOwnerId =
          rData['ownerId']?.toString() ?? rData['uID']?.toString() ?? "";
      String newOwnerName = rData['ownerName'] ?? 'Hridoy';
      String newOwnerPic = rData['ownerPic'] ?? "";
      String newOwnerAuthId = rData['ownerAuthId'] ?? "";

      bool newIsOwner =
          (newOwnerAuthId == FirebaseAuth.instance.currentUser?.uid);
      String myCurrentID = myuID.toString().trim();
      bool newIsAdmin = myCurrentID.isNotEmpty
          ? newAdminList.any((admin) => admin.toString().trim() == myCurrentID)
          : false;

      bool isDataChanged = (roomName != newRoomName) ||
          (roomProfileImage != newRoomImage) ||
          (followerCount != newFollowerCount) ||
          (ownerId != newOwnerId) ||
          (ownerName != newOwnerName) ||
          (ownerPic != newOwnerPic) ||
          (ownerAuthId != newOwnerAuthId) ||
          (isOwner != newIsOwner) ||
          (isAdmin != newIsAdmin) ||
          (adminList.length != newAdminList.length);

      if (isDataChanged) {
        debugPrint(
            '🏠 [VR_ROOM_DATA] Updated room state | name=$newRoomName | isAdmin=$newIsAdmin');
        setState(() {
          roomData = rData;
          adminList = List.from(newAdminList);
          roomName = newRoomName;
          roomProfileImage = newRoomImage;
          ownerId = newOwnerId;
          ownerName = newOwnerName;
          ownerPic = newOwnerPic;
          ownerAuthId = newOwnerAuthId;
          followerCount = newFollowerCount;
          isOwner = newIsOwner;
          isAdmin = newIsAdmin;
        });
      }
    });
  }

  Future<void> _fetchMyuID() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      var userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (userDoc.docs.isNotEmpty && mounted && !_isLeavingOrDisposed) {
        final String fetchedId =
            userDoc.docs.first.data()['uID']?.toString() ?? "";
        if (myuID != fetchedId) {
          setState(() {
            myuID = fetchedId;
          });
        }
        await _ensureRoomIsActive();

        if (mounted && !_isLeavingOrDisposed) {
          _listenForKickSignal();
        }
      }
    }
  }

  Future<void> _ensureRoomIsActive() async {
    final roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomId);
    final doc = await roomRef.get();

    if (doc.exists) {
      var data = doc.data() as Map<String, dynamic>;
      String dbOwnerId = data['ownerId']?.toString() ?? "";
      List<dynamic> adminListFromDb = data['admins'] ?? [];
      List<String> adminIds = adminListFromDb.map((e) => e.toString()).toList();

      bool isMeOwnerOrAdmin = (myuID == dbOwnerId || adminIds.contains(myuID));

      if (isMeOwnerOrAdmin) {
        await roomRef.update({'isActive': true});
      }
    }
  }

  Future<void> updateOldRoomsWithDailyPoints() async {
    try {
      final roomsSnapshot =
          await FirebaseFirestore.instance.collection('rooms').get();

      final batch = FirebaseFirestore.instance.batch();
      int updatedCount = 0;

      for (var doc in roomsSnapshot.docs) {
        final data = doc.data();

        if (!data.containsKey('dailyPoints')) {
          batch.update(doc.reference, {
            'dailyPoints': 0,
            'ownerImage': data['ownerPic'] ?? '',
            'ownerFrame': '',
          });
          updatedCount++;
        }
      }

      if (updatedCount > 0) {
        await batch.commit();
      }
    } catch (e) {}
  }

  void _setTalkingStateWithHysteresis(bool talking) {
    if (!mounted || _isLeavingOrDisposed) return;

    if (talking) {
      _talkingOffTimer?.cancel();
      _talkingOffTimer = null;

      if (_isMeTalkingNow) return;

      _talkingOnTimer ??= Timer(const Duration(milliseconds: 220), () {
        _talkingOnTimer = null;
        if (!mounted || _isLeavingOrDisposed || _isMeTalkingNow) return;
        debugPrint('🎙️ [VR_TALK] isMeTalking=true');
        setState(() {
          _isMeTalkingNow = true;
        });
        _updateTalkingStatus(true);
      });
    } else {
      _talkingOnTimer?.cancel();
      _talkingOnTimer = null;

      if (!_isMeTalkingNow) {
        _updateTalkingStatus(false);
        return;
      }

      _talkingOffTimer ??= Timer(const Duration(milliseconds: 1300), () {
        _talkingOffTimer = null;
        if (!mounted || _isLeavingOrDisposed || !_isMeTalkingNow) return;
        debugPrint('🎙️ [VR_TALK] isMeTalking=false');
        setState(() {
          _isMeTalkingNow = false;
        });
        _updateTalkingStatus(false);
      });
    }
  }

  void _setupAgoraAndRipple() {
    Future.delayed(const Duration(milliseconds: 200), () async {
      if (!mounted || _isLeavingOrDisposed) return;
      try {
        await _agoraManager.initAgora();
        if (!mounted || _isLeavingOrDisposed) return;

        RoomManager().engine = _agoraManager.engine;

        final String authUID = FirebaseAuth.instance.currentUser?.uid ?? "";

        await _agoraManager.joinAsListener(widget.roomId, authUID);
        if (!mounted || _isLeavingOrDisposed) return;

        await _agoraManager.engine.enableLocalAudio(false);
        await _agoraManager.engine
            .setClientRole(role: ClientRoleType.clientRoleAudience);

        _initAgoraAudioMixingListener();

        if (mounted && !_isLeavingOrDisposed) {
          _addUserToViewers();
        }
      } catch (_) {}
    });

    _volumeSubscription?.cancel();
    _volumeSubscription = _agoraManager.volumeStream.listen((speakers) {
      if (!mounted || _isLeavingOrDisposed) return;

      bool isMeTalking = false;
      final int myRealAgoraId = _agoraManager.localuID ?? -999;

      for (var speaker in speakers) {
        if ((speaker.uid == 0 || speaker.uid == myRealAgoraId) &&
            myRealAgoraId != -999 &&
            (speaker.volume ?? 0) > 32) {
          isMeTalking = true;
          break;
        }
      }

      if (isRoomMusicPlaying && currentSeatIndex != -1) {
        isMeTalking = true;
      }

      _setTalkingStateWithHysteresis(isMeTalking);
    });
  }

  DatabaseReference get _videoGiftRef =>
      FirebaseDatabase.instance.ref('rooms/${widget.roomId}/latestVideoGift');

  void _initGlobalVideoGiftListener() {
    _videoGiftSubscription?.cancel();
    debugPrint(
        '🎬 [VR_GIFT_VIDEO] Listening at rooms/${widget.roomId}/latestVideoGift');
    _videoGiftSubscription =
        _videoGiftRef.onValue.listen((DatabaseEvent event) {
      if (!mounted || _isLeavingOrDisposed) return;

      final data = event.snapshot.value;
      if (data == null) return;

      if (data is Map) {
        String? videoUrl = data['url']?.toString();

        if (videoUrl != null && videoUrl.isNotEmpty) {
          int sendTime = int.tryParse(data['sendTime']?.toString() ?? '0') ?? 0;
          int currentTime = DateTime.now().millisecondsSinceEpoch;

          if (currentTime - sendTime < 60000 &&
              activeGlobalVideoUrl != videoUrl) {
            debugPrint('🎬 [VR_GIFT_VIDEO] Playing videoGift=$videoUrl');
            setState(() {
              activeGlobalVideoUrl = videoUrl;
            });
          }
        }
      }
    });
  }

  void sendRoomVideoGift(String giftUrl) {
    FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/latestVideoGift')
        .set({
      'url': giftUrl,
      'sendTime': ServerValue.timestamp,
    });

    FirebaseFirestore.instance.collection('rooms').doc(widget.roomId).update({
      'latestVideoGift': {'url': giftUrl}
    });
  }

  // 🟢 ১. সোলমেট রিকোয়েস্ট লিসেনার ফাংশন
  void listenForSoulmateRequests() {
    final String authUID = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (authUID.isEmpty) return;

    _soulmateListener?.cancel();
    _lastSoulmateReqSig = '';
    debugPrint('💞 [VR_SOULMATE] Listening for authUID=$authUID');

    _soulmateListener = FirebaseFirestore.instance
        .collection('soulmate_requests')
        .doc(authUID)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _isLeavingOrDisposed) return;
      if (snapshot.exists && snapshot.data() != null) {
        var data = snapshot.data() as Map<String, dynamic>;
        final String reqSig =
            '${data['status'] ?? ''}_${data['fromId'] ?? ''}_${data['timestamp'] ?? ''}';
        if (data['status'] == 'pending' && reqSig != _lastSoulmateReqSig) {
          _lastSoulmateReqSig = reqSig;
          debugPrint(
              '💞 [VR_SOULMATE] Pending request from=${data['fromName']}');
          _showSoulmateRequestDialog(data);
        } else if (data['status'] != 'pending') {
          _lastSoulmateReqSig = '';
        }
      }
    });
  }

  // 🟢 ২. সোলমেট রিকোয়েস্ট পপ-আপ ডায়ালগ
  void _showSoulmateRequestDialog(Map<String, dynamic> requestData) async {
    final String authUID = FirebaseAuth.instance.currentUser?.uid ?? '';

    String myName = "User";
    String myImg = "";
    String myId = authUID;

    if (seats.isNotEmpty) {
      for (var seat in seats) {
        if (seat["userId"] == authUID || seat["authUID"] == authUID) {
          myName = seat["userName"] ?? "User";
          myImg = seat["userImage"] ?? "";
          if (seat["uID"] != null && seat["uID"].toString().isNotEmpty) {
            myId = seat["uID"].toString();
          }
          break;
        }
      }
    }

    if (myName == "User" || myName.isEmpty) {
      myName = FirebaseAuth.instance.currentUser?.displayName ?? "User";
      myImg = FirebaseAuth.instance.currentUser?.photoURL ?? "";
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.favorite, color: Colors.pinkAccent),
            SizedBox(width: 10),
            Text("Soulmate Request!",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage: NetworkImage(requestData['fromImg'] ?? ''),
              backgroundColor: Colors.white12,
              child: (requestData['fromImg'] == null ||
                      requestData['fromImg'].toString().isEmpty)
                  ? const Icon(Icons.person, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 15),
            Text(
              "${requestData['fromName']} wants to be your Soulmate! 💕",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
            onPressed: () async {
              Navigator.pop(context);
              await GiftService().rejectSoulmateRequest(authUID);
            },
            child: const Text("Reject", style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
            onPressed: () async {
              Navigator.pop(context);

              await GiftService().acceptSoulmateGift(
                myId: authUID,
                myName: myName,
                myImg: myImg,
                friendId: requestData['fromId'] ?? '',
                friendName: requestData['fromName'] ?? 'Unknown',
                friendImg: requestData['fromImg'] ?? '',
              );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text("Congratulations! You are now Soulmates! 🎉"),
                      backgroundColor: Colors.green),
                );
              }
            },
            child: const Text("Accept",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 🟢 ম্যারেজ রিকোয়েস্ট লিসেনার ফাংশন
  void listenForMarriageRequests() {
    final String authUID = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (authUID.isEmpty) return;

    _marriageListener?.cancel();
    _lastMarriageReqSig = '';
    debugPrint('💍 [VR_MARRIAGE] Listening for authUID=$authUID');

    _marriageListener = FirebaseFirestore.instance
        .collection('marriage_requests')
        .doc(authUID)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _isLeavingOrDisposed) return;
      if (snapshot.exists && snapshot.data() != null) {
        var data = snapshot.data() as Map<String, dynamic>;
        final String reqSig =
            '${data['status'] ?? ''}_${data['fromId'] ?? ''}_${data['ringName'] ?? ''}';
        if (data['status'] == 'pending' && reqSig != _lastMarriageReqSig) {
          _lastMarriageReqSig = reqSig;
          debugPrint('💍 [VR_MARRIAGE] Proposal from=${data['fromName']}');
          _showMarriageRequestDialog(data);
        } else if (data['status'] != 'pending') {
          _lastMarriageReqSig = '';
        }
      }
    });
  }

  bool _isMarriageDialogShowing = false;

  // 🟢 ম্যারেজ রিকোয়েস্ট পপ-আপ ডায়ালগ
  void _showMarriageRequestDialog(Map<String, dynamic> requestData) async {
    if (_isMarriageDialogShowing) return;
    _isMarriageDialogShowing = true;

    final String authUID = FirebaseAuth.instance.currentUser?.uid ?? '';
    String myName = "User";
    String myImg = "";
    String myId = authUID;

    if (seats.isNotEmpty) {
      for (var seat in seats) {
        if (seat["userId"] == authUID || seat["authUID"] == authUID) {
          myName = seat["userName"] ?? "User";
          myImg = seat["userImage"] ?? "";
          if (seat["uID"] != null && seat["uID"].toString().isNotEmpty) {
            myId = seat["uID"].toString();
          }
          break;
        }
      }
    }

    if (myName == "User" || myName.isEmpty) {
      myName = FirebaseAuth.instance.currentUser?.displayName ?? "User";
      myImg = FirebaseAuth.instance.currentUser?.photoURL ?? "";
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            CachedNetworkImage(
              imageUrl: requestData['ringIcon'] ?? '',
              width: 30,
              height: 30,
              placeholder: (context, url) => const SizedBox(
                width: 30,
                height: 30,
                child: Center(
                  child: CircularProgressIndicator(
                      strokeWidth: 1.5, color: Colors.white70),
                ),
              ),
              errorWidget: (_, __, ___) =>
                  const Icon(Icons.star, color: Colors.amber),
            ),
            const SizedBox(width: 10),
            const Text("Marriage Proposal!",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.white12,
              backgroundImage: (requestData['fromImg'] ?? '').isNotEmpty
                  ? CachedNetworkImageProvider(requestData['fromImg']!)
                  : null,
              child: (requestData['fromImg'] ?? '').isEmpty
                  ? const Icon(Icons.person, size: 40, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 15),
            Text(
              "${requestData['fromName']} has proposed to you with ${requestData['ringName']}! 💍💕",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
            onPressed: () async {
              _isMarriageDialogShowing = false;
              Navigator.of(dialogContext).pop();
              await MarriageService().rejectMarriageRequest(authUID);
            },
            child: const Text("Reject", style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
            onPressed: () async {
              _isMarriageDialogShowing = false;
              Navigator.of(dialogContext).pop();

              try {
                String friendAuthUID = requestData['fromAuthUID'] ?? '';

                if (friendAuthUID.isEmpty || friendAuthUID.length < 15) {
                  String potentialId = requestData['fromId'] ?? '';
                  if (potentialId.isNotEmpty) {
                    var userQuery = await FirebaseFirestore.instance
                        .collection('users')
                        .where('uID', isEqualTo: potentialId)
                        .limit(1)
                        .get();

                    if (userQuery.docs.isNotEmpty) {
                      friendAuthUID = userQuery.docs.first.id;
                    } else {
                      friendAuthUID = potentialId;
                    }
                  }
                }

                await MarriageService().completeMarriage(
                  myId: myId,
                  myAuthUID: authUID,
                  myName: myName,
                  myImg: myImg,
                  friendId: requestData['fromId'] ?? '',
                  friendAuthUID: friendAuthUID,
                  friendName: requestData['fromName'] ?? 'Unknown',
                  friendImg: requestData['fromImg'] ?? '',
                  ringName: requestData['ringName'] ?? 'Marriage Ring',
                  ringIcon: requestData['ringIcon'] ?? '',
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          "Congratulations! You are now happily Married! 🎉💍"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                debugPrint("Error accepting marriage ring: $e");
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("বিয়ে সম্পন্ন করতে সমস্যা হয়েছে: $e ❌"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text("Accept",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ).then((_) {
      _isMarriageDialogShowing = false;
    });
  }

  // ১. এডমিন বানানো বা রিমুভ করা
  void _toggleAdmin(String targetuID, bool isAlreadyAdmin) {
    FirebaseFirestore.instance.collection('rooms').doc(widget.roomId).update({
      'admins': isAlreadyAdmin
          ? FieldValue.arrayRemove([targetuID])
          : FieldValue.arrayUnion([targetuID]),
    });
  }

  Future<void> _kickUserFromRoom(String targetuID) async {
    if (targetuID.isEmpty) return;

    try {
      var configDoc = await FirebaseFirestore.instance
          .collection('system_config')
          .doc('app_settings')
          .get();

      List<dynamic> protectedList = [];
      if (configDoc.exists && configDoc.data() != null) {
        protectedList = configDoc.data()?['protectedUserIds'] ?? [];
      }

      if (protectedList.contains(targetuID)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  "This user is an official member of PaglaChat, you cannot kick them!"),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .update({
        'kickedUsers': FieldValue.arrayUnion([targetuID]),
        'followers': FieldValue.arrayRemove([targetuID]),
        'admins': FieldValue.arrayRemove([targetuID]),
      });

      await FirebaseDatabase.instance
          .ref('rooms/${widget.roomId}/kickSignal/$targetuID')
          .set({
        'action': 'kicked',
        'timestamp': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint("Error kicking user: $e");
    }
  }

  void _listenForKickSignal() {
    if (myuID.isEmpty) return;

    if (_watchedKickRoomId == widget.roomId &&
        _watchedKickUserId == myuID &&
        _kickSignalSubscription != null) {
      return;
    }

    _kickSignalSubscription?.cancel();
    _watchedKickRoomId = widget.roomId;
    _watchedKickUserId = myuID;
    debugPrint(
        '🚪 [VR_KICK] Subscribing once to kickSignal/$myuID in room=${widget.roomId}');

    _kickSignalSubscription = FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/kickSignal/$myuID')
        .onValue
        .listen((event) {
      if (event.snapshot.exists) {
        debugPrint('🚪 [VR_KICK] Kicked signal received for user=$myuID');
        _leaveRoomInternally();

        if (mounted) {
          FirebaseDatabase.instance
              .ref('rooms/${widget.roomId}/kickSignal/$myuID')
              .remove();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("You have been kicked from this room!"),
              backgroundColor: Colors.red,
            ),
          );

          Navigator.of(context).pop();
        }
      }
    });
  }

  // ১. লোকাল অ্যাসেটের বেস পাথ
  final String assetBasePath = "assets/images/vip";

  // ২. VIP ব্যাজ পাথ পাওয়ার ফাংশন
  String getVipBadge(int level) {
    if (level <= 0) return "";
    return "$assetBasePath/vip$level.webp";
  }

  // ৩. প্রিমিয়াম ব্যাজের জন্য লোকাল অ্যাসেট পাথ
  String get premiumBadgePath => "$assetBasePath/premium.webp";

  // ৪. VIP লেভেল ক্যালকুলেশন
  int getVipLevelFromData(int userXp, int userExpiry) {
    int currentTime = DateTime.now().millisecondsSinceEpoch;

    if (userExpiry != 0 && currentTime > userExpiry) {
      return 0;
    }

    if (userXp >= 65000) return 8;
    if (userXp >= 60000) return 7;
    if (userXp >= 38000) return 6;
    if (userXp >= 28000) return 5;
    if (userXp >= 18000) return 4;
    if (userXp >= 14000) return 3;
    if (userXp >= 8000) return 2;
    if (userXp >= 3500) return 1;
    return 0;
  }

  // ১. ফিক্সড মাইক স্ট্যাটাস লিসেনার (শুধু currentSeatIndex বদলালে পুনঃসংযুক্ত হবে)
  bool _lastKnownMicState = true;
  DatabaseReference? _micStatusRef;
  StreamSubscription? _micStatusSubscription;

  void _listenToMicStatus() {
    if (currentSeatIndex == -1) {
      _micStatusSubscription?.cancel();
      _micStatusSubscription = null;
      _micStatusRef = null;
      _watchedMicSeatIndex = -1;
      return;
    }

    if (_watchedMicSeatIndex == currentSeatIndex &&
        _micStatusSubscription != null) {
      return;
    }

    _micStatusSubscription?.cancel();
    _watchedMicSeatIndex = currentSeatIndex;
    debugPrint(
        '🎙️ [VR_MIC] Subscribing once to seat=$currentSeatIndex mic status');

    _micStatusRef = FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/seats/$currentSeatIndex');

    _micStatusSubscription = _micStatusRef!.onValue.listen((event) {
      if (!mounted || _isLeavingOrDisposed) return;

      if (event.snapshot.exists) {
        var data = event.snapshot.value as Map?;
        if (data == null) return;

        bool isMicOn = data['isMicOn'] ?? true;

        if (_lastKnownMicState != isMicOn) {
          _lastKnownMicState = isMicOn;
          debugPrint('🎙️ [VR_MIC] Seat mic state changed -> isMicOn=$isMicOn');
          _agoraManager.remoteMuteControl(!isMicOn);
        }
      }
    });
  }

  // ৩. ইউজারের মাইক অফ করা (Admin Control)
  Future<void> _muteUserByAdmin(String targetuID, int seatIndex) async {
    await FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/seats/$seatIndex')
        .update({'isMicOn': false, 'isMutedByAdmin': true});
  }

  void _updateUserLiveStatus(String roomId) async {
    final String authUID = FirebaseAuth.instance.currentUser?.uid ?? "";

    try {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;
      DocumentReference? targetDocRef;

      if (myuID.isNotEmpty) {
        final myIdDocSnap =
            await firestore.collection('users').doc(myuID).get();
        if (myIdDocSnap.exists) {
          targetDocRef = myIdDocSnap.reference;
        }
      }

      if (targetDocRef == null && authUID.isNotEmpty) {
        final authDocSnap =
            await firestore.collection('users').doc(authUID).get();
        if (authDocSnap.exists) {
          targetDocRef = authDocSnap.reference;
        }
      }

      if (targetDocRef == null && (authUID.isNotEmpty || myuID.isNotEmpty)) {
        QuerySnapshot? querySnapshot;
        if (authUID.isNotEmpty) {
          querySnapshot = await firestore
              .collection('users')
              .where('uid', isEqualTo: authUID)
              .limit(1)
              .get();
        }

        if ((querySnapshot == null || querySnapshot.docs.isEmpty) &&
            myuID.isNotEmpty) {
          querySnapshot = await firestore
              .collection('users')
              .where('uID', isEqualTo: myuID)
              .limit(1)
              .get();
        }

        if (querySnapshot != null && querySnapshot.docs.isNotEmpty) {
          targetDocRef = querySnapshot.docs.first.reference;
        }
      }

      if (targetDocRef != null) {
        await targetDocRef.update({
          'currentRoomId': roomId,
          'isOnline': true,
        });
        debugPrint(
            "✅ Live status updated successfully for existing document: ${targetDocRef.id}");
      } else {
        debugPrint(
            "❌ Error: No existing user document found in Firestore to update live status.");
      }

      if (authUID.isNotEmpty && roomId.isNotEmpty) {
        final userPresenceRef =
            FirebaseDatabase.instance.ref('rooms/$roomId/presence/$authUID');

        await userPresenceRef.set({
          'online': true,
          'uID': myuID.toString(),
          'joinedAt': ServerValue.timestamp,
        });

        userPresenceRef.onDisconnect().remove();
      }
    } catch (e) {
      debugPrint("❌ Error updating live status: $e");
    }
  }

  // স্ট্যাটাস ক্লিন মেথড
  void _clearUserLiveStatus() async {
    String authUID = FirebaseAuth.instance.currentUser?.uid ?? "";

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      bool hasUpdate = false;

      if (myuID.isNotEmpty) {
        DocumentReference shortIdRef =
            FirebaseFirestore.instance.collection('users').doc(myuID);
        var docSnap = await shortIdRef.get();
        if (docSnap.exists) {
          batch.update(shortIdRef,
              {'currentRoomId': FieldValue.delete(), 'isOnline': false});
          hasUpdate = true;
        }
      }

      if (authUID.isNotEmpty && authUID != myuID) {
        DocumentReference authIdRef =
            FirebaseFirestore.instance.collection('users').doc(authUID);
        var docSnap = await authIdRef.get();
        if (docSnap.exists) {
          batch.update(authIdRef,
              {'currentRoomId': FieldValue.delete(), 'isOnline': false});
          hasUpdate = true;
        }
      }

      if (hasUpdate) {
        await batch.commit();
      }

      if (widget.roomId.isNotEmpty && authUID.isNotEmpty) {
        await FirebaseDatabase.instance
            .ref('rooms/${widget.roomId}/presence/$authUID')
            .remove();
      }
    } catch (e) {
      debugPrint("❌ Error clearing live status: $e");
    }
  }

  // ৪. ফলো/আনফলো লজিক
  void _toggleFollowUser(String targetId) async {
    String myId = FirebaseAuth.instance.currentUser?.uid ?? "";
    var userRef = FirebaseFirestore.instance.collection('users').doc(myId);
  }

  void _goToInbox(String peerId, String peerName) async {
    String finalPeerUID = peerId;

    try {
      var userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: peerId)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        finalPeerUID = userQuery.docs.first.data()['uID']?.toString() ?? peerId;
      }
    } catch (e) {}

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          receiverId: finalPeerUID,
          receiverName: peerName,
        ),
      ),
    );
  }

  // ✅ ফ্ল্যাগ ডিক্লেয়ার করুন (শুধু প্লেয়ার ক্রস/ক্লোজ করলে এটি true হবে)
  bool isUserExplicitlyStopped = false;
  // 🔴 [মার্ক করা অংশ]: গান বদলানোর সময় stopAudioMixing থেকে ভুল করে playNextMusic চলা ঠেকানোর ফ্ল্যাগ
  bool _isSwitchingMusic = false;
  // 🔴 [মার্ক করা অংশ শেষ]

  // ✅ Agora মিউজিক শেষ হওয়ার ইভেন্ট ট্র্যাক করার ফাংশন
  void _initAgoraAudioMixingListener() {
    _agoraManager.engine.registerEventHandler(
      RtcEngineEventHandler(
        onAudioMixingStateChanged: (state, reason) {
          if (isUserExplicitlyStopped || _isSwitchingMusic) return;

          if (state == AudioMixingStateType.audioMixingStateStopped) {
            debugPrint('🎵 [VR_MUSIC] Audio stopped -> playing next track');
            playNextMusic();
          }
        },
      ),
    );
  }

  // ✅ লোকাল স্টোরেজ থেকে গান লোড করার ফাংশন
  Future<void> _loadSavedMusicOnStart() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || _isLeavingOrDisposed) return;
    setState(() {
      savedMusicPaths = prefs.getStringList('my_music_paths') ?? [];
      savedMusicNames = prefs.getStringList('my_music_names') ?? [];
    });
  }

  // ✅ নেক্সট গান প্লে করার ফাংশন
  void playNextMusic() async {
    isUserExplicitlyStopped = false;

    final prefs = await SharedPreferences.getInstance();
    savedMusicPaths = prefs.getStringList('my_music_paths') ?? [];
    savedMusicNames = prefs.getStringList('my_music_names') ?? [];

    if (savedMusicPaths.isEmpty) return;

    _isSwitchingMusic = true;
    try {
      int nextIdx = (currentMusicIndex + 1) % savedMusicPaths.length;
      String nextPath = savedMusicPaths[nextIdx];

      await _agoraManager.engine.stopAudioMixing();
      await _agoraManager.engine.startAudioMixing(
        filePath: nextPath,
        loopback: false,
        cycle: 1,
      );

      await _agoraManager.engine
          .updateChannelMediaOptions(const ChannelMediaOptions(
        publishMicrophoneTrack: true,
        publishMediaPlayerAudioTrack: true,
        autoSubscribeAudio: true,
      ));

      if (mounted && !_isLeavingOrDisposed) {
        setState(() {
          currentMusicIndex = nextIdx;
          currentMusicUrl = nextPath;
          isRoomMusicPlaying = true;
        });
      }
    } catch (e) {
      debugPrint("Error playing next music: $e");
    } finally {
      _isSwitchingMusic = false;
    }
  }

  // ✅ আগের গান প্লে করার ফাংশন
  void playPreviousMusic() async {
    isUserExplicitlyStopped = false;

    final prefs = await SharedPreferences.getInstance();
    savedMusicPaths = prefs.getStringList('my_music_paths') ?? [];
    savedMusicNames = prefs.getStringList('my_music_names') ?? [];

    if (savedMusicPaths.isEmpty) return;

    _isSwitchingMusic = true;
    try {
      int prevIdx = (currentMusicIndex - 1 + savedMusicPaths.length) %
          savedMusicPaths.length;
      String prevPath = savedMusicPaths[prevIdx];

      await _agoraManager.engine.stopAudioMixing();
      await _agoraManager.engine.startAudioMixing(
        filePath: prevPath,
        loopback: false,
        cycle: 1,
      );

      await _agoraManager.engine
          .updateChannelMediaOptions(const ChannelMediaOptions(
        publishMicrophoneTrack: true,
        publishMediaPlayerAudioTrack: true,
        autoSubscribeAudio: true,
      ));

      if (mounted && !_isLeavingOrDisposed) {
        setState(() {
          currentMusicIndex = prevIdx;
          currentMusicUrl = prevPath;
          isRoomMusicPlaying = true;
        });
      }
    } catch (e) {
      debugPrint("Error playing previous music: $e");
    } finally {
      _isSwitchingMusic = false;
    }
  }

  void _openGiftPanel(String targetUserId) async {
    final String currentAuthUID = FirebaseAuth.instance.currentUser?.uid ?? "";
    if (currentAuthUID.isEmpty) return;

    var userQuery = await FirebaseFirestore.instance
        .collection('users')
        .where('authUID', isEqualTo: currentAuthUID)
        .limit(1)
        .get();

    int currentBalance = 0;
    if (userQuery.docs.isNotEmpty) {
      currentBalance = (userQuery.docs.first.data()['diamonds'] ?? 0).toInt();
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => GiftBottomSheet(
        roomId: widget.roomId,
        diamondBalance: currentBalance,
        currentSeats: List.from(seats),
        onGiftSend: (gift, count, target) async {},
      ),
    );
  }

  void showMyOwnEntry() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        var userData = querySnapshot.docs.first.data();

        if (mounted && !_isLeavingOrDisposed) {
          setState(() {
            entryUserName = userData['name'] ?? "User";
            entryUserImage = userData['profilePic'] ?? "";
            currentEntryEffect = userData['activeEntryUrl'];
            entryUserFrame = userData['activeFrameUrl'] ?? "";
            showEntryEffect = (userData['activeEntryUrl'] != null &&
                userData['activeEntryUrl'].toString().isNotEmpty);
          });
        }

        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .update({
          'lastEntry': {
            'name': userData['name'] ?? "User",
            'image': userData['profilePic'] ?? "",
            'activeEntryUrl': userData['activeEntryUrl'] ?? "",
            'activeFrameUrl': userData['activeFrameUrl'] ?? "",
            'timestamp': FieldValue.serverTimestamp(),
            'entryId': DateTime.now().millisecondsSinceEpoch.toString(),
          }
        });

        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .collection('messages')
            .add({
          'name': userData['name'] ?? "User",
          'uID': userData['uID'] ?? "",
          'senderImage': userData['profilePic'] ?? "",
          'type': 'entry',
          'timestamp': FieldValue.serverTimestamp(),
          'totalActiveXp':
              userData['totalActiveXp'] ?? userData['activeXp'] ?? 0,
          'totalGiftXp': userData['totalGiftXp'] ??
              userData['giftXp'] ??
              userData['wealthXp'] ??
              0,
          'vip_xp': userData['vip_xp'] ?? userData['vipXp'] ?? 0,
          'vip_expiry': userData['vip_expiry'] ?? userData['vipExpiry'] ?? 0,
          'hasPremiumCard':
              userData['hasPremiumCard'] ?? userData['isPremium'] ?? false,
          'isAgent': userData['isAgent'] ?? userData['agencyId'] != null
              ? true
              : false,
          'isVerified': userData['isVerified'] ?? userData['verified'] ?? false,
          'isOfficial': userData['isOfficial'] ?? userData['official'] ?? false,
        });
      }
    } catch (e) {
      debugPrint("Error showing own entry: $e");
    }
  }

  // গিফট কাউন্টিং শুরু
  void _startGiftCounting(int minutes, String theme) {
    if (isGiftCounting) return;
    setState(() {
      isGiftCounting = true;
      activityTheme = theme;
      remainingSeconds = minutes * 60;
    });

    giftTimer?.cancel();
    giftTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds > 0) {
        if (mounted) setState(() => remainingSeconds--);
      } else {
        timer.cancel();
        if (mounted) setState(() => isGiftCounting = false);
        _showWinnerPopup();
      }
    });
  }

  void _showWinnerPopup() {
    final seatData = seats
        .where((s) => s['isOccupied'] == true)
        .map((s) => Map<String, dynamic>.from(s as Map))
        .toList();

    seatData.sort((a, b) {
      final int aGifts = int.tryParse(a['giftCount']?.toString() ?? '0') ?? 0;
      final int bGifts = int.tryParse(b['giftCount']?.toString() ?? '0') ?? 0;
      return bGifts.compareTo(aGifts);
    });

    final topWinners = [];

    for (final s in seatData) {
      final int giftTotal =
          int.tryParse(s['giftCount']?.toString() ?? '0') ?? 0;
      if (giftTotal > 0) {
        topWinners.add({
          "name": (s['name'] ?? s['userName'] ?? "User").toString(),
          "avatar": (s['userImage'] ?? s['profilePic'] ?? "").toString(),
          "gifts": giftTotal,
        });
      }
      if (topWinners.length == 3) break;
    }

    debugPrint('🏆 [VR_WINNER_POPUP] topWinners count=${topWinners.length}');

    if (topWinners.isNotEmpty && mounted) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => GiftRankDialog(
          winners: List.from(topWinners),
        ),
      );
    }
  }

  void sitOnSeat(int index) async {
    if (currentSeatIndex == index) {
      _showLeaveConfirmation(index);
      return;
    }

    if (seats[index]["isOccupied"] == true &&
        seats[index]["userId"] != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }
    if (isRoomLocked) return;

    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final userSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userSnap.docs.isEmpty) return;

      final userData = userSnap.docs.first.data();

      int userVipXp = 0;
      if (userData['vip_xp'] != null) {
        userVipXp = userData['vip_xp'] is int
            ? userData['vip_xp']
            : int.tryParse(userData['vip_xp'].toString()) ?? 0;
      }

      final int myAgorauID = _agoraManager.localuID ?? 0;
      bool wasAlreadyOnSeat = (currentSeatIndex != -1);

      if (wasAlreadyOnSeat && currentSeatIndex != index) {
        await FirebaseDatabase.instance
            .ref('rooms/${widget.roomId}/seats/$currentSeatIndex')
            .remove();
      }

      final newSeatRef =
          FirebaseDatabase.instance.ref('rooms/${widget.roomId}/seats/$index');

      await newSeatRef.set({
        'name': userData['name'] ?? "User",
        'profilePic': userData['profilePic'] ?? "",
        'activeFrameUrl': userData['activeFrameUrl'] ?? "",
        'uID': userData['uID'] ?? "",
        'authUID': currentUser.uid,
        'isOccupied': true,
        'isMicOn': true,
        'isTalking': isRoomMusicPlaying,
        'agorauID': myAgorauID,
        'status': 'occupied',
        'vip_xp': userVipXp,
        'at': ServerValue.timestamp,
      });

      await newSeatRef.onDisconnect().remove();
      await _agoraManager.becomeBroadcaster();
      await _agoraManager.engine.updateChannelMediaOptions(
        ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishMicrophoneTrack: true,
          publishMediaPlayerAudioTrack: isRoomMusicPlaying,
          autoSubscribeAudio: true,
        ),
      );

      await _agoraManager.toggleMic(false);
      await _agoraManager.engine.adjustRecordingSignalVolume(100);
      if (mounted && !_isLeavingOrDisposed) {
        debugPrint('💺 [VR_SEAT_SIT] Joined seat=$index');
        setState(() {
          currentSeatIndex = index;
          isMicOn = true;
          _lastKnownMicState = true;
        });

        _listenToMicStatus();

        if (isRoomMusicPlaying) {
          _updateTalkingStatus(true);
        }

        Future.delayed(const Duration(milliseconds: 200), () {
          updateSeatPosition(index, seatKeys[index]);
        });
      }
    } catch (e) {
      debugPrint("❌ Error sitting on seat: $e");
    }
  }

  void _showLeaveConfirmation(int index) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (ctx, anim1, anim2) => Container(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: FadeTransition(
            opacity: anim1,
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.75,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      const Icon(Icons.exit_to_app_rounded,
                          color: Colors.redAccent, size: 30),
                      const SizedBox(height: 10),
                      const Text(
                        "Leave Seat",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        "Are you sure you want to leave?",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white10, height: 1),
                      _buildPremiumButton(
                        text: "Yes, Leave",
                        icon: Icons.check_circle_outline,
                        textColor: Colors.redAccent,
                        onTap: () async {
                          setState(() {
                            currentSeatIndex = -1;
                            isMicOn = false;
                          });
                          _listenToMicStatus();

                          Navigator.pop(ctx);

                          await _agoraManager.switchToAudienceMode();

                          if (widget.roomId.isNotEmpty) {
                            await FirebaseDatabase.instance
                                .ref('rooms/${widget.roomId}/seats/$index')
                                .remove();
                          }
                        },
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      _buildPremiumButton(
                        text: "No, Stay",
                        icon: Icons.cancel_outlined,
                        textColor: Colors.white70,
                        onTap: () => Navigator.pop(ctx),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // কথা বলার স্ট্যাটাস লোকালি সেভ রাখার জন্য
  bool _lastTalkingStatus = false;

  void updateSeatPosition(int index, GlobalKey key) {
    if (index < 0 || index > 19) return;
    if (key.currentContext == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isLeavingOrDisposed) return;

      final RenderBox? renderBox =
          key.currentContext?.findRenderObject() as RenderBox?;

      final RenderBox? roomBox = context.findRenderObject() as RenderBox?;

      if (renderBox != null && roomBox != null) {
        final position =
            renderBox.localToGlobal(Offset.zero, ancestor: roomBox);
        final size = renderBox.size;

        Offset newPosition = Offset(
          position.dx + (size.width / 2),
          position.dy + (size.height / 2),
        );

        if (seatPositions.length <= index) {
          while (seatPositions.length <= index) {
            seatPositions.add(Offset.zero);
          }
        }

        if (seatPositions[index] != newPosition) {
          setState(() {
            seatPositions[index] = newPosition;
          });
        }
      } else {}
    });
  }

  void _updateTalkingStatus(bool talking) async {
    if (talking == _lastTalkingStatus) return;

    if (currentSeatIndex != -1) {
      try {
        _lastTalkingStatus = talking;

        final seatRef = FirebaseDatabase.instance
            .ref('rooms/${widget.roomId}/seats/$currentSeatIndex');

        await seatRef.update({
          'isTalking': talking,
        });
      } catch (e) {}
    }
  }

  void onMicTogglePressed(bool isMuting) async {
    if (isMuting) {
      await _agoraManager.engine.adjustRecordingSignalVolume(0);
    } else {
      await _agoraManager.engine.adjustRecordingSignalVolume(100);
    }

    if (currentSeatIndex != -1) {
      await FirebaseDatabase.instance
          .ref('rooms/${widget.roomId}/seats/$currentSeatIndex')
          .update({
        'isMicOn': !isMuting,
      });
    }

    if (mounted) {
      setState(() {
        isMicOn = !isMuting;
      });
    }
  }

  void _startPKBattle(
      Map<String, dynamic> u1, Map<String, dynamic> u2, int duration) {
    FirebaseFirestore.instance.collection('rooms').doc(widget.roomId).update({
      'isPKActive': true,
      'pkData': {
        'u1': u1,
        'u2': u2,
        'duration': duration,
        'score1': 0,
        'score2': 0,
        'startTime': FieldValue.serverTimestamp(),
      }
    });
  }

  void _endPKBattle() {
    if (!mounted) return;

    int finalBlue =
        int.tryParse(currentPKData?['score1']?.toString() ?? "0") ?? 0;
    int finalRed =
        int.tryParse(currentPKData?['score2']?.toString() ?? "0") ?? 0;

    String winner = finalBlue > finalRed ? "BLUE" : "RED";

    showDialog(
      context: context,
      builder: (context) => PKWinnerDialog(
        winnerTeam: winner,
        bluePoints: finalBlue,
        redPoints: finalRed,
      ),
    );

    setState(() => isPKActive = false);
  }

  // একটি অডিও প্লেয়ার ইন্সট্যান্স তৈরি করে নিন
  final AudioPlayer _soundEffectPlayer = AudioPlayer();

  // 🔥 সাউন্ড ইফেক্ট শিট ওপেন এবং প্লে করার নিখুঁত ফাংশন
  void _openSoundEffectMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) {
          return SoundEffectBottomSheet(
            activePlayingSound: _currentPlayingSoundName,
            onSoundSelected: (path, name) async {
              debugPrint("🔊 [VR_SOUND] Playing Sound Effect: $name ($path)");

              setStateModal(() {
                _currentPlayingSoundName = name;
              });
              setState(() {
                _currentPlayingSoundName = name;
              });

              try {
                await _soundEffectPlayer.stop();

                String cleanPath = path.replaceFirst('assets/', '');
                await _soundEffectPlayer.play(AssetSource(cleanPath));

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Playing: $name 🎶"),
                    duration: const Duration(seconds: 1),
                    backgroundColor: Colors.cyan.shade800,
                  ),
                );
              } catch (e) {
                debugPrint("❌ Sound Effect Error: $e");
              }
            },
          );
        },
      ),
    );
  }

  // --- build() এর স্ট্রিম ও লাইভ PK নটিফায়ার (পুনঃব্যবহারের জন্য) ---
  Stream<DocumentSnapshot>? _mainRoomDocStream;
  Stream<QuerySnapshot>? _mainMessagesStream;
  Stream<QuerySnapshot>? _unreadChatsStream;
  Stream<DocumentSnapshot>? _treasureBoxDocStream;
  Stream<DocumentSnapshot>? _claimedUserDocStream;
  String _claimedBoxUserId = '';

  Stream<DatabaseEvent>? _seatsRtdbStream;
  Stream<QuerySnapshot>? _soulmateUsersStream;
  String _lastSeatUidsKey = '';

  final ValueNotifier<
      ({
        bool show,
        String rivalId,
        String rivalTitle,
        int myScore,
        int rivalScore,
      })> _livePkBannerNotifier = ValueNotifier((
    show: false,
    rivalId: '',
    rivalTitle: 'Rival Room',
    myScore: 0,
    rivalScore: 0,
  ));

  StreamSubscription<DocumentSnapshot>? _pkBattleDocSub;
  String _watchedPkBattleId = '';

  Map<String, dynamic> _asStringKeyMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }

  void _ensureMainUiStreams() {
    if (widget.roomId.isEmpty) return;

    _mainRoomDocStream ??= FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .snapshots();

    _mainMessagesStream ??= FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(25)
        .snapshots();

    final String? authUid = FirebaseAuth.instance.currentUser?.uid;
    if (authUid != null && authUid.isNotEmpty) {
      _unreadChatsStream ??= FirebaseFirestore.instance
          .collection('chats')
          .where('receiverId', isEqualTo: authUid)
          .where('isSeen', isEqualTo: false)
          .snapshots();
    }

    _treasureBoxDocStream ??= FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .collection('room_box')
        .doc('current_box')
        .snapshots();

    _seatsRtdbStream ??=
        FirebaseDatabase.instance.ref('rooms/${widget.roomId}/seats').onValue;
  }

  void _ensureClaimedUserStream(String activeUserId) {
    if (activeUserId.isEmpty || widget.roomId.isEmpty) return;
    if (_claimedBoxUserId != activeUserId || _claimedUserDocStream == null) {
      _claimedBoxUserId = activeUserId;
      _claimedUserDocStream = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('room_box')
          .doc('current_box')
          .collection('claimed_users')
          .doc(activeUserId)
          .snapshots();
      debugPrint(
          '🎁 [VR_BOX_STREAM] Attached claimed_users stream for=$activeUserId');
    }
  }

  void _syncLivePkBannerWatcher(Map<String, dynamic> rData) {
    final dynamic rawActivePk = rData['activePk'];
    if (rawActivePk is! Map) {
      if (_watchedPkBattleId.isNotEmpty) {
        _pkBattleDocSub?.cancel();
        _pkBattleDocSub = null;
        _watchedPkBattleId = '';
      }
      if (_livePkBannerNotifier.value.show) {
        _livePkBannerNotifier.value = (
          show: false,
          rivalId: '',
          rivalTitle: 'Rival Room',
          myScore: 0,
          rivalScore: 0,
        );
      }
      return;
    }

    final Map<String, dynamic> pkMap = _asStringKeyMap(rawActivePk);
    final String rivalId = (pkMap['rivalRoomId'] ?? '').toString().trim();
    final String rivalTitle =
        (pkMap['rivalRoomName'] ?? 'Rival Room').toString();

    if (rivalId.isEmpty) {
      _livePkBannerNotifier.value = (
        show: false,
        rivalId: '',
        rivalTitle: 'Rival Room',
        myScore: 0,
        rivalScore: 0,
      );
      return;
    }

    final String battleId =
        PkFirestoreSyncService.buildBattleId(widget.roomId, rivalId);

    if (_watchedPkBattleId == battleId && _pkBattleDocSub != null) {
      if (_livePkBannerNotifier.value.rivalTitle != rivalTitle) {
        final cur = _livePkBannerNotifier.value;
        _livePkBannerNotifier.value = (
          show: cur.show,
          rivalId: rivalId,
          rivalTitle: rivalTitle,
          myScore: cur.myScore,
          rivalScore: cur.rivalScore,
        );
      }
      return;
    }

    _pkBattleDocSub?.cancel();
    _watchedPkBattleId = battleId;
    debugPrint('⚔️ [VR_PK_BANNER] Subscribing once to pk_battles/$battleId');

    _pkBattleDocSub = FirebaseFirestore.instance
        .collection('pk_battles')
        .doc(battleId)
        .snapshots()
        .listen((battleSnap) {
      if (!mounted) return;
      if (!battleSnap.exists || battleSnap.data() == null) {
        _livePkBannerNotifier.value = (
          show: false,
          rivalId: rivalId,
          rivalTitle: rivalTitle,
          myScore: 0,
          rivalScore: 0,
        );
        return;
      }

      final Map<String, dynamic> bData = _asStringKeyMap(battleSnap.data());
      if (bData['status'] == 'ended') {
        _livePkBannerNotifier.value = (
          show: false,
          rivalId: rivalId,
          rivalTitle: rivalTitle,
          myScore: 0,
          rivalScore: 0,
        );
        return;
      }

      final int aScore = (bData['roomAScore'] ?? 0) is int
          ? bData['roomAScore'] as int
          : int.tryParse('${bData['roomAScore']}') ?? 0;
      final int bScore = (bData['roomBScore'] ?? 0) is int
          ? bData['roomBScore'] as int
          : int.tryParse('${bData['roomBScore']}') ?? 0;

      final String docRoomA = (bData['roomAId'] ?? '').toString();
      final int myLeftScore =
          docRoomA == widget.roomId.trim() ? aScore : bScore;
      final int rivalRightScore =
          docRoomA == widget.roomId.trim() ? bScore : aScore;

      _livePkBannerNotifier.value = (
        show: true,
        rivalId: rivalId,
        rivalTitle: rivalTitle,
        myScore: myLeftScore,
        rivalScore: rivalRightScore,
      );
    });
  }

  void _disposeMainUiWatchers() {
    _pkBattleDocSub?.cancel();
    _pkBattleDocSub = null;
    _watchedPkBattleId = '';
    _livePkBannerNotifier.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureMainUiStreams();
    debugPrint(
        '🖼️ [VR_UI_BUILD] roomId=${widget.roomId} | seat=$currentSeatIndex | pk=$isPKActive');

    return Scaffold(
      backgroundColor: const Color(0xFF0B1222),
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: StreamBuilder<DocumentSnapshot>(
          stream: _mainRoomDocStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData ||
                !snapshot.data!.exists ||
                snapshot.data!.data() == null) {
              debugPrint(
                  '⏳ [VR_UI_WAIT] Waiting for roomDoc | roomId=${widget.roomId}');
              return Container(
                color: const Color(0xFF0B1222),
                child: const Center(
                  child: GlowRingLoader(
                    size: 82,
                    text: 'JOINING',
                  ),
                ),
              );
            }

            final Map<String, dynamic> roomData =
                _asStringKeyMap(snapshot.data!.data());
            final String? wallpaperUrl =
                roomData['currentWallpaper']?.toString();

            _syncLivePkBannerWatcher(roomData);

            final String roomOwnerId =
                (roomData['ownerId'] ?? ownerId).toString();
            final List<dynamic> rawAdmins = roomData['adminList'] is List
                ? roomData['adminList'] as List<dynamic>
                : adminList;
            final bool canControlPk = (roomOwnerId == myuID.toString()) ||
                rawAdmins.map((e) => e.toString()).contains(myuID.toString());

            final bool newIsPKActive = roomData['isPKActive'] ?? false;
            final Map<String, dynamic>? newPKData = roomData['pkData'] is Map
                ? _asStringKeyMap(roomData['pkData'])
                : null;

            if (_lastPKStatus != newIsPKActive ||
                currentPKData?['score1'] != newPKData?['score1'] ||
                currentPKData?['score2'] != newPKData?['score2']) {
              _lastPKStatus = newIsPKActive;
              debugPrint(
                  '⚔️ [VR_PK_SYNC] active=$newIsPKActive | s1=${newPKData?['score1']} | s2=${newPKData?['score2']}');
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                if (!newIsPKActive) {
                  _endPKBattle();
                }
                setState(() {
                  isPKActive = newIsPKActive;
                  currentPKData = newPKData;
                  pkDuration = currentPKData?['duration'] ?? 0;
                  blueTeamPoints = int.tryParse(
                          currentPKData?['score1']?.toString() ?? '0') ??
                      0;
                  redTeamPoints = int.tryParse(
                          currentPKData?['score2']?.toString() ?? '0') ??
                      0;
                });
              });
            }

            // --- গিফট এবং এন্ট্রি ইফেক্ট ---
            final dynamic lastGift = roomData['last_gift'];
            if (lastGift is Map) {
              final Map<String, dynamic> giftMap = _asStringKeyMap(lastGift);
              int giftTime = 0;
              if (giftMap['timestamp'] is int) {
                giftTime = giftMap['timestamp'] as int;
              } else if (giftMap['timestamp'] is Timestamp) {
                giftTime =
                    (giftMap['timestamp'] as Timestamp).millisecondsSinceEpoch;
              }

              final String parsedSender =
                  (giftMap['senderName'] ?? 'Someone').toString();
              final String parsedGiftName =
                  (giftMap['name'] ?? giftMap['giftName'] ?? 'Gift').toString();
              final int parsedCount = (giftMap['count'] is int)
                  ? giftMap['count'] as int
                  : int.tryParse(giftMap['count']?.toString() ?? '1') ?? 1;
              final bool parsedIsLucky = giftMap['isLuckyGift'] == true ||
                  giftMap['tabType']?.toString().toLowerCase() == 'lucky';

              final int totalGiftDurationMs = (parsedIsLucky && parsedCount > 5)
                  ? ((parsedCount * 800) + 3000)
                  : 5000;

              final int now = DateTime.now().millisecondsSinceEpoch;
              final int elapsedMs = giftTime > 0 ? (now - giftTime) : 0;

              final bool isWithinGiftWindow = giftTime > 0 &&
                  elapsedMs >= -5000 &&
                  elapsedMs < totalGiftDurationMs;

              final String giftEventId =
                  '${giftTime}_${parsedSender}_${parsedGiftName}_$parsedCount';

              if (isWithinGiftWindow &&
                  giftEventId != _lastProcessedGiftEventId) {
                _lastProcessedGiftEventId = giftEventId;
                debugPrint(
                    '🎁 [VR_GIFT_ANIM] eventId=$giftEventId | durationMs=$totalGiftDurationMs');

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;

                  final String parsedComboKey =
                      (giftMap['comboKey'] ?? '${parsedSender}_$parsedGiftName')
                          .toString();

                  setState(() {
                    currentGiftImage =
                        (giftMap['image'] ?? giftMap['icon'] ?? '').toString();
                    currentSenderName = parsedSender;
                    currentReceiverName =
                        (giftMap['target'] ?? giftMap['targetAuthId'] ?? '')
                            .toString();
                    currentGiftCount = parsedCount;
                    currentSenderImage =
                        (giftMap['senderImage'] ?? '').toString();
                    currentReceiverImage =
                        (giftMap['receiverImage'] ?? '').toString();
                    currentGiftName = parsedGiftName;
                    isCurrentGiftLucky = parsedIsLucky;
                    currentGiftComboKey = parsedComboKey;
                    giftEventSequence =
                        giftTime > 0 ? giftTime : (giftEventSequence + 1);
                    isGiftAnimating = true;
                  });

                  final int remainingMs = (totalGiftDurationMs - elapsedMs)
                      .clamp(500, totalGiftDurationMs);

                  _giftAnimResetTimer?.cancel();
                  _giftAnimResetTimer =
                      Timer(Duration(milliseconds: remainingMs), () {
                    if (!mounted) return;
                    setState(() => isGiftAnimating = false);

                    FirebaseFirestore.instance
                        .collection('rooms')
                        .doc(widget.roomId)
                        .update({
                      'last_gift': FieldValue.delete(),
                    }).catchError((_) {});
                  });
                });
              }
            }

            // --- এন্ট্রি ইফেক্ট লজিক ---
            if (roomData.containsKey('lastEntry') &&
                roomData['lastEntry'] != null &&
                roomData['lastEntry'] is Map) {
              final Map<String, dynamic> lastEntry =
                  _asStringKeyMap(roomData['lastEntry']);
              final String currentEntryId =
                  lastEntry['entryId']?.toString() ?? "";

              int entryTime = 0;
              if (lastEntry['timestamp'] is int) {
                entryTime = lastEntry['timestamp'] as int;
              } else if (lastEntry['timestamp'] is Timestamp) {
                entryTime = (lastEntry['timestamp'] as Timestamp)
                    .millisecondsSinceEpoch;
              }

              final int now = DateTime.now().millisecondsSinceEpoch;

              if (currentEntryId.isNotEmpty &&
                  currentEntryId != lastProcessedEntryId &&
                  entryTime > 0 &&
                  (now - entryTime < 10000)) {
                final String? effectLink =
                    lastEntry['activeEntryUrl']?.toString();

                if (effectLink != null && effectLink.isNotEmpty) {
                  lastProcessedEntryId = currentEntryId;
                  debugPrint(
                      '🚪 [VR_ENTRY_ANIM] entryId=$currentEntryId | name=${lastEntry['name']}');

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      entryUserName = (lastEntry['name'] ?? "User").toString();
                      entryUserImage = (lastEntry['image'] ?? "").toString();
                      entryUserFrame =
                          (lastEntry['activeFrameUrl'] ?? "").toString();
                      currentEntryEffect = effectLink;
                      showEntryEffect = true;
                    });

                    FirebaseFirestore.instance
                        .collection('rooms')
                        .doc(widget.roomId)
                        .update({
                      'lastEntry': FieldValue.delete(),
                    }).catchError((_) {});
                  });
                }
              } else if (currentEntryId.isNotEmpty &&
                  currentEntryId != lastProcessedEntryId) {
                lastProcessedEntryId = currentEntryId;
                FirebaseFirestore.instance
                    .collection('rooms')
                    .doc(widget.roomId)
                    .update({
                  'lastEntry': FieldValue.delete(),
                }).catchError((_) {});
              }
            }

            final dynamic rawLayout = roomData['seatLayoutCount'];
            int currentLayoutItemCount = 10;
            if (rawLayout is int) {
              currentLayoutItemCount = rawLayout;
            } else if (rawLayout is String) {
              currentLayoutItemCount = int.tryParse(rawLayout) ??
                  (rawLayout == 'video_10' ? 101 : 10);
            } else if (rawLayout != null) {
              currentLayoutItemCount = int.tryParse(rawLayout.toString()) ?? 10;
            }

            double calculatedHeight = 200;
            if (currentLayoutItemCount == 2) {
              calculatedHeight = 150;
            } else if (currentLayoutItemCount == 10) {
              calculatedHeight = 180;
            } else if (currentLayoutItemCount == 101) {
              calculatedHeight = 395;
            } else if (currentLayoutItemCount == 12) {
              calculatedHeight = 285;
            } else if (currentLayoutItemCount == 18) {
              calculatedHeight = 270;
            } else if (currentLayoutItemCount == 20) {
              calculatedHeight = 390;
            }

            return Stack(
              children: [
                // ১. ওয়ালপেপার একদম নিচে স্থির (কিবোর্ড উঠলেও সাইজ বদলাবে না)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Builder(
                        builder: (context) {
                          final mq = MediaQuery.of(context);
                          if (mq.viewInsets.bottom == 0 && mq.size.height > 0) {
                            _fixedWallpaperWidth = mq.size.width;
                            _fixedWallpaperHeight = mq.size.height;
                          }

                          final double w =
                              _fixedWallpaperWidth ?? mq.size.width;
                          final double h =
                              _fixedWallpaperHeight ?? mq.size.height;

                          final Widget imageWidget = (wallpaperUrl != null &&
                                  wallpaperUrl.isNotEmpty)
                              ? (wallpaperUrl.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: wallpaperUrl,
                                      width: w,
                                      height: h,
                                      fit: BoxFit.cover,
                                      color: Colors.black.withOpacity(0.2),
                                      colorBlendMode: BlendMode.darken,
                                      placeholder: (context, url) => Container(
                                        width: w,
                                        height: h,
                                        color: const Color(0xFF0B1222),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
                                        width: w,
                                        height: h,
                                        color: const Color(0xFF0B1222),
                                      ),
                                    )
                                  : Image.asset(
                                      wallpaperUrl,
                                      width: w,
                                      height: h,
                                      fit: BoxFit.cover,
                                      color: Colors.black.withOpacity(0.2),
                                      colorBlendMode: BlendMode.darken,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                        width: w,
                                        height: h,
                                        color: const Color(0xFF0B1222),
                                      ),
                                    ))
                              : Container(
                                  width: w,
                                  height: h,
                                  color: const Color(0xFF0B1222),
                                );

                          return MediaQuery(
                            data: mq.copyWith(viewInsets: EdgeInsets.zero),
                            child: OverflowBox(
                              alignment: Alignment.topLeft,
                              minWidth: w,
                              maxWidth: w,
                              minHeight: h,
                              maxHeight: h,
                              child: SizedBox(
                                width: w,
                                height: h,
                                child: imageWidget,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                // ২. মেইন UI
                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 5),
                      _buildTopNavBar(),

                      Transform.translate(
                        offset: const Offset(0, -10),
                        child: ViewerRankingWidget(
                          roomId: widget.roomId,
                          roomData: roomData,
                          viewerListWidget: RepaintBoundary(
                            child: Container(
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: LiveViewersList(
                                        key: PageStorageKey(
                                            'live_viewers_${widget.roomId}'),
                                        roomId: widget.roomId,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // ১. সিটের লেআউট এরিয়া
                      Expanded(
                        flex: 2,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            RepaintBoundary(child: _buildSeatGridArea()),
                            StreamBuilder<DatabaseEvent>(
                              stream: _seatsRtdbStream,
                              builder: (context, seatSnap) {
                                List<dynamic> seatsList = [];
                                if (seatSnap.hasData &&
                                    seatSnap.data!.snapshot.value != null) {
                                  final val = seatSnap.data!.snapshot.value;
                                  seatsList = (val is Map)
                                      ? List.generate(
                                          20,
                                          (i) => val[i.toString()] ?? val[i],
                                        )
                                      : (val is List ? val : []);
                                }

                                final List<String> seatUids = seatsList
                                    .where((s) =>
                                        s is Map &&
                                        (s['isOccupied'] == true ||
                                            (s['uID'] != null &&
                                                s['uID']
                                                    .toString()
                                                    .isNotEmpty)))
                                    .map((s) =>
                                        (s as Map)['uID']?.toString() ?? '')
                                    .where((id) => id.isNotEmpty)
                                    .toSet()
                                    .toList()
                                  ..sort();

                                if (seatUids.length < 2) {
                                  _lastSeatUidsKey = '';
                                  _soulmateUsersStream = null;
                                  return const SizedBox.shrink();
                                }

                                final String uidsKey = seatUids.join(',');
                                if (_lastSeatUidsKey != uidsKey ||
                                    _soulmateUsersStream == null) {
                                  _lastSeatUidsKey = uidsKey;

                                  final List<Stream<QuerySnapshot>>
                                      chunkStreams = [];
                                  for (int i = 0;
                                      i < seatUids.length;
                                      i += 10) {
                                    final chunk = seatUids.sublist(
                                      i,
                                      (i + 10 > seatUids.length)
                                          ? seatUids.length
                                          : i + 10,
                                    );
                                    chunkStreams.add(
                                      FirebaseFirestore.instance
                                          .collection('users')
                                          .where('uID', whereIn: chunk)
                                          .snapshots(),
                                    );
                                  }

                                  _soulmateUsersStream =
                                      Stream<QuerySnapshot>.multi((controller) {
                                    final List<QuerySnapshot?> latestSnaps =
                                        List.filled(chunkStreams.length, null);
                                    final List<StreamSubscription> subs = [];

                                    void emitMerged() {
                                      if (latestSnaps
                                          .any((snap) => snap == null)) return;
                                      final List<QueryDocumentSnapshot>
                                          mergedDocs = [];
                                      for (final snap in latestSnaps) {
                                        mergedDocs.addAll(snap!.docs);
                                      }
                                      if (!controller.isClosed) {
                                        controller.add(
                                            _MergedQuerySnapshot(mergedDocs));
                                      }
                                    }

                                    for (int idx = 0;
                                        idx < chunkStreams.length;
                                        idx++) {
                                      subs.add(chunkStreams[idx].listen(
                                        (snap) {
                                          latestSnaps[idx] = snap;
                                          emitMerged();
                                        },
                                        onError: controller.addError,
                                      ));
                                    }

                                    controller.onCancel = () async {
                                      for (final sub in subs) {
                                        await sub.cancel();
                                      }
                                    };
                                  });
                                }

                                return StreamBuilder<QuerySnapshot>(
                                  stream: _soulmateUsersStream,
                                  builder: (context, userSnapshot) {
                                    if (!userSnapshot.hasData) {
                                      return const SizedBox.shrink();
                                    }

                                    final Map<String, List<dynamic>>
                                        allUsersSoulmates = {};
                                    for (final doc in userSnapshot.data!.docs) {
                                      final Map<String, dynamic> d =
                                          _asStringKeyMap(doc.data());
                                      final String uIdStr =
                                          (d['uID'] ?? "").toString();
                                      if (uIdStr.isNotEmpty) {
                                        allUsersSoulmates[uIdStr] =
                                            d['soulmates'] is List
                                                ? List<dynamic>.from(
                                                    d['soulmates'] as List)
                                                : <dynamic>[];
                                      }
                                    }

                                    return RepaintBoundary(
                                      child: SoulmateAnimationService
                                          .buildSoulmateHeartOverlay(
                                        seats: seatsList,
                                        allUsersSoulmates: allUsersSoulmates,
                                        layoutItemCount: currentLayoutItemCount,
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // ২. মেসেজ এরিয়া (পুরনো কোডের মতো flex: 1)
                      Expanded(
                        flex: 1,
                        child: Container(
                          margin: const EdgeInsets.only(left: 10, right: 90),
                          child: StreamBuilder<QuerySnapshot>(
                            stream: _mainMessagesStream,
                            builder: (context, msgSnapshot) {
                              if (!msgSnapshot.hasData) return const SizedBox();
                              final docs = msgSnapshot.data!.docs;

                              return ListView.builder(
                                reverse: true,
                                padding: EdgeInsets.zero,
                                itemCount: docs.length,
                                itemBuilder: (context, index) {
                                  final Map<String, dynamic> mData =
                                      _asStringKeyMap(docs[index].data());

                                  final String uId =
                                      (mData['senderId'] ?? mData['uId'] ?? '')
                                          .toString();
                                  final String uName = (mData['name'] ??
                                          mData['userName'] ??
                                          "User")
                                      .toString();
                                  final String uImage = (mData['senderImage'] ??
                                          mData['profilePic'] ??
                                          mData['userImage'] ??
                                          "")
                                      .toString();
                                  final String messageText =
                                      (mData['message'] ?? mData['text'] ?? "")
                                          .toString();
                                  final String type =
                                      (mData['type'] ?? 'text').toString();

                                  return Align(
                                    alignment: Alignment.bottomLeft,
                                    child: type == 'text'
                                        ? _buildMessageRow(
                                            context: context,
                                            msg: {
                                              'senderId': uId,
                                              'name': uName,
                                              'profilePic': uImage,
                                              'text': messageText,
                                              'vip_xp': mData['vip_xp'] ?? 0,
                                              'vip_expiry':
                                                  mData['vip_expiry'] ?? 0,
                                              'hasPremiumCard':
                                                  mData['hasPremiumCard'] ??
                                                      false,
                                              'isAgent':
                                                  mData['isAgent'] ?? false,
                                              'agencyId': mData['agencyId'],
                                              'totalActiveXp':
                                                  mData['totalActiveXp'] ?? 0,
                                              'totalGiftXp':
                                                  mData['totalGiftXp'] ?? 0,
                                              'isVerified':
                                                  mData['isVerified'] ?? false,
                                              'isOfficial':
                                                  mData['isOfficial'] ?? false,
                                            },
                                          )
                                        : _buildActivityRow(mData),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                      _buildBottomActionArea(),
                    ],
                  ),
                ),
                // ৩. ইনবক্স বাটন ও চ্যাট আনরিড কাউন্ট স্ট্রিম
                Positioned(
                  bottom: 155,
                  right: 15,
                  child: GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        isScrollControlled: true,
                        builder: (context) => ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(25)),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.7,
                            child: const InboxPage(),
                          ),
                        ),
                      );
                    },
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _unreadChatsStream,
                      builder: (context, chatSnap) {
                        final int unreadCount =
                            (chatSnap.hasData) ? chatSnap.data!.docs.length : 0;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF6A11CB),
                                    Color(0xFF2575FC)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                    color: Colors.cyanAccent, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.cyanAccent.withOpacity(0.4),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  )
                                ],
                              ),
                              child: const Center(
                                child: Icon(Icons.chat_bubble_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle),
                                  constraints: const BoxConstraints(
                                      minWidth: 16, minHeight: 16),
                                  child: Text('$unreadCount',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // PK Battle বাটন
                PkBattlePositionedButton(
                  controller: _pkController,
                  currentRoomId: widget.roomId,
                  leftRoomName: roomName,
                  leftRoomAvatar: roomProfileImage,
                  leftScore: 0,
                  rightScore: 0,
                  canControlPk: canControlPk,
                  onSendInviteRequest:
                      (fromRoomId, targetRoomId, targetRoomName) async {
                    await PkFirestoreInviteService.sendInvite(
                      fromRoomId: fromRoomId,
                      fromRoomName: roomName,
                      fromRoomAvatar: roomProfileImage,
                      targetRoomId: targetRoomId,
                    );

                    _pkSentInviteSub?.cancel();
                    _pkSentInviteSub =
                        PkFirestoreInviteService.listenForInviteAccepted(
                      targetRoomId: targetRoomId,
                      rivalRoomName: targetRoomName.isNotEmpty
                          ? targetRoomName
                          : 'Room $targetRoomId',
                      durationSeconds: 180,
                      controller: _pkController,
                      onAccepted: () {
                        _pkSentInviteSub?.cancel();
                        _pkSentInviteSub = null;
                      },
                    );
                  },
                  onAcceptInviteRequest: (invite) async {
                    await PkFirestoreInviteService.updateInviteStatus(
                      roomId: widget.roomId,
                      status: 'accepted',
                    );
                  },
                  onRejectInviteRequest: (invite) async {
                    await PkFirestoreInviteService.updateInviteStatus(
                      roomId: widget.roomId,
                      status: 'rejected',
                    );
                  },
                  onBattleStarted: (mode, rivalRoomId, rivalRoomName) {
                    final String cleanRivalId = rivalRoomId.trim();
                    _activePkRivalRoomId = cleanRivalId;
                    _pkController.updateScores(leftScore: 0, rightScore: 0);

                    debugPrint(
                      '⚔️ [VR_PK_START] mode=$mode, myRoom=${widget.roomId}, rival=$_activePkRivalRoomId, rivalName=$rivalRoomName',
                    );

                    if (cleanRivalId.isEmpty) return;

                    _pkScoreSub?.cancel();

                    unawaited(() async {
                      await PkFirestoreSyncService.initBattleDoc(
                        myRoomId: widget.roomId,
                        rivalRoomId: cleanRivalId,
                        durationSeconds: 180,
                      );

                      await PkFirestoreSyncService.setRoomPkState(
                        roomId: widget.roomId,
                        isActive: true,
                        rivalRoomId: cleanRivalId,
                        rivalRoomName: rivalRoomName,
                        durationSeconds: 180,
                      );

                      await PkFirestoreSyncService.setRoomPkState(
                        roomId: cleanRivalId,
                        isActive: true,
                        rivalRoomId: widget.roomId,
                        rivalRoomName: roomName.isNotEmpty
                            ? roomName
                            : 'Room ${widget.roomId}',
                        durationSeconds: 180,
                      );

                      if (!mounted || _activePkRivalRoomId != cleanRivalId) {
                        return;
                      }

                      _pkScoreSub = PkFirestoreSyncService.listenLiveScores(
                        myRoomId: widget.roomId,
                        rivalRoomId: cleanRivalId,
                        onScoresChanged: (leftScore, rightScore) {
                          if (!mounted) return;
                          debugPrint(
                            '⚔️ [VR_PK_SCORES] myRoom=${widget.roomId}, rival=$cleanRivalId, left=$leftScore, right=$rightScore',
                          );
                          _pkController.updateScores(
                            leftScore: leftScore,
                            rightScore: rightScore,
                          );
                        },
                      );
                    }());
                  },
                  onBattleEnded: (outcome, leftScore, rightScore) {
                    final String endedRivalId = _activePkRivalRoomId;
                    debugPrint(
                      '⚔️ [VR_PK_END] outcome=$outcome, left=$leftScore, right=$rightScore, rival=$endedRivalId',
                    );

                    _pkScoreSub?.cancel();
                    _pkScoreSub = null;
                    _activePkRivalRoomId = '';

                    unawaited(
                      PkFirestoreSyncService.setRoomPkState(
                        roomId: widget.roomId,
                        isActive: false,
                      ),
                    );

                    if (endedRivalId.isNotEmpty) {
                      unawaited(
                        PkFirestoreSyncService.setRoomPkState(
                          roomId: endedRivalId,
                          isActive: false,
                        ),
                      );
                      unawaited(
                        PkFirestoreSyncService.finishAndResetBattle(
                          myRoomId: widget.roomId,
                          rivalRoomId: endedRivalId,
                        ),
                      );
                    }
                  },
                ),

                // লাইভ PK স্কোর ব্যানার
                ValueListenableBuilder<
                    ({
                      bool show,
                      String rivalId,
                      String rivalTitle,
                      int myScore,
                      int rivalScore,
                    })>(
                  valueListenable: _livePkBannerNotifier,
                  builder: (context, pkState, _) {
                    if (!pkState.show) return const SizedBox.shrink();

                    return Positioned(
                      top: MediaQuery.paddingOf(context).top + 92,
                      left: 14,
                      right: 14,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.cyanAccent.withOpacity(0.7),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${roomName.isNotEmpty ? roomName : 'Room'}: ${pkState.myScore}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.cyanAccent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  'LIVE PK',
                                  style: TextStyle(
                                    color: Colors.amberAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${pkState.rivalTitle}: ${pkState.rivalScore}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: Colors.pinkAccent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // লবি মেনু ও মিউজিক প্লেয়ার ট্রিগার
                Positioned(
                  bottom: 45,
                  right: 15,
                  child: GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        isScrollControlled: true,
                        builder: (sheetContext) => RoomLobbyMenuSheet(
                          onMusicTap: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              isScrollControlled: true,
                              builder: (modalContext) => MusicPlayerWidget(
                                onMusicSelect: (path) async {
                                  if (!mounted) return;

                                  isUserExplicitlyStopped = false;
                                  _isSwitchingMusic = true;

                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  savedMusicPaths =
                                      prefs.getStringList('my_music_paths') ??
                                          [];
                                  savedMusicNames =
                                      prefs.getStringList('my_music_names') ??
                                          [];
                                  final int matchedIndex =
                                      savedMusicPaths.indexOf(path);

                                  setState(() {
                                    isFloatingPlayerVisible = true;
                                    currentMusicUrl = path;
                                    if (matchedIndex != -1) {
                                      currentMusicIndex = matchedIndex;
                                    }
                                    isRoomMusicPlaying = true;
                                  });

                                  try {
                                    await _agoraManager.engine
                                        .stopAudioMixing();
                                    await _agoraManager.engine.startAudioMixing(
                                      filePath: path,
                                      loopback: false,
                                      cycle: 1,
                                    );
                                    await _agoraManager.engine
                                        .adjustAudioMixingVolume(100);
                                  } catch (e) {
                                    debugPrint("Audio Mixing Error: $e");
                                  } finally {
                                    _isSwitchingMusic = false;
                                  }
                                },
                                onVolumeChange: (volume) => _agoraManager.engine
                                    .adjustAudioMixingVolume(volume.toInt()),
                              ),
                            );
                          },
                          onGiftToolsTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => Container(
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A1A2E),
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20)),
                                ),
                                child: FloatingRoomTools(
                                  onGiftCountStart: (minutes, theme) {
                                    _startGiftCounting(minutes, theme);
                                  },
                                  seats: seats,
                                  isPKActive: isPKActive,
                                  onStartPK: _startPKBattle,
                                  ownerId: ownerId,
                                  myuID: myuID,
                                  adminList: adminList,
                                ),
                              ),
                            );
                          },
                          onSoundEffectTap: () {
                            _openSoundEffectMenu();
                          },
                          onLucky77Tap: () {
                            if (mounted) {
                              setState(() {
                                isLucky77Open = true;
                              });
                            }
                          },
                          onCrazyFruitTap: () {
                            if (mounted) {
                              setState(() {
                                isCrazyFruitOpen = true;
                              });
                            }
                          },
                          onTeenPattiTap: () {
                            if (mounted) {
                              setState(() {
                                isTeenPattiOpen = true;
                              });
                            }
                          },
                          onDonggiBabaTap: () {
                            if (!mounted) return;
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              isScrollControlled: true,
                              builder: (context) =>
                                  DonggiBabaGameWidget(roomId: widget.roomId),
                            );
                          },
                        ),
                      );
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A103C),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.cyanAccent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withOpacity(0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          )
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.dashboard_rounded,
                            color: Colors.cyanAccent, size: 22),
                      ),
                    ),
                  ),
                ),

                // মেইন রুমে ফ্লটিং বক্স
                RoomFloatingBox(
                  roomId: widget.roomId,
                  currentUserId: uID.isNotEmpty
                      ? uID
                      : (FirebaseAuth.instance.currentUser?.uid ?? ""),
                ),

                // ৪. মুভেবল টপ গিফটার ব্যানার কার্ড
                if (roomData['showBanner'] ?? true)
                  MovingBannerWidget(
                    roomId: widget.roomId,
                    roomData: roomData,
                  ),

                // ৫. মিউজিক প্লেয়ার
                if (isFloatingPlayerVisible)
                  FloatingMusicPlayer(
                    initialPosition: playerPosition,
                    isRoomMusicPlaying: isRoomMusicPlaying,
                    trackName: savedMusicNames.isNotEmpty
                        ? savedMusicNames[currentMusicIndex]
                        : "Room Music",
                    onDragEnd: (newOffset) {
                      playerPosition = newOffset;
                    },
                    onPlayPauseToggle: () async {
                      if (isRoomMusicPlaying) {
                        await _agoraManager.engine.pauseAudioMixing();
                      } else {
                        await _agoraManager.engine.resumeAudioMixing();
                      }
                      if (mounted) {
                        setState(() {
                          isRoomMusicPlaying = !isRoomMusicPlaying;
                        });
                      }
                    },
                    onNext: playNextMusic,
                    onPrevious: playPreviousMusic,
                    onClose: () async {
                      isUserExplicitlyStopped = true;

                      if (mounted) {
                        setState(() {
                          isFloatingPlayerVisible = false;
                          isRoomMusicPlaying = false;
                        });
                      }

                      try {
                        await _agoraManager.engine.stopAudioMixing();
                      } catch (e) {
                        debugPrint("Error stopping audio on close: $e");
                      }
                    },
                  ),

                // পার্সোনাল PK ভিউ
                if (isPKActive && currentPKData != null)
                  Positioned(
                    left: pkBannerOffset.dx,
                    top: pkBannerOffset.dy,
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          pkBannerOffset = Offset(
                            pkBannerOffset.dx + details.delta.dx,
                            pkBannerOffset.dy + details.delta.dy,
                          );
                        });
                      },
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width * 0.9,
                        child: PersonalPKView(
                          key: const ValueKey('active_pk_view'),
                          user1: currentPKData!['u1'],
                          user2: currentPKData!['u2'],
                          duration: pkDuration,
                          score1: int.tryParse(
                                  currentPKData!['score1']?.toString() ??
                                      "0") ??
                              0,
                          score2: int.tryParse(
                                  currentPKData!['score2']?.toString() ??
                                      "0") ??
                              0,
                          onTimerEnd: () async {
                            if (isPKEnding) return;

                            setState(() {
                              isPKEnding = true;
                            });

                            final int finalScore1 = int.tryParse(
                                    currentPKData!['score1']?.toString() ??
                                        "0") ??
                                0;
                            final int finalScore2 = int.tryParse(
                                    currentPKData!['score2']?.toString() ??
                                        "0") ??
                                0;

                            try {
                              await FirebaseFirestore.instance
                                  .collection('rooms')
                                  .doc(widget.roomId)
                                  .update({
                                'isPKActive': false,
                                'pkData': FieldValue.delete(),
                              });
                            } catch (_) {}

                            final String winner =
                                finalScore1 >= finalScore2 ? "BLUE" : "RED";

                            if (mounted) {
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (context) => PKWinnerDialog(
                                  winnerTeam: winner,
                                  bluePoints: finalScore1,
                                  redPoints: finalScore2,
                                ),
                              ).then((_) {
                                isPKEnding = false;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ),

                // গিফট ক্যালকুলেটর ব্যানার
                if (isGiftCounting)
                  Positioned(
                    left: bannerPosition.dx,
                    top: bannerPosition.dy,
                    child: Draggable(
                      feedback: Opacity(
                        opacity: 0.8,
                        child: GiftCalculatorBanner(
                          minutes: (remainingSeconds / 60).toInt(),
                          theme: activityTheme,
                          seats: seats,
                          roomId: widget.roomId,
                          onClose: () {},
                        ),
                      ),
                      childWhenDragging: Container(),
                      onDragEnd: (details) {
                        setState(() {
                          bannerPosition = details.offset;
                        });
                      },
                      child: GiftCalculatorBanner(
                        minutes: (remainingSeconds / 60).toInt(),
                        theme: activityTheme,
                        seats: seats,
                        roomId: widget.roomId,
                        onClose: () {
                          setState(() {
                            isGiftCounting = false;
                            giftTimer?.cancel();
                          });
                        },
                      ),
                    ),
                  ),

                _buildStreamEmojiAnimations(),

                // ১. ইমেজ গিফট ওভারলে
                if ((activeGlobalVideoUrl == null ||
                        activeGlobalVideoUrl!.isEmpty) &&
                    currentGiftImage.isNotEmpty &&
                    (isGiftAnimating ||
                        (isCurrentGiftLucky && currentGiftCount > 5)))
                  IgnorePointer(
                    child: GiftOverlayHandler(
                      isGiftAnimating: isGiftAnimating,
                      currentGiftImage: currentGiftImage,
                      isFullScreenBinding: isGiftAnimating,
                      senderImage: currentSenderImage,
                      receiverImage: currentReceiverImage,
                      senderName: currentSenderName,
                      receiverName: targetType,
                      giftCount: currentGiftCount,
                      isLuckyGift: isCurrentGiftLucky,
                      comboKey: currentGiftComboKey,
                      giftName: currentGiftName,
                      eventSequence: giftEventSequence,
                    ),
                  ),

                // ২. ভিডিও গিফট ওভারলে
                if (activeGlobalVideoUrl != null &&
                    activeGlobalVideoUrl!.isNotEmpty)
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: VideoGiftOverlay(
                        url: activeGlobalVideoUrl!,
                        onFinished: () async {
                          await FirebaseDatabase.instance
                              .ref('rooms/${widget.roomId}/latestVideoGift')
                              .remove();

                          await FirebaseFirestore.instance
                              .collection('rooms')
                              .doc(widget.roomId)
                              .update({'latestVideoGift': FieldValue.delete()});

                          if (mounted) {
                            setState(() {
                              activeGlobalVideoUrl = null;
                              isGiftAnimating = false;
                              currentGiftImage = "";
                              currentSenderImage = "";
                              currentReceiverImage = "";
                            });
                          }
                        },
                      ),
                    ),
                  ),

                // ৩. ট্রেজার বক্স ব্লাস্ট অ্যানিমেশন ওভারলে
                StreamBuilder<DocumentSnapshot>(
                  stream: _treasureBoxDocStream,
                  builder: (context, boxSnapshot) {
                    if (!boxSnapshot.hasData ||
                        !boxSnapshot.data!.exists ||
                        boxSnapshot.data!.data() == null) {
                      return const SizedBox.shrink();
                    }

                    final Map<String, dynamic> data =
                        _asStringKeyMap(boxSnapshot.data!.data());
                    final bool isBlasted = data['isBlasted'] ?? false;
                    if (!isBlasted) return const SizedBox.shrink();

                    final Timestamp? blastedAt =
                        data['blastedAt'] as Timestamp?;
                    if (blastedAt != null) {
                      final Duration difference =
                          DateTime.now().difference(blastedAt.toDate());
                      if (difference.inMinutes >= 3) {
                        return const SizedBox.shrink();
                      }
                    }

                    final String activeUserId = uID.isNotEmpty
                        ? uID
                        : (myuID.isNotEmpty
                            ? myuID
                            : (FirebaseAuth.instance.currentUser?.uid ?? ''));

                    if (activeUserId.isEmpty) return const SizedBox.shrink();
                    _ensureClaimedUserStream(activeUserId);

                    return StreamBuilder<DocumentSnapshot>(
                      stream: _claimedUserDocStream,
                      builder: (context, claimSnapshot) {
                        if (claimSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const SizedBox.shrink();
                        }

                        final bool hasClaimed =
                            claimSnapshot.hasData && claimSnapshot.data!.exists;
                        if (hasClaimed) {
                          return const SizedBox.shrink();
                        }

                        return Positioned.fill(
                          child: Material(
                            color: Colors.black.withOpacity(0.6),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 250,
                                    height: 250,
                                    child: Lottie.network(
                                      'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/officialall/box_blast.json',
                                      fit: BoxFit.contain,
                                      repeat: false,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return const Center(
                                          child: Icon(Icons.flash_on,
                                              color: Colors.amber, size: 80),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    "🎉 Treasure Box Blasted! 🎉",
                                    style: TextStyle(
                                      color: Colors.amber,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    "100,000 Diamonds Reached! Claim within 3 mins.",
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 14),
                                  ),
                                  const SizedBox(height: 25),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 30, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    onPressed: () async {
                                      debugPrint(
                                          '🎁 [VR_BOX_CLAIM] Claiming reward for user=$activeUserId');
                                      await FirebaseFirestore.instance
                                          .collection('rooms')
                                          .doc(widget.roomId)
                                          .collection('room_box')
                                          .doc('current_box')
                                          .collection('claimed_users')
                                          .doc(activeUserId)
                                          .set({
                                        'claimedAt':
                                            FieldValue.serverTimestamp(),
                                        'userId': activeUserId,
                                      });
                                    },
                                    child: const Text(
                                      "Collect Rewards",
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                // এন্ট্রি ইফেক্ট ওভারলে
                if (showEntryEffect && currentEntryEffect != null)
                  EntryEffectHandler(
                    userName: entryUserName ?? "User",
                    userImage: entryUserImage,
                    activeFrameUrl: entryUserFrame,
                    effectUrl: currentEntryEffect!,
                    onFinished: () {
                      if (mounted) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => showEntryEffect = false);
                        });
                      }
                    },
                  ),
                if (_showTopSupporterAd)
                  Positioned.fill(
                    child: PaglaChatTopSupporterOverlay(
                      roomId: widget.roomId,
                      displayDuration: const Duration(seconds: 4),
                      onDismiss: () {
                        if (!mounted) return;
                        setState(() {
                          _showTopSupporterAd = false;
                        });
                      },
                    ),
                  ),
                // গেম ওভারলেসমূহ
                if (isLucky77Open)
                  Positioned.fill(
                    child: Lucky77GameWidget(
                      roomId: widget.roomId,
                      onClose: () {
                        if (mounted) {
                          setState(() {
                            isLucky77Open = false;
                          });
                        }
                      },
                    ),
                  ),
                if (isCrazyFruitOpen)
                  Positioned.fill(
                    child: CrazyFruitGameV2(
                      userBalance: myDiamonds,
                      onUpdateBalance: (newBal) {
                        if (mounted) {
                          setState(() {
                            myDiamonds = newBal;
                          });
                        }
                      },
                      onClose: () {
                        if (mounted) {
                          setState(() {
                            isCrazyFruitOpen = false;
                          });
                        }
                      },
                    ),
                  ),
                if (isTeenPattiOpen)
                  Positioned.fill(
                    child: TeenPattiHalfGame(
                      roomId: widget.roomId,
                      currentUserId: myuID,
                      onClose: () {
                        if (mounted) {
                          setState(() {
                            isTeenPattiOpen = false;
                          });
                        }
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfileActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap, // ক্লিক এখন কাজ করবে
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 5),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildAdminAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildActivityRow(Map<String, dynamic> data) {
    String type = data['type'] ?? 'entry';
    bool isGift = type == 'gift';
    bool isImage = type == 'image'; // ✅ নতুন ইমেজ মেসেজ চেক করার জন্য

    String formatPrice(num price) {
      if (price >= 1000000) {
        return '${(price / 1000000).toStringAsFixed(price % 1000000 == 0 ? 0 : 1)}M';
      } else if (price >= 1000) {
        return '${(price / 1000).toStringAsFixed(price % 1000 == 0 ? 0 : 1)}k';
      }
      return price.toString();
    }

    // 🛠️ নতুন ও পুরাতন সব সম্ভাব্য কী (Key) চেক করে সঠিক সেন্ডার আইডি, নাম ও ছবি বের করা হলো
    String uId = data['senderId'] ??
        data['uID'] ??
        data['authUID'] ??
        data['uid'] ??
        data['userId'] ??
        '';
    String uName =
        data['name'] ?? data['userName'] ?? data['senderName'] ?? "User";
    String sImg =
        data['senderImage'] ?? data['profilePic'] ?? data['userImage'] ?? "";

    // 🛠️ গিফটের রিসিভারের ক্ষেত্রে সঠিক আইডি ও নাম
    String targetId =
        data['targetId'] ?? data['receiverId'] ?? data['targetUID'] ?? '';
    String targetName = data['targetName'] ?? data['receiverName'] ?? "";
    String rImg = data['receiverImage'] ?? data['targetImage'] ?? "";

    // গিফটের লিংক (ইমেজ বা লটি)
    String giftImgUrl = data['giftImage'] ?? '';
    bool isLottie = giftImgUrl.toLowerCase().endsWith('.json');

    // ✅ নতুন ইমেজ মেসেজ ও টেক্সটের জন্য ভ্যারিয়েবল
    String chatImgUrl = data['imageUrl'] ?? '';
    String messageText = data['text'] ?? '';

// 💎 গিফটের ডায়মন্ড এক্সট্রাক্ট করা (সব সম্ভাব্য ফিল্ড চেক করা হলো)
    var giftPriceVal = data['giftPrice'] ??
        data['diamond'] ??
        data['price'] ??
        data['amount'] ??
        data['giftDiamond'] ??
        0;
    int giftPrice = giftPriceVal is int
        ? giftPriceVal
        : int.tryParse(giftPriceVal.toString()) ?? 0;

    // 🛠️ লেভেল এবং ভিআইপি ডাটা এক্সট্রাক্ট করা (সব সম্ভাব্য ফিল্ড চেক করা হলো)
    int activeXp =
        data['totalActiveXp'] ?? data['activeXp'] ?? data['active_xp'] ?? 0;
    int giftXp = data['totalGiftXp'] ??
        data['giftXp'] ??
        data['gift_xp'] ??
        data['wealthXp'] ??
        0;

    // ডাটাবেজের vip_xp ফিল্ড থেকে এক্সট্রাক্ট করা
    int userXp = data['vip_xp'] ?? data['vipXp'] ?? data['vip_XP'] ?? 0;
    int userExpiry =
        data['vip_expiry'] ?? data['vipExpiry'] ?? data['vip_expire'] ?? 0;

    // আপনার দেওয়া ভিআইপি লেভেল ক্যালকুলেশন লজিক
    int getCalculatedVipLevel() {
      int currentTime = DateTime.now().millisecondsSinceEpoch;
      if (userExpiry != 0 && currentTime > userExpiry) {
        return 0;
      }
      if (userXp >= 65000) return 8;
      if (userXp >= 60000) return 7;
      if (userXp >= 38000) return 6;
      if (userXp >= 28000) return 5;
      if (userXp >= 18000) return 4;
      if (userXp >= 14000) return 3;
      if (userXp >= 8000) return 2;
      if (userXp >= 3500) return 1;
      return 0;
    }

    // বিভিন্ন সম্ভাব্য ফিল্ড থেকে VIP লেভেল বের করার চেষ্টা
    int vipLevel = data['vipLevel'] ??
        data['vip'] ??
        data['vip_level'] ??
        data['vip_tier'] ??
        getCalculatedVipLevel();

    bool hasVip = vipLevel > 0;

    // প্রিমিয়াম কার্ড, এজেন্সি, ভেরিফাইড এবং অফিসিয়াল চেক (স্ট্রিং ও বুলিয়ান উভয় সাপোর্ট করার জন্য)
    bool hasPremium = data['hasPremiumCard'] == true ||
        data['hasPremiumCard'] == 'true' ||
        data['isPremium'] == true ||
        data['isPremium'] == 'true' ||
        data['premium'] == true;

    bool isAgent = data['isAgent'] == true ||
        data['isAgent'] == 'true' ||
        data['agencyId'] != null ||
        data['agencyID'] != null ||
        data['isAgency'] == true ||
        data['isAgency'] == 'true';

    bool isVerified = data['isVerified'] == true ||
        data['isVerified'] == 'true' ||
        data['verified'] == true ||
        data['verified'] == 'true';

    bool isOfficial = data['isOfficial'] == true ||
        data['isOfficial'] == 'true' ||
        data['official'] == true ||
        data['official'] == 'true';

    // --- Active Level Calculation ---
    int activeLevel = 1;
    int activeReqXp = 8000;
    int remActiveXp = activeXp;
    while (remActiveXp >= activeReqXp && activeLevel < 50) {
      remActiveXp -= activeReqXp;
      activeLevel++;
      activeReqXp += 2000;
    }
    if (activeLevel >= 50) activeLevel = 50;

    // --- Gift Level Calculation ---
    int giftLevel = 1;
    int giftReqXp = 8000;
    int remGiftXp = giftXp;
    while (remGiftXp >= giftReqXp && giftLevel < 50) {
      remGiftXp -= giftReqXp;
      giftLevel++;
      giftReqXp += 2000;
    }
    if (giftLevel >= 50) giftLevel = 50;

    // 🛠️ সঠিক মেনশন এবং ইনপুট বক্স খোলার ফাংশন
    void mentionUserAndOpenInput(String nameToMention) {
      if (nameToMention.isEmpty) return;
      setState(() {
        _messageController.text = "@$nameToMention ";
        _messageController.selection = TextSelection.fromPosition(
          TextPosition(offset: _messageController.text.length),
        );
      });

      _showChatInputBottomSheet();
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- ১. সেন্ডার বা এন্ট্রি ইউজারের ছবি ---
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => sendInvite(uId, uName),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: sImg.isNotEmpty
                  ? CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.white12,
                      backgroundImage: NetworkImage(sImg),
                    )
                  : const CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.white12,
                      child: Icon(Icons.account_circle,
                          size: 24, color: Colors.white54),
                    ),
            ),
          ),

          const SizedBox(width: 10),

          // --- ২. নাম, আইডি ও ডিটেইলস ---
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    // সেন্ডারের নাম
                    Flexible(
                      child: GestureDetector(
                        onTap: () => mentionUserAndOpenInput(uName),
                        child: Text(
                          uName,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    // ✅ Verified Badge (নামের পাশে)
                    if (isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified,
                        color: Color(0xFF00FBFF),
                        size: 11, // অন্যান্য ব্যাজের সাথে সামঞ্জস্য রাখা সাইজ
                      ),
                    ],

                    const SizedBox(width: 4),
                    Text(
                      isGift
                          ? "sent a gift"
                          : (isImage
                              ? "sent an image"
                              : (messageText.isNotEmpty
                                  ? "said:"
                                  : "entered the room")),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),

                const SizedBox(height: 3),

                // ✅ ইউজারের নাম ও আইডির নিচে এক সারিতে অ্যাক্টিভ লেভেল, গিফট লেভেল ও ব্যাজগুলো
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // সেন্ডারের আইডি
                    if (uId.isNotEmpty)
                      Text(
                        "ID: $uId",
                        style: const TextStyle(
                          fontSize: 9,
                          color: Colors.white54,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

// 👑 ক্রাউন ব্যাজ
                    Builder(
                      builder: (context) {
                        int crownXp = data['vip_xp'] ?? data['vipXp'] ?? 0;
                        int crownLvl = crownXp >= 120000
                            ? 6
                            : crownXp >= 85000
                                ? 5
                                : crownXp >= 65000
                                    ? 4
                                    : crownXp >= 45000
                                        ? 3
                                        : crownXp >= 25000
                                            ? 2
                                            : crownXp >= 12000
                                                ? 1
                                                : 0;

                        final Map<int, String> localCrownBadges = {
                          1: 'assets/images/crown/crown1.webp',
                          2: 'assets/images/crown/crown2.webp',
                          3: 'assets/images/crown/crown3.webp',
                          4: 'assets/images/crown/crown4.webp',
                          5: 'assets/images/crown/crown5.webp',
                          6: 'assets/images/crown/crown6.webp',
                        };

                        String crownPath = localCrownBadges[crownLvl] ?? '';

                        if (crownLvl == 0 || crownPath.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Image.asset(
                          crownPath,
                          width: 22,
                          height: 22,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => const SizedBox.shrink(),
                        );
                      },
                    ),

                    // ❤️ Active Level Image Badge (ডাইনামিক ইমেজ ব্যাজ)
                    SizedBox(
                      width: 50,
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: DynamicLevelBadgeView(
                          level: activeLevel,
                          isGift: false,
                        ),
                      ),
                    ),

                    // 🌸 Gift Level Image Badge (ডাইনামিক ইমেজ ব্যাজ)
                    SizedBox(
                      width: 50,
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: DynamicLevelBadgeView(
                          level: giftLevel,
                          isGift: true,
                        ),
                      ),
                    ),
                    // ⭐ VIP Badge Image
                    if (hasVip && getVipBadge(vipLevel).isNotEmpty)
                      Image.asset(
                        getVipBadge(vipLevel),
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
                    // 💎 Premium Card Badge
                    // 💎 Premium Card Badge Image (অরজিনাল অ্যাসেট ইমেজ)
                    if (hasPremium)
                      Image.asset(
                        premiumBadgePath,
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),

                    // 🛡️ Agency Badge
                    if (isAgent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          "AGENCY",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    // 🌟 Official Badge
                    if (isOfficial)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 0.5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.amber, Colors.orangeAccent],
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          "OFFICIAL",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 7,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                // টেক্সট মেসেজ থাকলে দেখাবে
                if (messageText.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    messageText,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],

                // ইমেজ মেসেজ প্রিভিউ
                if (isImage && chatImgUrl.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FullScreenImageViewer(
                            imageUrl: chatImgUrl,
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: chatImgUrl,
                        height: 140,
                        width: 140,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const SizedBox(
                          height: 40,
                          width: 40,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.pinkAccent,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => const Icon(
                            Icons.broken_image,
                            color: Colors.white54),
                      ),
                    ),
                  ),
                ],

                // গিফটের রিসিভারের নাম ও আইডি
                if (isGift && targetName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text(
                        "to ",
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      if (rImg.isNotEmpty && rImg.startsWith('http')) ...[
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => sendInvite(targetId, targetName),
                          child: Padding(
                            padding: const EdgeInsets.all(2.0),
                            child: CircleAvatar(
                              radius: 8,
                              backgroundImage: NetworkImage(rImg),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => mentionUserAndOpenInput(targetName),
                              child: Text(
                                targetName,
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (targetId.isNotEmpty) ...[
                              const SizedBox(height: 1),
                              Text(
                                "ID: $targetId",
                                style: const TextStyle(
                                  fontSize: 8.5,
                                  color: Colors.white54,
                                  letterSpacing: 0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // বড় সাইজের গিফট ও সংখ্যা (কাউন্টের নিচে ডায়মন্ড)
          if (isGift) ...[
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // গিফটের ছবি বা লটি
                SizedBox(
                  height: 40,
                  width: 40,
                  child: isLottie && giftImgUrl.isNotEmpty
                      ? Lottie.network(
                          giftImgUrl,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.card_giftcard,
                                  size: 28, color: Colors.orange),
                        )
                      : CachedNetworkImage(
                          imageUrl: giftImgUrl,
                          height: 40,
                          width: 40,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const SizedBox(
                            width: 20,
                            height: 20,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                          errorWidget: (c, e, s) => const Icon(
                              Icons.card_giftcard,
                              size: 28,
                              color: Colors.orange),
                        ),
                ),
                const SizedBox(width: 4),
                // কাউন্ট এবং ডায়মন্ডের জন্য কলাম (কাউন্টের ঠিক নিচে ডায়মন্ড)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "x${data['giftCount'] ?? '1'}",
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    if (giftPrice > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.diamond,
                            size: 10,
                            color: Colors.cyanAccent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            formatPrice(giftPrice), // 1k, 2k ফরম্যাট ফাংশন
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

 Widget _buildStreamEmojiAnimations() {
  return StreamBuilder<DatabaseEvent>(
    stream: FirebaseDatabase.instance
        .ref('rooms/${widget.roomId}/active_emojis')
        .onValue,
    builder: (context, snapshot) {
      if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
        return const SizedBox.shrink();
      }

      final rawData = snapshot.data!.snapshot.value;
      debugPrint(
          '📥 [EMOJI_STREAM_RAW] roomId=${widget.roomId} | type=${rawData.runtimeType} | value=$rawData');

      Map<dynamic, dynamic> dataMap = {};
      if (rawData is Map) {
        dataMap = rawData;
      } else if (rawData is List) {
        for (int i = 0; i < rawData.length; i++) {
          if (rawData[i] != null) {
            dataMap[i.toString()] = rawData[i];
          }
        }
      } else {
        return const SizedBox.shrink();
      }

      // 🔴 [মার্ক করা অংশ]: সার্ভার/লোকাল টাইম অনুযায়ী মেয়াদোত্তীর্ণ (৮ সেকেন্ডের পুরোনো) ইমোজি ক্লিনআপ
      const int maxEmojiAgeMs = 8000; // ৭ সেকেন্ড লাইফটাইম + ১ সেকেন্ড বাফার
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      // 🔴 [মার্ক করা অংশ শেষ]

      return StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .snapshots(),
        builder: (context, roomSnapshot) {
          int currentLayoutItemCount = 10;
          if (roomSnapshot.hasData && roomSnapshot.data!.exists) {
            var roomData = roomSnapshot.data!.data() as Map<String, dynamic>;
            currentLayoutItemCount = roomData['seatLayoutCount'] ?? 10;
          }

          bool isBigTwoSeatLayout = (currentLayoutItemCount == 2);
          double emojiSize = isBigTwoSeatLayout ? 150.0 : 65.0;
          double offsetX = isBigTwoSeatLayout ? 70.0 : 32.0;
          double offsetY = isBigTwoSeatLayout ? 50.0 : 41.0;

          List<Widget> allEmojiWidgets = [];

          // ডেটাম্যাপ লুপ করে প্রতিটি সিটের সবকটি ইউনিক ইমোজি আলাদা করে লিস্টে নেওয়া হচ্ছে
          dataMap.forEach((seatKey, seatValue) {
            int seatIndex = int.tryParse(seatKey.toString()) ?? -1;

            if (seatIndex < 0 ||
                seatIndex > 19 ||
                seatIndex >= seatPositions.length) {
              debugPrint(
                  '⚠️ [EMOJI_SKIP_INDEX] seatKey=$seatKey | parsed=$seatIndex | seatPositionsLen=${seatPositions.length}');
              return;
            }

            if (seatPositions[seatIndex] == Offset.zero) {
              debugPrint(
                  '⚠️ [EMOJI_SKIP_ZERO_POS] seatIndex=$seatIndex (seatPositions[seatIndex] == Offset.zero)');
              return;
            }

            // যদি সিটের ভেতরে সাব-ম্যাপ (ইউনিক পুশ কি) থাকে
            if (seatValue is Map) {
              seatValue.forEach((emojiPushId, emojiData) {
                String assetPath = "";
                int? emojiTimeMs;

                if (emojiData is Map) {
                  assetPath = emojiData['currentEmoji']?.toString() ?? "";
                  final rawTime = emojiData['emojiTime'];
                  if (rawTime is int) {
                    emojiTimeMs = rawTime;
                  } else if (rawTime is num) {
                    emojiTimeMs = rawTime.toInt();
                  }
                } else if (emojiData is String) {
                  assetPath = emojiData;
                }

                // 🔴 [মার্ক করা অংশ]: পুরোনো ইমোজি স্কিপ করা ও ডাটাবেজ থেকে ডিলিট করা
                if (emojiTimeMs != null &&
                    (nowMs - emojiTimeMs) > maxEmojiAgeMs) {
                  FirebaseDatabase.instance
                      .ref(
                          'rooms/${widget.roomId}/active_emojis/$seatIndex/$emojiPushId')
                      .remove()
                      .catchError((_) {});
                  return;
                }
                // 🔴 [মার্ক করা অংশ শেষ]

                if (assetPath.isNotEmpty) {
                  // 🔴 [মার্ক করা অংশ]: বাকি থাকা সময় অনুযায়ী লাইফটাইম ঠিক রাখা
                  int remainingMs = emojiTimeMs != null
                      ? (7000 - (nowMs - emojiTimeMs)).clamp(500, 7000)
                      : 7000;
                  // 🔴 [মার্ক করা অংশ শেষ]

                  allEmojiWidgets.add(_buildSingleAnimatedEmoji(
                    seatIndex: seatIndex,
                    assetPath: assetPath,
                    emojiSize: emojiSize,
                    offsetX: offsetX,
                    offsetY: offsetY,
                    uniqueKey: emojiPushId.toString(),
                    durationMs: remainingMs, // 👈 নতুন প্যারামিটার
                  ));
                }
              });
            }
          });

          return Stack(
            children: allEmojiWidgets,
          );
        },
      );
    },
  );
}
// தனிগত একটি ইমোজি অ্যানিমেশনের জন্য হেল্পার উইজেট
  Widget _buildSingleAnimatedEmoji({
    required int seatIndex,
    required String assetPath,
    required double emojiSize,
    required double offsetX,
    required double offsetY,
    required String uniqueKey,
    int durationMs = 7000, // 🔴 [মার্ক করা অংশ]: ডিফল্ট ৭ সেকেন্ড রাখা হলো
  }) {
    bool isKissEmoji = assetPath.contains('kiss.json');
    bool shouldFlip = isKissEmoji;
    Offset pos = seatPositions[seatIndex];

    return Positioned(
      key: ValueKey(uniqueKey),
      left: pos.dx - offsetX,
      top: pos.dy - offsetY,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey('${uniqueKey}_$durationMs'), // 🔴 [মার্ক করা অংশ]
          tween: Tween<double>(begin: 1.0, end: 0.0),
          duration: Duration(milliseconds: durationMs), // 🔴 [মার্ক করা অংশ]
          builder: (context, opacityValue, child) {
            double smoothOpacity = opacityValue < 0.25 ? opacityValue * 4 : 1.0;

            return Opacity(
              opacity: smoothOpacity,
              child: SizedBox(
                width: emojiSize,
                height: emojiSize,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..scale(shouldFlip ? -1.0 : 1.0, 1.0),
                  child: Lottie.asset(
                    assetPath,
                    repeat: true,
                    animate: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

// এই উইজেটটি আপনার আইকন বাটন তৈরি করবে
  Widget buildCircularIcon(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color:
              Colors.black26, // ব্যাকগ্রাউন্ড একটু ডার্ক রাখলে আইকন ফুটে উঠবে
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white10, width: 1),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

// 🔥 স্ক্রিন অফ হওয়া রোধ করার লাইফসাইকেল হ্যান্ডলার
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      WakelockPlus.enable();
    }
  }

  @override
  void dispose() {
    final bool isMinimizedNow = FloatingBubbleService.isMinimized;
    debugPrint(
        '🔻 [VR_DISPOSE] dispose called | isMinimized=$isMinimizedNow | roomId=${widget.roomId}');

    // মিনিমাইজ হলেও এই স্ক্রিনের সাবস্ক্রিপশন ও কন্ট্রোলার বন্ধ হবে;
    // কিন্তু বাবলের জন্য Agora ও রুম প্রেজেন্স চালু রাখা হবে।
    _cancelRouteSubscriptionsAndControllers();
// 🔥 এখানে রাখবেন
    _topSupporterController?.dispose();
    _topSupporterController = null;
    if (isMinimizedNow) {
      debugPrint(
          '🫧 [VR_DISPOSE_MIN] Minimized: keeping Agora & presence active');
      super.dispose();
      return;
    }

    // ইউজার সম্পূর্ণ এক্সিট করলে রিয়েল-টাইম একটিভ এক্সপি টাইমারটি বন্ধ করা হলো
    _activeManager.stopTimer();

    // ইউজার যখন বাবল ছাড়া সরাসরি রুম থেকে বের হবে, তখন ডাটাবেজের মান নিখুঁতভাবে চেক করে কমানো হবে।
    final roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomId);
    roomRef.get().then((doc) {
      if (doc.exists && doc.data() != null) {
        int currentCount = doc.data()?['userCount'] ?? 0;
        int newCount = (currentCount <= 1) ? 0 : (currentCount - 1);

        roomRef.update({'userCount': newCount}).catchError((e) {
          debugPrint('❌ [VR_DISPOSE] userCount update error: $e');
        });
      }
    }).catchError((e) {
      debugPrint('❌ [VR_DISPOSE] roomRef.get error: $e');
    });

    // ৩. ভিউয়ার লিস্ট থেকে ব্যবহারকারীকে সরিয়ে ফেলা
    _removeUserFromViewers();
    _clearUserLiveStatus();
    _stopAndSaveDutyTime();

    // ৫. সিটে বসে থাকলে সেটি অটোমেটিক খালি করে দেওয়া
    if (currentSeatIndex != -1) {
      debugPrint('💺 [VR_DISPOSE_EXIT] Clearing seat=$currentSeatIndex');
      _roomService.updateSeatData(
        roomId: widget.roomId,
        seatIndex: currentSeatIndex,
        uName: "",
        uImage: "",
        isOccupied: false,
      );

      FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .collection('seats')
          .doc(currentSeatIndex.toString())
          .update({
        'isOccupied': false,
        'userName': '',
        'userImage': '',
        'status': 'empty',
        'isMicOn': false,
      });

      FirebaseDatabase.instance
          .ref('rooms/${widget.roomId}/seats/$currentSeatIndex')
          .remove();
    }

    // ৬. কন্ট্রোলার এবং পিকে ম্যানেজার বন্ধ করা
    if (isPKActive) pkManager.stopPK();

    // ৭. স্ক্রিন অফ হওয়ার পারমিশন রিস্টোর করা (Wakelock বন্ধ করা)
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();

    // ৮. এগোরা ইঞ্জিন ও চ্যানেল ক্লিনআপ করার জন্য ম্যানেজার কল করুন (await ছাড়া)
    try {
      _agoraManager.leaveRoom().catchError((e) {
        debugPrint("Agora Leave Error: $e");
      });
    } catch (e) {
      debugPrint("Agora Leave Error: $e");
    }

    debugPrint('✅ [VR_DISPOSE_EXIT] Full exit cleanup complete');
    super.dispose();
  }

  Widget _buildTopNavBar() {
    final String myAuthId = FirebaseAuth.instance.currentUser?.uid ?? "";

    bool amIOwner = (ownerAuthId.toString() == myAuthId.toString().trim()) ||
        (myuID.toString().trim() == ownerId.toString().trim());

    bool amIAdmin = adminList
        .map((e) => e.toString().trim())
        .contains(myuID.toString().trim());

    bool hasPermission = amIOwner || amIAdmin;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // -----------------------------------------------------------------
          // বাম পাশ: মূল গ্লাসি বক্স এবং তার ওপর ভাসমান VIP ফ্রেমের জন্য Stack
          // -----------------------------------------------------------------
          Stack(
            clipBehavior:
                Clip.none, // ফ্রেম যেন বক্সের বাইরে চারপাশ থেকে ভেসে থাকে
            alignment: Alignment.centerLeft,
            children: [
              // ১. মূল গ্লাসি বক্স (যেটার ভেতরে নাম, আইডি ও কাউন্ট আছে)
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // প্রোফাইল পিকচারের জায়গার জন্য ফাকা জায়গা (যাতে ফ্রেমের নিচে পিকচার বসে)
                        const SizedBox(width: 34),

                        // 🖋️ রুমের নাম, আইডি এবং মেম্বার ফলোয়ার কাউন্ট
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 125),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // রুমের নাম এডিট ও মার্কি টেক্সট
                              GestureDetector(
                                onTap: () {
                                  if (!hasPermission) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                "Only Owner & Admin can change room name"),
                                            backgroundColor: Colors.redAccent));
                                    return;
                                  }

                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      TextEditingController nameEditController =
                                          TextEditingController(text: roomName);
                                      return AlertDialog(
                                        backgroundColor: Colors.black87,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(15)),
                                        title: const Text("Edit Room Name",
                                            style:
                                                TextStyle(color: Colors.white)),
                                        content: TextField(
                                          controller: nameEditController,
                                          style: const TextStyle(
                                              color: Colors.white),
                                          decoration: const InputDecoration(
                                            hintText: "Enter new room name",
                                            hintStyle: TextStyle(
                                                color: Colors.white54),
                                            enabledBorder: UnderlineInputBorder(
                                                borderSide: BorderSide(
                                                    color: Colors.amber)),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text("Cancel",
                                                style: TextStyle(
                                                    color: Colors.white70)),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              String newName =
                                                  nameEditController.text
                                                      .trim();
                                              if (newName.isNotEmpty) {
                                                if (mounted) {
                                                  setState(
                                                      () => roomName = newName);
                                                }
                                                await _roomService
                                                    .updateRoomFullData(
                                                  roomId: widget.roomId,
                                                  roomName: newName,
                                                  roomImage: roomProfileImage,
                                                  isLocked: isRoomLocked,
                                                  wallpaper: roomWallpaperPath,
                                                  followers: followerCount,
                                                  totalDiamonds: 0,
                                                  uID: ownerId,
                                                  ownerName: ownerName,
                                                );
                                              }
                                              if (context.mounted) {
                                                Navigator.pop(context);
                                              }
                                            },
                                            child: const Text("Save",
                                                style: TextStyle(
                                                    color: Colors.amber)),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                                child: SizedBox(
                                  height: 18,
                                  child: ClipRect(
                                    child: AnimatedBuilder(
                                      animation: _marqueeController,
                                      builder: (context, child) {
                                        return LayoutBuilder(
                                          builder: (context, constraints) {
                                            final textPainter = TextPainter(
                                              text: TextSpan(
                                                  text: roomName,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13)),
                                              textDirection: TextDirection.ltr,
                                            )..layout();

                                            double textWidth =
                                                textPainter.width;
                                            double gap = 40.0;
                                            double totalWidth = textWidth + gap;

                                            double dx =
                                                -(_marqueeController.value *
                                                    totalWidth);

                                            return Stack(
                                              children: [
                                                Positioned(
                                                  left: dx,
                                                  top: 0,
                                                  bottom: 0,
                                                  child: Row(
                                                    children: [
                                                      Text(
                                                        roomName,
                                                        style: const TextStyle(
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 13),
                                                      ),
                                                      SizedBox(width: gap),
                                                      Text(
                                                        roomName,
                                                        style: const TextStyle(
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 13),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              // রুম আইডি এবং মেম্বার/ফলোয়ার কাউন্ট
                              GestureDetector(
                                onTap: () async {
                                  var roomDoc = await FirebaseFirestore.instance
                                      .collection('rooms')
                                      .doc(widget.roomId)
                                      .get();

                                  if (!roomDoc.exists) return;

                                  var data = roomDoc.data();
                                  String owneruIDFromDb =
                                      data?['uID'] ?? data?['ownerId'] ?? "";

                                  if (!context.mounted) return;

                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => RoomFollowerSheet(
                                      roomId: widget.roomId,
                                      ownerId: owneruIDFromDb,
                                    ),
                                  );
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "ID: ${widget.roomId}",
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(0.7),
                                          fontSize: 9),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      width: 1,
                                      height: 7,
                                      color: Colors.white30,
                                    ),
                                    const Icon(Icons.favorite,
                                        size: 9, color: Colors.pinkAccent),
                                    const SizedBox(width: 2),
                                    Text(
                                      "$followerCount",
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(0.7),
                                          fontSize: 9),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ফলো বাটন (যদি ওনার না হয়)
                        if (!isOwner) ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () async {
                              final currentUser =
                                  FirebaseAuth.instance.currentUser;
                              if (currentUser == null) return;

                              try {
                                var userQuery = await FirebaseFirestore.instance
                                    .collection('users')
                                    .where('authUID',
                                        isEqualTo: currentUser.uid)
                                    .limit(1)
                                    .get();

                                if (userQuery.docs.isEmpty) return;

                                String activeUserID = userQuery.docs.first.id;
                                var roomRef = FirebaseFirestore.instance
                                    .collection('rooms')
                                    .doc(widget.roomId);

                                var roomDoc = await roomRef.get();
                                if (!roomDoc.exists) return;

                                var data = roomDoc.data();
                                String owneruIDFromDb =
                                    data?['uID']?.toString() ??
                                        data?['ownerId']?.toString() ??
                                        "";

                                if (activeUserID == owneruIDFromDb) return;

                                if (isFollowing) {
                                  await roomRef.update({
                                    'followers':
                                        FieldValue.arrayRemove([activeUserID]),
                                    'followerCount': FieldValue.increment(-1),
                                  });

                                  if (mounted) {
                                    setState(() {
                                      isFollowing = false;
                                      followerCount--;
                                    });
                                  }
                                } else {
                                  await roomRef.update({
                                    'followers':
                                        FieldValue.arrayUnion([activeUserID]),
                                    'followerCount': FieldValue.increment(1),
                                  });

                                  if (mounted) {
                                    setState(() {
                                      isFollowing = true;
                                      followerCount++;
                                    });
                                  }
                                }
                              } catch (e) {
                                debugPrint("Follow action error: $e");
                              }
                            },
                            child: Icon(
                              isFollowing
                                  ? Icons.check_circle
                                  : Icons.person_add_alt_1,
                              color: isFollowing
                                  ? Colors.greenAccent
                                  : Colors.blueAccent,
                              size: 16,
                            ),
                          ),
                        ],
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ),
              ),

              // ২. প্রোফাইল পিকচার (বক্সের বাম প্রান্তে বসানো)
              Positioned(
                left: -4,
                child: GestureDetector(
                  onTap: () async {
                    if (!hasPermission) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              "Only Owner & Admin can change room picture"),
                          backgroundColor: Colors.redAccent));
                      return;
                    }

                    final ImagePicker picker = ImagePicker();
                    final XFile? image = await picker.pickImage(
                        source: ImageSource.gallery, imageQuality: 50);

                    if (image != null) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text("Uploading room profile..."),
                          backgroundColor: Colors.blueAccent));

                      try {
                        String fileName = 'room_profiles/${widget.roomId}.jpg';
                        Reference storageRef =
                            FirebaseStorage.instance.ref().child(fileName);
                        UploadTask uploadTask =
                            storageRef.putFile(File(image.path));
                        TaskSnapshot snapshot = await uploadTask;
                        String downloadUrl =
                            await snapshot.ref.getDownloadURL();

                        if (!mounted) return;
                        setState(() {
                          roomProfileImage = downloadUrl;
                        });

                        await _roomService.updateRoomFullData(
                          roomId: widget.roomId,
                          roomName: roomName,
                          roomImage: downloadUrl,
                          isLocked: isRoomLocked,
                          wallpaper: roomWallpaperPath,
                          followers: followerCount,
                          totalDiamonds: 0,
                          uID: ownerId,
                          ownerName: ownerName,
                        );
                      } catch (e) {
                        debugPrint("Room profile update error: $e");
                      }
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white30, width: 1.2),
                    ),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white12,
                      backgroundImage: roomProfileImage.isNotEmpty
                          ? CachedNetworkImageProvider(roomProfileImage)
                          : null,
                      child: roomProfileImage.isEmpty
                          ? const Icon(Icons.camera_alt,
                              size: 16, color: Colors.white70)
                          : null,
                    ),
                  ),
                ),
              ),

              // ৩. রুমের ওনারের VIP ফ্রেম (এটি গ্লাসি বক্স ও সবকিছুর উপরে একদম স্বাধীনভাবে ভাসবে)
              FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .where('uID', isEqualTo: ownerId.toString())
                    .limit(1)
                    .get()
                    .then((snapshot) => snapshot.docs.first),
                builder: (context, snapshot) {
                  bool isOwnerVip = false;

                  if (snapshot.hasData && snapshot.data != null) {
                    var userData =
                        snapshot.data!.data() as Map<String, dynamic>?;
                    int userXp = userData?['vip_xp'] ?? 0;
                    int userExpiry = userData?['vip_expiry'] ?? 0;

                    int vipLevel = getVipLevelFromData(userXp, userExpiry);
                    if (vipLevel > 0) {
                      isOwnerVip = true;
                    }
                  }

                  if (!isOwnerVip) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    left: -0, // বক্সের বাইরে চারপাশ থেকে বের হয়ে থাকবে
                    right: -0,
                    top: -15,
                    bottom: -15,
                    child: IgnorePointer(
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..scale(1.2, 1.3, 1.0),
                        child: Image.asset(
                          'assets/images/romframe.webp',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // -----------------------------------------------------------------
          // ডান পাশ: ৩-ডট সেটিংস বাটন এবং পাওয়ার/এক্সিট বাটন
          // -----------------------------------------------------------------
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ৩-ডট (More Vert) সেটিংস বাটন (গ্লাসি সার্কেল ব্যাকগ্রাউন্ড সহ)
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.15),
                    width: 1.0,
                  ),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert,
                      color: Color.fromARGB(255, 132, 217, 251), size: 18),
                  onPressed: _showSettings,
                ),
              ),

              const SizedBox(width: 8),

              // পাওয়ার/মিনিমাইজ মেনু বাটন (গ্লোয়িং গ্রেডিয়েন্ট সার্কেল)
              PopupMenuButton<String>(
                offset: const Offset(0, 42),
                color: const Color(0xFF0D1B2A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.cyanAccent.withOpacity(0.5),
                    width: 1.5,
                  ),
                ),
                icon: Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFF007F),
                        Color(0xFF7B1FA2),
                        Color(0xFF4A154B)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.pinkAccent.withOpacity(0.8),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.power_settings_new,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                onSelected: (value) {
                  if (value == 'minimize') {
                    FloatingBubbleService.isMinimized = true;
                    String imageUrl = roomProfileImage.isNotEmpty
                        ? roomProfileImage
                        : 'https://via.placeholder.com/150';

                    FloatingBubbleService.show(
                        context, widget.roomId, imageUrl, widget);
                    Navigator.of(context).pop();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Room Minimized"),
                        backgroundColor: Colors.pinkAccent,
                      ),
                    );
                  } else if (value == 'exit') {
                    RoomSettingsHandler.showExitDialog(context, () async {
                      try {
                        await RoomExitHandler.handleExit(
                            widget.roomId,
                            myuID.toString(),
                            adminList.map((e) => e.toString()).toList(),
                            ownerId.toString());

                        await _agoraManager.engine.leaveChannel();
                        await _agoraManager.engine.release();
                      } catch (e) {
                        debugPrint(
                            "DEBUG ERROR: background cleanup failed: $e");
                      }
                    });
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'minimize',
                    child: Row(
                      children: [
                        Icon(Icons.minimize,
                            color: Colors.pinkAccent, size: 18),
                        SizedBox(width: 8),
                        Text("Minimize Room",
                            style:
                                TextStyle(color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'exit',
                    child: Row(
                      children: [
                        Icon(Icons.exit_to_app,
                            color: Colors.redAccent, size: 18),
                        SizedBox(width: 8),
                        Text("Exit Room",
                            style:
                                TextStyle(color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

// --- ক্রাউন লেভেল ক্যালকুলেশন ফাংশনটি (যদি উইজেটের ভেতরে বা ক্লাসে থাকে) ---
  int getCrownLevel(int xp) {
    if (xp >= 120000) return 6;
    if (xp >= 85000) return 5;
    if (xp >= 65000) return 4;
    if (xp >= 45000) return 3;
    if (xp >= 25000) return 2;
    if (xp >= 12000) return 1;
    return 0; // No Crown
  }

  final Map<int, String> crownBadges = {
    1: 'assets/images/crown/crown1.webp',
    2: 'assets/images/crown/crown2.webp',
    3: 'assets/images/crown/crown3.webp',
    4: 'assets/images/crown/crown4.webp',
    5: 'assets/images/crown/crown5.webp',
    6: 'assets/images/crown/crown6.webp',
  };

// --- মেইন সিট এরিয়া (বিভিন্ন লেআউট সহ) ---
  Widget _buildSeatGridArea() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .snapshots(),
      builder: (context, roomSnapshot) {
        int currentLayoutItemCount = 10; // ডিফল্ট সিট লেআউট

        final dynamic rawDocData =
            (roomSnapshot.hasData && roomSnapshot.data!.exists)
                ? roomSnapshot.data!.data()
                : null;

        if (rawDocData is Map) {
          final dynamic rawLayout = rawDocData['seatLayoutCount'];
          if (rawLayout is int) {
            currentLayoutItemCount = rawLayout;
          } else if (rawLayout is String) {
            currentLayoutItemCount =
                int.tryParse(rawLayout) ?? (rawLayout == 'video_10' ? 101 : 10);
          } else if (rawLayout != null) {
            currentLayoutItemCount = int.tryParse(rawLayout.toString()) ?? 10;
          }
        }

        return StreamBuilder(
          stream: FirebaseDatabase.instance
              .ref('rooms/${widget.roomId}/seats')
              .onValue,
          builder: (context, snapshot) {
            Map dbSeats = {};

            if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
              final dynamic value = snapshot.data!.snapshot.value;
              if (value is Map) {
                dbSeats = value;
              } else if (value is List) {
                dbSeats = value.asMap();
              }
            }

            // সিট উইজেট বিল্ডার ফাংশন (যা প্রতিটি লেআউটের ভেতর কল হবে)
            Widget dynamicItemBuilder(
              BuildContext context,
              int index, {
              double seatSize = 68,
              double? avatarSize,
              double? frameSize,
            }) {
              final bool isSeat12 = currentLayoutItemCount == 12;

              final dynamic rawSeat =
                  dbSeats[index.toString()] ?? dbSeats[index];
              final Map seatData = rawSeat is Map ? rawSeat : {};

              bool isOccupied = seatData['isOccupied'] == true;
              int giftCount = isOccupied
                  ? ((seatData['giftCount'] is int)
                      ? seatData['giftCount']
                      : int.tryParse('${seatData['giftCount'] ?? 0}') ?? 0)
                  : 0;

              String uName = isOccupied
                  ? (seatData['name']?.toString() ??
                      seatData['userName']?.toString() ??
                      "User")
                  : "";
              String uImage = isOccupied
                  ? (seatData['profilePic']?.toString() ??
                      seatData['userImage']?.toString() ??
                      "")
                  : "";

              bool isTalking =
                  isOccupied ? (seatData['isTalking'] == true) : false;
              bool isMicOn = isOccupied ? (seatData['isMicOn'] == true) : false;

              if (index >= 0 && index < seatKeys.length) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && index < seatKeys.length) {
                    updateSeatPosition(index, seatKeys[index]);
                  }
                });
              }

              final Key? currentSeatKey =
                  (index >= 0 && index < seatKeys.length)
                      ? seatKeys[index]
                      : null;

              // শুধু সিটে ইউজার থাকলে এবং ক্রাউন থাকলে তবেই ক্রাউন উইজেট তৈরি হবে
              Widget crownOverlay = const SizedBox.shrink();
              if (isOccupied) {
                int userXp = 0;
                final dynamic rawXp = seatData['vip_xp'];
                if (rawXp is int) {
                  userXp = rawXp;
                } else if (rawXp != null) {
                  userXp = int.tryParse(rawXp.toString()) ?? 0;
                }

                final int crownLvl = getCrownLevel(userXp);
                final String crownAsset =
                    (crownLvl > 0) ? (crownBadges[crownLvl] ?? '') : '';

                if (crownLvl > 0 && crownAsset.isNotEmpty) {
                  crownOverlay = Positioned(
                    top: null,
                    bottom: -7,
                    left: 3,
                    right: null,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          crownAsset,
                          width: seatSize * 0.55,
                          height: seatSize * 0.55,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox.shrink();
                          },
                        ),
                        Positioned.fill(
                          child: Shimmer.fromColors(
                            baseColor: Colors.transparent,
                            highlightColor: Colors.white.withOpacity(0.7),
                            period: const Duration(milliseconds: 2000),
                            child: Image.asset(
                              crownAsset,
                              width: seatSize * 0.55,
                              height: seatSize * 0.55,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              }

              return SeatWidget(
                index: index,
                isOccupied: isOccupied,
                giftCount: giftCount,
                isGiftCounting: isGiftCounting,
                child: GestureDetector(
                  key: currentSeatKey,
                  onTap: () {
                    final String myAuthId =
                        FirebaseAuth.instance.currentUser?.uid ?? "";
                    final String currentMyuID = myuID.toString().trim();

                    bool isOwner = (ownerAuthId.toString() ==
                            myAuthId.toString().trim()) ||
                        (currentMyuID == ownerId.toString().trim());

                    List safeAdmins = [];
                    if (adminList is List) {
                      safeAdmins =
                          adminList.map((e) => e.toString().trim()).toList();
                    }
                    bool isAdmin = safeAdmins.contains(currentMyuID);

                    if (currentSeatIndex == index) {
                      _showLeaveConfirmation(index);
                      return;
                    }

                    bool isSeatOccupied = isOccupied;
                    bool isLocked = seatData['isLocked'] == true;

                    if (!isSeatOccupied) {
                      if (isLocked && !isOwner && !isAdmin) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(const SnackBar(
                            content: Text("This seat is locked!"),
                            backgroundColor: Colors.redAccent,
                            behavior: SnackBarBehavior.floating,
                          ));
                        }
                        return;
                      }

                      showGeneralDialog(
                        context: context,
                        barrierDismissible: true,
                        barrierLabel: '',
                        barrierColor: Colors.black54,
                        transitionDuration: const Duration(milliseconds: 250),
                        pageBuilder: (ctx, anim1, anim2) =>
                            const SizedBox.shrink(),
                        transitionBuilder: (ctx, anim1, anim2, child) {
                          return BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                            child: FadeTransition(
                              opacity: anim1,
                              child: Center(
                                child: Material(
                                  color: Colors.transparent,
                                  child: Container(
                                    width: MediaQuery.of(context).size.width *
                                        0.75,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.4),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.2)),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SizedBox(height: 10),
                                        _buildPremiumButton(
                                          text: "Take the Mic",
                                          icon: Icons.mic_external_on,
                                          textColor: Colors.cyanAccent,
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            sitOnSeat(index);
                                          },
                                        ),
                                        const Divider(
                                            color: Colors.white10, height: 1),
                                        if (isOwner || isAdmin) ...[
                                          _buildPremiumButton(
                                            text: isLocked
                                                ? "Unlock the Mic"
                                                : "Lock the Mic",
                                            icon: isLocked
                                                ? Icons.lock_open
                                                : Icons.lock_outline,
                                            textColor: Colors.amberAccent,
                                            onTap: () {
                                              Navigator.pop(ctx);
                                              FirebaseDatabase.instance
                                                  .ref()
                                                  .child(
                                                      'rooms/${widget.roomId}/seats/$index')
                                                  .update({
                                                'isLocked': !isLocked,
                                              });
                                            },
                                          ),
                                          const Divider(
                                              color: Colors.white10, height: 1),
                                        ],
                                        _buildPremiumButton(
                                          text: "Cancel",
                                          icon: Icons.close,
                                          textColor: Colors.white70,
                                          onTap: () => Navigator.pop(ctx),
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    } else {
                      String seatUserId = seatData['userId']?.toString() ??
                          seatData['uID']?.toString() ??
                          '';

                      if (seatUserId.trim().isEmpty) return;
                      seatUserId = seatUserId.trim();

                      showGeneralDialog(
                        context: context,
                        barrierDismissible: true,
                        barrierLabel: 'Dismiss',
                        barrierColor: Colors.black54,
                        transitionDuration: const Duration(milliseconds: 400),
                        pageBuilder: (ctx, anim1, anim2) {
                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: Material(
                              color: Colors.transparent,
                              child: StreamBuilder(
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(seatUserId)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  final dynamic rawUser = snapshot.hasData
                                      ? snapshot.data?.data()
                                      : null;
                                  if (rawUser is! Map) {
                                    return const SizedBox(
                                      height: 280,
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }

                                  final Map userData = rawUser;

                                  String seatUserName =
                                      (userData['name'] ?? 'User').toString();
                                  String seatUserPhoto =
                                      (userData['profilePic'] ?? '').toString();
                                  String activeFrame =
                                      (userData['activeFrame'] ?? '')
                                          .toString()
                                          .trim();
                                  int userXp = (userData['vip_xp'] is int)
                                      ? userData['vip_xp']
                                      : int.tryParse(
                                              '${userData['vip_xp'] ?? 0}') ??
                                          0;
                                  int userExpiry = (userData['vip_expiry']
                                          is int)
                                      ? userData['vip_expiry']
                                      : int.tryParse(
                                              '${userData['vip_expiry'] ?? 0}') ??
                                          0;
                                  int vipLevel =
                                      getVipLevelFromData(userXp, userExpiry);

                                  bool isAgent = userData['isAgent'] == true ||
                                      userData['agencyId'] != null ||
                                      userData['isAgency'] == true;
                                  bool hasVip = vipLevel > 0;
                                  bool hasPremium =
                                      userData['hasPremiumCard'] == true;

                                  // ফ্রেম থাকলে তবেই ফ্রেম উইজেট তৈরি হবে
                                  Widget frameOverlay = const SizedBox.shrink();
                                  if (activeFrame.isNotEmpty) {
                                    frameOverlay = Positioned(
                                      top: -20,
                                      child: SizedBox(
                                        width: 153,
                                        height: 160,
                                        child: CachedNetworkImage(
                                          imageUrl: activeFrame,
                                          fit: BoxFit.contain,
                                          placeholder: (context, url) =>
                                              const SizedBox.shrink(),
                                          errorWidget:
                                              (context, error, stackTrace) =>
                                                  const SizedBox.shrink(),
                                        ),
                                      ),
                                    );
                                  }

                                  return Container(
                                    width: MediaQuery.of(context).size.width,
                                    constraints: const BoxConstraints(
                                      minHeight: 280,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2A0845),
                                      image: const DecorationImage(
                                        image: AssetImage(
                                          'assets/images/paglachat_profile_background.webp',
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(25),
                                        topRight: Radius.circular(25),
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFFF80AB)
                                            .withOpacity(0.55),
                                        width: 1.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.pinkAccent
                                              .withOpacity(0.22),
                                          blurRadius: 25,
                                          spreadRadius: 2,
                                        ),
                                        BoxShadow(
                                          color: Colors.purpleAccent
                                              .withOpacity(0.22),
                                          blurRadius: 25,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SizedBox(height: 20),

                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20),
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.pop(context);
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          ProfilePage(
                                                              userId:
                                                                  seatUserId),
                                                    ),
                                                  );
                                                },
                                                child: SizedBox(
                                                  width: 100,
                                                  height: 100,
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      CircleAvatar(
                                                        radius: 35,
                                                        backgroundColor:
                                                            Colors.white10,
                                                        backgroundImage:
                                                            seatUserPhoto
                                                                    .isNotEmpty
                                                                ? NetworkImage(
                                                                    seatUserPhoto)
                                                                : null,
                                                        child: seatUserPhoto
                                                                .isEmpty
                                                            ? const Icon(
                                                                Icons.person,
                                                                color: Colors
                                                                    .white54)
                                                            : null,
                                                      ),
                                                      frameOverlay,
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Material(
                                                  color: Colors.transparent,
                                                  child: InkWell(
                                                    onTap: () async {
                                                      _messageController.text =
                                                          "@$seatUserName ";
                                                      _messageController
                                                              .selection =
                                                          TextSelection
                                                              .fromPosition(
                                                        TextPosition(
                                                            offset:
                                                                _messageController
                                                                    .text
                                                                    .length),
                                                      );

                                                      Navigator.of(context,
                                                              rootNavigator:
                                                                  true)
                                                          .pop();

                                                      await Future.delayed(
                                                          const Duration(
                                                              milliseconds:
                                                                  100));

                                                      if (context.mounted) {
                                                        _showChatInputBottomSheet();
                                                      }
                                                    },
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                    child: Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 14,
                                                          vertical: 8),
                                                      decoration: BoxDecoration(
                                                        color: Colors.cyanAccent
                                                            .withOpacity(0.2),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20),
                                                        border: Border.all(
                                                          color: Colors
                                                              .cyanAccent
                                                              .withOpacity(0.5),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: const Text(
                                                        "@",
                                                        style: TextStyle(
                                                          color:
                                                              Colors.cyanAccent,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 5),

                                        // --- নামের গ্লাস বর্ডার বক্স ---
                                        (() {
                                          bool isOfficial =
                                              (userData['isOfficial'] ==
                                                      true) ||
                                                  (userData['role'] ==
                                                      'official');
                                          bool isSuperAdmin =
                                              (userData['isSuperAdmin'] ==
                                                      true) ||
                                                  (userData['role'] ==
                                                      'super_admin');
                                          bool isVolunteer =
                                              (userData['isVolunteer'] ==
                                                      true) ||
                                                  (userData['role'] ==
                                                      'volunteer');
                                          bool isSpecialUser = isOfficial ||
                                              isSuperAdmin ||
                                              isVolunteer;

                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: isSpecialUser
                                                  ? Colors.black
                                                      .withOpacity(0.4)
                                                  : Colors.white
                                                      .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: isSpecialUser
                                                    ? const Color(0xFFFFD700)
                                                    : Colors.white
                                                        .withOpacity(0.3),
                                                width: 1.2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: isSpecialUser
                                                      ? const Color(0xFFFFD700)
                                                          .withOpacity(0.3)
                                                      : Colors.purpleAccent
                                                          .withOpacity(0.15),
                                                  blurRadius:
                                                      isSpecialUser ? 6 : 10,
                                                  spreadRadius: 1,
                                                ),
                                              ],
                                            ),
                                            child: isSpecialUser
                                                ? Shimmer.fromColors(
                                                    baseColor: isOfficial
                                                        ? Colors.amber
                                                        : (isSuperAdmin
                                                            ? Colors
                                                                .purpleAccent
                                                            : Colors
                                                                .indigoAccent),
                                                    highlightColor:
                                                        Colors.white,
                                                    period: const Duration(
                                                        milliseconds: 1500),
                                                    child: Text(
                                                      seatUserName,
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        letterSpacing: 0.8,
                                                        height: 1.0,
                                                      ),
                                                    ),
                                                  )
                                                : Text(
                                                    seatUserName,
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.white,
                                                      letterSpacing: 0.8,
                                                      height: 1.0,
                                                    ),
                                                  ),
                                          );
                                        })(),

                                        const SizedBox(height: 5),

                                        // --- আইডি সেকশন ---
                                        GestureDetector(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(
                                                text: seatUserId.toString()));
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text("ID Copied!"),
                                                  duration:
                                                      Duration(seconds: 1),
                                                ),
                                              );
                                            }
                                          },
                                          child: Builder(
                                            builder: (context) {
                                              bool isOfficial =
                                                  (userData['isOfficial'] ==
                                                          true) ||
                                                      (userData['role'] ==
                                                          'official');
                                              bool isSuperAdmin =
                                                  (userData['isSuperAdmin'] ==
                                                          true) ||
                                                      (userData['role'] ==
                                                          'super_admin');
                                              bool isVolunteer =
                                                  (userData['isVolunteer'] ==
                                                          true) ||
                                                      (userData['role'] ==
                                                          'volunteer');
                                              bool isSpecialUser = isOfficial ||
                                                  isSuperAdmin ||
                                                  isVolunteer;

                                              return isSpecialUser
                                                  ? Shimmer.fromColors(
                                                      baseColor:
                                                          const Color.fromARGB(
                                                              255, 4, 189, 251),
                                                      highlightColor:
                                                          Colors.white,
                                                      period: const Duration(
                                                          milliseconds: 1500),
                                                      child: Text(
                                                        "ID: $seatUserId",
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    )
                                                  : Text(
                                                      "ID: $seatUserId",
                                                      style: const TextStyle(
                                                        color: Color.fromARGB(
                                                            255, 4, 189, 251),
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    );
                                            },
                                          ),
                                        ),
                                        const SizedBox(height: 5),

                                        // ২. এক সারিতে অ্যাক্টিভ ও গিফট লেভেল
                                        Builder(
                                          builder: (context) {
                                            int activeXp = (userData[
                                                    'totalActiveXp'] is int)
                                                ? userData['totalActiveXp']
                                                : int.tryParse(
                                                        '${userData['totalActiveXp'] ?? 0}') ??
                                                    0;
                                            int activeLevel = 1;
                                            int activeReqXp = 8000;
                                            int remActiveXp = activeXp;
                                            while (remActiveXp >= activeReqXp &&
                                                activeLevel < 50) {
                                              remActiveXp -= activeReqXp;
                                              activeLevel++;
                                              activeReqXp += 2000;
                                            }
                                            if (activeLevel >= 50) {
                                              activeLevel = 50;
                                            }

                                            int giftXp = (userData[
                                                    'totalGiftXp'] is int)
                                                ? userData['totalGiftXp']
                                                : int.tryParse(
                                                        '${userData['totalGiftXp'] ?? 0}') ??
                                                    0;
                                            int giftLevel = 1;
                                            int giftReqXp = 8000;
                                            int remGiftXp = giftXp;
                                            while (remGiftXp >= giftReqXp &&
                                                giftLevel < 50) {
                                              remGiftXp -= giftReqXp;
                                              giftLevel++;
                                              giftReqXp += 2000;
                                            }
                                            if (giftLevel >= 50) {
                                              giftLevel = 50;
                                            }

                                            return Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                DynamicLevelBadgeView(
                                                  level: activeLevel,
                                                  isGift: false,
                                                ),
                                                const SizedBox(width: 6),
                                                DynamicLevelBadgeView(
                                                  level: giftLevel,
                                                  isGift: true,
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 5),

                                        // ব্যাজ সেকশন
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Builder(
                                                    builder: (context) {
                                                      int xp = (userData[
                                                              'vip_xp'] is int)
                                                          ? userData['vip_xp']
                                                          : int.tryParse(
                                                                  '${userData['vip_xp'] ?? 0}') ??
                                                              0;
                                                      int crownLvl = xp >=
                                                              120000
                                                          ? 6
                                                          : xp >= 85000
                                                              ? 5
                                                              : xp >= 65000
                                                                  ? 4
                                                                  : xp >= 45000
                                                                      ? 3
                                                                      : xp >= 25000
                                                                          ? 2
                                                                          : xp >= 12000
                                                                              ? 1
                                                                              : 0;

                                                      final Map
                                                          localCrownBadges = {
                                                        1: 'assets/images/crown/crown1.webp',
                                                        2: 'assets/images/crown/crown2.webp',
                                                        3: 'assets/images/crown/crown3.webp',
                                                        4: 'assets/images/crown/crown4.webp',
                                                        5: 'assets/images/crown/crown5.webp',
                                                        6: 'assets/images/crown/crown6.webp',
                                                      };

                                                      String crownPath =
                                                          localCrownBadges[
                                                                  crownLvl] ??
                                                              '';

                                                      if (crownLvl == 0 ||
                                                          crownPath.isEmpty) {
                                                        return const SizedBox
                                                            .shrink();
                                                      }

                                                      return Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal:
                                                                    4.0),
                                                        child: Image.asset(
                                                          crownPath,
                                                          width: 32,
                                                          height: 32,
                                                          fit: BoxFit.contain,
                                                          errorBuilder: (c, e,
                                                                  s) =>
                                                              const SizedBox
                                                                  .shrink(),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                  if (hasVip &&
                                                      getVipBadge(vipLevel)
                                                          .isNotEmpty)
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                      child: Image.asset(
                                                        getVipBadge(vipLevel),
                                                        width: 30,
                                                        height: 30,
                                                        fit: BoxFit.contain,
                                                        errorBuilder: (context,
                                                                error,
                                                                stackTrace) =>
                                                            const SizedBox(
                                                                width: 30,
                                                                height: 30),
                                                      ),
                                                    ),
                                                  if (hasPremium)
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                      child: Image.asset(
                                                        premiumBadgePath,
                                                        width: 30,
                                                        height: 30,
                                                        fit: BoxFit.contain,
                                                        errorBuilder: (context,
                                                                error,
                                                                stackTrace) =>
                                                            const SizedBox(
                                                                width: 30,
                                                                height: 30),
                                                      ),
                                                    ),
                                                  if (isAgent)
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                      child: CachedNetworkImage(
                                                        imageUrl:
                                                            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/agancy.png",
                                                        width: 30,
                                                        height: 30,
                                                        fit: BoxFit.contain,
                                                        placeholder:
                                                            (context, url) =>
                                                                const SizedBox(
                                                          width: 20,
                                                          height: 20,
                                                          child: Center(
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 1.5,
                                                              color: Colors
                                                                  .white70,
                                                            ),
                                                          ),
                                                        ),
                                                        errorWidget: (context,
                                                                error,
                                                                stackTrace) =>
                                                            const SizedBox(
                                                                width: 30,
                                                                height: 30),
                                                      ),
                                                    ),
                                                  if (userData['isVerified'] ==
                                                      true)
                                                    const Padding(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                              horizontal: 4),
                                                      child: Icon(
                                                        Icons.verified,
                                                        color:
                                                            Color(0xFF00FBFF),
                                                        size: 22,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              UserBadgesRow(
                                                  userId: (userData['uID'] ??
                                                          seatUserId)
                                                      .toString()),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 5),

                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceEvenly,
                                            children: [
                                              _buildProfileActionButton(
                                                icon: Icons.person_add,
                                                label: "Follow",
                                                color: Colors.blueAccent,
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  _toggleFollowUser(seatUserId);
                                                },
                                              ),
                                              _buildProfileActionButton(
                                                icon: Icons.chat_bubble_outline,
                                                label: "Chat",
                                                color: Colors.purpleAccent,
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  _goToInbox(
                                                      seatUserId, seatUserName);
                                                },
                                              ),
                                              _buildProfileActionButton(
                                                icon: Icons.card_giftcard,
                                                label: "Gift",
                                                color: Colors.orangeAccent,
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  _openGiftPanel(seatUserId);
                                                },
                                              ),
                                            ],
                                          ),
                                        ),

                                        if (isOwner || isAdmin) ...[
                                          const Divider(
                                              color: Colors.white10,
                                              height: 30),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 20),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceAround,
                                              children: [
                                                Expanded(
                                                  child: _buildAdminAction(
                                                    icon: Icons.verified_user,
                                                    label: "Admin",
                                                    color: safeAdmins.contains(
                                                            seatUserId)
                                                        ? Colors.green
                                                        : Colors.white70,
                                                    onTap: isOwner
                                                        ? () => _toggleAdmin(
                                                            seatUserId,
                                                            safeAdmins.contains(
                                                                seatUserId))
                                                        : () {
                                                            if (context
                                                                .mounted) {
                                                              ScaffoldMessenger
                                                                      .of(context)
                                                                  .showSnackBar(
                                                                const SnackBar(
                                                                  content: Text(
                                                                      "only owner can change"),
                                                                  backgroundColor:
                                                                      Colors
                                                                          .redAccent,
                                                                  duration:
                                                                      Duration(
                                                                          seconds:
                                                                              2),
                                                                ),
                                                              );
                                                            }
                                                          },
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Builder(
                                                    builder: (context) {
                                                      bool isSeatMicOn =
                                                          seatData['isMicOn'] ??
                                                              true;
                                                      bool canMute = (isOwner ||
                                                              isAdmin) &&
                                                          isSeatMicOn;

                                                      return _buildAdminAction(
                                                        icon: Icons.mic_off,
                                                        label: "Mute",
                                                        color: canMute
                                                            ? Colors.redAccent
                                                            : Colors.grey,
                                                        onTap: () async {
                                                          if (!canMute) return;

                                                          int sIndex = index;
                                                          try {
                                                            await HapticFeedback
                                                                .lightImpact();
                                                            await FirebaseDatabase
                                                                .instance
                                                                .ref(
                                                                    'rooms/${widget.roomId}/seats/$sIndex')
                                                                .update({
                                                              'isMicOn': false,
                                                              'isTalking':
                                                                  false,
                                                            });
                                                            debugPrint(
                                                                "Seat $sIndex muted by admin.");
                                                          } catch (e) {
                                                            debugPrint(
                                                                "Admin Mute Control Error: $e");
                                                          }
                                                        },
                                                      );
                                                    },
                                                  ),
                                                ),
                                                Expanded(
                                                  child: _buildAdminAction(
                                                    icon: Icons.gavel,
                                                    label: "Kick",
                                                    color: Colors.redAccent,
                                                    onTap: () {
                                                      Navigator.pop(ctx);
                                                      _kickUserFromRoom(
                                                          seatUserId);
                                                    },
                                                  ),
                                                ),
                                                if (isOwner ||
                                                    (!safeAdmins.contains(
                                                            seatUserId) &&
                                                        seatUserId !=
                                                            ownerId.toString()))
                                                  Expanded(
                                                    child: _buildAdminAction(
                                                      icon: Icons.exit_to_app,
                                                      label: "Leave",
                                                      color:
                                                          Colors.orangeAccent,
                                                      onTap: () {
                                                        Navigator.pop(ctx);
                                                        _showLeaveConfirmation(
                                                            index);
                                                      },
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 10),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                        transitionBuilder:
                            (context, animation, secondaryAnimation, child) {
                          final curvedAnimation = CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeInOutCubic,
                          );

                          return SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(curvedAnimation),
                            child: FadeTransition(
                              opacity: curvedAnimation,
                              child: child,
                            ),
                          );
                        },
                      );
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RepaintBoundary(
                        child: VoiceRipple(
                          isTalking: isTalking,
                          isMicOn: isMicOn,
                          isOccupied: isOccupied,
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: seatSize,
                                height: seatSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (isOccupied || isSeat12)
                                      ? Colors.transparent
                                      : Colors.black.withOpacity(0.32),
                                  border: (isOccupied || isSeat12)
                                      ? null
                                      : Border.all(
                                          color: Colors.white.withOpacity(0.2),
                                          width: 1.5,
                                        ),
                                ),
                              ),
                              SizedBox(
                                width: seatSize,
                                height: seatSize,
                                child: CircleAvatar(
                                  radius: seatSize / 2,
                                  backgroundColor: Colors.transparent,
                                  backgroundImage:
                                      (isOccupied && uImage.isNotEmpty)
                                          ? NetworkImage(uImage)
                                          : null,
                                  child: (isOccupied)
                                      ? (uImage.isEmpty
                                          ? Icon(
                                              Icons.person,
                                              color: Colors.white24,
                                              size: avatarSize != null
                                                  ? avatarSize * 0.6
                                                  : 30,
                                            )
                                          : null)
                                      : (seatData['isLocked'] == true)
                                          ? Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.black,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.cyanAccent
                                                        .withOpacity(0.7),
                                                    blurRadius: 10,
                                                    spreadRadius: 2,
                                                  ),
                                                ],
                                                border: Border.all(
                                                  color: Colors.cyanAccent,
                                                  width: 2.5,
                                                ),
                                              ),
                                              child: Center(
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.cyanAccent
                                                          .withOpacity(0.5),
                                                      width: 1.2,
                                                    ),
                                                  ),
                                                  child: const Icon(
                                                    Icons.lock_rounded,
                                                    color: Colors.cyanAccent,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : Icon(
                                              Icons.mic_rounded,
                                              color: isSeat12
                                                  ? Colors.white
                                                      .withOpacity(0.85)
                                                  : Colors.white24,
                                              size: isSeat12 ? 22 : 28,
                                              shadows: isSeat12
                                                  ? const [
                                                      Shadow(
                                                        color: Colors.black87,
                                                        blurRadius: 4,
                                                        offset: Offset(0, 1),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                ),
                              ),
                              crownOverlay,
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isOccupied
                            ? (uName.length > 11
                                ? '${uName.substring(0, 11)}...'
                                : uName)
                            : "${index + 1}",
                        style: TextStyle(
                          fontSize: 10,
                          color: isOccupied ? Colors.white : Colors.white38,
                          fontWeight:
                              isOccupied ? FontWeight.bold : FontWeight.normal,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }

            // সুইচ কেস লেআউট রেন্ডার অংশ
            switch (currentLayoutItemCount) {
              case 101:
                return Column(
                  children: [
                    _youtubeManager.buildYouTubePlayerWidgetWithStream(
                      context,
                      (fn) => setState(fn),
                      roomDatabaseStream,
                      widget.roomId,
                      (selectedUrl) {
                        FirebaseDatabase.instance
                            .ref('rooms/${widget.roomId}/youtube')
                            .set({
                          'videoUrl': selectedUrl,
                          'position': 0.0,
                          'isPlaying': true,
                        });
                      },
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: InkWell(
                        onTap: () {
                          _youtubeManager.showYouTubeSearchModal(context,
                              (selectedUrl) {
                            FirebaseDatabase.instance
                                .ref('rooms/${widget.roomId}/youtube')
                                .set({
                              'videoUrl': selectedUrl,
                              'position': 0.0,
                              'isPlaying': true,
                            });
                            if (mounted) {
                              setState(() {
                                _youtubeManager.initializeYouTubePlayer(
                                    selectedUrl,
                                    0.0,
                                    true,
                                    (fn) => setState(fn),
                                    widget.roomId);
                              });
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 40,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.purpleAccent, Colors.deepPurple],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purpleAccent.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Search & Play Your Favorite Video",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(
                              5,
                              (index) => Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: Center(
                                    child: SizedBox(
                                      width: 70.0,
                                      height: 80.0,
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: dynamicItemBuilder(
                                          context,
                                          index,
                                          seatSize: 75.0,
                                          avatarSize: 55.0,
                                          frameSize: 90.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(
                              5,
                              (index) => Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: Center(
                                    child: SizedBox(
                                      width: 70.0,
                                      height: 80.0,
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: dynamicItemBuilder(
                                          context,
                                          index + 5,
                                          seatSize: 75.0,
                                          avatarSize: 55.0,
                                          frameSize: 90.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

              case 2:
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      2,
                      (index) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Center(
                            child: SizedBox(
                              width: 150.0,
                              height: 170.0,
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: dynamicItemBuilder(
                                  context,
                                  index,
                                  seatSize: 150.0,
                                  avatarSize: 85.0,
                                  frameSize: 100.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );

              case 10:
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          5,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: Center(
                                child: SizedBox(
                                  width: 65.0,
                                  height: 75.0,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: dynamicItemBuilder(
                                      context,
                                      index,
                                      seatSize: 65.0,
                                      avatarSize: 60.0,
                                      frameSize: 95.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          5,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: Center(
                                child: SizedBox(
                                  width: 65.0,
                                  height: 75.0,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: dynamicItemBuilder(
                                      context,
                                      index + 5,
                                      seatSize: 65.0,
                                      avatarSize: 60.0,
                                      frameSize: 95.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

              case 12:
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 80.0,
                            height: 90.0,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: _buildRoyalChairSeat(
                                isHost: true,
                                width: 80.0,
                                height: 90.0,
                                child: dynamicItemBuilder(
                                  context,
                                  0,
                                  seatSize: 80.0,
                                  avatarSize: 55.0,
                                  frameSize: 90.0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          SizedBox(
                            width: 80.0,
                            height: 90.0,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: _buildRoyalChairSeat(
                                isHost: true,
                                width: 80.0,
                                height: 90.0,
                                child: dynamicItemBuilder(
                                  context,
                                  1,
                                  seatSize: 80.0,
                                  avatarSize: 55.0,
                                  frameSize: 90.0,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          5,
                          (index) => SizedBox(
                            width: 65.0,
                            height: 75.0,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: _buildRoyalChairSeat(
                                isHost: false,
                                isBottomRow: false,
                                width: 65.0,
                                height: 75.0,
                                child: dynamicItemBuilder(
                                  context,
                                  index + 2,
                                  seatSize: 65.0,
                                  avatarSize: 60.0,
                                  frameSize: 95.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          5,
                          (index) => SizedBox(
                            width: 65.0,
                            height: 75.0,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: _buildRoyalChairSeat(
                                isHost: false,
                                isBottomRow: true,
                                width: 65.0,
                                height: 75.0,
                                child: dynamicItemBuilder(
                                  context,
                                  index + 7,
                                  seatSize: 65.0,
                                  avatarSize: 60.0,
                                  frameSize: 95.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

              case 18:
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          5,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Center(
                                child: SizedBox(
                                  width: 65.0,
                                  height: 75.0,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: dynamicItemBuilder(
                                      context,
                                      index,
                                      seatSize: 65.0,
                                      avatarSize: 38.0,
                                      frameSize: 95.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          5,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Center(
                                child: SizedBox(
                                  width: 65.0,
                                  height: 75.0,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: dynamicItemBuilder(
                                      context,
                                      index + 5,
                                      seatSize: 65.0,
                                      avatarSize: 38.0,
                                      frameSize: 95.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          5,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Center(
                                child: SizedBox(
                                  width: 65.0,
                                  height: 75.0,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: dynamicItemBuilder(
                                      context,
                                      index + 10,
                                      seatSize: 65.0,
                                      avatarSize: 38.0,
                                      frameSize: 95.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

              case 20:
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 20,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      childAspectRatio: 0.8,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 6,
                    ),
                    itemBuilder: (context, index) => SizedBox(
                      width: 50.0,
                      height: 60.0,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: dynamicItemBuilder(
                          context,
                          index,
                          seatSize: 50.0,
                          avatarSize: 30.0,
                          frameSize: 70.0,
                        ),
                      ),
                    ),
                  ),
                );

              default:
                return const SizedBox.shrink();
            }
          },
        );
      },
    );
  }

  Widget _buildRoyalChairSeat({
    required bool isHost,
    bool isBottomRow = false, // ✅ নিচের সারির (index 7..11) জন্য আলাদা ফ্ল্যাগ
    required double width,
    required double height,
    required Widget child,
  }) {
    final String chairAsset = isHost
        ? 'assets/images/seat_host.webp'
        : 'assets/images/seat_member.webp';

    // =========================================================================
    // 🎯 [১] চেয়ার ডানে-বামে (চওড়া) বড়-ছোট করার কন্ট্রোল:
    // 👉 মান বাড়ালে চওড়া হবে, কমালে চিকন/ছোট হবে।
    // =========================================================================
    final double chairScaleWidth = isHost
        ? 1.60 // হোস্ট সিট (index 0, 1)
        : (isBottomRow
            ? 1.60 // নিচের সারি (index 7..11) - আলাদা কন্ট্রোল
            : 1.60); // ওপরের মেম্বার সারি (index 2..6)

    // =========================================================================
    // 🎯 [২] চেয়ার লম্বায় (উচ্চতায়) বড়-ছোট করার কন্ট্রোল:
    // 👉 মান বাড়ালে লম্বায় বড় হবে, কমালে ছোট হবে।
    // =========================================================================
    final double chairScaleHeight = isHost
        ? 1.40 // হোস্ট সিট (index 0, 1)
        : (isBottomRow
            ? 1.70 // নিচের সারি (index 7..11) - আলাদা কন্ট্রোল
            : 1.70); // ওপরের মেম্বার সারি (index 2..6)

    // =========================================================================
    // 🎯 [৩] চেয়ার ওপরে-নিচে নেওয়ার কন্ট্রোল:
    // 👉 ওপরে উঠাতে প্লাস (+) মান বাড়ান, নিচে নামাতে মাইনাস (-) মান দিন বা কমান।
    // =========================================================================
    final double chairBottomOffset = isHost
        ? 18.0 // হোস্ট সিট (index 0, 1)
        : (isBottomRow
            ? -1.0 // নিচের সারি (index 7..11) - আলাদা কন্ট্রোল
            : 10.0); // ওপরের মেম্বার সারি (index 2..6)

    // =========================================================================
    // 🎯 [৪] ইউজারের প্রোফাইল/সিট (`child`) ওপরে-নিচে করার কন্ট্রোল:
    // 👉 ওপরে নিতে মাইনাস (-) দিন, নিচে নামাতে প্লাস (+) দিন।
    // =========================================================================
    final double userTopOffset = isHost ? -2.0 : 0.0;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // ১. রাজকীয় ৩ডি চেয়ার ইমেজ
          Positioned(
            bottom: chairBottomOffset,
            child: IgnorePointer(
              child: Transform.scale(
                scaleX: chairScaleWidth,
                scaleY: chairScaleHeight,
                child: SizedBox(
                  width: width,
                  height: height * 0.85,
                  child: Image.asset(
                    chairAsset,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),

          // ২. ইউজারের প্রোফাইল / সিট উইজেট
          Positioned(
            top: userTopOffset,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionArea() {
    // সমস্ত বাটনের জন্য নির্দিষ্ট সাইজ (সমান রাখার জন্য)
    final double buttonSize = 42.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          // ১. ইমোজি বাটন 😄 (অন্যান্য বাটনের ডিজাইনের সাথে সামঞ্জস্যপূর্ণ)
          GestureDetector(
            onTap: () async {
              if (currentSeatIndex < 0 || currentSeatIndex > 19) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Take seat first")));
                return;
              }

              int mySeatIndex = currentSeatIndex;

             EmojiHandler.showPicker(
                context: context,
                seatIndex: mySeatIndex,
                onEmojiSelected: (index, url) async {
                  final String currentAuthUid =
                      FirebaseAuth.instance.currentUser?.uid ?? "";
                  final String pathStr =
                      'rooms/${widget.roomId}/active_emojis/$index';

                  debugPrint(
                      '😄 [EMOJI_PICKED] roomId=${widget.roomId} | seatIndex=$index | url=$url | authUid=$currentAuthUid');

                  try {
                    DatabaseReference emojiRef =
                        FirebaseDatabase.instance.ref(pathStr).push();

                    debugPrint(
                        '📤 [EMOJI_SENDING] pushKey=${emojiRef.key} -> $pathStr');

                    await emojiRef.set({
                      'currentEmoji': url,
                      'emojiTime': ServerValue.timestamp,
                      'senderId': currentAuthUid,
                    });

                    debugPrint(
                        '✅ [EMOJI_SENT_OK] active_emojis written | key=${emojiRef.key}');

                    await FirebaseDatabase.instance
                        .ref('rooms/${widget.roomId}/seats/$index')
                        .update({
                      'currentEmoji': url,
                      'emojiTime': ServerValue.timestamp,
                    });

                    debugPrint(
                        '✅ [EMOJI_SEAT_UPDATED] seats/$index updated');

                    Future.delayed(const Duration(seconds: 7), () {
                      debugPrint(
                          '🗑️ [EMOJI_AUTO_REMOVE] removing key=${emojiRef.key}');
                      emojiRef.remove().catchError(
                          (e) => debugPrint('❌ [EMOJI_REMOVE_ERR] $e'));
                      FirebaseDatabase.instance
                          .ref('rooms/${widget.roomId}/seats/$index')
                          .child('currentEmoji')
                          .remove()
                          .catchError((_) {});
                    });
                  } catch (e, st) {
                    debugPrint('❌ [EMOJI_SEND_FAIL] $e\n$st');
                  }
                },
              );
            },
            child: Container(
              width: buttonSize,
              height: buttonSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF2A1B4E).withOpacity(0.9),
                    const Color(0xFF1A1A2E),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      const Color.fromARGB(255, 250, 143, 2).withOpacity(0.7),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_emotions_outlined,
                color: Color.fromARGB(255, 250, 143, 2),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // ২. রুম সাউন্ড অন/অফ বাটন 🔊 (প্রথমে)
          StatefulBuilder(
            builder: (context, setButtonState) {
              return GestureDetector(
                onTap: () {
                  setButtonState(() {
                    isRoomMuted = !isRoomMuted;
                  });
                  _agoraManager.muteAllRemoteAudio(isRoomMuted);
                },
                child: Container(
                  width: buttonSize,
                  height: buttonSize,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF2A1B4E).withOpacity(0.9),
                        const Color(0xFF1A1A2E),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isRoomMuted
                          ? Colors.redAccent.withOpacity(0.6)
                          : const Color(0xFFFFD700).withOpacity(0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(
                    isRoomMuted ? Icons.volume_off : Icons.volume_up,
                    color: isRoomMuted
                        ? Colors.redAccent
                        : const Color(0xFFFFD700),
                    size: 20,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),

          // ৩. মাইক কন্ট্রোল বাটন 🎤
          StatefulBuilder(
            builder: (context, setButtonState) {
              return GestureDetector(
                onTap: () async {
                  if (currentSeatIndex == -1) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Take seat First👆!")),
                    );
                    return;
                  }
                  try {
                    HapticFeedback.lightImpact();
                  } catch (_) {}

                  bool newMicState =
                      !isMicOn; // true মানে মাইক অন, false মানে মিউট

                  setButtonState(() {
                    isMicOn = newMicState;
                    if (!newMicState &&
                        currentSeatIndex >= 0 &&
                        currentSeatIndex < seats.length) {
                      seats[currentSeatIndex]["isTalking"] = false;
                    }
                  });

                  try {
                    if (newMicState) {
                      // 🔥 আনমিউট করার সময়: প্রথমে ব্রডকাস্টার মোড এবং ট্র্যাক পাবলিশ নিশ্চিত করা, তারপর ভলিউম ১০০ করা
                      await _agoraManager.becomeBroadcaster();
                      await _agoraManager
                          .toggleMic(false); // false মানে মিউট নয় (অন)
                      await _agoraManager.engine
                          .adjustRecordingSignalVolume(100);
                    } else {
                      // 🔥 মিউট করার সময়: রেকর্ডিং ভলিউম ০ করে দেওয়া (যাতে মিউজিক বা অন্য লজিক ঠিক থাকে)
                      await _agoraManager.engine.adjustRecordingSignalVolume(0);
                      await _agoraManager.toggleMic(true); // true মানে মিউট
                    }

                    // ফায়ারবেসে সিটের মাইক স্ট্যাটাস আপডেট
                    if (currentSeatIndex != -1) {
                      await FirebaseDatabase.instance
                          .ref('rooms/${widget.roomId}/seats/$currentSeatIndex')
                          .update({'isMicOn': newMicState});
                    }
                  } catch (e) {
                    setButtonState(() {
                      isMicOn = !newMicState;
                    });
                  }
                },
                child: Container(
                  width: buttonSize,
                  height: buttonSize,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF2A1B4E).withOpacity(0.9),
                        const Color(0xFF1A1A2E),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isMicOn
                          ? Colors.greenAccent.withOpacity(0.6)
                          : Colors.redAccent.withOpacity(0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(
                    isMicOn ? Icons.mic : Icons.mic_off,
                    color: isMicOn ? Colors.greenAccent : Colors.redAccent,
                    size: 20,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),

          // ৪. মেসেজ ইনপুট বাটন ✉️ (তৃতীয় - সাইজ ও ডিজাইন ফিক্সড)
          GestureDetector(
            onTap: () {
              _showChatInputBottomSheet();
            },
            child: Container(
              width: buttonSize,
              height: buttonSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF2A1B4E).withOpacity(0.9),
                    const Color(0xFF1A1A2E),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      const Color.fromARGB(191, 246, 215, 19).withOpacity(0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.mail_outline,
                color: Color.fromARGB(191, 246, 215, 19),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // ৫. আকর্ষণীয় গিফট বক্স ডিজাইন এনিমেটেড গিফট বাটন 🎁 (চতুর্থ/শেষে)
          Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFD700),
                  Color(0xFFFF8C00),
                  Color(0xFF9400D3)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.8),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withOpacity(0.5),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Center(
              child: _buildAnimatedGiftButton(),
            ),
          ),
        ],
      ),
    );
  }

  void _showChatInputBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // ✅ ট্রানজিশন এনিমেশন ফাস্ট ও ঠিক রাখা হলো
      transitionAnimationController: AnimationController(
        vsync: Navigator.of(context),
        duration: const Duration(milliseconds: 200),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Row(
            children: [
              // --- ১. গ্যালারি থেকে ইমেজ সেন্ড করার বাটন (ভিআইপি চেকসহ) ---
              IconButton(
                icon: const Icon(Icons.image, color: Colors.cyanAccent),
                onPressed: () async {
                  final currentUser = FirebaseAuth.instance.currentUser;
                  final String authUID = currentUser?.uid ?? "";
                  if (authUID.isEmpty) return;

                  // ফায়ারস্টোর থেকে বর্তমান ইউজারের ডাটা ফেচ করে ভিআইপি চেক করা
                  var userQuery = await FirebaseFirestore.instance
                      .collection('users')
                      .where('authUID', isEqualTo: authUID)
                      .limit(1)
                      .get();

                  if (userQuery.docs.isEmpty) return;

                  var myData = userQuery.docs.first.data();

                  int vipXp = myData['vip_xp'] ?? myData['xp'] ?? 0;
                  int vipExpiry = myData['vipExpiry'] ?? 0;
                  int currentTime = DateTime.now().millisecondsSinceEpoch;

                  int vipLevel = 0;
                  if (!(vipExpiry != 0 && currentTime > vipExpiry)) {
                    if (vipXp >= 65000) {
                      vipLevel = 8;
                    } else if (vipXp >= 60000) {
                      vipLevel = 7;
                    } else if (vipXp >= 38000) {
                      vipLevel = 6;
                    } else if (vipXp >= 28000) {
                      vipLevel = 5;
                    } else if (vipXp >= 18000) {
                      vipLevel = 4;
                    } else if (vipXp >= 14000) {
                      vipLevel = 3;
                    } else if (vipXp >= 8000) {
                      vipLevel = 2;
                    } else if (vipXp >= 3500) {
                      vipLevel = 1;
                    }
                  }

                  // যদি ইউজার ভিআইপি না হয় (vipLevel <= 0)
                  if (vipLevel <= 0) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Only VIP users can send images"),
                          backgroundColor: Colors.red,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                    return;
                  }

                  // ভিআইপি হলে শিট বন্ধ করে ইমেজ পিকার কল করা হবে
                  if (Navigator.canPop(context)) Navigator.pop(context);
                  await RoomImagePickerService.pickAndSendImage(
                      roomId: widget.roomId);
                },
              ),
              const SizedBox(width: 4),

              // --- ২. টেক্সট লেখার ফিল্ড ---
              Expanded(
                child: TextField(
                  controller: _messageController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Say something...",
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                ),
              ),

              // --- ৩. সেন্ড বাটন ---
              IconButton(
                icon: const Icon(Icons.send, color: Colors.pinkAccent),
                onPressed: () async {
                  String msgText = _messageController.text.trim();
                  if (msgText.isEmpty) return;

                  // ইনপুট ক্লিয়ার করা এবং শিট বন্ধ করা
                  _messageController.clear();
                  if (Navigator.canPop(context)) Navigator.pop(context);

                  // ব্যাকগ্রাউন্ডে ফায়ারবেসে মেসেজ পাঠানো
                  final currentUser = FirebaseAuth.instance.currentUser;
                  final String authUID = currentUser?.uid ?? "";
                  if (authUID.isEmpty) return;

                  // ১. প্রথমে ফায়ারস্টোর থেকে ইউজারের সঠিক ডকুমেন্ট ও ডাটা ফেচ করা
                  var userQuery = await FirebaseFirestore.instance
                      .collection('users')
                      .where('authUID', isEqualTo: authUID)
                      .limit(1)
                      .get();

                  String finalName = currentUser?.displayName ?? "User";
                  String finalImage = currentUser?.photoURL ?? "";
                  String finalSenderId = authUID;

                  Map<String, dynamic> uData = {};

                  if (userQuery.docs.isNotEmpty) {
                    var userDoc = userQuery.docs.first;
                    uData = userDoc.data();
                    finalName = uData['name'] ?? finalName;
                    finalImage = uData['profilePic'] ?? finalImage;
                    finalSenderId = userDoc.id; // সঠিক ইউজার আইডি
                  }

                  // ২. মেসেজ কালেকশনে ভিআইপি, প্রিমিয়াম ও এজেন্সি ফিল্ডসহ সঠিক ডাটা সেভ করা
                  await FirebaseFirestore.instance
                      .collection('rooms')
                      .doc(widget.roomId)
                      .collection('messages')
                      .add({
                    'userName': finalName,
                    'profilePic': finalImage,
                    'text': msgText,
                    'type': 'text',
                    'senderId': finalSenderId,
                    // 🛠️ ডাটাবেজের ফিল্ডগুলোর সাথে হুবহু মিলিয়ে এখানে পাস করা হলো
                    'vip_xp': uData['vip_xp'] ?? 0,
                    'vip_expiry': uData['vip_expiry'] ?? 0,
                    'hasPremiumCard': uData['hasPremiumCard'] ?? false,
                    'isAgent': uData['isAgent'] ?? false,
                    'agencyId': uData['agencyId'],
                    'totalActiveXp': uData['totalActiveXp'] ?? 0,
                    'totalGiftXp': uData['totalGiftXp'] ?? 0,
                    'isVerified': uData['isVerified'] ?? false,
                    'isOfficial': uData['isOfficial'] ?? false,
                    'timestamp': FieldValue.serverTimestamp(),
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void sendInvite(String userId, String userName, {String authUid = ""}) {
    if (userId.isEmpty && authUid.isEmpty) {
      return;
    }

    RoomInviteService.sendSeatInvite(
      roomId: widget.roomId,
      targetUserId: userId,
      targetAuthUid: authUid,
      targetUserName: userName,
      inviterName: ownerName.isNotEmpty ? ownerName : "Host",
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Invitation sent to $userName 🎙️"),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ✉️ মেসেজ রো উইজেট (ক্রাউন, ডাইনামিক ইমেজ লেভেল, ভিআইপি, প্রিমিয়াম, এজেন্সি, ভেরিফাইড এবং অফিসিয়াল ব্যাজ সহ)
  Widget _buildMessageRow({
    required BuildContext context,
    required Map<String, dynamic> msg,
  }) {
    String uId = msg['senderId'] ?? msg['uId'] ?? '';
    String senderName = msg['name'] ?? msg['userName'] ?? "User";
    String senderImage = msg['profilePic'] ?? msg['senderImage'] ?? "";
    String messageText = msg['text'] ?? msg['message'] ?? "";

    // 🛠️ লেভেল এবং ভিআইপি ডাটা এক্সট্রাক্ট করা
    int activeXp =
        msg['totalActiveXp'] ?? msg['activeXp'] ?? msg['active_xp'] ?? 0;
    int giftXp = msg['totalGiftXp'] ?? msg['giftXp'] ?? msg['gift_xp'] ?? 0;

    // ভিআইপি এক্সপি এবং এক্সপায়ারি ফেচ করা
    int userXp = msg['vip_xp'] ?? msg['vipXp'] ?? 0;
    int userExpiry = msg['vip_expiry'] ?? msg['vipExpiry'] ?? 0;
    int currentTime = DateTime.now().millisecondsSinceEpoch;

    // ভিআইপি লেভেল ক্যালকুলেশন লজিক
    int getCalculatedVipLevel() {
      if (userExpiry != 0 && currentTime > userExpiry) {
        return 0;
      }
      if (userXp >= 65000) return 8;
      if (userXp >= 60000) return 7;
      if (userXp >= 38000) return 6;
      if (userXp >= 28000) return 5;
      if (userXp >= 18000) return 4;
      if (userXp >= 14000) return 3;
      if (userXp >= 8000) return 2;
      if (userXp >= 3500) return 1;
      return 0;
    }

    int vipLevel = msg['vipLevel'] ?? msg['vip'] ?? getCalculatedVipLevel();
    bool hasVip = vipLevel > 0;

    // প্রিমিয়াম কার্ড এবং এজেন্সি চেক
    bool hasPremiumCard =
        msg['hasPremiumCard'] == true || msg['isPremium'] == true;
    bool isAgent = msg['isAgent'] == true ||
        msg['agencyId'] != null ||
        msg['isAgency'] == true;

    // 🔍 ভেরিফাইড এবং অফিসিয়াল চেক
    bool isVerified = msg['isVerified'] == true;
    bool isOfficial = msg['isOfficial'] == true;

    // --- Active Level Calculation ---
    int activeLevel = 1;
    int activeReqXp = 8000;
    int remActiveXp = activeXp;
    while (remActiveXp >= activeReqXp && activeLevel < 50) {
      remActiveXp -= activeReqXp;
      activeLevel++;
      activeReqXp += 2000;
    }
    if (activeLevel >= 50) activeLevel = 50;

    // --- Gift Level Calculation ---
    int giftLevel = 1;
    int giftReqXp = 8000;
    int remGiftXp = giftXp;
    while (remGiftXp >= giftReqXp && giftLevel < 50) {
      remGiftXp -= giftReqXp;
      giftLevel++;
      giftReqXp += 2000;
    }
    if (giftLevel >= 50) giftLevel = 50;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 🖼️ প্রোফাইল পিকচার (ক্লিক করলে সিট ইনভাইট পাঠানো হবে)
          GestureDetector(
            onTap: () {
              if (uId.isEmpty) {
                return;
              }
              sendInvite(uId, senderName);
            },
            child: CircleAvatar(
              radius: 11,
              backgroundColor: Colors.white10,
              backgroundImage:
                  senderImage.isNotEmpty ? NetworkImage(senderImage) : null,
              child: senderImage.isEmpty
                  ? const Icon(Icons.person, size: 13, color: Colors.white24)
                  : null,
            ),
          ),
          const SizedBox(width: 5),

          // ✉️ গ্লাস মেসেজ ফ্রেম
          Flexible(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(10),
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                      bottomRight: Radius.circular(10),
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.15),
                      width: 0.6,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ✍️ ইউজারনেম এবং নামের পাশে ভেরিফাইড ও অফিসিয়াল ব্যাজ
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _messageController.text = "@$senderName ";
                                _messageController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(
                                      offset: _messageController.text.length),
                                );
                              });

                              _showChatInputBottomSheet();
                            },
                            child: Text(
                              senderName,
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9.5),
                            ),
                          ),

                          // ✅ Verified Badge (নামের পাশে)
                          if (isVerified) ...[
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.verified,
                              color: Color(0xFF00FBFF),
                              size: 10,
                            ),
                          ],

                          // 🌟 Official Badge (নামের পাশে)
                          if (isOfficial) ...[
                            const SizedBox(width: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 3, vertical: 0.2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Colors.amber, Colors.orangeAccent],
                                ),
                                borderRadius: BorderRadius.circular(2.5),
                              ),
                              child: const Text(
                                "OFFICIAL",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 6.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),

                      // 🏷️ ব্যাজগুলোর রো (ক্রাউন, অ্যাক্টিভ লেভেল, গিফট লেভেল, ভিআইপি, প্রিমিয়াম, এজেন্সি)
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // 👑 ক্রাউন ব্যাজ (VIP বা লেভেলের আগে শো করবে)
                          Builder(
                            builder: (context) {
                              int crownXp = msg['vip_xp'] ?? msg['vipXp'] ?? 0;
                              int crownLvl = crownXp >= 120000
                                  ? 6
                                  : crownXp >= 85000
                                      ? 5
                                      : crownXp >= 65000
                                          ? 4
                                          : crownXp >= 45000
                                              ? 3
                                              : crownXp >= 25000
                                                  ? 2
                                                  : crownXp >= 12000
                                                      ? 1
                                                      : 0;

                              final Map<int, String> localCrownBadges = {
                                1: 'assets/images/crown/crown1.webp',
                                2: 'assets/images/crown/crown2.webp',
                                3: 'assets/images/crown/crown3.webp',
                                4: 'assets/images/crown/crown4.webp',
                                5: 'assets/images/crown/crown5.webp',
                                6: 'assets/images/crown/crown6.webp',
                              };

                              String crownPath =
                                  localCrownBadges[crownLvl] ?? '';

                              if (crownLvl == 0 || crownPath.isEmpty) {
                                return const SizedBox.shrink();
                              }

                              return Image.asset(
                                crownPath,
                                width: 22,
                                height: 22,
                                fit: BoxFit.contain,
                                errorBuilder: (c, e, s) =>
                                    const SizedBox.shrink(),
                              );
                            },
                          ),

                          // ❤️ Active Level Image Badge (পুরনো টেক্সট বাদ দিয়ে ডাইনামিক ইমেজ ব্যাজ)
                          SizedBox(
                            width: 50,
                            height: 24,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: DynamicLevelBadgeView(
                                level: activeLevel,
                                isGift: false,
                              ),
                            ),
                          ),

                          // 🌸 Gift Level Image Badge (পুরনো টেক্সট বাদ দিয়ে ডাইনামিক ইমেজ ব্যাজ)
                          SizedBox(
                            width: 50,
                            height: 24,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: DynamicLevelBadgeView(
                                level: giftLevel,
                                isGift: true,
                              ),
                            ),
                          ),

                          // ⭐ VIP Badge
                          if (hasVip && getVipBadge(vipLevel).isNotEmpty)
                            Image.asset(
                              getVipBadge(vipLevel),
                              width: 24,
                              height: 24,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox.shrink(),
                            ),

                          // 💎 Premium Card Badge (অরজিনাল অ্যাসেট ইমেজ সহ)
                          if (hasPremiumCard)
                            Image.asset(
                              premiumBadgePath,
                              width: 24,
                              height: 24,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox.shrink(),
                            ),
                          // 🛡️ Agency Badge
                          if (isAgent)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 0.8),
                              decoration: BoxDecoration(
                                color: Colors.blueAccent,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                "AGENCY",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 7,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),

                      // 💬 মেসেজ টেক্সট
                      Text(
                        messageText,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isOpeningGiftSheet = false;

// গিফট বাটন উইজেট (স্থির, নিরাপদ এবং অপ্টিমাইজড)
  Widget _buildAnimatedGiftButton() {
    return IconButton(
      constraints: const BoxConstraints(),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      icon: const Icon(Icons.card_giftcard, color: Colors.pinkAccent, size: 22),
      onPressed: () async {
        if (_isOpeningGiftSheet) return;

        final String currentAuthUID =
            FirebaseAuth.instance.currentUser?.uid ?? "";
        if (currentAuthUID.isEmpty) return;

        _isOpeningGiftSheet = true;

        int currentBalance = myDiamonds;
        String senderName = "User";
        String senderImgUrl = "";
        String senderDocID = "";

        // 🛠️ ব্যাজ ও লেভেলের ভেরিয়েবলগুলো এখানে ডিক্লেয়ার করা হলো
        int senderVipXp = 0;
        int senderVipExpiry = 0;
        int senderTotalActiveXp = 0;
        int senderTotalGiftXp = 0;
        bool senderHasPremiumCard = false;
        bool senderIsAgent = false;
        bool senderIsVerified = false;
        bool senderIsOfficial = false;

        // মেমোরিতে থাকা currentUserData থাকলে সাথে সাথে প্রাথমিক মান নেওয়া
        if (currentUserData.isNotEmpty) {
          currentBalance =
              (currentUserData['diamonds'] ?? currentBalance).toInt();
          senderName =
              currentUserData['name'] ?? currentUserData['userName'] ?? "User";
          senderImgUrl = currentUserData['profilePic'] ??
              currentUserData['image'] ??
              currentUserData['userImage'] ??
              "";
          senderDocID =
              (currentUserData['uID'] ?? currentUserData['id'] ?? myuID)
                  .toString();
          senderVipXp = (currentUserData['vip_xp'] ?? 0).toInt();
          senderVipExpiry = (currentUserData['vip_expiry'] ?? 0).toInt();
          senderTotalActiveXp = (currentUserData['totalActiveXp'] ??
                  currentUserData['active_xp'] ??
                  0)
              .toInt();
          senderTotalGiftXp = (currentUserData['totalGiftXp'] ??
                  currentUserData['gift_xp'] ??
                  0)
              .toInt();
          senderHasPremiumCard = currentUserData['hasPremiumCard'] ??
              currentUserData['isPremium'] ??
              false;
          senderIsAgent = currentUserData['isAgent'] ?? false;
          senderIsVerified = currentUserData['isVerified'] ?? false;
          senderIsOfficial = currentUserData['isOfficial'] ?? false;
        }

        try {
          // ১. নিজের তথ্য এবং ব্যালেন্স আনা (লিমিট ১ দিয়ে অপ্টিমাইজড)
          var userQuery = await FirebaseFirestore.instance
              .collection('users')
              .where('authUID', isEqualTo: currentAuthUID)
              .limit(1)
              .get();

          if (userQuery.docs.isNotEmpty) {
            final doc = userQuery.docs.first;
            final data = doc.data();
            currentUserData = Map<String, dynamic>.from(data);
            senderDocID = doc.id;
            currentBalance = (data['diamonds'] ?? 0).toInt();
            senderName = data['name'] ?? data['userName'] ?? "User";
            senderImgUrl =
                data['profilePic'] ?? data['image'] ?? data['userImage'] ?? "";

            senderVipXp = (data['vip_xp'] ?? 0).toInt();
            senderVipExpiry = (data['vip_expiry'] ?? 0).toInt();
            senderTotalActiveXp =
                (data['totalActiveXp'] ?? data['active_xp'] ?? 0).toInt();
            senderTotalGiftXp =
                (data['totalGiftXp'] ?? data['gift_xp'] ?? 0).toInt();
            senderHasPremiumCard =
                data['hasPremiumCard'] ?? data['isPremium'] ?? false;
            senderIsAgent = data['isAgent'] ?? false;
            senderIsVerified = data['isVerified'] ?? false;
            senderIsOfficial = data['isOfficial'] ?? false;

            if (mounted) {
              setState(() {
                myDiamonds = currentBalance;
              });
            }
          }

          if (!context.mounted || !mounted) return;

          await showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (sheetContext) => GiftBottomSheet(
              roomId: widget.roomId,
              diamondBalance: currentBalance,
              currentSeats: List.from(seats),
              onGiftSend: (gift, count, target) async {
                String giftImg = (gift['lottieUrl'] ??
                        gift['lottie'] ??
                        gift['animationUrl'] ??
                        gift['image'] ??
                        gift['icon'] ??
                        "")
                    .toString()
                    .trim();

                // 🎬 ভিডিও গিফট URL বের করা (বিভিন্ন ফিল্ড নাম বা .mp4/.mov/.webm চেক সহ)
                String resolvedVideoUrl = (gift['videoUrl'] ??
                        gift['video_url'] ??
                        gift['video'] ??
                        gift['mp4Url'] ??
                        gift['giftVideo'] ??
                        "")
                    .toString()
                    .trim();

                final String lowerImg = giftImg.toLowerCase();
                if (resolvedVideoUrl.isEmpty &&
                    (lowerImg.endsWith('.mp4') ||
                        lowerImg.endsWith('.mov') ||
                        lowerImg.endsWith('.webm') ||
                        lowerImg.contains('.mp4?'))) {
                  resolvedVideoUrl = giftImg;
                  giftImg = "";
                }

                final bool isVideoGift = resolvedVideoUrl.isNotEmpty;

                debugPrint(
                    '🎁 [GIFT_ON_SEND] name=${gift['name']} | isVideo=$isVideoGift | videoUrl=$resolvedVideoUrl | img=$giftImg');

                List resolvedReceivers = [];
                final seenReceiverIds = Set.from([]);

                void addReceiver(Map item) {
                  final String id =
                      (item['uID'] ?? item['userId'] ?? item['id'] ?? '')
                          .toString()
                          .trim();
                  final String name =
                      (item['name'] ?? item['userName'] ?? 'User')
                          .toString()
                          .trim();
                  final String img = (item['profilePic'] ??
                          item['image'] ??
                          item['userImage'] ??
                          '')
                      .toString();
                  if (id.isEmpty || seenReceiverIds.contains(id)) return;
                  seenReceiverIds.add(id);
                  resolvedReceivers.add({
                    'id': id,
                    'name': name.isEmpty ? 'User' : name,
                    'image': img,
                    'raw': item,
                  });
                }

                final List occupiedSeatItems = seats.where((s) {
                  if (s is! Map) return false;
                  final bool occ = s['isOccupied'] == true;
                  final String uid =
                      (s['uID'] ?? s['userId'] ?? '').toString().trim();
                  return occ || uid.isNotEmpty;
                }).toList();

                if (target == "All Mic") {
                  for (final s in occupiedSeatItems) {
                    addReceiver(Map.from(s));
                  }
                } else if (target == "All Room") {
                  for (final s in occupiedSeatItems) {
                    addReceiver(Map.from(s));
                  }
                } else {
                  final List targetNames = target
                      .split(',')
                      .map((e) => e.trim().toLowerCase())
                      .where((e) => e.isNotEmpty)
                      .toList();

                  for (final s in seats) {
                    if (s is! Map) continue;
                    final String sName = (s['userName'] ?? s['name'] ?? '')
                        .toString()
                        .trim()
                        .toLowerCase();
                    final String sUid =
                        (s['uID'] ?? s['userId'] ?? '').toString().trim();
                    if (targetNames.contains(sName) ||
                        targetNames.contains(sUid.toLowerCase())) {
                      addReceiver(Map.from(s));
                    }
                  }
                }

                String receiverImgUrl = resolvedReceivers.isNotEmpty
                    ? (resolvedReceivers.first['image'] ?? '')
                    : "";
                String receiverDocID = "";
                if (target == "All Room" || target == "All Mic") {
                  receiverDocID = target;
                } else if (resolvedReceivers.isNotEmpty) {
                  receiverDocID = resolvedReceivers.first['id'] ?? "";
                } else {
                  var targetSeat = seats.firstWhere(
                    (s) =>
                        s is Map &&
                        (s['userName'] == target || s['name'] == target),
                    orElse: () => {},
                  );
                  if (targetSeat is Map && targetSeat.isNotEmpty) {
                    receiverImgUrl = targetSeat['profilePic'] ??
                        targetSeat['userImage'] ??
                        "";
                    receiverDocID =
                        (targetSeat['uID'] ?? targetSeat['userId'] ?? "")
                            .toString();
                  }
                }

                // ৩. ট্রানজেকশন শুরু
                int unitPrice = (gift['price'] ?? 0) is int
                    ? gift['price'] as int
                    : int.tryParse(gift['price'].toString()) ?? 0;

                int recipientCount = 1;
                if (target == "All Mic") {
                  recipientCount = occupiedSeatItems.isNotEmpty
                      ? occupiedSeatItems.length
                      : 1;
                } else if (target == "All Room") {
                  recipientCount = resolvedReceivers.length > 1
                      ? resolvedReceivers.length
                      : 1;
                } else if (resolvedReceivers.length > 1) {
                  recipientCount = resolvedReceivers.length;
                }

                int totalAmount = unitPrice * count * recipientCount;

                final bool isLuckyFlag = gift['isLuckyGift'] == true ||
                    gift['tabType']?.toString().toLowerCase() == 'lucky';
                final String resolvedGiftName =
                    (gift['name'] ?? "Gift").toString();
                final String resolvedComboKey =
                    '${senderDocID}_${gift['id'] ?? resolvedGiftName}';

                String giftType = gift['type']?.toString() ?? '';
                String giftId = gift['id']?.toString() ?? '';
                bool isRingGift =
                    (giftType == 'marriage_ring' || giftId.startsWith('ring_'));

                try {
                  bool isFree =
                      (gift['isFree'] == true) || (gift['expiry'] != null);

                  if (!isFree && currentBalance < totalAmount) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              "পর্যাপ্ত ডায়মন্ড নেই! খরচ: $totalAmount, আছে: $currentBalance"),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                    return;
                  }

                  if (senderDocID.isNotEmpty && receiverDocID.isNotEmpty) {
                    int returnedDiamonds = 0;

                    if (resolvedReceivers.length > 1 &&
                        target != "All Room" &&
                        target != "All Mic") {
                      for (final rec in resolvedReceivers) {
                        final String rId = (rec['id'] ?? '').toString();
                        final String rImg = (rec['image'] ?? '').toString();
                        if (rId.isEmpty) continue;
                        final int ret = await GiftLogicHelper.processGift(
                          senderAuthId: senderDocID,
                          targetAuthId: rId,
                          gift: gift,
                          count: count,
                          roomId: widget.roomId,
                          senderName: senderName,
                          roomOwnerAuthId: widget.ownerId,
                          senderImage: senderImgUrl,
                          receiverImage: rImg,
                          giftName: gift['name'] ?? "Gift",
                        );
                        returnedDiamonds += ret;
                      }
                    } else {
                      returnedDiamonds = await GiftLogicHelper.processGift(
                        senderAuthId: senderDocID,
                        targetAuthId: receiverDocID,
                        gift: gift,
                        count: count,
                        roomId: widget.roomId,
                        senderName: senderName,
                        roomOwnerAuthId: widget.ownerId,
                        senderImage: senderImgUrl,
                        receiverImage: receiverImgUrl,
                        giftName: gift['name'] ?? "Gift",
                      );
                    }

                    final int boxUnitPrice =
                        (gift['boxPrice'] ?? gift['price'] ?? 0) is int
                            ? (gift['boxPrice'] ?? gift['price'] ?? 0) as int
                            : int.tryParse(
                                    (gift['boxPrice'] ?? gift['price'] ?? 0)
                                        .toString()) ??
                                0;
                    final int totalPrice =
                        boxUnitPrice * count * recipientCount;

                    if (!isFree) {
                      final int netSpent = (totalAmount - returnedDiamonds)
                          .clamp(0, currentBalance);
                      currentBalance =
                          (currentBalance - netSpent).clamp(0, 1 << 31);
                      if (mounted) {
                        setState(() {
                          myDiamonds = currentBalance;
                        });
                      }
                    }

                    debugPrint(
                      '🎁 Gift Sent -> price=$totalPrice, isLucky=${gift['isLuckyGift']}, returnedDiamonds=$returnedDiamonds',
                    );

                    if (returnedDiamonds > 0 && mounted) {
                      final snackBar = SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF2A0845),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                              color: Colors.amberAccent, width: 1.2),
                        ),
                        content: Row(
                          children: [
                            const Icon(Icons.diamond,
                                color: Colors.amberAccent, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Lucky Gift Return! You got $returnedDiamonds diamonds back.',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        duration: const Duration(seconds: 3),
                      );

                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(snackBar);
                    }

                    // রুমের এক্সপি আপডেট
                    if (!isFree && totalAmount > 0 && !isRingGift) {
                      await RoomLevelHelper.addXpToRoom(
                          widget.roomId, totalAmount);

                      DocumentReference boxRef = FirebaseFirestore.instance
                          .collection('rooms')
                          .doc(widget.roomId)
                          .collection('room_box')
                          .doc('current_box');

                      await FirebaseFirestore.instance
                          .runTransaction((transaction) async {
                        DocumentSnapshot boxSnapshot =
                            await transaction.get(boxRef);

                        int currentTotal = 0;
                        bool alreadyBlasted = false;

                        if (boxSnapshot.exists) {
                          var data = boxSnapshot.data() as Map<String, dynamic>;
                          currentTotal = data['totalDiamonds'] ?? 0;
                          alreadyBlasted = data['isBlasted'] ?? false;
                        }

                        int newTotal = currentTotal + totalAmount;
                        bool shouldBlast =
                            newTotal >= 100000 && !alreadyBlasted;
                        int updatedTotal =
                            shouldBlast ? (newTotal - 100000) : newTotal;

                        transaction.set(
                            boxRef,
                            {
                              'totalDiamonds': updatedTotal,
                              if (shouldBlast) 'isBlasted': true,
                            },
                            SetOptions(merge: true));
                      });
                    }

                    debugPrint(
                      'PK_GIFT_CALL -> roomId=${widget.roomId}, amount=$totalAmount, isFree=$isFree, isRing=$isRingGift',
                    );

                    await _addNewPkGiftScore(
                      isFree: isFree,
                      isRingGift: isRingGift,
                      totalAmount: totalAmount,
                      giftRoomId: widget.roomId,
                      rivalRoomId: _activePkRivalRoomId,
                    );

                    if (isPKActive && currentPKData != null && !isRingGift) {
                      if (receiverDocID ==
                              currentPKData!['u1']?['uID']?.toString() ||
                          receiverDocID ==
                              currentPKData!['u1']?['userId']?.toString()) {
                        await FirebaseFirestore.instance
                            .collection('rooms')
                            .doc(widget.roomId)
                            .update({
                          'pkData.score1': FieldValue.increment(totalAmount),
                        });
                      } else if (receiverDocID ==
                              currentPKData!['u2']?['uID']?.toString() ||
                          receiverDocID ==
                              currentPKData!['u2']?['userId']?.toString()) {
                        await FirebaseFirestore.instance
                            .collection('rooms')
                            .doc(widget.roomId)
                            .update({
                          'pkData.score2': FieldValue.increment(totalAmount),
                        });
                      }
                    }

                    if (!isFree && totalAmount > 0 && !isRingGift) {
                      final firestore = FirebaseFirestore.instance;
                      int calculatedXp = totalAmount ~/ 700;

                      if (calculatedXp > 0) {
                        await firestore
                            .collection('users')
                            .doc(senderDocID)
                            .update({
                          'totalGiftXp': FieldValue.increment(calculatedXp),
                        });

                        await firestore
                            .collection('users')
                            .doc(receiverDocID)
                            .update({
                          'totalActiveXp': FieldValue.increment(calculatedXp),
                        });
                      }
                    }

                    if (!isFree && totalAmount > 0 && !isRingGift) {
                      int earnedXp = (totalAmount / 300).floor();

                      if (earnedXp > 0) {
                        String senderAuthUid =
                            FirebaseAuth.instance.currentUser?.uid ?? '';

                        if (senderAuthUid.isNotEmpty) {
                          var panelUserQuery = await FirebaseFirestore.instance
                              .collection('users')
                              .where('authUID', isEqualTo: senderAuthUid)
                              .limit(1)
                              .get();

                          if (panelUserQuery.docs.isNotEmpty) {
                            var userDoc = panelUserQuery.docs.first;
                            String senderUserId = userDoc.id;
                            var userData = userDoc.data();

                            String userName = userData['userName'] ?? '';
                            String userImage = userData['userImage'] ?? '';

                            String panelId = '';
                            if (userData.containsKey('teamPanel') &&
                                userData['teamPanel'] is Map) {
                              var teamPanelMap =
                                  userData['teamPanel'] as Map<String, dynamic>;
                              panelId = teamPanelMap['Panel ID'] ??
                                  teamPanelMap['panelId'] ??
                                  '';
                            }

                            if (panelId.isEmpty) {
                              panelId = userData['teamPanelId'] ?? '';
                            }

                            if (panelId.isNotEmpty) {
                              var memberRef = FirebaseFirestore.instance
                                  .collection('team_panels')
                                  .doc(panelId)
                                  .collection('members')
                                  .doc(senderUserId);

                              var memberSnapshot = await memberRef.get();
                              if (memberSnapshot.exists) {
                                await memberRef.update({
                                  'memberXp': FieldValue.increment(earnedXp),
                                });
                              } else {
                                await memberRef.set({
                                  'uID': senderUserId,
                                  'userName': userName,
                                  'profilePic': userImage,
                                  'memberXp': earnedXp,
                                  'isOwner': senderUserId == panelId,
                                }, SetOptions(merge: true));
                              }

                              await FirebaseFirestore.instance
                                  .collection('team_panels')
                                  .doc(panelId)
                                  .update({
                                'teamXp': FieldValue.increment(earnedXp),
                              });
                            }
                          }
                        }
                      }
                    }

                    if (!isFree && totalAmount > 0 && !isRingGift) {
                      int coupleEarnedXp = (totalAmount / 200).floor();

                      if (coupleEarnedXp > 0 &&
                          senderDocID.isNotEmpty &&
                          receiverDocID.isNotEmpty) {
                        try {
                          final firestore = FirebaseFirestore.instance;

                          String senderAuthUID = senderDocID;
                          String receiverAuthUID = receiverDocID;

                          var senderUserDoc = await firestore
                              .collection('users')
                              .doc(senderDocID)
                              .get();
                          if (senderUserDoc.exists &&
                              senderUserDoc.data()!.containsKey('authUID')) {
                            senderAuthUID =
                                senderUserDoc.data()!['authUID'] ?? senderDocID;
                          }

                          var receiverUserDoc = await firestore
                              .collection('users')
                              .doc(receiverDocID)
                              .get();
                          if (receiverUserDoc.exists &&
                              receiverUserDoc.data()!.containsKey('authUID')) {
                            receiverAuthUID =
                                receiverUserDoc.data()!['authUID'] ??
                                    receiverDocID;
                          }

                          var marriageQuery1 = await firestore
                              .collection('marriages')
                              .where('myAuthUID', isEqualTo: senderAuthUID)
                              .where('partnerAuthUID',
                                  isEqualTo: receiverAuthUID)
                              .limit(1)
                              .get();

                          QuerySnapshot? targetMarriageDoc = marriageQuery1;

                          if (marriageQuery1.docs.isEmpty) {
                            var marriageQuery2 = await firestore
                                .collection('marriages')
                                .where('myAuthUID', isEqualTo: receiverAuthUID)
                                .where('partnerAuthUID',
                                    isEqualTo: senderAuthUID)
                                .limit(1)
                                .get();
                            targetMarriageDoc = marriageQuery2;
                          }

                          if (targetMarriageDoc != null &&
                              targetMarriageDoc.docs.isNotEmpty) {
                            var marriageDocRef =
                                targetMarriageDoc.docs.first.reference;
                            var marriageData = targetMarriageDoc.docs.first
                                .data() as Map<String, dynamic>;

                            int currentXp = marriageData['coupleXp'] ?? 0;
                            int currentDiamonds =
                                marriageData['totalDiamonds'] ??
                                    marriageData['coupleDiamonds'] ??
                                    0;

                            await marriageDocRef.update({
                              'coupleXp': currentXp + coupleEarnedXp,
                              'totalDiamonds': currentDiamonds + totalAmount,
                            });
                          }
                        } catch (e) {
                          debugPrint("❌ Couple XP update error: $e");
                        }
                      }
                    }
                  } else {
                    return;
                  }
                } catch (e) {
                  return;
                }

                // সিট কাউন্ট আপডেট লজিক
                if (target != "All Room" && target != "All Mic") {
                  final List targetsToIncrement = resolvedReceivers.isNotEmpty
                      ? resolvedReceivers.map((e) => e['id']).toList()
                      : (receiverDocID.isNotEmpty ? [receiverDocID] : []);

                  for (final rId in targetsToIncrement) {
                    int seatIndex = seats.indexWhere((s) =>
                        s is Map &&
                        (s['uID']?.toString() == rId ||
                            s['userId']?.toString() == rId));

                    if (seatIndex != -1) {
                      await FirebaseFirestore.instance
                          .collection('rooms')
                          .doc(widget.roomId)
                          .update({
                        'seats.$seatIndex.giftCount':
                            FieldValue.increment(count),
                      });
                    }
                  }
                }

                // 🎬 ভিডিও গিফট হলে রুমের সবাইকে পাঠানোর জন্য sendRoomVideoGift কল
                if (isVideoGift) {
                  sendRoomVideoGift(resolvedVideoUrl);
                }

                // ৪. সফল হলে UI আপডেট
                if (context.mounted) {
                  setState(() {
                    currentGiftImage = isVideoGift ? "" : giftImg;
                    isGiftAnimating = !isVideoGift;
                    targetType = target;
                    currentSenderName = senderName;
                    currentReceiverName = target;
                    currentSenderImage = senderImgUrl;
                    currentReceiverImage = receiverImgUrl;
                    currentGiftName = resolvedGiftName;
                    currentGiftCount = count;
                    isCurrentGiftLucky = !isVideoGift && isLuckyFlag && count > 5;
                    currentGiftComboKey = resolvedComboKey;
                    giftEventSequence = giftEventSequence + 1;
                  });
                }

                bool isFree =
                    (gift['isFree'] == true) || (gift['expiry'] != null);

                // ৫. সোলমেট রিকোয়েস্ট ও এক্সপি আপডেট প্রসেসর
                if (gift['id'] == 'soulmate_special') {
                  try {
                    String receiverAuthUID = "";
                    String receiverSixDigitId = "";

                    if (seats.isNotEmpty) {
                      for (var seat in seats) {
                        if (seat["uID"]?.toString() == receiverDocID ||
                            seat["userId"]?.toString() == receiverDocID ||
                            seat["authUID"]?.toString() == receiverDocID) {
                          receiverAuthUID = seat["userId"]?.toString() ??
                              seat["authUID"]?.toString() ??
                              '';
                          receiverSixDigitId = seat["uID"]?.toString() ?? "";
                          break;
                        }
                      }
                    }
                    if (receiverAuthUID.isEmpty)
                      receiverAuthUID = receiverDocID;
                    if (receiverSixDigitId.isEmpty) {
                      receiverSixDigitId = receiverDocID;
                    }

                    var receiverUserDoc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(receiverSixDigitId)
                        .get();

                    if (!receiverUserDoc.exists &&
                        receiverSixDigitId != receiverDocID) {
                      receiverUserDoc = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(receiverDocID)
                          .get();
                    }

                    if (receiverUserDoc.exists) {
                      var userData =
                          receiverUserDoc.data() as Map<String, dynamic>;
                      List soulmateList = userData['soulmates'] ?? [];

                      if (soulmateList.length >= 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Sulmate card full"),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                    }

                    if (receiverAuthUID.isNotEmpty &&
                        receiverAuthUID.length > 15) {
                      await FirebaseFirestore.instance
                          .collection('soulmate_requests')
                          .doc(receiverAuthUID)
                          .set({
                        'fromId': senderDocID,
                        'fromAuthUID':
                            FirebaseAuth.instance.currentUser?.uid ?? '',
                        'fromName': senderName,
                        'fromImg': senderImgUrl,
                        'timestamp': FieldValue.serverTimestamp(),
                        'status': 'pending',
                      });
                    }
                  } catch (soulmateError) {
                    print("Error in soulmate request: $soulmateError");
                  }
                } else {
                  if (!isFree &&
                      totalAmount > 0 &&
                      target != "All Room" &&
                      target != "All Mic") {
                    String receiverSixDigitId = "";
                    if (seats.isNotEmpty) {
                      for (var seat in seats) {
                        if (seat["uID"]?.toString() == receiverDocID ||
                            seat["userId"]?.toString() == receiverDocID ||
                            seat["authUID"]?.toString() == receiverDocID) {
                          receiverSixDigitId = seat["uID"]?.toString() ?? "";
                          break;
                        }
                      }
                    }

                    if (receiverSixDigitId.isEmpty) {
                      receiverSixDigitId = receiverDocID;
                    }

                    String senderSixDigitId = senderDocID;

                    if (senderSixDigitId.isNotEmpty &&
                        receiverSixDigitId.isNotEmpty) {
                      SoulmateXpService.updateSoulmateXP(
                          senderSixDigitId, receiverSixDigitId, totalAmount);
                    }
                  }
                }

                // ম্যারেজ রিং রিকোয়েস্ট প্রসেসর
                if (gift['type'] == 'marriage_ring' ||
                    gift['type'] == 'vip_marriage') {
                  try {
                    String receiverAuthUID = "";
                    String myGender = "Unknown";
                    String partnerGender = "Unknown";
                    final String myCurrentAuthUID =
                        FirebaseAuth.instance.currentUser?.uid ?? '';

                    if (seats.isNotEmpty) {
                      for (var seat in seats) {
                        if (seat["userId"] == myCurrentAuthUID ||
                            seat["authUID"] == myCurrentAuthUID) {
                          myGender = seat["gender"]?.toString() ?? "Unknown";
                        }

                        if (seat["uID"]?.toString() == receiverDocID ||
                            seat["userId"]?.toString() == receiverDocID ||
                            seat["authUID"]?.toString() == receiverDocID) {
                          receiverAuthUID = seat["userId"]?.toString() ??
                              seat["authUID"]?.toString() ??
                              '';
                          partnerGender =
                              seat["gender"]?.toString() ?? "Unknown";
                        }
                      }
                    }

                    if (receiverAuthUID.isEmpty) {
                      receiverAuthUID = receiverDocID;
                    }

                    if (myGender != "Unknown" &&
                        partnerGender != "Unknown" &&
                        myGender.trim().toLowerCase() ==
                            partnerGender.trim().toLowerCase()) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "দুঃখিত! একই লিঙ্গের আইডি দিয়ে রিং পাঠানো বা বিয়ে সম্ভব নয়। ❌"),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }

                    var myUserDoc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(myCurrentAuthUID)
                        .get();
                    var targetUserDoc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(receiverAuthUID)
                        .get();

                    String? myCurrentPartner =
                        myUserDoc.data()?['marriagePartnerId'];
                    String? targetCurrentPartner =
                        targetUserDoc.data()?['marriagePartnerId'];

                    if (myCurrentPartner != null &&
                        myCurrentPartner == receiverAuthUID) {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(receiverAuthUID)
                          .collection('my_special')
                          .add({
                        'name': gift['name'] ?? 'Marriage Ring',
                        'image_url': gift['icon'] ?? '',
                        'type': 'Marriage Ring',
                        'expiryDate': Timestamp.fromDate(
                            DateTime.now().add(const Duration(days: 30))),
                        'receivedAt': FieldValue.serverTimestamp(),
                      });

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "আপনার পার্টনারের জন্য রিংটি সরাসরি ব্যাকপ্যাকে (Special) যুক্ত করা হয়েছে! 🎒💍"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                      return;
                    }

                    if ((myCurrentPartner != null &&
                            myCurrentPartner.isNotEmpty) ||
                        (targetCurrentPartner != null &&
                            targetCurrentPartner.isNotEmpty)) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "রিং পাঠানো সম্ভব নয়! অলরেডি অন্য পার্টনারের সাথে রিলেশন বিদ্যমান আছে। ❌"),
                            backgroundColor: Colors.deepOrange,
                          ),
                        );
                      }
                      return;
                    }

                    if (receiverAuthUID.isNotEmpty &&
                        receiverAuthUID.length > 15) {
                      String response =
                          await MarriageService().sendMarriageRing(
                        receiverAuthUID: receiverAuthUID,
                        senderDocID: senderDocID,
                        senderAuthUID: myCurrentAuthUID,
                        senderName: senderName,
                        senderImgUrl: senderImgUrl,
                        ringName: gift['name'] ?? 'Marriage Ring',
                        ringIconUrl: gift['icon'] ?? '',
                        myGender: myGender,
                        partnerGender: partnerGender,
                      );

                      if (response != "SUCCESS" && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(response),
                              backgroundColor: Colors.red),
                        );
                      }
                    }
                  } catch (marriageError) {}
                }

                // ফায়ারবেস রুম ব্যানার এবং ডেইলি পয়েন্ট আপডেট
                int pointsToIncrement = totalAmount ~/ 250;

                Map<String, dynamic> roomUpdateData = {
                  'last_gift': {
                    'image': giftImg,
                    'name': resolvedGiftName,
                    'senderName': senderName,
                    'senderImage': senderImgUrl,
                    'target': target,
                    'receiverImage': receiverImgUrl,
                    'count': count,
                    'isLuckyGift': isLuckyFlag,
                    'comboKey': resolvedComboKey,
                    'timestamp': DateTime.now().millisecondsSinceEpoch,
                  }
                };

                if (pointsToIncrement > 0) {
                  roomUpdateData['dailyPoints'] =
                      FieldValue.increment(pointsToIncrement);
                }

                await FirebaseFirestore.instance
                    .collection('rooms')
                    .doc(widget.roomId)
                    .update(roomUpdateData);

                // টপ গিফটার লিডারবোর্ডের সাব-কালেকশন আপডেট
                if (pointsToIncrement > 0 && senderDocID.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('rooms')
                      .doc(widget.roomId)
                      .collection('daily_gifters')
                      .doc(senderDocID)
                      .set({
                    'gifterName': senderName,
                    'gifterPic': senderImgUrl,
                    'giftedAmount': FieldValue.increment(pointsToIncrement),
                  }, SetOptions(merge: true));
                }

                // লাইভ ইভেন্টের টপ গিফটার এবং মোট ডায়মন্ড আপডেট লজিক
                if (!isFree && totalAmount > 0 && senderDocID.isNotEmpty) {
                  try {
                    var activeEventsQuery = await FirebaseFirestore.instance
                        .collection('rooms')
                        .doc(widget.roomId)
                        .collection('room_events')
                        .where('status', isEqualTo: 'Live')
                        .get();

                    for (var eventDoc in activeEventsQuery.docs) {
                      String eventId = eventDoc.id;
                      List currentTopGifters =
                          List.from(eventDoc.data()['topGifters'] ?? []);

                      int existingIndex = currentTopGifters.indexWhere((g) =>
                          g['id'] == senderDocID ||
                          g['senderId'] == senderDocID);

                      if (existingIndex != -1) {
                        currentTopGifters[existingIndex]['gift'] =
                            (currentTopGifters[existingIndex]['gift'] ?? 0) +
                                totalAmount;
                        currentTopGifters[existingIndex]['name'] = senderName;
                        currentTopGifters[existingIndex]['image'] =
                            senderImgUrl;
                      } else {
                        currentTopGifters.add({
                          'id': senderDocID,
                          'senderId': senderDocID,
                          'name': senderName,
                          'image': senderImgUrl,
                          'gift': totalAmount,
                        });
                      }

                      currentTopGifters.sort(
                          (a, b) => (b['gift'] ?? 0).compareTo(a['gift'] ?? 0));

                      if (currentTopGifters.length > 3) {
                        currentTopGifters = currentTopGifters.sublist(0, 3);
                      }

                      await FirebaseFirestore.instance
                          .collection('rooms')
                          .doc(widget.roomId)
                          .collection('room_events')
                          .doc(eventId)
                          .update({
                        'topGifters': currentTopGifters,
                        'totalDiamonds': FieldValue.increment(totalAmount),
                      });
                    }
                  } catch (e) {}
                }

              // 🎬 মেসেজ লিস্টের জন্য থাম্বনেইল ইমেজ বের করা (ভিডিও লিংক যেন giftImage-এ না যায়)
                final String resolvedThumbImage = (() {
                  final String explicitThumb = (gift['thumbnailUrl'] ??
                          gift['thumbnail'] ??
                          gift['thumb'] ??
                          gift['cover'] ??
                          gift['coverUrl'] ??
                          "")
                      .toString()
                      .trim();
                  if (explicitThumb.isNotEmpty) return explicitThumb;

                  final String fallbackImg =
                      (gift['image'] ?? gift['icon'] ?? "").toString().trim();
                  final String lowerFallback = fallbackImg.toLowerCase();
                  final bool looksLikeVideo = lowerFallback.endsWith('.mp4') ||
                      lowerFallback.endsWith('.mov') ||
                      lowerFallback.endsWith('.webm') ||
                      lowerFallback.contains('.mp4?');

                  if (!looksLikeVideo && fallbackImg.isNotEmpty) {
                    return fallbackImg;
                  }
                  return giftImg;
                })();

                // 🛠️ মেসেজ লিস্টে ছবি, senderId এবং ব্যাজসহ গিফট হিস্ট্রি পাঠানো
                await FirebaseFirestore.instance
                    .collection('rooms')
                    .doc(widget.roomId)
                    .collection('messages')
                    .add({
                  'type': 'gift',
                  'senderId': senderDocID,
                  'name': senderName,
                  'senderImage': senderImgUrl,
                  'targetName': target,
                  'receiverImage': receiverImgUrl,
                  'giftImage': resolvedThumbImage,
                  if (isVideoGift) 'giftVideo': resolvedVideoUrl,
                  'giftCount': count,
                  'giftPrice': totalAmount,
                  'timestamp': FieldValue.serverTimestamp(),
                  'vip_xp': senderVipXp,
                  'vip_expiry': senderVipExpiry,
                  'totalActiveXp': senderTotalActiveXp,
                  'totalGiftXp': senderTotalGiftXp,
                  'hasPremiumCard': senderHasPremiumCard,
                  'isAgent': senderIsAgent,
                  'isVerified': senderIsVerified,
                  'isOfficial': senderIsOfficial,
                });

                // এনিমেশন টাইমার
                Timer(const Duration(seconds: 5), () {
                  if (context.mounted) {
                    setState(() => isGiftAnimating = false);
                  }
                });
              },
            ),
          );
        } finally {
          _isOpeningGiftSheet = false;
        }
      },
    );
  }
// ✅ যে রুমে গিফট হচ্ছে, সেই রুমের কাউন্টারেই নতুন PK স্কোর যোগ করার ফাংশন
  Future<void> _addNewPkGiftScore({
    required bool isFree,
    required bool isRingGift,
    required int totalAmount,
    String? giftRoomId,
    String rivalRoomId = '',
  }) async {
    final String resolvedRivalRoomId = rivalRoomId.trim();

    debugPrint(
      'ক ADD_NEW_PK_GIFT -> myRoom=${widget.roomId}, rival=$resolvedRivalRoomId, giftRoomId=$giftRoomId, amount=$totalAmount, isFree=$isFree, isRing=$isRingGift',
    );

    if (isFree || isRingGift || totalAmount <= 0) {
      debugPrint('ক ADD_NEW_PK_GIFT -> skipped (free/ring/amount<=0)');
      return;
    }

    final String activeGiftRoomId = (giftRoomId ?? widget.roomId).trim();
    final String targetRoomId =
        activeGiftRoomId.isNotEmpty ? activeGiftRoomId : widget.roomId.trim();
    final bool isOurRoom = targetRoomId == widget.roomId.trim();

    debugPrint(
      'ক ADD_NEW_PK_GIFT -> targetRoomId=$targetRoomId, isOurRoom=$isOurRoom, rival=$resolvedRivalRoomId, points=$totalAmount',
    );

    if (resolvedRivalRoomId.isNotEmpty) {
      debugPrint(
        'ক ADD_NEW_PK_GIFT -> calling PkFirestoreSyncService.addScoreToBattle(myRoom=${widget.roomId}, rival=$resolvedRivalRoomId, giftRoomId=$targetRoomId, points=$totalAmount)',
      );
      await PkFirestoreSyncService.addScoreToBattle(
        myRoomId: widget.roomId,
        rivalRoomId: resolvedRivalRoomId,
        giftRoomId: targetRoomId,
        points: totalAmount,
      );
    } else {
      debugPrint(
        'ক ADD_NEW_PK_GIFT -> rival empty, local addGiftScore(leftAdd=${isOurRoom ? totalAmount : 0}, rightAdd=${isOurRoom ? 0 : totalAmount})',
      );
      _pkController.addGiftScore(
        leftAdd: isOurRoom ? totalAmount : 0,
        rightAdd: isOurRoom ? 0 : totalAmount,
      );
    }
  }

// হেল্পার বাটন ফাংশন (PK এবং অন্যান্য আইকনের জন্য সম্পূর্ণ নিরাপদ ও অপ্টিমাইজড)
  Widget _buildCircularIcon(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.1),
          border: Border.all(color: Colors.white24),
        ),
        // এখানে আইকনের পরিবর্তে আপনার দেওয়া PK শর্তটি অক্ষুণ্ন রাখা হয়েছে
        child: icon == Icons.star
            ? const Row(
                mainAxisSize: MainAxisSize.min, // বাটন সাইজ ঠিক রাখার জন্য
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "PK",
                    style: TextStyle(
                      color: Color.fromARGB(255, 68, 151, 246),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  SizedBox(width: 2), // লেখা ও স্টারের মাঝে গ্যাপ
                  Icon(
                    Icons.star,
                    size: 10,
                    color: Color.fromARGB(255, 246, 226, 4),
                  ),
                ],
              )
            : Icon(icon, color: color, size: 22),
      ),
    );
  }

  Widget buildMessageRow(Map<String, String> msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: "${msg['userName'] ?? 'User'}: ",
              style: const TextStyle(
                  color: Colors.orangeAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
            TextSpan(
              text: "${msg['text'] ?? ''}",
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // রুম সেটিংস ফাংশন (সম্পূর্ণ অপ্টিমাইজড, অপ্রয়োজনীয় ফুল রুম রেন্ডার রোধ করতে সুরক্ষিত)
  void _showSettings() {
    // এখানে মালিকানা এবং এডমিনশিপ যাচাই করছি
    bool isOwner = (ownerId.toString() == myuID.toString());
    bool isAdmin = (adminList.contains(myuID.toString()));

    RoomSettingsHandler.showSettings(
      context: context,
      roomId: widget.roomId,
      isLocked: isRoomLocked,
      isOwner: isOwner,
      isAdmin: isAdmin,
      onToggleLock: () async {
        // লোকাল স্টেট আপডেট শুধুমাত্র সেফলি ট্রিগার করা হলো
        if (mounted) {
          setState(() => isRoomLocked = !isRoomLocked);
        }
        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .update({'isLocked': isRoomLocked});
      },
      onSetWallpaper: (path) async {
        if (path.isEmpty) return;
        try {
          final roomDoc = await FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .get();

          if (roomDoc.exists) {
            String? oldUrl = roomDoc.data()?['roomWallpaper'];
            if (oldUrl != null &&
                oldUrl.isNotEmpty &&
                oldUrl.contains('firebase')) {
              try {
                await FirebaseStorage.instance.refFromURL(oldUrl).delete();
              } catch (e) {}
            }
          }

          final compressedBytes = await FlutterImageCompress.compressWithFile(
            path,
            quality: 60,
            minWidth: 800,
            minHeight: 800,
          );

          if (compressedBytes == null) return;

          String fileName = 'wallpapers/${widget.roomId}.jpg';
          var storageRef = FirebaseStorage.instance.ref().child(fileName);

          UploadTask uploadTask = storageRef.putData(
            compressedBytes,
            SettableMetadata(contentType: 'image/jpeg'),
          );

          var snapshot = await uploadTask;
          String downloadUrl = await snapshot.ref.getDownloadURL();

          await FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .update({'roomWallpaper': downloadUrl, 'wallpaper': downloadUrl});

          if (mounted) {
            setState(() => roomWallpaperPath = downloadUrl);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Wallpaper updated!")),
            );
          }
        } catch (e) {}
      },
      onMinimize: () {
        FloatingBubbleService.isMinimized = true;
        String imageUrl = roomProfileImage.isNotEmpty
            ? roomProfileImage
            : 'https://via.placeholder.com/150';

        FloatingBubbleService.show(context, widget.roomId, imageUrl, widget);
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("রুম মিনিমাইজ করা হয়েছে"),
            backgroundColor: Colors.pinkAccent,
          ),
        );
      },
      // 🔥 শেয়ার রুমের ফাংশনটি এখানে নিরাপদে যুক্ত করা হলো
      onShareRoom: () {
        Navigator.pop(context); // সেটিংস বন্ধ করা

        // সরাসরি ইনবক্স পেজে নিয়ে যাবে, যেখান থেকে বন্ধু সিলেক্ট করে চ্যাটে পাঠানো যাবে
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InboxPage(
              isSharingRoom: true,
              roomId: widget.roomId,
              roomName: roomName,
              roomImage: roomProfileImage.isNotEmpty
                  ? roomProfileImage
                  : 'https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/room_default.png',
            ),
          ),
        );
      },
      onClearChat: () async {
        try {
          final chatCollection = FirebaseFirestore.instance
              .collection('rooms')
              .doc(widget.roomId)
              .collection('messages');

          // একসাথে সর্বোচ্চ ৫০০টি মেসেজ ফেচ করে ব্যাচে ডিলিট করা হচ্ছে (ফাস্ট ও এক ক্লিকে)
          final chatDocs = await chatCollection.limit(500).get();

          if (chatDocs.docs.isNotEmpty) {
            WriteBatch batch = FirebaseFirestore.instance.batch();
            for (var ds in chatDocs.docs) {
              batch.delete(ds.reference);
            }
            await batch.commit();
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Chat cleared successfully!")),
            );
          }
        } catch (e) {
          debugPrint("Clear chat error: $e");
        }
      },
      onLeave: () async {
        RoomSettingsHandler.showExitDialog(context, () async {
          try {
            // ব্যাকগ্রাউন্ডে ডাটা ক্লিনিং এবং আগোরা বন্ধ হবে
            await RoomExitHandler.handleExit(
                widget.roomId,
                myuID.toString(),
                adminList.map((e) => e.toString()).toList(),
                ownerId.toString());

            await _agoraManager.engine.leaveChannel();
            await _agoraManager.engine.release();
          } catch (e) {
            debugPrint("DEBUG ERROR: background cleanup failed: $e");
          }
        });
      },
    );
  }

  // ভিউয়ার যুক্ত করার ফাংশন (শুধুমাত্র ব্যাকগ্রাউন্ডে ভিউয়ার্স ডাটা নিয়ে কাজ করবে, মেইন রুমের UI রি-রেন্ডার করবে না)
  void _addUserToViewers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final rtdb = FirebaseDatabase.instance.ref();
      final viewerRef =
          rtdb.child('rooms/${widget.roomId}/viewers/${user.uid}');
      final firestore = FirebaseFirestore.instance;
      final roomRef = firestore.collection('rooms').doc(widget.roomId);

      // ১. ইউজার আগে থেকেই আছে কিনা চেক
      final snapshot = await viewerRef.get();
      if (snapshot.exists) {
        return;
      }

      // ২. ইউজারের তথ্য ফায়ারস্টোর থেকে আনা (একটিভ UI ব্লক না করে)
      final userQuery = await firestore
          .collection('users')
          .where('authUID', isEqualTo: user.uid)
          .limit(1)
          .get();

      String myName = "Guest User";
      String myPic = "";
      String myShortID = "000000";

      if (userQuery.docs.isNotEmpty) {
        final userData = userQuery.docs.first.data();
        myName = userData['name'] ?? "Guest";
        myPic = userData['profilePic'] ?? userData['userImage'] ?? "";
        myShortID = userData['uID']?.toString() ?? "0";
      }

      // ৩. RTDB-তে ডাটা সেট করা
      viewerRef.onDisconnect().remove();
      await viewerRef.set({
        'authUID': user.uid,
        'uID': myShortID,
        'name': myName,
        'profilePic': myPic,
        'joinedAt': ServerValue.timestamp,
      });

      // ৪. ফায়ারস্টোরে ভিউয়ার কাউন্ট বাড়ানো (কোনো setState ছাড়াই)
      await roomRef.update({'viewerCount': FieldValue.increment(1)});
    } catch (e) {
      // ব্যাকগ্রাউন্ড সাইলেন্ট ক্যাচ
    }
  }

// ভিউয়ার রিমুভ করার ফাংশন (শুধুমাত্র ব্যাকগ্রাউন্ডে কাজ করবে)
  void _removeUserFromViewers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final rtdb = FirebaseDatabase.instance
          .ref('rooms/${widget.roomId}/viewers/${user.uid}');
      final firestore = FirebaseFirestore.instance;
      final roomRef = firestore.collection('rooms').doc(widget.roomId);

      // ১. চেক করা RTDB-তে ইউজার আছে কিনা
      final snapshot = await rtdb.get();
      if (!snapshot.exists) {
        return;
      }

      // ২. RTDB থেকে রিমুভ
      await rtdb.remove();

      // ৩. ফায়ারস্টোরে কাউন্ট কমানো (কোনো UI রেন্ডার বা setState ছাড়া)
      final roomDoc = await roomRef.get();
      int currentCount = roomDoc.data()?['viewerCount'] ?? 0;
      if (currentCount > 0) {
        await roomRef.update({'viewerCount': FieldValue.increment(-1)});
      }
    } catch (e) {
      // ব্যাকগ্রাউন্ড সাইলেন্ট ক্যাচ
    }
  }

  void _leaveRoomInternally() async {
    try {
      await _agoraManager.engine.leaveChannel();
      if (currentSeatIndex != -1) {
        FirebaseDatabase.instance
            .ref('rooms/${widget.roomId}/seats/$currentSeatIndex')
            .update({
          'userId': '',
          'userName': '',
          'userPhoto': '',
          'uID': '',
          'isMicOn': false,
          'isTalking': false,
        });
      }
      if (mounted) {
        setState(() {
          isMicOn = false;
          currentSeatIndex = -1;
        });
      }
    } catch (e) {
      // ক্যাচ ব্লকের প্রিন্ট রিমুভ করা হয়েছে
    }
  }
} // <--- এইটা হলো ক্লাসের একদম শেষ ব্র্যাকেট, এর ঠিক উপরে বসাবেন।

class GiftCalculatorRanking extends StatelessWidget {
  final Map<String, dynamic> roomData;
  const GiftCalculatorRanking({super.key, required this.roomData});

  @override
  Widget build(BuildContext context) {
    // ডাটা থেকে ক্যালকুলেটর স্কোর এবং থিম বের করা
    Map<String, dynamic> scores = roomData['calcScores'] ?? {};
    String theme = roomData['theme'] ?? "GIFT COUNT";

    // স্কোর অনুযায়ী সর্টিং (বেশি থেকে কম)
    var sortedEntries = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      width: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6), // গ্লাস ইফেক্ট
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(theme,
              style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          const Divider(color: Colors.white24, thickness: 1),
          if (sortedEntries.isEmpty)
            const Text("No gifts yet",
                style: TextStyle(color: Colors.white54, fontSize: 10)),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedEntries.length > 5 ? 5 : sortedEntries.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text("${index + 1}",
                        style:
                            const TextStyle(color: Colors.amber, fontSize: 11)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(sortedEntries[index].key,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11),
                            overflow: TextOverflow.ellipsis)),
                    Text("${sortedEntries[index].value} 💎",
                        style: const TextStyle(
                            color: Colors.cyanAccent, fontSize: 11)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// এগুলো আপনার মেইন ক্লাসের একদম নিচে (সব ব্র্যাকেটের বাইরে) বসান

// এগুলো আপনার মেইন ক্লাসের একদম নিচে (সব ব্র্যাকেটের বাইরে) বসান

class SmoothPulseEffect extends StatefulWidget {
  const SmoothPulseEffect({super.key});
  @override
  State<SmoothPulseEffect> createState() => _SmoothPulseEffectState();
}

class _SmoothPulseEffectState extends State<SmoothPulseEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        width: 90 + (40 * _controller.value),
        height: 90 + (40 * _controller.value),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.pinkAccent.withOpacity(0.3 * (1 - _controller.value)),
        ),
      ),
    );
  }
}

class SmoothRotatingBorder extends StatefulWidget {
  const SmoothRotatingBorder({super.key});
  @override
  State<SmoothRotatingBorder> createState() => _SmoothRotatingBorderState();
}

class _SmoothRotatingBorderState extends State<SmoothRotatingBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..repeat();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Container(
        width: 102,
        height: 102,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border:
              Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 2),
        ),
      ),
    );
  }
}

class SmoothRotatingHeart extends StatefulWidget {
  final int index;
  const SmoothRotatingHeart({super.key, required this.index});
  @override
  State<SmoothRotatingHeart> createState() => _SmoothRotatingHeartState();
}

class _SmoothRotatingHeartState extends State<SmoothRotatingHeart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
        vsync: this, duration: Duration(seconds: 3 + widget.index))
      ..repeat();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // math.cos এবং math.sin ব্যবহারের জন্য উপরে import 'dart:math' as math; থাকতে হবে
        double angle = (_controller.value * 2 * 3.14159) + (widget.index * 2.0);
        return Transform.translate(
          offset: Offset(60 * (math.cos(angle)), 60 * (math.sin(angle))),
          child: Icon(Icons.favorite,
              color:
                  widget.index % 2 == 0 ? Colors.pinkAccent : Colors.cyanAccent,
              size: 12),
        );
      },
    );
  }
}

class SmoothVisualizerBar extends StatefulWidget {
  final int index;
  final bool isPlaying;
  const SmoothVisualizerBar(
      {super.key, required this.index, required this.isPlaying});
  @override
  State<SmoothVisualizerBar> createState() => _SmoothVisualizerBarState();
}

class _SmoothVisualizerBarState extends State<SmoothVisualizerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 300 + (widget.index * 50)))
      ..repeat(reverse: true);
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double height = widget.isPlaying ? (5 + (_controller.value * 12)) : 3;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          width: 2.5,
          height: height,
          decoration: BoxDecoration(
            color:
                widget.index % 2 == 0 ? Colors.pinkAccent : Colors.cyanAccent,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      },
    );
  }
}

Widget _buildPremiumButton(
    {required String text,
    required IconData icon,
    required Color textColor,
    required VoidCallback onTap}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 10),
          Text(text,
              style: TextStyle(
                  fontSize: 17, color: textColor, fontWeight: FontWeight.w500)),
        ],
      ),
    ),
  );
}

// এই উইজেটটি আপনার সিটের ডিজাইন হ্যান্ডেল করবে
class SeatWidget extends StatelessWidget {
  final int index;
  final bool isOccupied;
  final int giftCount;
  final bool isGiftCounting;
  final Widget child; // আপনার আগের সিটের ডিজাইন এখানে ঢুকবে

  const SeatWidget({
    required this.index,
    required this.isOccupied,
    required this.giftCount,
    required this.isGiftCounting,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child, // আপনার আগের সিটের ডিজাইন

        // এই অংশটি পরিবর্তন করুন:
        // '&& giftCount > 0' কন্ডিশনটি সরিয়ে দিয়েছি যাতে 0 থাকলেও কাউন্টার দেখায়।
        if (isGiftCounting && isOccupied)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.amber, width: 1.5),
              ),
              child: Text(
                "$giftCount", // এখন ব্যানার চালু থাকলেই এখানে 0, 1, 2... দেখাবে
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }
}

class _MergedQuerySnapshot implements QuerySnapshot<Object?> {
  final List<QueryDocumentSnapshot<Object?>> _docs;

  _MergedQuerySnapshot(this._docs);

  @override
  List<QueryDocumentSnapshot<Object?>> get docs => _docs;

  @override
  List<DocumentChange<Object?>> get docChanges => const [];

  @override
  SnapshotMetadata get metadata =>
      throw UnimplementedError('metadata not used on merged snapshot');

  @override
  int get size => _docs.length;
}
