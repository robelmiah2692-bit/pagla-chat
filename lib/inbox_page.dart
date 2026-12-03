import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lottie/lottie.dart';
import 'package:pagla_chat/admin_panel_screen.dart';
import 'package:pagla_chat/screens/duty_timing_screen.dart';
import 'package:pagla_chat/services/call_handler.dart';
import 'package:pagla_chat/widgets/app_loading_widgets.dart';
import 'package:pagla_chat/widgets/room_settings_handler.dart';
import 'dart:ui';
import 'chat_screen.dart';
import 'screens/voice_room.dart';

class InboxPage extends StatefulWidget {
  final bool isSharingRoom;
  final String? roomId;
  final String? roomName;
  final String? roomImage;

  const InboxPage({
    super.key,
    this.isSharingRoom = false,
    this.roomId,
    this.roomName,
    this.roomImage,
  });

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String currentSixDigitId = "";
// কল লিসেনার ডুপ্লিকেট এভয়েড করার জন্য ভ্যারিয়েবল
  bool _isCallListenerInitialized = false;

  @override
  void initState() {
    super.initState();
    print("DEBUG_LOG: InboxPage initState called.");
    _fetchMyDetails();
  }

  Future<void> _fetchMyDetails() async {
    try {
      print(
          "DEBUG_LOG: Fetching my details from Firestore for authUID: $currentUserId");

      // ১. প্রথমে authUID দিয়ে খোঁজা
      var userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: currentUserId)
          .get();

      String docId = "";

      if (userDoc.docs.isNotEmpty) {
        docId = userDoc.docs.first.id;
        setState(() {
          currentSixDigitId =
              userDoc.docs.first.data()['uID']?.toString() ?? "";
          print("DEBUG: Loaded my ID: $currentSixDigitId");
        });
      } else {
        // যদি কুয়েরিতে না পায়, সরাসরি డాక్యুমেন্ট আইডি (authUid) দিয়ে চেক করা
        var directDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();

        if (directDoc.exists) {
          docId = directDoc.id;
          setState(() {
            currentSixDigitId = directDoc.data()?['uID']?.toString() ?? "";
          });
        }
      }

      // 🟢 ইনবক্স পেজেও কল শো করার জন্য এখানে কল লিসেনার যুক্ত করা হলো
      if (docId.isNotEmpty && !_isCallListenerInitialized && mounted) {
        _isCallListenerInitialized = true;
        CallHandler.listenForIncomingCalls(context, docId);
      }
    } catch (e) {
      print("Error fetching my details: $e");
    }
  }

  void _markAsRead(String chatId) async {
    try {
      print("DEBUG_LOG: _markAsRead triggered for chatId: $chatId");
      String sixDigitId = chatId.split('_')[0];

      var unreadMessages = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('isRead', isEqualTo: false)
          .get();
      print(
          "DEBUG_LOG: Found ${unreadMessages.docs.length} unread messages to mark as read in chatId: $chatId");
      for (var doc in unreadMessages.docs) {
        var data = doc.data();
        String dbReceiverId = (data['receiverId'] ?? "").toString();

        if (dbReceiverId == currentUserId || dbReceiverId == sixDigitId) {
          await doc.reference.update({'isRead': true});
        }
      }
    } catch (e) {
      print("Error marking as read: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
                'assets/images/wallpaperlist.webp'), // আপনার ওয়ালপেপার ইমেজের পাথ দিন
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              _buildSearchBar(),
              Expanded(child: _buildUserList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final String authUid = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      height: 100,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: CachedNetworkImageProvider(
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/inboxbenar.jpg",
          ),
          fit: BoxFit.fill,
        ),
        border: Border.all(
          color: Colors.amber.shade700,
          width: 2,
        ),
      ),
      child: authUid.isEmpty
          ? const SizedBox.shrink()
          : FutureBuilder<QuerySnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .where('uid', isEqualTo: authUid)
                  .limit(1)
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox.shrink();
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const SizedBox.shrink();
                }

                var userDoc = snapshot.data!.docs.first;
                var data = userDoc.data() as Map<String, dynamic>;

                String customDocId = userDoc.id;

                // এক্সেস চেক: অ্যাডমিন প্যানেল বা ওনার
                bool hasAdminAccess = data['canAccessAdminPanel'] == true ||
                    data['isOwner'] == true;

                // নতুন রিকোয়ারমেন্ট: ভলান্টিয়ার, অফিসিয়াল, সুপার হোস্ট বা সুপার এডমিন চেক
                bool isVolunteer = data['isVolunteer'] == true;
                bool isOfficial = data['isOfficial'] == true;
                bool isSuperHost = data['isSuperHost'] == true;
                bool isSuperAdmin = data['isSuperAdmin'] == true;

                // যদি কোনোটিতেই এক্সেস না থাকে, তবে কিছুই দেখাবে না
                if (!hasAdminAccess &&
                    !isVolunteer &&
                    !isOfficial &&
                    !isSuperHost &&
                    !isSuperAdmin) {
                  return const SizedBox.shrink();
                }

                return Stack(
                  children: [
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // ১. অ্যাডমিন প্যানেল বাটন (যদি এক্সেস থাকে)
                          if (hasAdminAccess)
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        AdminPanelScreen(myUid: customDocId),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.cyanAccent, width: 1),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.admin_panel_settings,
                                        color: Colors.cyanAccent, size: 16),
                                    SizedBox(width: 5),
                                    Text(
                                      "Pagla&Pagli",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // ২. ডিউটি টাইমিং দেখার বাটন (অ্যাডমিন প্যানেল বাটনের ঠিক নিচে)
                          if (isVolunteer ||
                              isOfficial ||
                              isSuperHost ||
                              isSuperAdmin ||
                              hasAdminAccess) ...[
                            if (hasAdminAccess)
                              const SizedBox(
                                  height:
                                      6), // যদি ওপরের বাটন থাকে তবে একটু গ্যাপ
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => DutyTimingScreen(
                                        userDocId: customDocId),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.amberAccent, width: 1),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.timer_outlined,
                                        color: Colors.amberAccent, size: 16),
                                    SizedBox(width: 5),
                                    Text(
                                      "Duty Timing",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              border: Border.all(color: const Color.fromARGB(104, 9, 43, 233)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                print("DEBUG_LOG: Search query changed to: $val");
                setState(() => _searchQuery = val.trim());
              },
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "Search by Name or ID...",
                hintStyle: TextStyle(color: Color.fromARGB(245, 101, 196, 244)),
                prefixIcon: Icon(Icons.search, color: Colors.cyanAccent),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserList() {
   if (currentSixDigitId.isEmpty) {
      return const Center(
        child: GlowRingLoader(
          size: 82,
          text: 'LOADING',
        ),
      );
    }

    // যদি সার্চ বারে কিছু লেখা হয়, তবে সরাসরি users কালেকশন থেকে নতুন ইউজারদের নিয়ে আসবে
    if (_searchQuery.isNotEmpty) {
      return FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance.collection('users').get(),
        builder: (context, searchSnapshot) {
          if (!searchSnapshot.hasData) {
            return const Center(
              child: GlowRingLoader(
                size: 82,
                text: 'SEARCHING',
              ),
            );
          }

          var allUsers = searchSnapshot.data!.docs;

          // নাম বা আইডি দিয়ে ফিল্টার করা
          var matchedUsers = allUsers.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            String name = (data['name'] ?? "").toString().toLowerCase();
            String customId = (data['uID'] ?? "").toString().toLowerCase();
            String numericId =
                (data['numericID'] ?? "").toString().toLowerCase();

            // নিজের আইডি বাদ দিয়ে বাকিদের খুঁজবে
            if (customId == currentSixDigitId) return false;

            return name.contains(_searchQuery.toLowerCase()) ||
                customId.contains(_searchQuery.toLowerCase()) ||
                numericId.contains(_searchQuery.toLowerCase());
          }).toList();

          if (matchedUsers.isEmpty) {
            return const Center(
              child: Text(
                "No users found",
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
            );
          }

          return ListView.builder(
            itemCount: matchedUsers.length,
            padding: const EdgeInsets.all(10),
            itemBuilder: (context, index) {
              var userDoc = matchedUsers[index];
              var userData = userDoc.data() as Map<String, dynamic>;
              String userId = userDoc.id;
              String userSixDigitId = userData['uID']?.toString() ?? "";

              // চ্যাট রুম আইডি তৈরি বা জেনারেট করার জন্য
              List<String> ids = [currentSixDigitId, userSixDigitId];
              ids.sort();
              String generatedChatId = ids.join("_");

              return _buildGlassChatTile(userData, userId, generatedChatId);
            },
          );
        },
      );
    }

    // সরাসরি chats কালেকশন থেকে স্ট্রিম নেব এবং লেটেস্ট মেসেজ অনুযায়ী সর্ট করব (আপনার পুরোনো নিখুঁত কোড)
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .orderBy('lastMessageTimestamp', descending: true)
          .snapshots(),
      builder: (context, chatSnapshot) {
       if (!chatSnapshot.hasData) {
          return const Center(
            child: GlowRingLoader(
              size: 82,
              text: 'LOADING',
            ),
          );
        }

        var chatDocs = chatSnapshot.data!.docs;

        // যে সমস্ত চ্যাট ডকুমেন্টের আইডিতে বর্তমান ইউজারের ছয় ডিজিটের uID আছে বা অফিসিয়াল আইডি আছে
        var myChats = chatDocs.where((doc) {
          String chatId =
              doc.id; // যেমন: "219616_686008" বা অফিসিয়াল চ্যাট আইডি
          return chatId.contains(currentSixDigitId) ||
              chatId.contains('paglachat_official') ||
              chatId.contains('333444');
        }).toList();

        // ডুপ্লিকেট চ্যাট বা আইডি এভয়েড করার জন্য ইউনিক লিস্ট তৈরি করা
        Set<String> seenUserIds = {};
        var uniqueChats = <QueryDocumentSnapshot>[];

        for (var chatDoc in myChats) {
          String chatId = chatDoc.id;

          bool isChatOfficial = chatId.contains('paglachat_official') ||
              chatId.contains('333444');
          String uniqueIdentifier = "";

          if (isChatOfficial) {
            uniqueIdentifier = "paglachat_official";
          } else {
            List<String> ids = chatId.split('_');
            for (var id in ids) {
              if (id != currentSixDigitId && id.isNotEmpty) {
                uniqueIdentifier = id;
                break;
              }
            }
            if (uniqueIdentifier.isEmpty) {
              uniqueIdentifier =
                  chatId.replaceAll(currentSixDigitId, "").replaceAll("_", "");
            }
          }

          // যদি এই আইডি ইতিপূর্বে লিস্টে না যোগ হয়ে থাকে, তবেই নেব (ডাবল এন্ট্রি রোধ করতে)
          if (uniqueIdentifier.isNotEmpty &&
              !seenUserIds.contains(uniqueIdentifier)) {
            seenUserIds.add(uniqueIdentifier);
            uniqueChats.add(chatDoc);
          }
        }

        // অফিসিয়াল আইডি সবসময় সবার উপরে রাখার জন্য লিস্ট সর্ট করা, বাকিগুলো লেটেস্ট টাইমস্ট্যাম্প অনুযায়ী থাকবে
        uniqueChats.sort((a, b) {
          bool aIsOfficial =
              a.id.contains('paglachat_official') || a.id.contains('333444');
          bool bIsOfficial =
              b.id.contains('paglachat_official') || b.id.contains('333444');

          if (aIsOfficial && !bIsOfficial) return -1;
          if (!aIsOfficial && bIsOfficial) return 1;

          // টাইমস্ট্যাম্প দিয়ে ডিসেন্ডিং সর্টিং (যাতে লাস্ট মেসেজ করা ইউজার উপরে থাকে)
          var aData = a.data() as Map<String, dynamic>?;
          var bData = b.data() as Map<String, dynamic>?;

          Timestamp? aTime = aData?['lastMessageTimestamp'] as Timestamp?;
          Timestamp? bTime = bData?['lastMessageTimestamp'] as Timestamp?;

          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;

          return bTime.compareTo(aTime);
        });

        if (uniqueChats.isEmpty) {
          return const Center(
            child: Text(
              "No chats found",
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
          );
        }

        return ListView.builder(
          itemCount: uniqueChats.length,
          padding: const EdgeInsets.all(10),
          itemBuilder: (context, index) {
            var chatDoc = uniqueChats[index];
            String chatId = chatDoc.id;

            bool isChatOfficial = chatId.contains('paglachat_official') ||
                chatId.contains('333444');
            String otherSixDigitId = "";

            if (isChatOfficial) {
              otherSixDigitId = "paglachat_official";
            } else {
              List<String> ids = chatId.split('_');
              for (var id in ids) {
                if (id != currentSixDigitId && id.isNotEmpty) {
                  otherSixDigitId = id;
                  break;
                }
              }
              if (otherSixDigitId.isEmpty) {
                otherSixDigitId = chatId
                    .replaceAll(currentSixDigitId, "")
                    .replaceAll("_", "");
              }
            }

            // ইউজার প্রোফাইল ডাটা ফেচ করার জন্য FutureBuilder (যা শুধু লিস্ট আইটেম রেন্ডার করবে)
            return FutureBuilder<QuerySnapshot>(
              future: isChatOfficial
                  ? FirebaseFirestore.instance
                      .collection('users')
                      .where('uID', isEqualTo: 'paglachat_official')
                      .limit(1)
                      .get()
                  : FirebaseFirestore.instance
                      .collection('users')
                      .where('uID', isEqualTo: otherSixDigitId)
                      .limit(1)
                      .get(),
              builder: (context, userSnapshot) {
                // যদি প্রথম কুয়েরিতে অফিসিয়াল আইডি না পাওয়া যায়, তবে numericID দিয়ে ব্যাকআপ চেক করব
                if ((!userSnapshot.hasData ||
                        userSnapshot.data!.docs.isEmpty) &&
                    isChatOfficial) {
                  return FutureBuilder<QuerySnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .where('numericID', isEqualTo: '333444')
                        .limit(1)
                        .get(),
                    builder: (context, officialSnapshot) {
                      if (!officialSnapshot.hasData ||
                          officialSnapshot.data!.docs.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      var userDoc = officialSnapshot.data!.docs.first;
                      var userData = userDoc.data() as Map<String, dynamic>;
                      String userId = userDoc.id;

                      // সার্চ কুয়েরি ফিল্টার
                      String name =
                          (userData['name'] ?? "").toString().toLowerCase();
                      String customId =
                          (userData['uID'] ?? "").toString().toLowerCase();
                      if (_searchQuery.isNotEmpty) {
                        if (!name.contains(_searchQuery.toLowerCase()) &&
                            !customId.contains(_searchQuery.toLowerCase())) {
                          return const SizedBox.shrink();
                        }
                      }

                      return _buildGlassChatTile(userData, userId, chatId);
                    },
                  );
                }

                if (!userSnapshot.hasData || userSnapshot.data!.docs.isEmpty) {
                  return const SizedBox.shrink();
                }

                var userDoc = userSnapshot.data!.docs.first;
                var userData = userDoc.data() as Map<String, dynamic>;
                String userId = userDoc.id;

                // অফিসিয়াল চেক
                String friendSixDigitId = (userData['uID'] ?? "").toString();
                String numericIdVal = (userData['numericID'] ?? "").toString();
                bool isOfficial = friendSixDigitId == "paglachat_official" ||
                    numericIdVal == "333444" ||
                    userId == 'paglachat_official' ||
                    isChatOfficial;

                // সার্চ কুয়েরি ফিল্টার
                String name = (userData['name'] ?? "").toString().toLowerCase();
                String customId =
                    (userData['uID'] ?? "").toString().toLowerCase();
                if (_searchQuery.isNotEmpty && !isOfficial) {
                  if (!name.contains(_searchQuery.toLowerCase()) &&
                      !customId.contains(_searchQuery.toLowerCase())) {
                    return const SizedBox.shrink();
                  }
                }

                return _buildGlassChatTile(userData, userId, chatId);
              },
            );
          },
        );
      },
    );
  }

  Stream<List<Map<String, dynamic>>> _getSortedUserStream(
      List<QueryDocumentSnapshot> users) async* {
    String mySixDigitId = currentSixDigitId;
    if (mySixDigitId.isEmpty) {
      try {
        var myDoc = await FirebaseFirestore.instance
            .collection('users')
            .where('authUID', isEqualTo: currentUserId)
            .get();

        if (myDoc.docs.isNotEmpty) {
          mySixDigitId = (myDoc.docs.first.data()['uID'] ?? "").toString();
        }
      } catch (e) {
        print("Error fetching my uID: $e");
      }
    }

    List<Map<String, dynamic>> results = [];

    var futures = users.map((user) async {
      String userAuthId = user.id;
      var userData = user.data() as Map<String, dynamic>;
      String friendSixDigitId = (userData['uID'] ?? "").toString();

      bool isOfficial = friendSixDigitId == "paglachat_official" ||
          userAuthId == 'paglachat_official';

      String chatId;
      if (isOfficial) {
        chatId = "paglachat_official_$currentUserId";
      } else {
        if (mySixDigitId.isNotEmpty && friendSixDigitId.isNotEmpty) {
          List<String> ids = [mySixDigitId, friendSixDigitId];
          ids.sort();
          chatId = ids.join("_");
        } else {
          chatId = "unknown_$friendSixDigitId";
        }
      }

      var lastMsgQuery = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get()
          .catchError((e) {
        print(
            "DEBUG_LOG_ERROR: Failed to fetch messages for chatId $chatId: $e");
        return null;
      });

      // যদি কোনো মেসেজ না থাকে এবং অফিসিয়াল না হয়:
      // কিন্তু যদি ইউজার সার্চ বক্স কিছু লিখে সার্চ করে, তবে তাকে বাদ দেওয়া যাবে না যাতে নতুন ইউজারের আইডি দিয়ে সার্চ করলে পাওয়া যায়।
      if ((lastMsgQuery == null || lastMsgQuery.docs.isEmpty) && !isOfficial) {
        if (_searchQuery.isEmpty) {
          return null;
        }
      }

      Timestamp lastTs = (lastMsgQuery != null && lastMsgQuery.docs.isNotEmpty)
          ? (lastMsgQuery.docs.first['timestamp'] as Timestamp? ??
              Timestamp.now())
          : Timestamp.fromMillisecondsSinceEpoch(0);

      return {
        'id': userAuthId,
        'data': userData,
        'chatId': chatId,
        'lastTs': lastTs,
        'isOfficial': isOfficial
      };
    });

    var resolvedResults = await Future.wait(futures);

    for (var res in resolvedResults) {
      if (res != null) {
        results.add(res);
      }
    }

    results.sort((a, b) {
      bool aOfficial = a['isOfficial'] == true;
      bool bOfficial = b['isOfficial'] == true;

      if (aOfficial && !bOfficial) return -1;
      if (!aOfficial && bOfficial) return 1;

      Timestamp aTime = a['lastTs'] as Timestamp;
      Timestamp bTime = b['lastTs'] as Timestamp;
      return bTime.compareTo(aTime);
    });

    yield results;
  }

  Widget _buildGlassChatTile(
      Map<String, dynamic> userData, String userId, String chatId) {
    bool isOfficial =
        userId == 'paglachat_official' || chatId.contains('paglachat_official');

    String displayId = isOfficial
        ? "paglachat_official"
        : (userData['uID'] ?? "N/A").toString();
    String name = isOfficial
        ? "👑𝐏𝐚𝐠𝐥𝐚𝐂𝐡𝐚𝐭𝐎𝐟𝐟𝐢𝐜𝐢𝐚𝐥⭐"
        : (userData['name'] ?? "User");
    String image = isOfficial
        ? "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newframe/logo.png"
        : (userData['profilePic'] ?? "");

    String officialFrameUrl =
        "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/OFFICIALrose.webp";

    String? dbFrameUrl = isOfficial ? null : userData['activeFrameUrl'];
    String? jsonFrameUrl = userData['activeFrameUrl'];

    String effectiveFrameUrl = "";

    if (isOfficial) {
      effectiveFrameUrl = officialFrameUrl;
    } else if (dbFrameUrl != null && dbFrameUrl.isNotEmpty) {
      effectiveFrameUrl = dbFrameUrl;
    } else if (jsonFrameUrl != null && jsonFrameUrl.isNotEmpty) {
      effectiveFrameUrl = jsonFrameUrl;
    }

    String? currentRoomId = userData['currentRoomId'];
    bool isLive = currentRoomId != null && currentRoomId.toString().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: ListTile(
              onTap: () async {
                _markAsRead(chatId);

                // 🔥 নতুন রুম শেয়ারিং লজিক এখানে যুক্ত করা হলো
                if (widget.isSharingRoom && widget.roomId != null) {
                  // ১. ইনভাইটেশন মেসেজ পাঠিয়ে দেওয়া
                  await shareRoomInChat(
                    widget.roomId!,
                    userId,
                    widget.roomName ?? "My Room",
                    widget.roomImage ??
                        "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/room_default.png",
                  );

                  // ২. সাকসেস মেসেজ দেখানো
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Room invitation sent!")),
                  );

                  // ৩. চ্যাট স্ক্রিনে নিয়ে যাওয়া
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        receiverId: userId,
                        receiverName: name,
                        receiverData: userData,
                      ),
                    ),
                  );
                } else {
                  // সাধারণ চ্যাটে যাওয়ার পূর্বের কোড
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        receiverId: userId,
                        receiverName: name,
                        receiverData: userData,
                      ),
                    ),
                  );
                }
              },
              leading: SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // ১. ইউজারের মূল গোল অবতার
                    CircleAvatar(
                      radius: 24,
                      backgroundImage:
                          image.isNotEmpty ? NetworkImage(image) : null,
                      backgroundColor: Colors.white10,
                      child: image.isEmpty
                          ? Text(name[0],
                              style: const TextStyle(color: Colors.white))
                          : null,
                    ),

                    // ২. ফ্রেম (যা একদম অবতারের বর্ডার বরাবর ফিট হবে)
                    if (effectiveFrameUrl.isNotEmpty)
                      Positioned(
                        top: -6, // অবতারের চারপাশ থেকে সমান দূরত্ব রাখার জন্য
                        left: -6,
                        right: -6,
                        bottom: -6,
                        child: effectiveFrameUrl.contains('.json')
                            ? SizedBox(
                                width: 60,
                                height: 60,
                                child: Lottie.network(
                                  effectiveFrameUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const SizedBox.shrink(),
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: effectiveFrameUrl,
                                width: 60,
                                height: 60,
                                fit: BoxFit.contain,
                                placeholder: (context, url) =>
                                    const SizedBox.shrink(),
                                errorWidget: (context, error, stackTrace) =>
                                    const SizedBox.shrink(),
                              ),
                      ),

                    // ৩. অনলাইন স্ট্যাটাস ডট
                    if (userData['isOnline'] == true)
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          height: 12,
                          width: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                        ),
                      ),

                    // ৪. লাইভ ব্যাজ
                    if (isLive)
                      Positioned(
                        bottom: -2,
                        child: GestureDetector(
                          onTap: () async {
                            var roomDoc = await FirebaseFirestore.instance
                                .collection('rooms')
                                .doc(currentRoomId)
                                .get();
                            if (!roomDoc.exists) return;

                            var data = roomDoc.data() as Map<String, dynamic>;
                            bool isLocked = data['isLocked'] ?? false;
                            String password = data['password'] ?? "";
                            String ownerId = data['ownerId'] ?? "";

                            String myUID =
                                FirebaseAuth.instance.currentUser?.uid ?? "";

                            if (isLocked && ownerId != myUID) {
                              RoomSettingsHandler.showJoinPasswordDialog(
                                  context, currentRoomId, password, () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            VoiceRoom(roomId: currentRoomId)));
                              });
                            } else {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          VoiceRoom(roomId: currentRoomId)));
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E88E5),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.sensors,
                                    color: Colors.white, size: 8),
                                SizedBox(width: 2),
                                Text("Live",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  if (userData['isVerified'] == true) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, color: Colors.blue, size: 14),
                  ],
                ],
              ),
              subtitle: Text("ID: $displayId",
                  style: const TextStyle(color: Colors.white38, fontSize: 12)),
              trailing: _buildUnreadCounter(chatId),
            ),
          ),
        ),
      ),
    );
  }

// ইনবক্সে রুম ইনভাইট পাঠানোর ফাংশনটি এখানে যুক্ত করে দিও
  Future<void> shareRoomInChat(String roomId, String targetUserId,
      String roomName, String roomImage) async {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

    List<String> ids = [currentSixDigitId, targetUserId];
    ids.sort();
    String chatRoomId = ids.join("_");

    Map<String, dynamic> roomMessage = {
      'senderId': currentUserId,
      'senderuID': currentSixDigitId,
      'receiverId': targetUserId,
      'message': "Join my room: $roomName",
      'type': 'room_invite',
      'roomId': roomId,
      'roomName': roomName,
      'roomImage': roomImage,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
    };

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .add(roomMessage);

    await FirebaseFirestore.instance.collection('chats').doc(chatRoomId).set({
      'lastMessage': "Room Invitation: $roomName",
      'lastMessageTimestamp': FieldValue.serverTimestamp(),
      'type': 'room_invite',
    }, SetOptions(merge: true));
  }

  Widget _buildUnreadCounter(String chatId) {
    if (currentSixDigitId.isEmpty) return const SizedBox.shrink();

    String finalChatId = chatId.trim();
    if (finalChatId.contains('paglachat_official')) {
      finalChatId = "paglachat_official_$currentSixDigitId";
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(finalChatId)
          .snapshots(includeMetadataChanges: true),
      builder: (context, docSnapshot) {
        if (!docSnapshot.hasData || docSnapshot.data?.data() == null) {
          return const SizedBox.shrink();
        }

        var data = docSnapshot.data!.data() as Map<String, dynamic>;

        String fieldName = "unReadCount_$currentSixDigitId";
        int finalCount = data[fieldName] ?? 0;

        if (finalCount > 0) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: Colors.pinkAccent,
                borderRadius: BorderRadius.circular(12)),
            child: Text("$finalCount",
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          );
        }
        return const Icon(Icons.arrow_forward_ios,
            color: Colors.white10, size: 14);
      },
    );
  }
}
