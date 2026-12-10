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
  final String fromRoomId;
  final String fromRoomName;
  final String fromRoomAvatar;
  final int durationSeconds;

  const PkInviteRequest({
    required this.fromRoomId,
    required this.fromRoomName,
    this.fromRoomAvatar = '',
    this.durationSeconds = 180,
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

  /// রিয়েল Match PK শুরু করতে: ম্যাচ পেলে `rivalRoomId`, `rivalName`, `rivalAvatar` রিটার্ন করুন
  final Future? Function(String currentRoomId)? onMatchPkRequested;

  /// রিয়েল Invite PK রিকোয়েস্ট পাঠাতে সার্ভার/ডাটাবেসে কল করুন
  final Future<void> Function(
    String fromRoomId,
    String targetRoomId,
    String targetRoomName,
  )? onSendInviteRequest;

  /// ইনকামিং ইনভাইট Accept করলে সার্ভার/ডাটাবেসে জানান
  final Future<void> Function(PkInviteRequest invite)? onAcceptInviteRequest;

  /// ইনকামিং ইনভাইট Reject করলে সার্ভার/ডাটাবেসে জানান
  final Future<void> Function(PkInviteRequest invite)? onRejectInviteRequest;

  /// PK শুরু হলে দুই রুমের অডিও/কথা ও মিউজিক সিঙ্ক সক্রিয় করতে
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

  late int _remainingSeconds;
  late int _leftScore;
  late int _rightScore;
  late String _rivalRoomId;
  late String _rivalName;
  late String _rivalAvatar;
  PkInviteRequest? _incomingInvite;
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
  }

  @override
  void didUpdateWidget(covariant PkBattleFeatureHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bindController();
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
      setState(() {
        _incomingInvite = invite;
        _stage = PkBattleStage.invitedReceived;
      });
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

  void _resetAll() {
    _countdownTimer?.cancel();
    _matchSearchTimer?.cancel();
    _autoCloseResultTimer?.cancel();
    setState(() {
      _stage = PkBattleStage.idle;
      _outcome = PkBattleOutcome.none;
      _incomingInvite = null;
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

    // ফলব্যাক ম্যাচমেকিং (আপনার রিয়েল সার্ভার কলব্যাক না দিলে ২ সেকেন্ডে কানেক্ট করবে)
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
  }) {
    _countdownTimer?.cancel();
    _autoCloseResultTimer?.cancel();
    setState(() {
      _stage = PkBattleStage.active;
      _outcome = PkBattleOutcome.none;
      _incomingInvite = null;
      _rivalRoomId = rivalRoomId;
      _rivalName = rivalName.isNotEmpty ? rivalName : 'Rival Room';
      _rivalAvatar = rivalAvatar;
      _remainingSeconds = durationSec;
      _leftScore = widget.leftScore;
      _rightScore = widget.rightScore;
      _hasNotifiedEnd = false;
    });

    // দুই রুমের ইউজার একসাথে কথা বলতে ও মিউজিক সিঙ্ক করতে রুম হুক কল হবে
    widget.onBattleStarted?.call(mode, _rivalRoomId, _rivalName);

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

    // ম্যাচ শেষ হলে ৫ সেকেন্ড পর নিজে নিজে রেজাল্ট পপ-আপ বন্ধ হবে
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
                  // রিয়েল সার্ভার/সকেট কানেক্ট না থাকলে ডেমো ইনকামিং রিকোয়েস্ট দেখাবে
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

  @override
  void dispose() {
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
        // রুমের মূল PK বাটন (bottom: 100, right: 15 পজিশনে বসে)
        GestureDetector(
          onTap: () {
            if (!mounted) return;
            if (_stage == PkBattleStage.idle) {
              _openPkModeSheet();
            } else if (_stage == PkBattleStage.matching) {
              _resetAll();
            }
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF1744), Color(0xFF7B1FA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amberAccent, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.amberAccent.withOpacity(0.45),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Center(
              child: Text(
                _stage == PkBattleStage.active ? '${_remainingSeconds}s' : 'PK',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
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

  Widget _buildIncomingInvitePopup() {
    final invite = _incomingInvite!;
    return Container(
      color: Colors.black.withOpacity(0.68),
      alignment: Alignment.center,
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
                    onPressed: () async {
                      await widget.onRejectInviteRequest?.call(invite);
                      _resetAll();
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
                    onPressed: () async {
                      await widget.onAcceptInviteRequest?.call(invite);
                      _beginActiveBattle(
                        mode: 'invite_accepted',
                        rivalRoomId: invite.fromRoomId,
                        rivalName: invite.fromRoomName,
                        rivalAvatar: invite.fromRoomAvatar,
                        durationSec: invite.durationSeconds,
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
          // সিটের মাঝখানে VS ব্যাজ
          Positioned(
            top: MediaQuery.paddingOf(context).top + 112,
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

          // লেফট-রাইট হাফ-স্ক্রিন PK স্কোর কার্ড ও টাইমার
          Positioned(
            top: MediaQuery.paddingOf(context).top + 150,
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

  /// যে রুমে ইনভাইট পাঠাবেন, সেই রুমের ডকুমেন্টে ইনভাইট লিখে দেবে
  static Future<void> sendInvite({
    required String fromRoomId,
    required String fromRoomName,
    String fromRoomAvatar = '',
    required String targetRoomId,
    int durationSeconds = 180,
  }) async {
    if (targetRoomId.trim().isEmpty) return;

    await _db.collection('rooms').doc(targetRoomId.trim()).set({
      'pkInvite': {
        'status': 'pending', // pending | accepted | rejected
        'fromRoomId': fromRoomId,
        'fromRoomName': fromRoomName.isNotEmpty ? fromRoomName : 'Room $fromRoomId',
        'fromRoomAvatar': fromRoomAvatar,
        'targetRoomId': targetRoomId.trim(),
        'durationSeconds': durationSeconds,
        'timestamp': FieldValue.serverTimestamp(),
      },
    }, SetOptions(merge: true));
  }

  /// টার্গেট রুমে ইনকামিং ইনভাইট শোনার লিসেনার
  static StreamSubscription<DocumentSnapshot> listenForInvite({
    required String currentRoomId,
    required PkBattleController controller,
    String? lastHandledInviteKey,
    void Function(String key)? onInviteShown,
  }) {
    return _db
        .collection('rooms')
        .doc(currentRoomId)
        .snapshots()
        .listen((snap) {
      final data = snap.data();
      if (data == null || data['pkInvite'] is! Map<String, dynamic>) return;

      final inviteMap = Map<String, dynamic>.from(data['pkInvite']);
      if (inviteMap['status'] != 'pending') return;

      final String fromRoomId = (inviteMap['fromRoomId'] ?? '').toString();
      final String fromRoomName =
          (inviteMap['fromRoomName'] ?? 'Room $fromRoomId').toString();
      final String fromRoomAvatar =
          (inviteMap['fromRoomAvatar'] ?? '').toString();
      final int durationSeconds =
          (inviteMap['durationSeconds'] ?? 180) is int
              ? inviteMap['durationSeconds'] as int
              : int.tryParse('${inviteMap['durationSeconds']}') ?? 180;

      final String inviteKey =
          '${fromRoomId}_${inviteMap['timestamp']?.toString() ?? ''}';
      if (lastHandledInviteKey != null && lastHandledInviteKey == inviteKey) {
        return;
      }

      onInviteShown?.call(inviteKey);
      controller.showIncomingInvite(
        PkInviteRequest(
          fromRoomId: fromRoomId,
          fromRoomName: fromRoomName,
          fromRoomAvatar: fromRoomAvatar,
          durationSeconds: durationSeconds,
        ),
      );
    });
  }

  /// Accept বা Reject করলে স্ট্যাটাস আপডেট করা
  static Future<void> updateInviteStatus({
    required String roomId,
    required String status, // 'accepted' বা 'rejected'
  }) async {
    if (roomId.trim().isEmpty) return;
    await _db.collection('rooms').doc(roomId.trim()).set({
      'pkInvite': {
        'status': status,
      },
    }, SetOptions(merge: true));
  }
}