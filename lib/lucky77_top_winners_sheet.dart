import 'package:flutter/material.dart';

class Lucky77TopWinnerItem {
  final String name;
  final String userId;
  final String avatarUrl;
  final int winAmount;

  const Lucky77TopWinnerItem({
    required this.name,
    required this.userId,
    required this.avatarUrl,
    required this.winAmount,
  });
}

void showLucky77TopWinnersSheet({
  required BuildContext context,
  required int roundNumber,
  required List<Lucky77TopWinnerItem> winners,
  required List<String> fallbackAvatars,
  required String Function(int) formatAmount,
}) {
  // সবচেয়ে বেশি জেতা থেকে সাজিয়ে সর্বোচ্চ ১০ জন নেওয়া
  final List<Lucky77TopWinnerItem> sorted = List.of(winners)
    ..sort((a, b) => b.winAmount.compareTo(a.winAmount));
  final List<Lucky77TopWinnerItem> topTen = sorted.take(10).toList();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return _Lucky77TopWinnersContent(
        roundNumber: roundNumber,
        topTen: topTen,
        fallbackAvatars: fallbackAvatars,
        formatAmount: formatAmount,
      );
    },
  );
}

class _Lucky77TopWinnersContent extends StatelessWidget {
  final int roundNumber;
  final List<Lucky77TopWinnerItem> topTen;
  final List<String> fallbackAvatars;
  final String Function(int) formatAmount;

  const _Lucky77TopWinnersContent({
    required this.roundNumber,
    required this.topTen,
    required this.fallbackAvatars,
    required this.formatAmount,
  });

  String _resolveAvatar(Lucky77TopWinnerItem item, int index) {
    if (item.avatarUrl.startsWith('http')) return item.avatarUrl;
    if (fallbackAvatars.isNotEmpty) {
      return fallbackAvatars[index % fallbackAvatars.length];
    }
    return '';
  }

  String _formatWinK(int amount) {
    // বড় অ্যামাউন্টে 20K, 50K, 1000K স্টাইল বা ফরম্যাটার ব্যবহার
    if (amount >= 1000) {
      final double kVal = amount / 1000.0;
      if (kVal == kVal.roundToDouble()) {
        return "${kVal.toInt()}K";
      }
      return "${kVal.toStringAsFixed(1)}K";
    }
    return formatAmount(amount);
  }

  Widget _buildRankBadgeOrCrown(int rankIndex) {
    // প্রথম ৩ জনের জন্য ৩টি আলাদা ক্রাউন স্টাইল ডিজাইন
    if (rankIndex == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withOpacity(0.45),
              blurRadius: 6,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("👑", style: TextStyle(fontSize: 13)),
            SizedBox(width: 2),
            Text(
              "#1",
              style: TextStyle(
                color: Color(0xFF2B0859),
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    } else if (rankIndex == 1) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            colors: [Color(0xFFF5F7FA), Color(0xFF90A4AE)],
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("♛", style: TextStyle(fontSize: 13, color: Color(0xFF263238))),
            SizedBox(width: 2),
            Text(
              "#2",
              style: TextStyle(
                color: Color(0xFF1C252C),
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    } else if (rankIndex == 2) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            colors: [Color(0xFFFFAB91), Color(0xFFD84315)],
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("♕", style: TextStyle(fontSize: 13, color: Colors.white)),
            SizedBox(width: 2),
            Text(
              "#3",
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.1),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        "#${rankIndex + 1}",
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _frameBorderColor(int rankIndex) {
    if (rankIndex == 0) return const Color(0xFFFFD54F);
    if (rankIndex == 1) return const Color(0xFFCFD8DC);
    if (rankIndex == 2) return const Color(0xFFFF8A65);
    return Colors.amber.withOpacity(0.25);
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.of(context).size.height * 0.72;

    return Container(
      height: maxHeight,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF6A1B9A),
            Color(0xFF38006B),
            Color(0xFF1A0436),
          ],
        ),
        border: Border(
          top: BorderSide(color: Colors.amberAccent, width: 2),
          left: BorderSide(color: Colors.amberAccent, width: 1.2),
          right: BorderSide(color: Colors.amberAccent, width: 1.2),
        ),
      ),
      child: Column(
        children: [
          // টপ হ্যান্ডেল ও টাইটেল
          Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white30,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "🏆 Last Top Winners",
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    "Round #$roundNumber • Top 10 Highest Wins",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ১০ জনের লিস্ট (হ্যাং/ল্যাগ ছাড়া ListView.builder)
          Expanded(
            child: topTen.isEmpty
                ? const Center(
                    child: Text(
                      "No winners recorded yet",
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                  )
                : ListView.builder(
                    itemCount: topTen.length,
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      final item = topTen[index];
                      final String avatar = _resolveAvatar(item, index);
                      final bool hasNet = avatar.startsWith('http');
                      final bool isTopThree = index < 3;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: isTopThree
                              ? const Color(0xFF4A148C).withOpacity(0.75)
                              : Colors.black.withOpacity(0.28),
                          border: Border.all(
                            color: _frameBorderColor(index),
                            width: isTopThree ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            _buildRankBadgeOrCrown(index),
                            const SizedBox(width: 8),

                            // প্রথম ৩ জনের জন্য আলাদা ক্রাউন/ফ্রেম স্টাইল
                            Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.topCenter,
                              children: [
                                Container(
                                  margin: EdgeInsets.only(
                                      top: isTopThree ? 8 : 0),
                                  padding: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _frameBorderColor(index),
                                      width: isTopThree ? 2.2 : 1.3,
                                    ),
                                  ),
                                  child: CircleAvatar(
                                    radius: isTopThree ? 20 : 17,
                                    backgroundColor: const Color(0xFF230647),
                                    backgroundImage:
                                        hasNet ? NetworkImage(avatar) : null,
                                    child: !hasNet
                                        ? Text(
                                            item.name.isNotEmpty
                                                ? item.name[0].toUpperCase()
                                                : 'U',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                                if (index == 0)
                                  const Positioned(
                                    top: -6,
                                    child: Text("👑",
                                        style: TextStyle(fontSize: 14)),
                                  ),
                                if (index == 1)
                                  const Positioned(
                                    top: -5,
                                    child: Text("🥈",
                                        style: TextStyle(fontSize: 12)),
                                  ),
                                if (index == 2)
                                  const Positioned(
                                    top: -5,
                                    child: Text("🥉",
                                        style: TextStyle(fontSize: 12)),
                                  ),
                              ],
                            ),

                            const SizedBox(width: 10),

                            // ইউজারের নাম ও ইউজার আইডি
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "ID: ${item.userId}",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // জেতা অ্যামাউন্ট (20K, 50K, 1000K ইত্যাদি)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: const Color(0xFF1D043B),
                                border: Border.all(
                                  color: Colors.amberAccent.withOpacity(0.6),
                                ),
                              ),
                              child: Text(
                                "💎 ${_formatWinK(item.winAmount)}",
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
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
}