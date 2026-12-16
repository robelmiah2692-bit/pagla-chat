import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pagla_chat/data/crown_gifts.dart';
import 'package:pagla_chat/data/lucky_gifts.dart';
import 'package:pagla_chat/data/romantic_gifts.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pagla_chat/data/classic_gifts.dart';
import 'package:pagla_chat/data/luxury_gifts.dart';
import 'package:pagla_chat/data/pk_gifts.dart';
import 'package:pagla_chat/services/diamond_recharge_view.dart';

class GiftBottomSheet extends StatefulWidget {
  final String roomId;
  final int diamondBalance;
  final List<dynamic> currentSeats;
  final int viewerCount;
  final Function(Map<String, dynamic> gift, int count, String target)
      onGiftSend;

  const GiftBottomSheet({
    super.key,
    required this.roomId,
    required this.diamondBalance,
    required this.currentSeats,
    required this.onGiftSend,
    this.viewerCount = 0,
  });

  @override
  State<GiftBottomSheet> createState() => _GiftBottomSheetState();
}

class _GiftBottomSheetState extends State<GiftBottomSheet> {
  Map<String, dynamic>? selectedGift;
  int selectedCount = 1;
  String targetType = "Target";
  String? selectedTargetId;
  String? selectedTargetName;
  String? selectedTargetImage;
  final ScrollController _boxScrollController = ScrollController();
  Timer? _autoScrollTimer; // 🔥 অটো-স্ক্রোল নিয়ন্ত্রণের জন্য টাইমার ভেরিয়েবল
  bool isRandomBoxSelected = false;
  List<dynamic> randomGiftPool = [];
  late List<Map<String, dynamic>> dynamicFreeGifts;

  @override
  void initState() {
    super.initState();
    _startAutoScroll(); // পেজ আসার পর অটো-স্ক্রোল শুরু হবে
  }
  @override
  void dispose() {
    _autoScrollTimer?.cancel(); // মেমোরি লিক ও ক্র্যাশ রোধ করতে টাইমার বন্ধ করা
    _boxScrollController.dispose();
    super.dispose();
  }

  List _markedTargetUsers = [];

  bool _isSeatOccupied(dynamic s) {
    if (s is! Map) return false;
    final bool occupied = s['isOccupied'] == true;
    final String uid =
        (s['uID'] ?? s['userId'] ?? s['uid'] ?? '').toString().trim();
    return occupied || uid.isNotEmpty;
  }

  List _getOccupiedSeatsOnly() {
    final seen = <String>{};
    final result = [];
    for (final s in widget.currentSeats) {
      if (!_isSeatOccupied(s)) continue;
      final String uid =
          (s['uID'] ?? s['userId'] ?? s['uid'] ?? '').toString().trim();
      if (uid.isEmpty || seen.contains(uid)) continue;
      seen.add(uid);
      result.add(s);
    }
    return result;
  }
  
  // 🔥 নিরাপদ অটো-স্ক্রোল টাইমার লজিক
  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer =
        Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!isRandomBoxSelected || !mounted) {
        return;
      }

      if (_boxScrollController.hasClients) {
        final maxScroll = _boxScrollController.position.maxScrollExtent;
        final currentScroll = _boxScrollController.position.pixels;

        if (currentScroll >= maxScroll) {
          _boxScrollController.jumpTo(0);
        } else {
          _boxScrollController.jumpTo(currentScroll + 1.2);
        }
      }
    });
  }

 void _showUserSelectionList() {
    final List activeUsers = _getOccupiedSeatsOnly();
    final List tempSelectedIds =
        _markedTargetUsers.map((u) => (u['uID'] ?? '').toString()).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F0F1E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(15),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Select Users from Seats",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      if (tempSelectedIds.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setModalState(() => tempSelectedIds.clear());
                          },
                          child: const Text("Clear",
                              style: TextStyle(color: Colors.pinkAccent)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  activeUsers.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(40.0),
                          child: Text("No users are currently on seats",
                              style: TextStyle(color: Colors.white54)),
                        )
                      : Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: activeUsers.length,
                            itemBuilder: (context, index) {
                              var seat = activeUsers[index];
                              String uID = (seat['uID'] ??
                                      seat['userId'] ??
                                      seat['uid'] ??
                                      "")
                                  .toString();
                              String name =
                                  seat['name'] ?? seat['userName'] ?? "User";
                              String img = seat['profilePic'] ??
                                  seat['image'] ??
                                  seat['userImage'] ??
                                  "";
                              bool isChecked = tempSelectedIds.contains(uID);

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.white10,
                                  backgroundImage:
                                      img.isNotEmpty ? NetworkImage(img) : null,
                                  child: img.isEmpty
                                      ? const Icon(Icons.person,
                                          color: Colors.white24)
                                      : null,
                                ),
                                title: Text(name,
                                    style:
                                        const TextStyle(color: Colors.white)),
                                subtitle: Text("ID: $uID",
                                    style: const TextStyle(
                                        color: Colors.white38, fontSize: 11)),
                                trailing: Checkbox(
                                  value: isChecked,
                                  activeColor: Colors.pinkAccent,
                                  side: const BorderSide(color: Colors.white38),
                                  onChanged: (val) {
                                    setModalState(() {
                                      if (val == true) {
                                        if (!tempSelectedIds.contains(uID)) {
                                          tempSelectedIds.add(uID);
                                        }
                                      } else {
                                        tempSelectedIds.remove(uID);
                                      }
                                    });
                                  },
                                ),
                                onTap: () {
                                  setModalState(() {
                                    if (tempSelectedIds.contains(uID)) {
                                      tempSelectedIds.remove(uID);
                                    } else {
                                      tempSelectedIds.add(uID);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pinkAccent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        final chosen = activeUsers.where((u) {
                          final id =
                              (u['uID'] ?? u['userId'] ?? u['uid'] ?? '')
                                  .toString();
                          return tempSelectedIds.contains(id);
                        }).toList();

                        setState(() {
                          targetType = "Target";
                          _markedTargetUsers = List.from(chosen);

                          if (chosen.isEmpty) {
                            selectedTargetId = null;
                            selectedTargetName = null;
                            selectedTargetImage = null;
                          } else if (chosen.length == 1) {
                            final first = chosen.first;
                            selectedTargetId =
                                (first['uID'] ?? first['userId'] ?? '')
                                    .toString();
                            selectedTargetName =
                                (first['name'] ?? first['userName'] ?? 'User')
                                    .toString();
                            selectedTargetImage =
                                (first['profilePic'] ?? first['image'] ?? '')
                                    .toString();
                          } else {
                            selectedTargetId = chosen
                                .map((u) => (u['uID'] ?? u['userId'] ?? '')
                                    .toString())
                                .join(',');
                            selectedTargetName = "${chosen.length} Marked";
                            final first = chosen.first;
                            selectedTargetImage =
                                (first['profilePic'] ?? first['image'] ?? '')
                                    .toString();
                          }
                        });
                        Navigator.pop(sheetCtx);
                      },
                      child: Text(
                        tempSelectedIds.isEmpty
                            ? "Done"
                            : "Confirm (${tempSelectedIds.length})",
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Color getDynamicBodyColor() {
      if (selectedGift == null) return const Color.fromARGB(131, 4, 4, 122);

      bool isFree =
          selectedGift!['price'] == null || (selectedGift!['price'] ?? 0) == 0;
      int price = (selectedGift!['price'] ?? 0);

      if (isFree) return Colors.green.withOpacity(0.08);
      if (price > 500) return Colors.purple.withOpacity(0.12);
      if (price > 100) return Colors.orange.withOpacity(0.08);
      return Colors.pink.withOpacity(0.08);
    }

    return DefaultTabController(
      length: 6, // 🔥 মোট ট্যাব সংখ্যা ৫ থেকে বাড়িয়ে ৬ করা হলো
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        height: 550,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0F0F1E),
              getDynamicBodyColor(),
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(
                color: getDynamicBodyColor().withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 2),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 15),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 10),
            _buildHeader(),
            _buildRandomBoxPreview(),
            _buildTargetSelector(),
            const TabBar(
              isScrollable: true,
              indicatorColor: Colors.pinkAccent,
              dividerColor: Colors.transparent,
              labelStyle: TextStyle(fontWeight: FontWeight.bold),
              unselectedLabelColor: Colors.white38,
              tabs: [
                Tab(text: "Lucky Gift"),
                Tab(text: "Pk"),
                Tab(text: "Luxury"),
                Tab(text: "LucyBox"),
                Tab(text: "Cp LoVE"),
                Tab(text: "Crown Gift"), // 🔥 নতুন ট্যাব যোগ করা হলো
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildGrid(luckyGifts),
                  _buildGrid(pkGifts),
                  _buildGrid(luxuryGifts),
                  _buildGrid(classicGifts),
                  _buildGrid(romanticGifts),
                  _buildGrid(
                      crownGifts), // 🔥 আলাদা ফাইলে থাকা ক্রাউন গিফট লিস্ট এখানে পাস হবে
                ],
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('authUID',
                    isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              int currentBalance = 0;
              Map<String, dynamic> userData = {};

              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                userData =
                    snapshot.data!.docs.first.data() as Map<String, dynamic>;
                currentBalance = userData['diamonds'] ?? 0;
              }

              final bool isUserAgent = userData['isAgent'] == true;

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.cyanAccent.withOpacity(0.18),
                      Colors.purpleAccent.withOpacity(0.14),
                      Colors.black.withOpacity(0.45),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.cyanAccent.withOpacity(0.45),
                    width: 1.2,
                  ),
                  boxShadow: [
                    // 3D বটম ডেপথ শ্যাডো
                    BoxShadow(
                      color: Colors.black.withOpacity(0.65),
                      offset: const Offset(0, 3.5),
                      blurRadius: 0,
                    ),
                    // হালকা গ্লো ইফেক্ট
                    BoxShadow(
                      color: Colors.cyanAccent.withOpacity(0.22),
                      offset: const Offset(0, 5),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "💎",
                      style: TextStyle(
                        fontSize: 15,
                        shadows: [
                          Shadow(color: Colors.cyanAccent, blurRadius: 8),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "$currentBalance",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        letterSpacing: 0.4,
                        shadows: [
                          Shadow(
                            color: Colors.black87,
                            offset: Offset(0, 1.5),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    // ✅ 3D + বাটন (DiamondStoreView কল করবে)
                    GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => DiamondStoreView(
                            userData: userData,
                            isAgent: isUserAgent,
                          ),
                        );
                      },
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFF5CA8),
                              Colors.pinkAccent,
                              Color(0xFF9C27B0),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.6),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6A1B9A),
                              offset: const Offset(0, 2.5),
                              blurRadius: 0,
                            ),
                            BoxShadow(
                              color: Colors.pinkAccent.withOpacity(0.45),
                              offset: const Offset(0, 3),
                              blurRadius: 7,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Text(
            "Send Gift",
            style: TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Icon(Icons.history, color: Colors.white38),
        ],
      ),
    );
  }

  Widget _buildTargetSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _targetChip("All Room", Icons.groups),
            _targetChip("All Mic", Icons.mic),
            _targetChip(selectedTargetName ?? "Target", Icons.person_add,
                isTargetMode: true, userImg: selectedTargetImage),
          ],
        ),
      ),
    );
  }

  Widget _targetChip(String label, IconData icon,
      {bool isTargetMode = false, String? userImg}) {
    bool isSelected =
        isTargetMode ? (targetType == "Target") : (targetType == label);
    return GestureDetector(
      onTap: () {
        if (isTargetMode) {
          _showUserSelectionList();
        } else {
          setState(() {
            targetType = label;
            selectedTargetId = label;
            selectedTargetName = null;
            selectedTargetImage = null;
            _markedTargetUsers.clear();
          });
        }
      },
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color:
              isSelected ? Colors.pinkAccent : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? Colors.white24 : Colors.transparent),
        ),
        child: Row(
          children: [
            if (userImg != null && userImg.isNotEmpty)
              CircleAvatar(radius: 8, backgroundImage: NetworkImage(userImg))
            else
              Icon(icon,
                  size: 16, color: isSelected ? Colors.white : Colors.white54),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  // 🔥 বড় সংখ্যাকে ছোট ফরম্যাটে (যেমন: 100k, 1M) রূপান্তর করার ফাংশন
  String _formatPrice(dynamic priceVal) {
    int price = 0;
    if (priceVal is int) {
      price = priceVal;
    } else if (priceVal is String) {
      price = int.tryParse(priceVal) ?? 0;
    }

    if (price >= 1000000) {
      return "${(price / 1000000).toStringAsFixed(price % 1000000 == 0 ? 0 : 1)}M";
    } else if (price >= 1000) {
      return "${(price / 1000).toStringAsFixed(price % 1000 == 0 ? 0 : 1)}k";
    }
    return price.toString();
  }

  Widget _buildRandomBoxPreview() {
    if (!isRandomBoxSelected || randomGiftPool.isEmpty) {
      return const SizedBox.shrink();
    }

    // আইটেমগুলো অবিরাম লুপ করার জন্য বড় একটি লিস্ট তৈরি করা
    final extendedGiftPool = List.generate(
        1000, (index) => randomGiftPool[index % randomGiftPool.length]);

    return Container(
      height: 85,
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(25),
        border:
            Border.all(color: Colors.pinkAccent.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.pinkAccent.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 1)
        ],
      ),
      child: ListView.builder(
        controller: _boxScrollController,
        scrollDirection: Axis.horizontal,
        physics:
            const NeverScrollableScrollPhysics(), // ইউজার হাত দিয়ে আটকাতে পারবে না, হেডলাইনের মতো নিজে চলবে
        itemCount: extendedGiftPool.length,
        itemBuilder: (context, index) {
          var gift = extendedGiftPool[index];

          // 🔥 লটি ও ক্যাশ হ্যান্ডলিং প্রিভিউ লিস্টের জন্য
          String giftPath = (gift["lottieUrl"] ??
                  gift["image"] ??
                  gift["icon"] ??
                  gift["url"] ??
                  "")
              .toString();
          bool isJson = giftPath.toLowerCase().endsWith('.json');
          bool isOnlineLottie = isJson &&
              (giftPath.startsWith('http://') ||
                  giftPath.startsWith('https://'));

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            width: 55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white.withOpacity(0.2), Colors.transparent],
              ),
              border:
                  Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                children: [
                  // মূল গিফট লটি অথবা ক্যাশড ইমেজ
                  Positioned.fill(
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black26,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: isJson
                            ? (isOnlineLottie
                                ? Lottie.network(
                                    giftPath,
                                    animate: false,
                                    fit: BoxFit.contain,
                                    addRepaintBoundary: true,
                                    controller:
                                        const AlwaysStoppedAnimation(0.4),
                                  )
                                : Lottie.asset(
                                    giftPath,
                                    animate: false,
                                    fit: BoxFit.contain,
                                    addRepaintBoundary: true,
                                    controller:
                                        const AlwaysStoppedAnimation(0.4),
                                  ))
                            : CachedNetworkImage(
                                imageUrl:
                                    gift['image'] ?? gift['icon'] ?? giftPath,
                                fit: BoxFit.cover,
                                memCacheWidth: 150,
                                memCacheHeight: 150,
                                errorWidget: (c, u, e) => const Icon(
                                    Icons.card_giftcard,
                                    color: Colors.white24,
                                    size: 20),
                              ),
                      ),
                    ),
                  ),

                  // 🔥 ফরম্যাট করা প্রাইজ দেখানোর জন্য
                  Positioned(
                    bottom: 2,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 2, horizontal: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("💎", style: TextStyle(fontSize: 7)),
                          const SizedBox(width: 1),
                          Text(
                            _formatPrice(gift["price"]),
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGrid(List gifts) {
    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.85,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: gifts.length,
      itemBuilder: (context, index) {
        var gift = gifts[index];
        bool isSelected = selectedGift?['id'] == gift['id'];

        String giftPath = (gift["lottieUrl"] ??
                gift["image"] ??
                gift["icon"] ??
                gift["url"] ??
                "")
            .toString();
        bool isJson = giftPath.toLowerCase().endsWith('.json');
        bool isOnlineLottie = isJson &&
            (giftPath.startsWith('http://') || giftPath.startsWith('https://'));

        return GestureDetector(
          onTap: () {
            setState(() {
              selectedGift = gift;

              List<String> randomBoxIds = [
                'random_box_id',
                'box_1_id',
                'box_2_id',
                'box_3_id',
                'box_4_id',
                'box_5_id',
                'box_6_id',
                'box_7_id',
                'box_8_id',
                'box_9_id',
                'box_10_id',
                'box_11_id',
                'box_12_id',
                'box_13_id',
                'box_14_id',
                'box_15_id',
                'box_16_id',
                'box_17_id',
                'box_18_id',
                'box_19_id',
                'box_20_id',
              ];

              if (randomBoxIds.contains(gift['id'])) {
                isRandomBoxSelected = true;
                randomGiftPool = gift['gifts'] ?? [];
              } else {
                isRandomBoxSelected = false;
                randomGiftPool = [];
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.pinkAccent.withOpacity(0.2)
                  : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                  color: isSelected ? Colors.pinkAccent : Colors.white10,
                  width: isSelected ? 2.0 : 1.5),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                          color: Colors.pinkAccent.withOpacity(0.3),
                          blurRadius: 8)
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Stack(
                children: [
                  // 🔥 লটি ফাইল লোড হওয়ার পর মাঝখানের ফ্রেম (যেমন: ৫০% বা 0.4 প্রোগ্রেস) এ আটকানো থাকবে, যাতে ফাকা না দেখায়
                  Positioned.fill(
                    child: isJson
                        ? (isOnlineLottie
                            ? Lottie.network(
                                giftPath,
                                animate: false,
                                fit: BoxFit.contain,
                                addRepaintBoundary: true,
                                // লটি লোড হওয়ার সাথে সাথে মাঝখানের ফ্রেমে সেট করে দিবে
                                onLoaded: (composition) {
                                  // চাইলে composition.duration অনুযায়ী বা সরাসরি controller দিয়ে করা যায়,
                                  // তবে নিচের সহজ উপায়টি লটিতে অটো কাজ করে:
                                },
                                controller: const AlwaysStoppedAnimation(
                                    0.4), // 0.4 মানে লটির ৪০% বা মাঝামঝি পজিশন, দরকারমতো 0.3 থেকে 0.5 করতে পারেন
                              )
                            : Lottie.asset(
                                giftPath,
                                animate: false,
                                fit: BoxFit.contain,
                                addRepaintBoundary: true,
                                controller: const AlwaysStoppedAnimation(
                                    0.4), // মাঝখানের ফ্রেম আটকে রাখার জন্য
                              ))
                        : CachedNetworkImage(
                            imageUrl: gift['image'] ?? gift['icon'] ?? giftPath,
                            fit: BoxFit.cover,
                            memCacheWidth: 150,
                            memCacheHeight: 150,
                            errorWidget: (c, u, e) => const Icon(
                                Icons.card_giftcard,
                                color: Colors.white24),
                          ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.transparent
                          ],
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("💎", style: TextStyle(fontSize: 9)),
                          const SizedBox(width: 2),
                          Text("${gift["price"] ?? 0}",
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.black26,
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          ...[1, 10, 88, 100].map((count) => GestureDetector(
                onTap: () => setState(() => selectedCount = count),
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: selectedCount == count
                        ? Colors.pinkAccent
                        : Colors.white10,
                    shape: BoxShape.circle,
                  ),
                  child: Text("$count",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              )),
          const Spacer(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pinkAccent,
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25)),
              elevation: 5,
            ),
            onPressed: (selectedGift == null ||
                    (targetType == "Target" && selectedTargetId == null))
                ? null
                : _handleSendAction,
            child: const Text("SEND",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1)),
          ),
        ],
      ),
    );
  }

  void _handleSendAction() {
    if (selectedGift == null) return;

    Map<String, dynamic> rawGift = selectedGift!;

    // ১. চেক করা এটি বক্স কি না
    bool isBox = rawGift.containsKey('gifts') && rawGift['gifts'] is List;

    Map<String, dynamic> giftToSend;
    int unitPrice =
        0; // এটি সেন্ডারের কাছ থেকে কাটার জন্য মূল দাম (বক্স হলে বক্সের দাম, না হলে গিফটের দাম)

    if (isBox) {
      // বক্সের নিজস্ব দাম (যেমন: ১৩০০০)
      unitPrice = (rawGift['price'] ?? 0) as int;

      // কিন্তু স্ক্রিনে বা রিসিভারের কাছে পাঠানোর জন্য বক্সের ভেতর থেকে রেন্ডমলি একটি গিফট বেছে নেওয়া হলো
      List<dynamic> boxGifts = rawGift['gifts'];
      if (boxGifts.isNotEmpty) {
        final random = Random();
        giftToSend = Map<String, dynamic>.from(
            boxGifts[random.nextInt(boxGifts.length)]);

        // 🔑 অত্যন্ত গুরুত্বপূর্ণ: ভেতরের রেন্ডম গিফটের ভেতরে বক্সের আসল দাম এবং বক্সের আইডি বসিয়ে দেওয়া হলো,
        // যাতে ব্যাকএন্ড বা হেল্পার ফাইল সেন্ডারের একাউন্ট কাটার সময় বক্সের দামটাই কাটে!
        giftToSend['boxPrice'] = unitPrice;
        giftToSend['isBoxSend'] = true;
      } else {
        giftToSend = rawGift;
      }
    } else {
      // সাধারণ গিফট হলে নিজের দামই unitPrice
      unitPrice = (rawGift['price'] ?? 0) as int;
      giftToSend = rawGift;
    }

    final int occupiedCount = _getOccupiedSeatsOnly().length;

    int multiplier = 1;
    if (targetType == "All Mic") {
      // শুধু সিটে থাকা ইউজারদের সংখ্যা (খালি সিট বাদ)
      multiplier = occupiedCount > 0 ? occupiedCount : 1;
    } else if (targetType == "All Room") {
      // ভিউয়ার লিস্ট ও সিটের ইউজার বিবেচনায় রুমে থাকা সব ইউজার
      multiplier = widget.viewerCount > occupiedCount
          ? widget.viewerCount
          : (occupiedCount > 0 ? occupiedCount : 1);
    } else if (_markedTargetUsers.isNotEmpty) {
      // নিজে নিজে মার্ক করা একাধিক ইউজার
      multiplier = _markedTargetUsers.length;
    }

    // ✅ সেন্ডারের কাছ থেকে কাটার মোট দাম (বক্স হলে অবশ্যই বক্সের দাম অনুযায়ী কাটবে)
    int totalPrice = unitPrice * selectedCount * multiplier;

    if (widget.diamondBalance < totalPrice) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text("Insufficient Diamonds! Need $totalPrice 💎",
              style: const TextStyle(color: Colors.white))));
      return;
    }

    String finalTargetValue;
    if (targetType == "All Room" || targetType == "All Mic") {
      finalTargetValue = targetType;
    } else if (_markedTargetUsers.length > 1) {
      finalTargetValue = _markedTargetUsers
          .map((u) => (u['name'] ?? u['userName'] ?? 'User').toString())
          .join(', ');
    } else if (_markedTargetUsers.length == 1) {
      final first = _markedTargetUsers.first;
      finalTargetValue =
          (first['name'] ?? first['userName'] ?? selectedTargetName ?? "Target")
              .toString();
    } else {
      finalTargetValue = selectedTargetName ?? "Target";
    }
    bool isVideoGift =
        giftToSend.containsKey('videoUrl') && giftToSend['videoUrl'] != null;

    // এখানে giftToSend এর মধ্যে ভেতরের রেন্ডম গিফট যাচ্ছে, যা স্ক্রিনে ও রিসিভারের কাছে শো করবে
    widget.onGiftSend(giftToSend, selectedCount, finalTargetValue);

    if (isVideoGift) {
      sendRoomVideoGift(giftToSend['videoUrl']);
    }

    Navigator.pop(context);
  }

  void sendRoomVideoGift(String giftUrl) {
    String path = '${widget.roomId}/latestVideoGift';

    FirebaseDatabase.instance.ref(path).set({
      'url': giftUrl,
      'sendTime': ServerValue.timestamp,
    }).then((_) {
      FirebaseFirestore.instance.collection('rooms').doc(widget.roomId).update({
        'latestVideoGift': {
          'url': giftUrl,
          'sendTime': DateTime.now().millisecondsSinceEpoch,
        }
      });
    }).catchError((error) {});
  }
}
