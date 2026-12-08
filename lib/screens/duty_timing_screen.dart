import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DutyTimingScreen extends StatefulWidget {
  final String userDocId;

  const DutyTimingScreen({Key? key, required this.userDocId}) : super(key: key);

  @override
  State<DutyTimingScreen> createState() => _DutyTimingScreenState();
}

class _DutyTimingScreenState extends State<DutyTimingScreen> {
  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  bool _isRollingOverMonth = false;
  String? _lastHandledRolloverKey;

  String _monthNameFromNumber(int month) {
    return _monthNames[(month - 1).clamp(0, 11)];
  }

  String _getCurrentMonthName() {
    return _monthNameFromNumber(DateTime.now().month);
  }

  String _monthKey(int year, int month) {
    final m = month.toString().padLeft(2, '0');
    return '$year-$m';
  }

  String _dateKey(int year, int month, int day) {
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$year-$m-$d';
  }

  String _formatHoursAndMinutes(int minutes) {
    final safeMin = minutes < 0 ? 0 : minutes;
    final h = safeMin ~/ 60;
    final m = safeMin % 60;
    if (h > 0 && m > 0) return '${h}h ${m}m';
    if (h > 0) return '${h}h';
    return '${m}m';
  }

  int _parseInt(dynamic raw) {
    if (raw == null) return 0;
    if (raw is int) return raw;
    if (raw is double) return raw.round();
    return int.tryParse(raw.toString()) ?? 0;
  }

  double _parseDouble(dynamic raw) {
    if (raw == null) return 0.0;
    if (raw is double) return raw;
    if (raw is int) return raw.toDouble();
    return double.tryParse(raw.toString()) ?? 0.0;
  }

  /// ইউজারের ডকুমেন্ট থেকে দিনভিত্তিক মিনিট ম্যাপ বের করা (বিভিন্ন ফিল্ড নাম সাপোর্টসহ)
  Map<String, int> _extractDailyMinutesMap(Map<String, dynamic> userData) {
    final Map<String, int> result = {};

    void mergeMap(dynamic source) {
      if (source is Map) {
        source.forEach((key, val) {
          final k = key.toString();
          final mins = val is Map
              ? _parseInt(val['minutes'] ?? val['mins'] ?? val['totalMinutes'])
              : _parseInt(val);
          if (k.isNotEmpty && mins > 0) {
            result[k] = (result[k] ?? 0) + mins;
          }
        });
      }
    }

    mergeMap(userData['dailyDutyMinutes']);
    mergeMap(userData['dailyDutyLogs']);
    mergeMap(userData['dutyByDate']);

    return result;
  }

  /// লাস্ট ৬ মাসের রেকর্ড লিস্ট পার্স করা
  List _extractSixMonthHistory(Map<String, dynamic> userData) {
    final rawList = userData['sixMonthDutyHistory'] ?? userData['monthlyDutyHistory'];
    final List list = [];

    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          final mKey = (item['monthKey'] ?? '').toString();
          final monthNum = _parseInt(item['month']);
          final yearNum = _parseInt(item['year']);
          final monthName = (item['monthName'] ??
                  (monthNum >= 1 && monthNum <= 12
                      ? _monthNameFromNumber(monthNum)
                      : 'Month'))
              .toString();
          final mins = _parseInt(item['minutes'] ?? item['totalMinutes']);
          final hrs = item['hours'] != null
              ? _parseDouble(item['hours'])
              : double.parse((mins / 60.0).toStringAsFixed(2));

          list.add({
            'monthKey': mKey,
            'year': yearNum,
            'month': monthNum,
            'monthName': monthName,
            'minutes': mins,
            'hours': hrs,
          });
        }
      }
    }

    list.sort((a, b) => (b['monthKey'] ?? '').toString().compareTo((a['monthKey'] ?? '').toString()));
    if (list.length > 6) {
      return list.sublist(0, 6);
    }
    return list;
  }

  /// মাস শেষ হয়ে নতুন মাস শুরু হলে আগের মাসের মোট হিসেব লাস্ট ৬ মাসে যোগ করে পুরনো ফিল্ড রিসেট করা
  Future<void> _handleMonthRolloverIfNeeded({
    required Map<String, dynamic> userData,
    required DateTime now,
    required String currentMonthKey,
    required Map<String, int> dailyMap,
    required int fallbackTotalMinutes,
  }) async {
    final storedMonthKey = (userData['dutyCycleMonthKey'] ?? '').toString();

    // প্রথমবার শুরু হলে বর্তমান মাসের key সেট করে দেওয়া
    if (storedMonthKey.isEmpty) {
      final guardKey = 'init_$currentMonthKey';
      if (_isRollingOverMonth || _lastHandledRolloverKey == guardKey) return;
      _isRollingOverMonth = true;
      _lastHandledRolloverKey = guardKey;
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userDocId)
            .set({
          'dutyCycleMonthKey': currentMonthKey,
          'currentMonthName': _monthNameFromNumber(now.month),
        }, SetOptions(merge: true));
      } catch (_) {} finally {
        if (mounted) _isRollingOverMonth = false;
      }
      return;
    }

    if (storedMonthKey == currentMonthKey) return;

    final rolloverGuard = '${storedMonthKey}_to_$currentMonthKey';
    if (_isRollingOverMonth || _lastHandledRolloverKey == rolloverGuard) return;

    _isRollingOverMonth = true;
    _lastHandledRolloverKey = rolloverGuard;

    try {
      int prevYear = now.year;
      int prevMonth = now.month - 1;
      if (prevMonth < 1) {
        prevMonth = 12;
        prevYear -= 1;
      }

      final parts = storedMonthKey.split('-');
      if (parts.length == 2) {
        final parsedY = int.tryParse(parts[0]);
        final parsedM = int.tryParse(parts[1]);
        if (parsedY != null && parsedM != null && parsedM >= 1 && parsedM <= 12) {
          prevYear = parsedY;
          prevMonth = parsedM;
        }
      }

      final prevPrefix = _monthKey(prevYear, prevMonth);
      int archivedMinutes = 0;
      dailyMap.forEach((dateStr, mins) {
        if (dateStr.startsWith(prevPrefix)) {
          archivedMinutes += mins;
        }
      });

      if (archivedMinutes == 0 && userData['currentMonthMinutes'] != null) {
        archivedMinutes = _parseInt(userData['currentMonthMinutes']);
      }
      if (archivedMinutes == 0 && fallbackTotalMinutes > 0) {
        archivedMinutes = fallbackTotalMinutes;
      }

      final double archivedHours =
          double.parse((archivedMinutes / 60.0).toStringAsFixed(2));
      final String prevMonthName = _monthNameFromNumber(prevMonth);

      final List history = _extractSixMonthHistory(userData);
      history.removeWhere((e) => (e['monthKey'] ?? '').toString() == prevPrefix);
      history.insert(0, {
        'monthKey': prevPrefix,
        'year': prevYear,
        'month': prevMonth,
        'monthName': prevMonthName,
        'minutes': archivedMinutes,
        'hours': archivedHours,
      });

      history.sort(
          (a, b) => (b['monthKey'] ?? '').toString().compareTo((a['monthKey'] ?? '').toString()));
      final List trimmedSixMonths =
          history.length > 6 ? history.sublist(0, 6) : history;

      // পুরনো মাসের দিনভিত্তিক এন্ট্রিগুলো মুছে নতুন মাসের রানিং ফিল্ড শুরু করা
      final Map<String, int> cleanedDailyMap = {};
      dailyMap.forEach((dateStr, mins) {
        if (!dateStr.startsWith(prevPrefix)) {
          cleanedDailyMap[dateStr] = mins;
        }
      });

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userDocId)
          .set({
        'dutyCycleMonthKey': currentMonthKey,
        'currentMonthName': _monthNameFromNumber(now.month),
        'currentMonthMinutes': 0,
        'currentMonthHours': 0.0,
        'dailyDutyMinutes': cleanedDailyMap,
        'dailyDutyLogs': FieldValue.delete(),
        'dutyByDate': FieldValue.delete(),
        'sixMonthDutyHistory': trimmedSixMonths,
        'lastClosedMonthSummary': {
          'monthKey': prevPrefix,
          'monthName': prevMonthName,
          'year': prevYear,
          'minutes': archivedMinutes,
          'hours': archivedHours,
        },
      }, SetOptions(merge: true));
    } catch (_) {} finally {
      if (mounted) _isRollingOverMonth = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final String currentMonthName = _monthNameFromNumber(now.month);
    final String currentMonthKey = _monthKey(now.year, now.month);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          "My Duty Timing & Live Ranking",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userDocId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.amber));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text(
                "No data found!",
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            );
          }

          var userData = snapshot.data!.data() as Map<String, dynamic>;
          int totalMinutes = _parseInt(userData['totalRoomMinutes']);
          double totalHours = userData['totalRoomHours'] != null
              ? _parseDouble(userData['totalRoomHours'])
              : double.parse((totalMinutes / 60.0).toStringAsFixed(2));
          String lastRoom = userData['lastActiveRoom'] ?? 'N/A';

          var diamondData = userData['diamonds'];
          int userDiamonds = (diamondData is String)
              ? (int.tryParse(diamondData) ?? 0)
              : _parseInt(diamondData);

          final Map<String, int> dailyMap = _extractDailyMinutesMap(userData);
          final List sixMonthHistory =
              _extractSixMonthHistory(userData);

          // মাস বদলে গেলে স্বয়ংক্রিয়ভাবে আগের মাসের হিসেব আর্কাইভ ও রিসেট ট্রিগার
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _handleMonthRolloverIfNeeded(
              userData: userData,
              now: now,
              currentMonthKey: currentMonthKey,
              dailyMap: dailyMap,
              fallbackTotalMinutes: totalMinutes,
            );
          });

          // বর্তমান মাসের ১ তারিখ থেকে আজকের দিন পর্যন্ত রানিং দিনের হিসেব
          int runningMonthMinutes = 0;
          int presentDaysCount = 0;
          int absentDaysCount = 0;
          final List runningDayItems = [];

          for (int day = 1; day <= now.day; day++) {
            final dKey = _dateKey(now.year, now.month, day);
            final mins = dailyMap[dKey] ?? 0;
            final bool isPresent = mins > 0;
            if (isPresent) {
              runningMonthMinutes += mins;
              presentDaysCount++;
            } else {
              absentDaysCount++;
            }
            runningDayItems.add({
              'day': day,
              'dateKey': dKey,
              'minutes': mins,
              'isPresent': isPresent,
            });
          }

          // নতুন থেকে পুরনো তারিখের ক্রমে দেখানো (১ তারিখ থেকে শুরু হওয়া সব দিনই লিস্টে আছে)
          final List orderedDayItems =
              runningDayItems.reversed.toList();

          final double runningMonthHours =
              double.parse((runningMonthMinutes / 60.0).toStringAsFixed(2));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ১. হোস্টার র‍্যাঙ্কিং + কারেন্ট মান্থ স্যালারি কার্ড
                _buildHostSalaryCard(context),
                const SizedBox(height: 16),

                // ১.৫ Wallet কার্ড
                _buildHostWalletCard(context, userDiamonds),
                const SizedBox(height: 20),

                // ২. ঘণ্টা এবং মিনিটের কার্ড
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        title: "Total Hours",
                        value: "$totalHours",
                        unit: "Hours",
                        icon: Icons.hourglass_top,
                        color: Colors.amber,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildStatCard(
                        title: "Total Minutes",
                        value: "$totalMinutes",
                        unit: "Minutes",
                        icon: Icons.access_time_filled,
                        color: Colors.cyanAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ২.৫ বর্তমান মাসের ১ তারিখ থেকে রানিং দিনের হিসেব ও লাল দাগে Absent লিস্ট
                _buildRunningMonthDutyCard(
                  monthName: currentMonthName,
                  year: now.year,
                  upToDay: now.day,
                  runningMinutes: runningMonthMinutes,
                  runningHours: runningMonthHours,
                  presentDays: presentDaysCount,
                  absentDays: absentDaysCount,
                  dayItems: orderedDayItems,
                ),
                const SizedBox(height: 20),

                // ২.৬ লাস্ট ৬ মাসের ডিউটি হিসেব (মাস শেষ হলে মাসের নামসহ জমা থাকবে)
                _buildSixMonthHistoryCard(
                  history: sixMonthHistory,
                  lastClosedSummary: userData['lastClosedMonthSummary'] is Map
                      ? Map<String, dynamic>.from(
                          userData['lastClosedMonthSummary'] as Map)
                      : null,
                ),
                const SizedBox(height: 20),

                // ৩. 🔥 লাইভ রেংকিং ও গ্রোথ গ্রাফ সেকশন (আপনার ছবির মতো ডিজাইন)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Live Growth Ranking",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.greenAccent),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.arrow_upward, color: Colors.greenAccent, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  "Live Active",
                                  style: TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Your progress goes up as your total minutes ($totalMinutes mins) increase.",
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      const SizedBox(height: 20),

                      // ডাইনামিক গ্রাফ উইজেট
                      SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: LiveRankChartPainter(progressMinutes: totalMinutes.toDouble()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ৪. শেষ রুমের আইডি কার্ড
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.meeting_room, color: Colors.greenAccent, size: 28),
                      const SizedBox(width: 15),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Last Active Room ID",
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            lastRoom,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ৫. ফুটার নোট
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    "💡 Note: Duty time and ranking progress are automatically updated in real-time.",
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRunningMonthDutyCard({
    required String monthName,
    required int year,
    required int upToDay,
    required int runningMinutes,
    required double runningHours,
    required int presentDays,
    required int absentDays,
    required List dayItems,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "$monthName $year (Day 1 - $upToDay)",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "$runningHours hrs ($runningMinutes m)",
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildMiniBadge(
                label: "Present: $presentDays d",
                color: Colors.greenAccent,
                bgColor: Colors.green.withOpacity(0.14),
              ),
              const SizedBox(width: 8),
              _buildMiniBadge(
                label: "Absent: $absentDays d",
                color: const Color(0xFFFF6B6B),
                bgColor: const Color(0xFFEF4444).withOpacity(0.16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Daily Duty Log (Red mark = Absent)",
            style: TextStyle(color: Colors.white60, fontSize: 11),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: dayItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = dayItems[index];
                final bool isPresent = item['isPresent'] == true;
                final int mins = _parseInt(item['minutes']);
                final String dKey = (item['dateKey'] ?? '').toString();

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isPresent
                        ? Colors.white.withOpacity(0.04)
                        : const Color(0xFFEF4444).withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPresent
                          ? Colors.white12
                          : const Color(0xFFEF4444).withOpacity(0.75),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isPresent ? Icons.check_circle : Icons.cancel,
                            size: 16,
                            color: isPresent
                                ? Colors.greenAccent
                                : const Color(0xFFFF5252),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dKey,
                            style: TextStyle(
                              color: isPresent
                                  ? Colors.white
                                  : const Color(0xFFFF8A80),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      isPresent
                          ? Text(
                              "${_formatHoursAndMinutes(mins)} ($mins mins)",
                              style: const TextStyle(
                                color: Colors.cyanAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                "Absent",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge({
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSixMonthHistoryCard({
    required List history,
    required Map<String, dynamic>? lastClosedSummary,
  }) {
    final String closedMonthLabel = lastClosedSummary != null
        ? "${lastClosedSummary['monthName'] ?? ''} ${lastClosedSummary['year'] ?? ''} (${_parseInt(lastClosedSummary['minutes'])} mins / ${_parseDouble(lastClosedSummary['hours'])} hrs)"
            .trim()
        : "";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.cyanAccent.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, color: Colors.amberAccent, size: 20),
              SizedBox(width: 8),
              Text(
                "Last 6 Months Duty Summary",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (closedMonthLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              "Last Month Closed: $closedMonthLabel",
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          if (history.isEmpty)
            const Text(
              "No completed monthly duty records yet.",
              style: TextStyle(color: Colors.white54, fontSize: 12),
            )
          else
            Column(
              children: history.map((entry) {
                final String mName = (entry['monthName'] ?? 'Month').toString();
                final int yr = _parseInt(entry['year']);
                final int mins = _parseInt(entry['minutes']);
                final double hrs = _parseDouble(entry['hours']);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        yr > 0 ? "$mName $yr" : mName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "$hrs hrs ($mins mins)",
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildHostSalaryCard(BuildContext context) {
    final String currentMonth = _getCurrentMonthName();
    const int earnedStars = 1;
    const int totalStars = 5;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalStars, (index) {
              final bool isEarned = index < earnedStars;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: isEarned
                    ? Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFFF176),
                              Color(0xFFFFB300),
                              Color(0xFFE65100),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFD54F).withOpacity(0.75),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.star_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      )
                    : Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.35),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          Icons.star_border_rounded,
                          color: Colors.white.withOpacity(0.55),
                          size: 18,
                        ),
                      ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$currentMonth Salary",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD54F).withOpacity(0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.attach_money,
                          color: Color(0xFFFFE082),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        "0 USD",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHostWalletCard(BuildContext context, int userDiamonds) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.account_balance_wallet_rounded,
                color: Color(0xFFFFE082),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                "Wallet",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "💎",
                style: TextStyle(fontSize: 22),
              ),
              const SizedBox(width: 8),
              Text(
                "$userDiamonds",
                style: const TextStyle(
                  color: Color(0xFFFFE082),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unit,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// 🔥 লাইভ গ্রাফ পেইন্টার ক্লাস (যা ইউজারের মিনিটের ওপর ভিত্তি করে ওপরের দিকে উঠবে)
class LiveRankChartPainter extends CustomPainter {
  final double progressMinutes;

  LiveRankChartPainter({required this.progressMinutes});

  @override
  void paint(Canvas canvas, Size size) {
    Paint linePaint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.cyanAccent.withOpacity(0.3), Colors.transparent],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    Paint gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1.0;

    // ব্যাকগ্রাউন্ড গ্রিড লাইন আঁকা
    for (int i = 1; i < 4; i++) {
      double y = size.height / 4 * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // ডাইনামিক গ্রাফ পয়েন্ট তৈরি (মিনিট বাড়লে গ্রাফের হাইট ও কার্ভ ওপরের দিকে উঠবে)
    Path path = Path();
    Path fillPath = Path();

    double normalizedHeight = (progressMinutes % 100) / 100; // প্রগ্রেসের ওপর ভিত্তি করে ওঠানামা করবে
    double h1 = size.height * (0.8 - (normalizedHeight * 0.2));
    double h2 = size.height * (0.6 - (normalizedHeight * 0.3));
    double h3 = size.height * (0.4 - (normalizedHeight * 0.2));
    double h4 = size.height * (0.2 + (0.3 * (1 - normalizedHeight)));

    path.moveTo(0, size.height * 0.7);
    path.cubicTo(size.width * 0.25, h1, size.width * 0.5, h2, size.width * 0.75, h3);
    path.cubicTo(size.width * 0.85, h3, size.width * 0.9, h4, size.width, h4);

    fillPath.addPath(path, Offset.zero);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    // কার্ভের শেষ প্রান্তে একটি উজ্জ্বল লাইভ পয়েন্ট বা ডট আঁকা
    Paint dotPaint = Paint()
      ..color = Colors.amberAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width, h4), 5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}