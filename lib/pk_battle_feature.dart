import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum PkBattleOutcome { none, win, lose, draw }

enum PkBattleStage { idle, matching, invitedReceived, active, ended }

class PkSupporterEntry {
  final String name;
  final String avatarUrl;
  final int points;

  const PkSupporterEntry({
    required this.name,
    required this.avatarUrl,
    required this.points,
  });
}

class PkInviteRequest {
  final String inviteId;
  final String fromRoomId;
  final String fromRoomName;
  final String fromRoomAvatar;
  final int durationSeconds;
  final int inviteTimeoutSeconds;
  final int? expiresAtMillis;

  const PkInviteRequest({
    this.inviteId = '',
    required this.fromRoomId,
    required this.fromRoomName,
    this.fromRoomAvatar = '',
    this.durationSeconds = 180,
    this.inviteTimeoutSeconds = 120,
    this.expiresAtMillis,
  });
}

class PkBattleController {
  void Function(int leftScore, int rightScore)? _onScoreUpdate;
  void Function(int addLeft, int addRight)? _onAddGiftPoints;
  void Function(
    String rivalRoomId,
    String rivalName,
    String rivalAvatar,
    int durationSeconds,
  )? _onStartBattle;
  void Function(PkInviteRequest invite)? _onIncomingInvite;
  void Function()? _onFinishNow;
  void Function()? _onCancelOrReset;

  /// রিয়েল-টাইম সার্ভার/ডাটাবেস থেকে দুই রুমের টোটাল স্কোর একসাথে আপডেট করতে
  void updateScores({required int leftScore, required int rightScore}) {
    _onScoreUpdate?.call(leftScore, rightScore);
  }

  /// গিফট এলে রিয়েল-টাইমে স্কোর বাড়াতে (যেমন +39 বা গিফটের ভ্যালু)
  void addGiftScore({int leftAdd = 0, int rightAdd = 0}) {
    _onAddGiftPoints?.call(leftAdd, rightAdd);
  }

  /// সার্ভার/ম্যাচমেকিং থেকে রিয়েল PK শুরু করতে
  void startBattle({
    String rivalRoomId = '',
    String rivalName = 'Rival Room',
    String rivalAvatar = '',
    int durationSeconds = 180,
  }) {
    _onStartBattle?.call(rivalRoomId, rivalName, rivalAvatar, durationSeconds);
  }

  /// অন্য রুম থেকে ইনভাইট রিকোয়েস্ট এলে রিজেক্ট/অ্যাক্সেপ্ট পপ-আপ দেখাতে
  void showIncomingInvite(PkInviteRequest invite) {
    _onIncomingInvite?.call(invite);
  }

  void finishBattleNow() {
    _onFinishNow?.call();
  }

  void resetToIdle() {
    _onCancelOrReset?.call();
  }
}

/// মেইন রুমের `bottom: 100, right: 15` পজিশনে বসানোর জন্য বাটন + ওভারলে উইজেট
class PkBattlePositionedButton extends StatelessWidget {
  final PkBattleController? controller;
  final String currentRoomId;
  final String leftRoomName;
  final String leftRoomAvatar;
  final int leftScore;
  final String rightRoomName;
  final String rightRoomAvatar;
  final int rightScore;
  final int durationSeconds;
  final List<PkSupporterEntry> leftTopSupporters;
  final List<PkSupporterEntry> rightTopSupporters;
  final bool canControlPk;

  /// রিয়েল Match PK শুরু করতে: ম্যাচ পেলে `rivalRoomId`, `rivalName`, `rivalAvatar` রিটার্ন করুন
  final Future? Function(String currentRoomId)? onMatchPkRequested;

  /// রিয়েল Invite PK রিকোয়েস্ট পাঠাতে সার্ভার/ডাটাবেসে কল করুন
  final Future<void> Function(
    String fromRoomId,
    String targetRoomId,
    String targetRoomName,
  )? onSendInviteRequest;

  /// ইনকামিং ইনভাইট Accept করলে সার্ভার/ডাটাবেসে জানান
  final Future<void> Function(PkInviteRequest invite)? onAcceptInviteRequest;

  /// ইনকামিং ইনভাইট Reject করলে সার্ভার/ডাটাবেসে জানান
  final Future<void> Function(PkInviteRequest invite)? onRejectInviteRequest;

  /// PK শুরু হলে দুই রুমের অডিও/কথা ও মিউজিক সিঙ্ক সক্রিয় করতে
  final void Function(
    String mode,
    String rivalRoomId,
    String rivalRoomName,
  )? onBattleStarted;

  /// PK শেষ বা বন্ধ হলে অডিও/মিউজিক সিঙ্ক রিসেট করতে
  final void Function(PkBattleOutcome outcome, int leftScore, int rightScore)?
      onBattleEnded;

  const PkBattlePositionedButton({
    super.key,
    this.controller,
    this.currentRoomId = '',
    required this.leftRoomName,
    required this.leftRoomAvatar,
    required this.leftScore,
    this.rightRoomName = 'Rival Room',
    this.rightRoomAvatar = '',
    required this.rightScore,
    this.durationSeconds = 180,
    this.leftTopSupporters = const [],
    this.rightTopSupporters = const [],
    this.canControlPk = true,
    this.onMatchPkRequested,
    this.onSendInviteRequest,
    this.onAcceptInviteRequest,
    this.onRejectInviteRequest,
    this.onBattleStarted,
    this.onBattleEnded,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 100,
      right: 15,
      child: PkBattleFeatureHost(
        controller: controller,
        currentRoomId: currentRoomId,
        leftRoomName: leftRoomName,
        leftRoomAvatar: leftRoomAvatar,
        leftScore: leftScore,
        rightRoomName: rightRoomName,
        rightRoomAvatar: rightRoomAvatar,
        rightScore: rightScore,
        durationSeconds: durationSeconds,
        leftTopSupporters: leftTopSupporters,
        rightTopSupporters: rightTopSupporters,
        canControlPk: canControlPk,
        onMatchPkRequested: onMatchPkRequested,
        onSendInviteRequest: onSendInviteRequest,
        onAcceptInviteRequest: onAcceptInviteRequest,
        onRejectInviteRequest: onRejectInviteRequest,
        onBattleStarted: onBattleStarted,
        onBattleEnded: onBattleEnded,
      ),
    );
  }
}

class PkBattleFeatureHost extends StatefulWidget {
  final PkBattleController? controller;
  final String currentRoomId;
  final String leftRoomName;
  final String leftRoomAvatar;
  final int leftScore;
  final String rightRoomName;
  final String rightRoomAvatar;
  final int rightScore;
  final int durationSeconds;
  final List<PkSupporterEntry> leftTopSupporters;
  final List<PkSupporterEntry> rightTopSupporters;
  final bool canControlPk;
  final Future? Function(String currentRoomId)? onMatchPkRequested;
  final Future<void> Function(
    String fromRoomId,
    String targetRoomId,
    String targetRoomName,
  )? onSendInviteRequest;
  final Future<void> Function(PkInviteRequest invite)? onAcceptInviteRequest;
  final Future<void> Function(PkInviteRequest invite)? onRejectInviteRequest;
  final void Function(
    String mode,
    String rivalRoomId,
    String rivalRoomName,
  )? onBattleStarted;
  final void Function(PkBattleOutcome outcome, int leftScore, int rightScore)?
      onBattleEnded;

  const PkBattleFeatureHost({
    super.key,
    this.controller,
    this.currentRoomId = '',
    required this.leftRoomName,
    required this.leftRoomAvatar,
    required this.leftScore,
    this.rightRoomName = 'Rival Room',
    this.rightRoomAvatar = '',
    required this.rightScore,
    this.durationSeconds = 180,
    this.leftTopSupporters = const [],
    this.rightTopSupporters = const [],
    this.canControlPk = true,
    this.onMatchPkRequested,
    this.onSendInviteRequest,
    this.onAcceptInviteRequest,
    this.onRejectInviteRequest,
    this.onBattleStarted,
    this.onBattleEnded,
  });

  @override
  State<PkBattleFeatureHost> createState() => _PkBattleFeatureHostState();
}

class _PkBattleFeatureHostState extends State<PkBattleFeatureHost> {
  PkBattleStage _stage = PkBattleStage.idle;
  PkBattleOutcome _outcome = PkBattleOutcome.none;

  Timer? _countdownTimer;
  Timer? _matchSearchTimer;
  Timer? _autoCloseResultTimer;
  Timer? _inviteCountdownTimer;
  Timer? _inviteExpireTimer;
  OverlayEntry? _inviteOverlayEntry;

  StreamSubscription<DocumentSnapshot>? _roomPkSub;
  StreamSubscription<DocumentSnapshot>? _battleDocSub;
  String _lastSyncedBattleId = '';

  late int _remainingSeconds;
  late int _leftScore;
  late int _rightScore;
  late String _rivalRoomId;
  late String _rivalName;
  late String _rivalAvatar;
  PkInviteRequest? _incomingInvite;
  int _inviteRemainingSeconds = 120;
  bool _hasNotifiedEnd = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationSeconds;
    _leftScore = widget.leftScore;
    _rightScore = widget.rightScore;
    _rivalRoomId = '';
    _rivalName = widget.rightRoomName;
    _rivalAvatar = widget.rightRoomAvatar;
    _bindController();
    _listenToRoomActivePk();
  }

  @override
  void didUpdateWidget(covariant PkBattleFeatureHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bindController();
    }
    if (oldWidget.currentRoomId != widget.currentRoomId) {
      _listenToRoomActivePk();
    }
    if (widget.leftScore != oldWidget.leftScore ||
        widget.rightScore != oldWidget.rightScore) {
      setState(() {
        _leftScore = widget.leftScore;
        _rightScore = widget.rightScore;
      });
    }
    if (widget.rightRoomName != oldWidget.rightRoomName &&
        _stage == PkBattleStage.idle) {
      _rivalName = widget.rightRoomName;
    }
  }

  /// রুমের ডকুমেন্টে activePk থাকলে রুমের সব ইউজারের স্ক্রিনে PK কার্ড ও লাইভ স্কোর দেখানো
  void _listenToRoomActivePk() {
    _roomPkSub?.cancel();
    _roomPkSub = null;

    final String roomId = widget.currentRoomId.trim();
    if (roomId.isEmpty) return;

    _roomPkSub = FirebaseFirestore.instance
        .collection('rooms')
        .doc(roomId)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final data = snap.data() as Map<String, dynamic>?;
      final rawActivePk = data?['activePk'];

      if (rawActivePk is Map<String, dynamic>) {
        final String rivalId =
            (rawActivePk['rivalRoomId'] ?? '').toString().trim();
        final String rivalName =
            (rawActivePk['rivalRoomName'] ?? 'Rival Room').toString();
        final String rivalAvatar =
            (rawActivePk['rivalRoomAvatar'] ?? '').toString();
        final int sec = (rawActivePk['durationSeconds'] is int)
            ? rawActivePk['durationSeconds'] as int
            : int.tryParse('${rawActivePk['durationSeconds']}') ??
                widget.durationSeconds;

        if (rivalId.isEmpty) return;

        final String battleId =
            PkFirestoreSyncService.buildBattleId(roomId, rivalId);

        if (_stage != PkBattleStage.active || _lastSyncedBattleId != battleId) {
          _lastSyncedBattleId = battleId;
          _beginActiveBattle(
            mode: 'room_broadcast',
            rivalRoomId: rivalId,
            rivalName: rivalName,
            rivalAvatar: rivalAvatar,
            durationSec: sec,
            notifyStart: false,
          );
          _bindBattleDocStream(battleId: battleId, myRoomId: roomId);
        }
      } else {
        if (_lastSyncedBattleId.isNotEmpty) {
          _lastSyncedBattleId = '';
          _battleDocSub?.cancel();
          _battleDocSub = null;
          if (_stage == PkBattleStage.active) {
            _completeBattle();
          }
        }
      }
    });
  }

  void _bindBattleDocStream({
    required String battleId,
    required String myRoomId,
  }) {
    _battleDocSub?.cancel();
    _battleDocSub = FirebaseFirestore.instance
        .collection('pk_battles')
        .doc(battleId)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final bData = snap.data() as Map<String, dynamic>?;
      if (bData == null) return;

      if (bData['status'] == 'ended') {
        if (_stage == PkBattleStage.active) {
          _completeBattle();
        }
        return;
      }

      final int aScore = (bData['roomAScore'] ?? 0) is int
          ? bData['roomAScore'] as int
          : int.tryParse('${bData['roomAScore']}') ?? 0;
      final int bScore = (bData['roomBScore'] ?? 0) is int
          ? bData['roomBScore'] as int
          : int.tryParse('${bData['roomBScore']}') ?? 0;

      final String docRoomA = (bData['roomAId'] ?? '').toString();
      final int myLeft = docRoomA == myRoomId.trim() ? aScore : bScore;
      final int rivalRight = docRoomA == myRoomId.trim() ? bScore : aScore;

      setState(() {
        _leftScore = myLeft;
        _rightScore = rivalRight;
      });
    });
  }

  void _bindController() {
    widget.controller?._onScoreUpdate = (left, right) {
      if (!mounted) return;
      setState(() {
        _leftScore = left;
        _rightScore = right;
      });
    };
    widget.controller?._onAddGiftPoints = (leftAdd, rightAdd) {
      if (!mounted) return;
      setState(() {
        _leftScore += leftAdd;
        _rightScore += rightAdd;
      });
    };
    widget.controller?._onStartBattle =
        (rivalRoomId, rivalName, rivalAvatar, sec) {
      if (!mounted) return;
      _beginActiveBattle(
        mode: 'external',
        rivalRoomId: rivalRoomId,
        rivalName: rivalName,
        rivalAvatar: rivalAvatar,
        durationSec: sec,
      );
    };
    widget.controller?._onIncomingInvite = (invite) {
      if (!mounted) return;
      _startIncomingInviteTimer(invite);
    };
    widget.controller?._onFinishNow = () {
      if (!mounted) return;
      _completeBattle();
    };
    widget.controller?._onCancelOrReset = () {
      if (!mounted) return;
      _resetAll();
    };
  }
  void _removeInviteOverlay() {
    _inviteCountdownTimer?.cancel();
    _inviteCountdownTimer = null;
    _inviteExpireTimer?.cancel();
    _inviteExpireTimer = null;
    _inviteOverlayEntry?.remove();
    _inviteOverlayEntry = null;
  }

  void _showInviteOverlay() {
    if (!mounted || _incomingInvite == null) return;
    _inviteOverlayEntry?.remove();
    _inviteOverlayEntry = OverlayEntry(
      builder: (_) => _buildIncomingInvitePopup(),
    );
    Overlay.of(context, rootOverlay: true).insert(_inviteOverlayEntry!);
  }

  void _startIncomingInviteTimer(PkInviteRequest invite) {
    _removeInviteOverlay();

    int secondsLeft = invite.inviteTimeoutSeconds;
    if (invite.expiresAtMillis != null) {
      final int diffMs =
          invite.expiresAtMillis! - DateTime.now().millisecondsSinceEpoch;
      secondsLeft = (diffMs / 1000).ceil();
    }

    if (secondsLeft <= 0) {
      _dismissAndDeleteExpiredInvite();
      return;
    }

    setState(() {
      _incomingInvite = invite;
      _inviteRemainingSeconds = secondsLeft;
      _stage = PkBattleStage.invitedReceived;
    });
    _showInviteOverlay();

    _inviteExpireTimer = Timer(Duration(seconds: secondsLeft), () {
      if (mounted && _stage == PkBattleStage.invitedReceived) {
        _dismissAndDeleteExpiredInvite();
      }
    });

    _inviteCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted ||
          _stage != PkBattleStage.invitedReceived ||
          _incomingInvite == null) {
        timer.cancel();
        return;
      }

      if (_inviteRemainingSeconds > 1) {
        _inviteRemainingSeconds--;
        _inviteOverlayEntry?.markNeedsBuild();
      } else {
        timer.cancel();
        _dismissAndDeleteExpiredInvite();
      }
    });
  }

  void _dismissAndDeleteExpiredInvite() {
    _removeInviteOverlay();
    _resetAll();
    if (widget.currentRoomId.isNotEmpty) {
      unawaited(PkFirestoreInviteService.clearInvite(widget.currentRoomId));
    }
  }

  void _resetAll() {
    _removeInviteOverlay();
    _countdownTimer?.cancel();
    _matchSearchTimer?.cancel();
    _autoCloseResultTimer?.cancel();
    setState(() {
      _stage = PkBattleStage.idle;
      _outcome = PkBattleOutcome.none;
      _incomingInvite = null;
      _inviteRemainingSeconds = 120;
      _remainingSeconds = widget.durationSeconds;
      _hasNotifiedEnd = false;
    });
  }

  Future<void> _startMatchPk() async {
    _matchSearchTimer?.cancel();
    setState(() {
      _stage = PkBattleStage.matching;
      _outcome = PkBattleOutcome.none;
    });

    if (widget.onMatchPkRequested != null) {
      final matchedRoom =
          await widget.onMatchPkRequested!(widget.currentRoomId);
      if (!mounted || _stage != PkBattleStage.matching) return;
      if (matchedRoom != null) {
        _beginActiveBattle(
          mode: 'match',
          rivalRoomId: matchedRoom['roomId'] ?? '',
          rivalName: matchedRoom['roomName'] ?? 'Matched Room',
          rivalAvatar: matchedRoom['roomAvatar'] ?? '',
          durationSec: widget.durationSeconds,
        );
      } else {
        _resetAll();
      }
      return;
    }

    _matchSearchTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _stage != PkBattleStage.matching) return;
      _beginActiveBattle(
        mode: 'match',
        rivalRoomId: '',
        rivalName: widget.rightRoomName.isNotEmpty
            ? widget.rightRoomName
            : 'PK Room #88',
        rivalAvatar: widget.rightRoomAvatar,
        durationSec: widget.durationSeconds,
      );
    });
  }

 void _beginActiveBattle({
    required String mode,
    required String rivalRoomId,
    required String rivalName,
    required String rivalAvatar,
    required int durationSec,
    bool notifyStart = true,
  }) {
    _removeInviteOverlay();
    _countdownTimer?.cancel();
    _autoCloseResultTimer?.cancel();
    setState(() {
      _stage = PkBattleStage.active;
      _outcome = PkBattleOutcome.none;
      _incomingInvite = null;
      _inviteRemainingSeconds = 120;
      _rivalRoomId = rivalRoomId;
      _rivalName = rivalName.isNotEmpty ? rivalName : 'Rival Room';
      _rivalAvatar = rivalAvatar;
      _remainingSeconds = durationSec;
      _leftScore = widget.leftScore;
      _rightScore = widget.rightScore;
      _hasNotifiedEnd = false;
    });

    if (notifyStart) {
      widget.onBattleStarted?.call(mode, _rivalRoomId, _rivalName);
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 1) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        setState(() {
          _remainingSeconds = 0;
        });
        _completeBattle();
      }
    });
  }

  void _completeBattle() {
    _countdownTimer?.cancel();
    PkBattleOutcome result;
    if (_leftScore > _rightScore) {
      result = PkBattleOutcome.win;
    } else if (_leftScore < _rightScore) {
      result = PkBattleOutcome.lose;
    } else {
      result = PkBattleOutcome.draw;
    }

    setState(() {
      _stage = PkBattleStage.ended;
      _outcome = result;
    });

    if (!_hasNotifiedEnd) {
      _hasNotifiedEnd = true;
      widget.onBattleEnded?.call(result, _leftScore, _rightScore);
    }

    _autoCloseResultTimer?.cancel();
    _autoCloseResultTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _stage == PkBattleStage.ended) {
        _resetAll();
      }
    });
  }

  void _openPkModeSheet() {
    final TextEditingController roomIdController = TextEditingController();
    final TextEditingController roomNameController = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF240B4C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.paddingOf(ctx).bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ROOM PK BATTLE',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose Match PK or Invite PK to start room vs room battle',
                style: TextStyle(color: Colors.white70, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6D00),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _startMatchPk();
                      },
                      icon: const Icon(Icons.bolt),
                      label: const Text(
                        'Match PK',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8E24AA),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openInvitePkDialog(
                            roomIdController, roomNameController);
                      },
                      icon: const Icon(Icons.send),
                      label: const Text(
                        'Invite PK',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openInvitePkDialog(
    TextEditingController idCtrl,
    TextEditingController nameCtrl,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF240B4C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Colors.amberAccent, width: 1.2),
          ),
          title: const Text(
            'Search & Invite Room for PK',
            style: TextStyle(
              color: Colors.amberAccent,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search Room ID (e.g. 709511699)',
                  hintStyle:
                      const TextStyle(color: Colors.white54, fontSize: 12),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Rival Room Name (optional)',
                  hintStyle:
                      const TextStyle(color: Colors.white54, fontSize: 12),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amberAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                final String targetId = idCtrl.text.trim();
                if (targetId.isEmpty) return;
                final String targetName = nameCtrl.text.trim().isNotEmpty
                    ? nameCtrl.text.trim()
                    : 'Room $targetId';
                Navigator.pop(ctx);

                if (widget.onSendInviteRequest != null) {
                  await widget.onSendInviteRequest!(
                    widget.currentRoomId,
                    targetId,
                    targetName,
                  );
                } else {
                  _beginActiveBattle(
                    mode: 'invite',
                    rivalRoomId: targetId,
                    rivalName: targetName,
                    rivalAvatar: '',
                    durationSec: widget.durationSeconds,
                  );
                }
              },
              child: const Text(
                'Send Request',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatTimer(int sec) {
    final int m = sec ~/ 60;
    final int s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildIncomingInvitePopup() {
    final invite = _incomingInvite;
    if (invite == null) return const SizedBox.shrink();

    return Material(
      color: Colors.black.withOpacity(0.68),
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2A0845), Color(0xFF6441A5)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PK BATTLE INVITE',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.amberAccent.withOpacity(0.7)),
                ),
                child: Text(
                  'Expires in ${_formatTimer(_inviteRemainingSeconds)}',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${invite.fromRoomName} (ID: ${invite.fromRoomId}) invited your room for PK!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        final req = invite;
                        _removeInviteOverlay();
                        _resetAll();
                        unawaited(
                          Future.sync(() async {
                            await widget.onRejectInviteRequest?.call(req);
                            if (widget.currentRoomId.isNotEmpty) {
                              await PkFirestoreInviteService.clearInvite(
                                widget.currentRoomId,
                              );
                            }
                          }),
                        );
                      },
                      child: const Text(
                        'Reject',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent.shade700,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        final req = invite;
                        _removeInviteOverlay();
                        _beginActiveBattle(
                          mode: 'invite_accepted',
                          rivalRoomId: req.fromRoomId,
                          rivalName: req.fromRoomName,
                          rivalAvatar: req.fromRoomAvatar,
                          durationSec: req.durationSeconds,
                        );
                        unawaited(
                          Future.sync(
                              () => widget.onAcceptInviteRequest?.call(req)),
                        );
                      },
                      child: const Text(
                        'Accept',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

 @override
  void dispose() {
    _roomPkSub?.cancel();
    _battleDocSub?.cancel();
    _removeInviteOverlay();
    _countdownTimer?.cancel();
    _matchSearchTimer?.cancel();
    _autoCloseResultTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // রুমের মূল PK বাটন (bottom: 100, right: 15 পজিশনে বসে - Unique Dark Glass 3D VS + Owner/Admin চেক)
        GestureDetector(
          onTap: () {
            if (!mounted) return;
            if (!widget.canControlPk) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content:
                      Text('only room woner & admin'),
                  duration: Duration(seconds: 2),
                ),
              );
              return;
            }
            if (_stage == PkBattleStage.idle) {
              _openPkModeSheet();
            } else if (_stage == PkBattleStage.matching) {
              _resetAll();
            }
          },
          child: Opacity(
            opacity: widget.canControlPk ? 1.0 : 0.6,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF1E1B3A),
                    Color(0xFF111326),
                    Color(0xFF090A14),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  width: 1.5,
                  color: const Color(0xFF00E5FF).withOpacity(0.75),
                ),
                boxShadow: [
                  // ডার্ক ৩ডি বেস ডেপথ
                  const BoxShadow(
                    color: Color(0xFF05060E),
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                  // সূক্ষ্ম সায়ান ও ভায়োলেট নিওন গ্লো
                  BoxShadow(
                    color: const Color(0xFF7C4DFF).withOpacity(0.35),
                    offset: const Offset(0, 5),
                    blurRadius: 12,
                    spreadRadius: 0.5,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // ভেতরের সূক্ষ্ম গ্লাস রিম
                  Container(
                    margin: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.5),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.10),
                          Colors.transparent,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  // উপরের স্লিক গ্লাস শাইন লাইন
                  Positioned(
                    top: 4,
                    left: 9,
                    right: 9,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white.withOpacity(0.18),
                      ),
                    ),
                  ),
                  // VS অথবা একটিভ টাইমার টেক্সট (সেকেন্ডের সাইজ কমানো হয়েছে যাতে না কাটে)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          Color(0xFF84FFFF),
                          Color(0xFFFFFFFF),
                          Color(0xFFB388FF),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds),
                      child: Text(
                        _stage == PkBattleStage.active
                            ? '${_remainingSeconds}s'
                            : 'VS',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: _stage == PkBattleStage.active ? 11.2 : 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing:
                              _stage == PkBattleStage.active ? 0 : 1.2,
                          shadows: const [
                            Shadow(
                              color: Color(0xFF00E5FF),
                              offset: Offset(0, 0),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Matching অবস্থায় ব্যাজ/ইন্ডিকেটর
        if (_stage == PkBattleStage.matching)
          Positioned(
            top: -28,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amberAccent, width: 1),
              ),
              child: const Text(
                'Matching...',
                style: TextStyle(color: Colors.amberAccent, fontSize: 10),
              ),
            ),
          ),

        // ইনকামিং ইনভাইট পপ-আপ (Reject ও Accept বাটনসহ)
        if (_stage == PkBattleStage.invitedReceived && _incomingInvite != null)
          _buildFullScreenOverlay(context, child: _buildIncomingInvitePopup()),

        // Active PK হাফ-স্ক্রিন (লেফট-রাইট) ওভারলে
        if (_stage == PkBattleStage.active)
          _buildFullScreenOverlay(
            context,
            child: _buildActivePkBattleHud(context),
          ),

        // ম্যাচ শেষ হলে Win / Lose / Draw পপ-আপ (৫ সেকেন্ড পর অটো-ক্লোজ + ক্রস ও OK বাটন)
        if (_stage == PkBattleStage.ended && _outcome != PkBattleOutcome.none)
          _buildFullScreenOverlay(context, child: _buildResultPopup()),
      ],
    );
  }

  Widget _buildFullScreenOverlay(BuildContext context,
      {required Widget child}) {
    final screen = MediaQuery.sizeOf(context);
    return Positioned(
      left: -screen.width + 59,
      top: -screen.height + 144,
      width: screen.width,
      height: screen.height,
      child: child,
    );
  }

  String _formatPkScore(int score) {
    if (score >= 1000000) {
      final double mVal = score / 1000000;
      final String fixed = mVal.toStringAsFixed(1);
      return '${fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed}M';
    }
    if (score >= 1000) {
      final double kVal = score / 1000;
      final String fixed = kVal.toStringAsFixed(1);
      return '${fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed}k';
    }
    return '$score';
  }

  Widget _buildActivePkBattleHud(BuildContext context) {
    final int total = math.max(1, _leftScore + _rightScore);
    final double leftRatio = (_leftScore == 0 && _rightScore == 0)
        ? 0.5
        : (_leftScore / total).clamp(0.08, 0.92);

    return IgnorePointer(
      ignoring: true,
      child: Stack(
        children: [
          // সিটের মাঝখানে VS ব্যাজ (আরও নিচে নামানো হয়েছে)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 265,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD54F), Color(0xFFFF3D00)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Text(
                  'VS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),

          // লেফট-রাইট হাফ-স্ক্রিন PK স্কোর কার্ড ও টাইমার (আরও নিচে নামানো হয়েছে)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 308,
            left: 8,
            right: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // টাইমার ব্যাজ
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amberAccent, width: 1.2),
                  ),
                  child: Text(
                    'PK ${_formatTimer(_remainingSeconds)}',
                    style: const TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),

                // হাফ-স্ক্রিন লেফট ও রাইট রুম কার্ড (Voice & Music Sync Active)
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildHalfRoomPanel(
                        title: widget.leftRoomName.isNotEmpty
                            ? widget.leftRoomName
                            : 'Our Room',
                        avatar: widget.leftRoomAvatar,
                        score: _leftScore,
                        supporters: widget.leftTopSupporters,
                        isLeft: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 1,
                      child: _buildHalfRoomPanel(
                        title: _rivalName,
                        avatar: _rivalAvatar,
                        score: _rightScore,
                        supporters: widget.rightTopSupporters,
                        isLeft: false,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // দুই রুমে সেইম রিয়েল গিফট কাউন্ট প্রগ্রেস বার
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.62),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatPkScore(_leftScore),
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            'GIFT COUNT',
                            style: TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _formatPkScore(_rightScore),
                            style: const TextStyle(
                              color: Colors.pinkAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 7,
                          child: Row(
                            children: [
                              Expanded(
                                flex: (leftRatio * 1000).round(),
                                child: Container(color: Colors.cyanAccent),
                              ),
                              Expanded(
                                flex: ((1.0 - leftRatio) * 1000).round(),
                                child: Container(color: Colors.pinkAccent),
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
        ],
      ),
    );
  }

  Widget _buildHalfRoomPanel({
    required String title,
    required String avatar,
    required int score,
    required List<PkSupporterEntry> supporters,
    required bool isLeft,
  }) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isLeft
              ? [
                  const Color(0xFF1A237E).withOpacity(0.88),
                  const Color(0xFF4A148C).withOpacity(0.88),
                ]
              : [
                  const Color(0xFF880E4F).withOpacity(0.88),
                  const Color(0xFF311B92).withOpacity(0.88),
                ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLeft ? Colors.cyanAccent : Colors.pinkAccent,
          width: 1.4,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: Colors.white24,
                backgroundImage: avatar.isNotEmpty
                    ? CachedNetworkImageProvider(avatar)
                    : null,
                child: avatar.isEmpty
                    ? const Icon(Icons.groups, size: 13, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _formatPkScore(score),
            style: const TextStyle(
              color: Colors.amberAccent,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (idx) {
              final sup = idx < supporters.length ? supporters[idx] : null;
              return Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.35),
                  border: Border.all(color: Colors.amberAccent, width: 1),
                ),
                child: sup != null && sup.avatarUrl.isNotEmpty
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: sup.avatarUrl,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Center(
                        child: Text(
                          '${idx + 1}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildResultPopup() {
    final bool isWin = _outcome == PkBattleOutcome.win;
    final bool isDraw = _outcome == PkBattleOutcome.draw;
    final String label =
        isWin ? 'YOU WIN!' : (isDraw ? 'MATCH DRAW' : 'YOU LOSE');

    return Container(
      color: Colors.black.withOpacity(0.65),
      alignment: Alignment.center,
      child: Container(
        width: 295,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2A0845), Color(0xFF6441A5)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.amberAccent, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 24),
                Text(
                  label,
                  style: TextStyle(
                    color: isWin
                        ? Colors.amberAccent
                        : (isDraw ? Colors.cyanAccent : Colors.pinkAccent),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                GestureDetector(
                  onTap: _resetAll,
                  child: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${_formatPkScore(_leftScore)}  VS  ${_formatPkScore(_rightScore)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amberAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: _resetAll,
              child: const Text(
                'OK',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PkFirestoreInviteService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static String _lastShownInviteId = '';
  static const int defaultInviteTimeoutSeconds = 120; // ২ মিনিট

  /// রুম ID দিয়ে Firestore থেকে রুমের নাম ও প্রোফাইল পিক আনা
  static Future fetchRoomInfo(String roomId) async {
    final String cleanId = roomId.trim();
    if (cleanId.isEmpty) {
      return {'name': '', 'avatar': ''};
    }

    try {
      final snap = await _db.collection('rooms').doc(cleanId).get();
      final data = snap.data();
      if (data == null) {
        return {'name': 'Room $cleanId', 'avatar': ''};
      }

      final String name = (data['roomName'] ??
              data['name'] ??
              data['title'] ??
              data['room_name'] ??
              '')
          .toString()
          .trim();

      final String avatar = (data['roomProfileImage'] ??
              data['roomAvatar'] ??
              data['avatar'] ??
              data['photoUrl'] ??
              data['image'] ??
              data['room_image'] ??
              '')
          .toString()
          .trim();

      return {
        'name': name.isNotEmpty ? name : 'Room $cleanId',
        'avatar': avatar,
      };
    } catch (e) {
      debugPrint('ক FETCH_ROOM_INFO_ERR ($cleanId) -> $e');
      return {'name': 'Room $cleanId', 'avatar': ''};
    }
  }

  static Future<void> sendInvite({
    required String fromRoomId,
    required String fromRoomName,
    String fromRoomAvatar = '',
    required String targetRoomId,
    int durationSeconds = 180,
    int inviteTimeoutSeconds = defaultInviteTimeoutSeconds,
  }) async {
    final String cleanTargetId = targetRoomId.trim();
    if (cleanTargetId.isEmpty) return;

    final targetInfo = await fetchRoomInfo(cleanTargetId);
    final String resolvedTargetName = (targetInfo['name'] ?? '').isNotEmpty
        ? targetInfo['name']!
        : 'Room $cleanTargetId';
    final String resolvedTargetAvatar = targetInfo['avatar'] ?? '';

    final int nowMillis = DateTime.now().millisecondsSinceEpoch;
    final int expiresAtMillis = nowMillis + (inviteTimeoutSeconds * 1000);
    final String inviteId = '${fromRoomId}_$nowMillis';

    await _db.collection('rooms').doc(cleanTargetId).set({
      'pkInvite': {
        'inviteId': inviteId,
        'status': 'pending',
        'fromRoomId': fromRoomId,
        'fromRoomName':
            fromRoomName.isNotEmpty ? fromRoomName : 'Room $fromRoomId',
        'fromRoomAvatar': fromRoomAvatar,
        'targetRoomId': cleanTargetId,
        'targetRoomName': resolvedTargetName,
        'targetRoomAvatar': resolvedTargetAvatar,
        'durationSeconds': durationSeconds,
        'inviteTimeoutSeconds': inviteTimeoutSeconds,
        'createdAtMillis': nowMillis,
        'expiresAtMillis': expiresAtMillis,
        'timestamp': FieldValue.serverTimestamp(),
      },
    }, SetOptions(merge: true));
  }

  static Future<void> clearInvite(String roomId) async {
    if (roomId.trim().isEmpty) return;
    await _db.collection('rooms').doc(roomId.trim()).set({
      'pkInvite': FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  static StreamSubscription<DocumentSnapshot> listenForInvite({
    required String currentRoomId,
    required PkBattleController controller,
  }) {
    if (currentRoomId.trim().isEmpty) {
      return const Stream<DocumentSnapshot>.empty().listen((_) {});
    }

    return _db
        .collection('rooms')
        .doc(currentRoomId.trim())
        .snapshots()
        .listen((snap) {
      final rawData = snap.data();
      if (rawData is! Map<String, dynamic>) return;

      final rawInvite = rawData['pkInvite'];
      if (rawInvite is! Map) return;

      final inviteMap = Map<String, dynamic>.from(rawInvite);
      final String status = (inviteMap['status'] ?? '').toString();
      if (status != 'pending') return;

      final int nowMillis = DateTime.now().millisecondsSinceEpoch;
      final int timeoutSec = (inviteMap['inviteTimeoutSeconds'] ??
              defaultInviteTimeoutSeconds) is int
          ? inviteMap['inviteTimeoutSeconds'] as int
          : int.tryParse('${inviteMap['inviteTimeoutSeconds']}') ??
              defaultInviteTimeoutSeconds;

      int? expiresAtMillis = inviteMap['expiresAtMillis'] is int
          ? inviteMap['expiresAtMillis'] as int
          : int.tryParse('${inviteMap['expiresAtMillis'] ?? ''}');

      if (expiresAtMillis == null) {
        final int? createdAtMillis = inviteMap['createdAtMillis'] is int
            ? inviteMap['createdAtMillis'] as int
            : int.tryParse('${inviteMap['createdAtMillis'] ?? ''}');
        if (createdAtMillis != null) {
          expiresAtMillis = createdAtMillis + (timeoutSec * 1000);
        }
      }

      if (expiresAtMillis == null || nowMillis >= expiresAtMillis) {
        unawaited(clearInvite(currentRoomId));
        return;
      }

      final String fromRoomId = (inviteMap['fromRoomId'] ?? '').toString();
      final String inviteId =
          (inviteMap['inviteId'] ?? '${fromRoomId}_$expiresAtMillis')
              .toString();

      if (inviteId.isEmpty || inviteId == _lastShownInviteId) return;
      _lastShownInviteId = inviteId;

      final String fromRoomName =
          (inviteMap['fromRoomName'] ?? 'Room $fromRoomId').toString();
      final String fromRoomAvatar =
          (inviteMap['fromRoomAvatar'] ?? '').toString();
      final int durationSeconds = (inviteMap['durationSeconds'] ?? 180) is int
          ? inviteMap['durationSeconds'] as int
          : int.tryParse('${inviteMap['durationSeconds']}') ?? 180;

      controller.showIncomingInvite(
        PkInviteRequest(
          inviteId: inviteId,
          fromRoomId: fromRoomId,
          fromRoomName: fromRoomName,
          fromRoomAvatar: fromRoomAvatar,
          durationSeconds: durationSeconds,
          inviteTimeoutSeconds: timeoutSec,
          expiresAtMillis: expiresAtMillis,
        ),
      );
    });
  }

  /// সেন্ডার রুমে (Room A): টার্গেট রুমে (Room B) পাঠানো ইনভাইট 'accepted' হলে PK শুরু করা
  static StreamSubscription<DocumentSnapshot> listenForInviteAccepted({
    required String targetRoomId,
    required String rivalRoomName,
    String rivalRoomAvatar = '',
    required int durationSeconds,
    required PkBattleController controller,
    void Function()? onAccepted,
  }) {
    if (targetRoomId.trim().isEmpty) {
      return const Stream<DocumentSnapshot>.empty().listen((_) {});
    }

    bool triggered = false;
    final String cleanTargetId = targetRoomId.trim();

    return _db
        .collection('rooms')
        .doc(cleanTargetId)
        .snapshots()
        .listen((snap) async {
      if (triggered) return;

      final rawData = snap.data();
      if (rawData is! Map<String, dynamic>) return;

      final rawInvite = rawData['pkInvite'];
      if (rawInvite is! Map) return;

      final inviteMap = Map<String, dynamic>.from(rawInvite);
      final String status = (inviteMap['status'] ?? '').toString();

      if (status == 'accepted') {
        triggered = true;
        onAccepted?.call();

        String finalName =
            (inviteMap['targetRoomName'] ?? rivalRoomName).toString().trim();
        String finalAvatar = (inviteMap['targetRoomAvatar'] ?? rivalRoomAvatar)
            .toString()
            .trim();

        if (finalName.isEmpty || finalAvatar.isEmpty) {
          final fetched = await fetchRoomInfo(cleanTargetId);
          if (finalName.isEmpty && (fetched['name'] ?? '').isNotEmpty) {
            finalName = fetched['name']!;
          }
          if (finalAvatar.isEmpty && (fetched['avatar'] ?? '').isNotEmpty) {
            finalAvatar = fetched['avatar']!;
          }
        }

        if (finalName.isEmpty) {
          finalName = 'Room $cleanTargetId';
        }

        controller.startBattle(
          rivalRoomId: cleanTargetId,
          rivalName: finalName,
          rivalAvatar: finalAvatar,
          durationSeconds: durationSeconds,
        );

        // দুই রুমে ম্যাচ শুরু হয়ে গেলে পুরোনো ইনভাইট ডাটা পরিষ্কার করে দেওয়া
        await clearInvite(cleanTargetId);
      } else if (status == 'rejected') {
        triggered = true;
        onAccepted?.call();
        await clearInvite(cleanTargetId);
      }
    });
  }

  static Future<void> updateInviteStatus({
    required String roomId,
    required String status,
  }) async {
    if (roomId.trim().isEmpty) return;
    await _db.collection('rooms').doc(roomId.trim()).set({
      'pkInvite': {
        'status': status,
        'respondedAtMillis': DateTime.now().millisecondsSinceEpoch,
      },
    }, SetOptions(merge: true));
  }
}

class PkFirestoreSyncService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// যেকোনো দুই রুমের জন্য একই battleId তৈরি করবে (ক্রম নির্বিশেষে)
  static String buildBattleId(String roomA, String roomB) {
    final List<String> sorted = [roomA.trim(), roomB.trim()]..sort();
    return '${sorted[0]}__${sorted[1]}';
  }

  /// রুমের ডকুমেন্টে লাইভ PK তথ্য সেভ/মুছে ফেলা
  static Future<void> setRoomPkState({
    required String roomId,
    required bool isActive,
    String rivalRoomId = '',
    String rivalRoomName = '',
    String rivalRoomAvatar = '',
    int durationSeconds = 180,
  }) async {
    if (roomId.trim().isEmpty) return;

    final String cleanRoomId = roomId.trim();
    final String cleanRivalId = rivalRoomId.trim();

    await _db.collection('rooms').doc(cleanRoomId).set({
      'isPKActive': isActive,
      'activePk': isActive
          ? {
              'battleId': buildBattleId(cleanRoomId, cleanRivalId),
              'rivalRoomId': cleanRivalId,
              'rivalRoomName': rivalRoomName,
              'rivalRoomAvatar': rivalRoomAvatar,
              'durationSeconds': durationSeconds,
              'updatedAt': FieldValue.serverTimestamp(),
            }
          : FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  /// নতুন PK শুরু হলে পুরোনো স্কোর মুছে একদম 0 থেকে battle ডকুমেন্ট তৈরি করবে
  static Future<void> initBattleDoc({
    required String myRoomId,
    required String rivalRoomId,
    required int durationSeconds,
  }) async {
    if (myRoomId.trim().isEmpty || rivalRoomId.trim().isEmpty) return;

    final String battleId = buildBattleId(myRoomId, rivalRoomId);
    final docRef = _db.collection('pk_battles').doc(battleId);

    await docRef.set({
      'battleId': battleId,
      'roomAId': myRoomId.trim(),
      'roomBId': rivalRoomId.trim(),
      'roomAScore': 0,
      'roomBScore': 0,
      'status': 'active',
      'durationSeconds': durationSeconds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// PK শেষ হলে স্কোর রিসেট করে ম্যাচ ক্লোজ করা
  static Future<void> finishAndResetBattle({
    required String myRoomId,
    required String rivalRoomId,
  }) async {
    if (myRoomId.trim().isEmpty || rivalRoomId.trim().isEmpty) return;

    final String battleId = buildBattleId(myRoomId, rivalRoomId);
    final docRef = _db.collection('pk_battles').doc(battleId);

    await docRef.set({
      'roomAScore': 0,
      'roomBScore': 0,
      'status': 'ended',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// যে রুমে গিফট হবে, সেই রুমের স্কোর Firestore-এ লাইভ বাড়ানো (শুধু active ম্যাচে)
  static Future<void> addScoreToBattle({
    required String myRoomId,
    required String rivalRoomId,
    required String giftRoomId,
    required int points,
  }) async {
    if (points <= 0 || myRoomId.trim().isEmpty || rivalRoomId.trim().isEmpty) {
      return;
    }

    final String battleId = buildBattleId(myRoomId, rivalRoomId);
    final docRef = _db.collection('pk_battles').doc(battleId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? {};

      if (snap.exists && data['status'] == 'ended') {
        return;
      }

      final String docRoomA = (data['roomAId'] ?? myRoomId.trim()).toString();
      final bool giftBelongsToRoomA = giftRoomId.trim() == docRoomA;

      tx.set(
        docRef,
        {
          'battleId': battleId,
          'roomAId': docRoomA,
          'roomBId': (data['roomBId'] ?? rivalRoomId.trim()).toString(),
          if (giftBelongsToRoomA) 'roomAScore': FieldValue.increment(points),
          if (!giftBelongsToRoomA) 'roomBScore': FieldValue.increment(points),
          'status': 'active',
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  /// দুই রুমে লাইভ স্কোর শোনার লিসেনার (নিজের রুম সবসময় Left, প্রতিপক্ষ Right)
  static StreamSubscription<DocumentSnapshot> listenLiveScores({
    required String myRoomId,
    required String rivalRoomId,
    required void Function(int leftScore, int rightScore) onScoresChanged,
  }) {
    if (myRoomId.trim().isEmpty || rivalRoomId.trim().isEmpty) {
      return const Stream<DocumentSnapshot>.empty().listen((_) {});
    }

    final String battleId = buildBattleId(myRoomId, rivalRoomId);

    return _db
        .collection('pk_battles')
        .doc(battleId)
        .snapshots()
        .listen((snap) {
      final data = snap.data() as Map<String, dynamic>?;
      if (data == null) return;

      // ম্যাচ শেষ হয়ে গেলে স্কোর 0 করে উইনিং পপ-আপের রেজাল্ট মুছবে না
      if (data['status'] == 'ended') {
        return;
      }

      final int aScore = (data['roomAScore'] ?? 0) is int
          ? data['roomAScore'] as int
          : int.tryParse('${data['roomAScore']}') ?? 0;
      final int bScore = (data['roomBScore'] ?? 0) is int
          ? data['roomBScore'] as int
          : int.tryParse('${data['roomBScore']}') ?? 0;

      final String docRoomA = (data['roomAId'] ?? '').toString();
      if (docRoomA == myRoomId.trim()) {
        onScoresChanged(aScore, bScore);
      } else {
        onScoresChanged(bScore, aScore);
      }
    });
  }
}